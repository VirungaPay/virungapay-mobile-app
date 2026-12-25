import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/impact_models.dart';
import '../../data/impact_money.dart';
import '../../data/tip_models.dart';
import '../../data/tip_money.dart';
import '../../l10n/impact_copy.dart';
import '../../l10n/tip_copy.dart';
import '../../widgets/vp_panel.dart';
import 'impact_flow_screen.dart';

String _newKey() => 'tip-${DateTime.now().microsecondsSinceEpoch}';

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

enum _TipStep { hub, guide, scan, confirm, success, team, history, topup, receipt, donate, impact }

class TipFlowScreen extends ConsumerStatefulWidget {
  const TipFlowScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<TipFlowScreen> createState() => _TipFlowScreenState();
}

class _TipFlowScreenState extends ConsumerState<TipFlowScreen> {
  _TipStep _step = _TipStep.hub;
  PublicPayee? _payee;
  FairTip? _tip;
  String _idempotencyKey = _newKey();

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _TipStep.guide:
        return _GuideView(onBack: () => setState(() => _step = _TipStep.hub));
      case _TipStep.scan:
        return _ScanView(
          onBack: () => setState(() => _step = _TipStep.hub),
          onResolved: (payee) => setState(() {
            _payee = payee;
            _idempotencyKey = _newKey();
            _step = _TipStep.confirm;
          }),
        );
      case _TipStep.confirm:
        return _ConfirmView(
          payee: _payee!,
          idempotencyKey: _idempotencyKey,
          onBack: () => setState(() => _step = _TipStep.hub),
          onTopUp: () => setState(() => _step = _TipStep.topup),
          onSuccess: (tip) => setState(() {
            _tip = tip;
            _step = _TipStep.success;
          }),
        );
      case _TipStep.topup:
        return _InlineTopUp(
          onBack: () => setState(() => _step = _TipStep.confirm),
          onDone: () => setState(() => _step = _TipStep.confirm),
        );
      case _TipStep.success:
        return _SuccessView(
          tip: _tip!,
          onHistory: () => setState(() => _step = _TipStep.history),
          onReceipt: () => setState(() => _step = _TipStep.receipt),
          onDone: () => setState(() => _step = _TipStep.hub),
        );
      case _TipStep.team:
        return _TeamView(
          onBack: () => setState(() => _step = _TipStep.hub),
          onSuccess: (tip) => setState(() {
            _tip = tip;
            _step = _TipStep.success;
          }),
        );
      case _TipStep.history:
        return _HistoryView(
          onBack: () => setState(() => _step = _TipStep.hub),
          onImpact: () => setState(() => _step = _TipStep.impact),
        );
      case _TipStep.receipt:
        return _TipReceiptView(
          tipId: _tip!.id,
          onBack: () => setState(() => _step = _TipStep.success),
        );
      case _TipStep.donate:
        return ImpactFlowScreen(
          onBack: () => setState(() => _step = _TipStep.hub),
          startAt: ImpactFlowStart.projects,
        );
      case _TipStep.impact:
        return ImpactFlowScreen(onBack: () => setState(() => _step = _TipStep.hub));
      case _TipStep.hub:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            TextButton(
              onPressed: widget.onBack,
              child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK')),
            ),
            Text(TipCopy.payAndTip, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(TipCopy.payAndTipBlurb),
            const SizedBox(height: 16),
            _HubCard(title: TipCopy.scanTitle, text: TipCopy.scanExplain, onTap: () => setState(() => _step = _TipStep.scan)),
            const SizedBox(height: 12),
            _HubCard(title: TipCopy.guide, text: 'Fair tip ranges for Uganda parks and services.', onTap: () => setState(() => _step = _TipStep.guide)),
            const SizedBox(height: 12),
            _HubCard(title: TipCopy.teamTip, text: 'Split one tip across several verified crew members.', onTap: () => setState(() => _step = _TipStep.team)),
            const SizedBox(height: 12),
            _HubCard(title: TipCopy.history, text: 'Sent, pending, failed, and refunded tips.', onTap: () => setState(() => _step = _TipStep.history)),
            const SizedBox(height: 12),
            _HubCard(title: TipCopy.donate, text: ImpactCopy.donateBlurb, onTap: () => setState(() => _step = _TipStep.donate)),
            const SizedBox(height: 12),
            _HubCard(title: TipCopy.receiptsList, text: ImpactCopy.tripImpactBlurb, onTap: () => setState(() => _step = _TipStep.impact)),
          ],
        );
    }
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({required this.title, required this.text, required this.onTap});
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: VpPanel(
          shadowColor: VpColors.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: VpColors.ink, fontSize: 16)),
              const SizedBox(height: 4),
              Text(text, style: const TextStyle(fontSize: 13, color: VpColors.ink, height: 1.35)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideView extends ConsumerStatefulWidget {
  const _GuideView({required this.onBack});
  final VoidCallback onBack;

  @override
  ConsumerState<_GuideView> createState() => _GuideViewState();
}

class _GuideViewState extends ConsumerState<_GuideView> {
  String _kind = 'tip';
  String _query = '';
  List<GuideEntry> _items = [];
  bool _loading = true;
  String? _error;
  String? _updatedAt;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref.read(apiClientProvider).fetchGuide(kind: _kind);
      if (!mounted) return;
      setState(() {
        _items = items;
        _updatedAt = DateTime.now().toIso8601String();
        _offline = false;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = actionNotice(error);
        _offline = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((e) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return e.label.toLowerCase().contains(q) || e.code.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(TipCopy.guide, style: Theme.of(context).textTheme.titleLarge),
        if (_offline && _updatedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Offline — last updated $_updatedAt', style: const TextStyle(fontSize: 13)),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Tab(label: TipCopy.tipsTab, selected: _kind == 'tip', onTap: () { _kind = 'tip'; _load(); })),
            const SizedBox(width: 8),
            Expanded(child: _Tab(label: TipCopy.fairPricesTab, selected: _kind == 'service_price', onTap: () { _kind = 'service_price'; _load(); })),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(labelText: 'Search the guide'),
          onChanged: (v) => setState(() => _query = v),
        ),
        if (_loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        ...filtered.map(
          (e) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: VpPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${formatUgx(e.minMinor)} – ${formatUgx(e.maxMinor)}'),
                  Text('Suggested: ${formatUgx(e.suggestedMinor)}${e.suggestedUsdMinor != null ? ' ≈ \$${(e.suggestedUsdMinor! / 100).toStringAsFixed(2)}' : ''} · ${e.unit}'),
                  if (e.reviewedAt != null) Text('Reviewed ${e.reviewedAt}', style: const TextStyle(fontSize: 12, color: VpColors.inkMuted)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return VpButton(
      label: label,
      onPressed: onTap,
      gold: !selected,
      filled: true,
    );
  }
}

class _ScanView extends ConsumerStatefulWidget {
  const _ScanView({required this.onBack, required this.onResolved});
  final VoidCallback onBack;
  final ValueChanged<PublicPayee> onResolved;

  @override
  ConsumerState<_ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends ConsumerState<_ScanView> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _notice;

  Future<void> _resolve(String raw) async {
    if (_busy) return;
    final token = tokenFromTipQr(raw);
    if (token == null) {
      setState(() => _notice = 'That is not a VirungaPay tip code.');
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final payee = await ref.read(apiClientProvider).resolvePayee(token);
      widget.onResolved(payee);
    } catch (error) {
      setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(TipCopy.scanTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(TipCopy.scanExplain),
        const SizedBox(height: 12),
        SizedBox(
          height: 240,
          child: MobileScanner(
            onDetect: (capture) {
              final barcodes = capture.barcodes;
              if (barcodes.isEmpty) return;
              final value = barcodes.first.rawValue;
              if (value != null) _resolve(value);
            },
          ),
        ),
        if (_notice != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_notice!)),
        const SizedBox(height: 12),
        TextField(controller: _code, decoration: const InputDecoration(labelText: TipCopy.enterCode)),
        const SizedBox(height: 12),
        VpButton(label: 'Look up', onPressed: _busy ? null : () => _resolve(_code.text)),
      ],
    );
  }
}

class _ConfirmView extends ConsumerStatefulWidget {
  const _ConfirmView({
    required this.payee,
    required this.idempotencyKey,
    required this.onBack,
    required this.onTopUp,
    required this.onSuccess,
  });

  final PublicPayee payee;
  final String idempotencyKey;
  final VoidCallback onBack;
  final VoidCallback onTopUp;
  final ValueChanged<FairTip> onSuccess;

  @override
  ConsumerState<_ConfirmView> createState() => _ConfirmViewState();
}

class _ConfirmViewState extends ConsumerState<_ConfirmView> {
  final _amount = TextEditingController();
  final _message = TextEditingController();
  final _donateKey = _newKey();
  int _available = 0;
  bool _pending = false;
  bool _roundup = false;
  ImpactProject? _project;
  String? _notice;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).myWallets().then((wallets) {
      Wallet? wallet;
      for (final w in wallets) {
        if (w.currency == 'UGX') {
          wallet = w;
          break;
        }
      }
      wallet ??= wallets.isEmpty ? null : wallets.first;
      if (!mounted || wallet == null) return;
      setState(() => _available = availableMinorFromBalance(wallet!.balance));
    }).catchError((_) {});
    ref.read(apiClientProvider).listImpactProjects().then((items) {
      if (!mounted || items.isEmpty) return;
      setState(() => _project = items.first);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final amountMinor = parseUgxInput(_amount.text) ?? 0;
    final tipTotal = totalMinor(amountMinor);
    final roundupMinor = suggestedRoundupMinor(tipTotal);
    final spend = tipTotal + (_roundup && _project != null ? roundupMinor : 0);
    final insufficient = amountMinor > 0 && spend > _available;
    final blocked = !widget.payee.isVerified;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(TipCopy.confirmTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        VpPanel(
          shadowColor: VpColors.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.payee.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text(widget.payee.role),
              const SizedBox(height: 8),
              if (widget.payee.isVerified)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  color: VpColors.gold,
                  child: const Text(TipCopy.verified, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                )
              else
                const Text(TipCopy.notVerified, style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Mobile ···· ${widget.payee.msisdnLast4}'),
            ],
          ),
        ),
        if (!blocked) ...[
          const SizedBox(height: 12),
          TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (UGX)')),
          TextField(controller: _message, maxLength: 140, decoration: const InputDecoration(labelText: 'Message (optional)')),
          TipTotals(amountMinor: amountMinor, availableMinor: _available),
          if (_project != null) ...[
            const SizedBox(height: 8),
            RoundUpToggle(
              enabled: _roundup,
              amountMinor: roundupMinor,
              projectName: _project!.name,
              onChanged: (v) => setState(() => _roundup = v),
            ),
          ],
          if (insufficient)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: VpButton(label: TipCopy.topUpCta, onPressed: widget.onTopUp),
            ),
          if (_notice != null) Text(_notice!),
          const SizedBox(height: 12),
          VpButton(
            label: _pending ? 'Loading…' : TipCopy.sendTip,
            onPressed: (_pending || insufficient || blocked)
                ? null
                : () async {
                    setState(() {
                      _pending = true;
                      _notice = null;
                    });
                    try {
                      final tip = await ref.read(apiClientProvider).createFairTip(
                            payeeId: widget.payee.id,
                            amountMinor: amountMinor,
                            message: _message.text.trim(),
                            idempotencyKey: widget.idempotencyKey,
                          );
                      if (_roundup && _project != null && roundupMinor > 0) {
                        try {
                          await ref.read(apiClientProvider).createDonation(
                                projectId: _project!.id,
                                amountMinor: roundupMinor,
                                isRoundup: true,
                                idempotencyKey: _donateKey,
                              );
                        } catch (_) {
                          if (mounted) setState(() => _notice = 'Tip sent. Round-up donation could not be completed.');
                        }
                      }
                      widget.onSuccess(tip);
                    } catch (error) {
                      setState(() => _notice = actionNotice(error));
                    } finally {
                      if (mounted) setState(() => _pending = false);
                    }
                  },
          ),
        ],
      ],
    );
  }
}

class TipTotals extends StatelessWidget {
  const TipTotals({super.key, required this.amountMinor, required this.availableMinor});

  final int amountMinor;
  final int availableMinor;

  @override
  Widget build(BuildContext context) {
    final fee = feeMinor(amountMinor);
    final total = totalMinor(amountMinor);
    final insufficient = amountMinor > 0 && total > availableMinor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${TipCopy.fee}: ${formatUgx(fee)}'),
        Text('${TipCopy.total}: ${formatUgx(total)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text('${TipCopy.available}: ${formatUgx(availableMinor)}'),
        if (insufficient)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(TipCopy.insufficient, style: TextStyle(fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }
}

class _InlineTopUp extends ConsumerStatefulWidget {
  const _InlineTopUp({required this.onBack, required this.onDone});
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  ConsumerState<_InlineTopUp> createState() => _InlineTopUpState();
}

class _InlineTopUpState extends ConsumerState<_InlineTopUp> {
  final _amount = TextEditingController();
  final _card = TextEditingController();
  bool _pending = false;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(TipCopy.topUpCta, style: Theme.of(context).textTheme.titleLarge),
        TextField(controller: _card, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Card number')),
        TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (UGX)')),
        const SizedBox(height: 12),
        VpButton(
          label: _pending ? 'Loading…' : TipCopy.topUpCta,
          onPressed: _pending
              ? null
              : () async {
                  final digits = _card.text.replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 4 || _amount.text.trim().isEmpty) {
                    _toast(context, 'Enter a card number and amount.');
                    return;
                  }
                  setState(() => _pending = true);
                  try {
                    await ref.read(apiClientProvider).topUpCard(amount: _amount.text.trim(), last4: digits.substring(digits.length - 4));
                    widget.onDone();
                  } catch (error) {
                    if (mounted) _toast(context, actionNotice(error));
                  } finally {
                    if (mounted) setState(() => _pending = false);
                  }
                },
        ),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({
    required this.tip,
    required this.onHistory,
    required this.onReceipt,
    required this.onDone,
  });
  final FairTip tip;
  final VoidCallback onHistory;
  final VoidCallback onReceipt;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        VpPanel(
          shadowColor: VpColors.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tip.status == 'sent' ? TipCopy.successSent : TipCopy.successPending, style: Theme.of(context).textTheme.titleLarge),
              Text('${formatUgx(tip.amountMinor)} · ${tip.status}'),
              if (tip.message.isNotEmpty) Text('“${tip.message}”', style: const TextStyle(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        VpButton(label: TipCopy.viewImpactReceipt, onPressed: onReceipt),
        const SizedBox(height: 8),
        VpButton(label: 'View in tip history', onPressed: onHistory, filled: true, gold: false),
        const SizedBox(height: 8),
        VpButton(label: 'Done', onPressed: onDone, filled: true, gold: false),
      ],
    );
  }
}

class _TipReceiptView extends ConsumerStatefulWidget {
  const _TipReceiptView({required this.tipId, required this.onBack});
  final String tipId;
  final VoidCallback onBack;

  @override
  ConsumerState<_TipReceiptView> createState() => _TipReceiptViewState();
}

class _TipReceiptViewState extends ConsumerState<_TipReceiptView> {
  ImpactReceipt? _receipt;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      for (var i = 0; i < 4; i++) {
        final found = await ref.read(apiClientProvider).findReceiptBySource('tip', widget.tipId);
        if (found != null) {
          final full = found.lines.isNotEmpty ? found : await ref.read(apiClientProvider).getReceipt(found.id);
          if (!mounted) return;
          setState(() {
            _receipt = full;
            _loading = false;
          });
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 600));
      }
      if (mounted) {
        setState(() {
          _error = 'Receipt is not ready yet. Check again when the tip completes.';
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = actionNotice(e);
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        if (_loading) const Text(ImpactCopy.loading),
        if (_error != null) Text(_error!),
        if (receipt != null) ...[
          Text(ImpactCopy.receiptTitle, style: Theme.of(context).textTheme.titleLarge),
          Text(formatUgx(receipt.totalMinor), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
          Text('Reference ${receipt.reference}'),
          const SizedBox(height: 12),
          ...receipt.lines.map(
            (line) => ListTile(
              title: Text(line.label),
              subtitle: Text('${ImpactCopy.category(line.category)} · ${ImpactCopy.recipientType(line.recipientType)}'),
              trailing: Text(formatUgx(line.amountMinor)),
            ),
          ),
        ],
      ],
    );
  }
}

class _TeamView extends ConsumerStatefulWidget {
  const _TeamView({required this.onBack, required this.onSuccess});
  final VoidCallback onBack;
  final ValueChanged<FairTip> onSuccess;

  @override
  ConsumerState<_TeamView> createState() => _TeamViewState();
}

class _TeamViewState extends ConsumerState<_TeamView> {
  final _members = <PublicPayee>[];
  final _amounts = <TextEditingController>[];
  final _message = TextEditingController();
  final _idem = _newKey();
  bool _pending = false;

  Future<void> _scanAdd() async {
    final raw = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SizedBox(
          height: 360,
          child: MobileScanner(
            onDetect: (capture) {
              final barcodes = capture.barcodes;
              if (barcodes.isEmpty) return;
              final value = barcodes.first.rawValue;
              if (value != null) Navigator.pop(context, value);
            },
          ),
        );
      },
    );
    if (raw == null) return;
    final token = tokenFromTipQr(raw);
    if (token == null) return;
    try {
      final payee = await ref.read(apiClientProvider).resolvePayee(token);
      if (_members.any((m) => m.id == payee.id)) return;
      setState(() {
        _members.add(payee);
        _amounts.add(TextEditingController(text: '10000'));
      });
    } catch (error) {
      if (mounted) _toast(context, actionNotice(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← BACK'))),
        Text(TipCopy.teamTip, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        VpButton(label: 'Scan another', onPressed: _scanAdd),
        ...List.generate(_members.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: VpPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_members[i].displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextField(controller: _amounts[i], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
                ],
              ),
            ),
          );
        }),
        TextField(controller: _message, maxLength: 140, decoration: const InputDecoration(labelText: 'Message')),
        VpButton(
          label: _pending ? 'Loading…' : 'Send team tip',
          onPressed: _pending || _members.isEmpty
              ? null
              : () async {
                  setState(() => _pending = true);
                  try {
                    final items = <Map<String, dynamic>>[];
                    for (var i = 0; i < _members.length; i++) {
                      final amount = parseUgxInput(_amounts[i].text) ?? 0;
                      items.add({'payee_id': _members[i].id, 'amount_minor': amount});
                    }
                    final tips = await ref.read(apiClientProvider).splitFairTips(
                          items: items,
                          message: _message.text.trim(),
                          idempotencyKey: _idem,
                        );
                    widget.onSuccess(tips.first);
                  } catch (error) {
                    if (mounted) _toast(context, actionNotice(error));
                  } finally {
                    if (mounted) setState(() => _pending = false);
                  }
                },
        ),
      ],
    );
  }
}

class _HistoryView extends ConsumerStatefulWidget {
  const _HistoryView({required this.onBack, required this.onImpact});
  final VoidCallback onBack;
  final VoidCallback onImpact;

  @override
  ConsumerState<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<_HistoryView> {
  List<FairTip> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).listFairTips().then((page) {
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _loading = false;
      });
    }).catchError((error) {
      if (!mounted) return;
      setState(() {
        _error = actionNotice(error);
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
        Text(TipCopy.history, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        VpButton(label: TipCopy.receiptsList, onPressed: widget.onImpact, filled: true, gold: false),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_error!),
        if (!_loading && _items.isEmpty) const Text(TipCopy.emptyHistory),
        ..._items.map(
          (tip) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: VpPanel(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatUgx(tip.amountMinor), style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(tip.createdAt, style: const TextStyle(fontSize: 12, color: VpColors.inkMuted)),
                      ],
                    ),
                  ),
                  Text(tip.status.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
