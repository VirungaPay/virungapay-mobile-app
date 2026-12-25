import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/impact_models.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/tip_money.dart';
import '../../l10n/impact_copy.dart';
import '../../widgets/vp_panel.dart';

enum ImpactFlowStart { summary, projects }

enum _ImpactStep { summary, receipts, receipt, projects, project, share }

class ImpactFlowScreen extends ConsumerStatefulWidget {
  const ImpactFlowScreen({
    super.key,
    this.onBack,
    this.initialReceiptId,
    this.startAt = ImpactFlowStart.summary,
  });

  final VoidCallback? onBack;
  final String? initialReceiptId;
  final ImpactFlowStart startAt;

  @override
  ConsumerState<ImpactFlowScreen> createState() => _ImpactFlowScreenState();
}

class _ImpactFlowScreenState extends ConsumerState<ImpactFlowScreen> {
  late _ImpactStep _step;
  String? _receiptId;
  String? _projectId;

  @override
  void initState() {
    super.initState();
    if (widget.initialReceiptId != null) {
      _receiptId = widget.initialReceiptId;
      _step = _ImpactStep.receipt;
    } else if (widget.startAt == ImpactFlowStart.projects) {
      _step = _ImpactStep.projects;
    } else {
      _step = _ImpactStep.summary;
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _ImpactStep.receipts:
        return _ReceiptsView(
          onBack: () => setState(() => _step = _ImpactStep.summary),
          onOpen: (id) => setState(() {
            _receiptId = id;
            _step = _ImpactStep.receipt;
          }),
        );
      case _ImpactStep.receipt:
        return _ReceiptDetailView(
          id: _receiptId!,
          onBack: () => setState(() => _step = _ImpactStep.receipts),
        );
      case _ImpactStep.projects:
        return _ProjectsView(
          onBack: () {
            if (widget.startAt == ImpactFlowStart.projects && widget.onBack != null) {
              widget.onBack!();
            } else {
              setState(() => _step = _ImpactStep.summary);
            }
          },
          onOpen: (id) => setState(() {
            _projectId = id;
            _step = _ImpactStep.project;
          }),
        );
      case _ImpactStep.project:
        return _ProjectDetailView(
          id: _projectId!,
          onBack: () => setState(() => _step = _ImpactStep.projects),
        );
      case _ImpactStep.share:
        return _ShareView(onBack: () => setState(() => _step = _ImpactStep.summary));
      case _ImpactStep.summary:
        return _SummaryView(
          onBack: widget.onBack,
          onReceipts: () => setState(() => _step = _ImpactStep.receipts),
          onProjects: () => setState(() => _step = _ImpactStep.projects),
          onShare: () => setState(() => _step = _ImpactStep.share),
        );
    }
  }
}

class _SummaryView extends ConsumerStatefulWidget {
  const _SummaryView({this.onBack, required this.onReceipts, required this.onProjects, required this.onShare});
  final VoidCallback? onBack;
  final VoidCallback onReceipts;
  final VoidCallback onProjects;
  final VoidCallback onShare;

  @override
  ConsumerState<_SummaryView> createState() => _SummaryViewState();
}

class _SummaryViewState extends ConsumerState<_SummaryView> {
  ImpactSummary? _summary;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).impactSummary().then((s) {
      if (mounted) setState(() {
        _summary = s;
        _loading = false;
      });
    }).catchError((e) {
      if (mounted) setState(() {
        _error = actionNotice(e);
        _loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final individuals = summary?.byRecipientType['individual'] ?? 0;
    final rest = (summary?.totalMinor ?? 0) - individuals;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (widget.onBack != null)
          TextButton(
            onPressed: widget.onBack,
            child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK')),
          ),
        Text(ImpactCopy.tripImpact, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(ImpactCopy.tripImpactBlurb),
        if (_loading) const Padding(padding: EdgeInsets.only(top: 16), child: Text(ImpactCopy.loading)),
        if (_error != null) Text(_error!, style: const TextStyle(fontWeight: FontWeight.bold)),
        if (summary != null && summary.totalMinor == 0)
          const Padding(padding: EdgeInsets.only(top: 16), child: Text(ImpactCopy.emptyImpact)),
        if (summary != null && summary.totalMinor > 0) ...[
          const SizedBox(height: 16),
          _Stat(ImpactCopy.spentLocally, formatUgx(summary.totalMinor), estimated: true),
          const SizedBox(height: 8),
          _Stat(ImpactCopy.peoplePaid, '${summary.localPeoplePaid}'),
          const SizedBox(height: 8),
          _Stat(ImpactCopy.projectsSupported, '${summary.projectNames.length}'),
          const SizedBox(height: 16),
          Text(ImpactCopy.byCategory, style: Theme.of(context).textTheme.titleMedium),
          ..._bars(summary.byCategory, summary.totalMinor),
          const SizedBox(height: 12),
          Text(ImpactCopy.byRecipient, style: Theme.of(context).textTheme.titleMedium),
          ..._bars(summary.byRecipientType, summary.totalMinor, recipient: true),
          const SizedBox(height: 12),
          Text(ImpactCopy.individualsVsFees(formatUgx(individuals), formatUgx(rest < 0 ? 0 : rest))),
        ],
        const SizedBox(height: 16),
        VpButton(label: ImpactCopy.receiptsList, onPressed: widget.onReceipts, filled: true, gold: false),
        const SizedBox(height: 8),
        VpButton(label: ImpactCopy.projects, onPressed: widget.onProjects, filled: true, gold: false),
        const SizedBox(height: 8),
        VpButton(label: ImpactCopy.shareTitle, onPressed: widget.onShare),
      ],
    );
  }

  List<Widget> _bars(Map<String, int> data, int total, {bool recipient = false}) {
    final entries = data.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.map((e) {
      final pct = total > 0 ? ((e.value / total) * 100).round() : 0;
      final label = recipient ? ImpactCopy.recipientType(e.key) : ImpactCopy.category(e.key);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          label: '$label: ${formatUgx(e.value)}, about $pct percent',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${formatUgx(e.value)} ($pct%)', style: monoStyle()),
                ],
              ),
              const SizedBox(height: 4),
              Container(
                height: 12,
                decoration: BoxDecoration(border: Border.all(color: VpColors.ink, width: 2), color: VpColors.cream),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (pct / 100).clamp(0.0, 1.0),
                  child: Container(color: VpColors.forest),
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.estimated = false});
  final String label;
  final String value;
  final bool estimated;

  @override
  Widget build(BuildContext context) {
    return VpPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            estimated ? 'Estimated · $label' : label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: VpColors.inkMuted),
          ),
          Text(value, style: monoStyle(fontSize: 20, weight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _ReceiptsView extends ConsumerStatefulWidget {
  const _ReceiptsView({required this.onBack, required this.onOpen});
  final VoidCallback onBack;
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<_ReceiptsView> createState() => _ReceiptsViewState();
}

class _ReceiptsViewState extends ConsumerState<_ReceiptsView> {
  List<ImpactReceipt> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).listReceipts().then((page) {
      if (mounted) setState(() {
        _items = page.items;
        _loading = false;
      });
    }).catchError((e) {
      if (mounted) setState(() {
        _error = actionNotice(e);
        _loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(ImpactCopy.receiptTitle, style: Theme.of(context).textTheme.titleLarge),
        if (_loading) const Text(ImpactCopy.loading),
        if (_error != null) Text(_error!),
        if (!_loading && _items.isEmpty) const Text(ImpactCopy.emptyReceipts),
        ..._items.map(
          (r) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => widget.onOpen(r.id),
                child: VpPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatUgx(r.totalMinor), style: monoStyle(weight: FontWeight.bold)),
                      Text(r.reference),
                      Text(r.sourceType),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiptDetailView extends ConsumerStatefulWidget {
  const _ReceiptDetailView({required this.id, required this.onBack});
  final String id;
  final VoidCallback onBack;

  @override
  ConsumerState<_ReceiptDetailView> createState() => _ReceiptDetailViewState();
}

class _ReceiptDetailViewState extends ConsumerState<_ReceiptDetailView> {
  ImpactReceipt? _receipt;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).getReceipt(widget.id).then((r) {
      if (mounted) setState(() => _receipt = r);
    }).catchError((e) {
      if (mounted) setState(() => _error = actionNotice(e));
    });
  }

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        if (_error != null) Text(_error!),
        if (receipt == null && _error == null) const Text(ImpactCopy.loading),
        if (receipt != null) ...[
          VpPanel(
            shadowColor: VpColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ImpactCopy.receiptTitle, style: Theme.of(context).textTheme.titleLarge),
                Text(formatUgx(receipt.totalMinor), style: monoStyle(fontSize: 22, weight: FontWeight.bold)),
                Text(receipt.issuedAt.toLocal().toString()),
                Text('Reference ${receipt.reference}', style: const TextStyle(fontWeight: FontWeight.bold)),
                if (receipt.taxNote.isNotEmpty) const Text(ImpactCopy.taxNote, style: TextStyle(fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...receipt.lines.map((line) {
            final fee = line.recipientType == 'platform_fee' || line.recipientType == 'partner_fee';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: fee ? VpColors.cream : Colors.white,
                  border: Border.all(color: VpColors.ink, width: 2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.label, style: TextStyle(fontWeight: FontWeight.bold, color: fee ? VpColors.inkMuted : VpColors.ink)),
                          Text('${ImpactCopy.category(line.category)} · ${ImpactCopy.recipientType(line.recipientType)}'),
                        ],
                      ),
                    ),
                    Text(formatUgx(line.amountMinor), style: monoStyle(weight: FontWeight.bold)),
                  ],
                ),
              ),
            );
          }),
          Text('Total ${formatUgx(receipt.totalMinor)}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          VpButton(
            label: ImpactCopy.downloadPdf,
            onPressed: () {
              final buf = StringBuffer('${receipt.reference}\n${formatUgx(receipt.totalMinor)}\n');
              for (final line in receipt.lines) {
                buf.writeln('${line.label}: ${formatUgx(line.amountMinor)}');
              }
              Clipboard.setData(ClipboardData(text: buf.toString()));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Receipt text copied.')));
            },
          ),
        ],
      ],
    );
  }
}

class _ProjectsView extends ConsumerStatefulWidget {
  const _ProjectsView({required this.onBack, required this.onOpen});
  final VoidCallback onBack;
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<_ProjectsView> createState() => _ProjectsViewState();
}

class _ProjectsViewState extends ConsumerState<_ProjectsView> {
  List<ImpactProject> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).listImpactProjects().then((items) {
      if (mounted) setState(() {
        _items = items;
        _loading = false;
      });
    }).catchError((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(ImpactCopy.donate, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(ImpactCopy.donateBlurb),
        if (_loading) const Text(ImpactCopy.loading),
        ..._items.map(
          (p) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => widget.onOpen(p.id),
                child: VpPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(p.region.isEmpty ? p.partnerOrg : p.region),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProjectDetailView extends ConsumerStatefulWidget {
  const _ProjectDetailView({required this.id, required this.onBack});
  final String id;
  final VoidCallback onBack;

  @override
  ConsumerState<_ProjectDetailView> createState() => _ProjectDetailViewState();
}

class _ProjectDetailViewState extends ConsumerState<_ProjectDetailView> {
  ImpactProject? _project;
  final _amount = TextEditingController();
  String _notice = '';
  String _done = '';
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).listImpactProjects().then((items) {
      if (!mounted) return;
      setState(() {
        for (final p in items) {
          if (p.id == widget.id) {
            _project = p;
            break;
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _donate() async {
    final amount = int.tryParse(_amount.text.trim().replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
    if (amount <= 0) {
      setState(() => _notice = 'Enter a donation amount in UGX.');
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
      _done = '';
    });
    try {
      final donation = await ref.read(apiClientProvider).createDonation(
            projectId: widget.id,
            amountMinor: amount,
            idempotencyKey: 'don-${DateTime.now().microsecondsSinceEpoch}',
          );
      if (!mounted) return;
      setState(() {
        _done = 'Donated ${formatUgx(donation.amountMinor)} to ${_project?.name ?? 'this project'}.';
        _amount.clear();
      });
    } catch (error) {
      if (mounted) setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _project;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        if (p == null) const Text(ImpactCopy.loading),
        if (p != null) ...[
          Text(p.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(p.description),
          const SizedBox(height: 16),
          VpField(
            label: 'Amount in UGX',
            controller: _amount,
            keyboardType: TextInputType.number,
          ),
          if (_notice.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_notice, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
          if (_done.isNotEmpty) ...[
            const SizedBox(height: 8),
            VpPanel(shadowColor: VpColors.gold, child: Text(_done)),
          ],
          const SizedBox(height: 12),
          VpButton(label: 'Donate from wallet', pending: _pending, onPressed: _donate),
          const SizedBox(height: 16),
          Text(ImpactCopy.projectUpdates, style: Theme.of(context).textTheme.titleMedium),
          if (p.updates.isEmpty) const Text('No updates yet.'),
          ...p.updates.map(
            (u) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: VpPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(u.publishedAt.toLocal().toString()),
                    if (u.body.isNotEmpty) Text(u.body),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ShareView extends ConsumerStatefulWidget {
  const _ShareView({required this.onBack});
  final VoidCallback onBack;

  @override
  ConsumerState<_ShareView> createState() => _ShareViewState();
}

class _ShareViewState extends ConsumerState<_ShareView> {
  ImpactSummary? _summary;
  ShareLink? _link;
  String? _notice;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).impactSummary().then((s) {
      if (mounted) setState(() => _summary = s);
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(ImpactCopy.shareTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(ImpactCopy.sharePreviewBlurb),
        const SizedBox(height: 12),
        VpPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('What others will see', style: TextStyle(fontWeight: FontWeight.bold)),
              if (summary == null) const Text(ImpactCopy.loading),
              if (summary != null) ...[
                Text(formatUgx(summary.totalMinor), style: monoStyle(weight: FontWeight.bold)),
                Text('People paid: ${summary.localPeoplePaid}'),
                Text('Projects: ${summary.projectNames.isEmpty ? '—' : summary.projectNames.join(', ')}'),
              ],
            ],
          ),
        ),
        if (_notice != null) Text(_notice!),
        const SizedBox(height: 12),
        if (_link == null)
          VpButton(
            label: ImpactCopy.generateLink,
            onPressed: () async {
              try {
                final link = await ref.read(apiClientProvider).createImpactShare();
                if (mounted) setState(() => _link = link);
              } catch (e) {
                if (mounted) setState(() => _notice = actionNotice(e));
              }
            },
          )
        else ...[
          SelectableText(_link!.urlPath.isEmpty ? '/v1/share/${_link!.token}' : _link!.urlPath),
          const SizedBox(height: 8),
          VpButton(
            label: ImpactCopy.revokeLink,
            gold: false,
            onPressed: () async {
              try {
                await ref.read(apiClientProvider).revokeImpactShare(_link!.id);
                if (mounted) setState(() {
                  _link = null;
                  _notice = 'Share link revoked.';
                });
              } catch (e) {
                if (mounted) setState(() => _notice = actionNotice(e));
              }
            },
          ),
        ],
      ],
    );
  }
}
