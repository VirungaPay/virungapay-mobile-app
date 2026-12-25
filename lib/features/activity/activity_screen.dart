import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/movement.dart';
import '../../data/providers.dart';
import '../../widgets/logo_loader.dart';
import '../../widgets/vp_panel.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  static const _filters = [
    (id: 'all', label: 'All'),
    (id: 'collection', label: 'Card'),
    (id: 'wallet', label: 'Bookings'),
    (id: 'other', label: 'Donations'),
  ];

  List<TransactionRow> _rows = [];
  String _filter = 'all';
  String _notice = '';
  String _statementNotice = '';
  bool _loading = true;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _notice = '';
    });
    try {
      final payments = await ref.read(apiClientProvider).payments();
      if (!mounted) return;
      setState(() {
        _rows = transactionRows(payments);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _notice = actionNotice(error);
        _loading = false;
      });
    }
  }

  Future<void> _openStatementPicker() async {
    setState(() {
      _pending = true;
      _statementNotice = '';
    });
    try {
      final wallets = await ref.read(apiClientProvider).myWallets();
      final usable = wallets.where((w) => w.currency == 'USD' || w.currency == 'UGX').toList();
      if (!mounted) return;
      if (usable.isEmpty) {
        setState(() => _statementNotice = 'No wallet is ready for a statement.');
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) {
          return Dialog(
            backgroundColor: VpColors.cream,
            shape: const RoundedRectangleBorder(side: BorderSide(color: VpColors.ink, width: 2)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('Choose a wallet', style: Theme.of(context).textTheme.titleMedium),
                      const Spacer(),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final wallet in usable) ...[
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VpColors.ink,
                        side: const BorderSide(color: VpColors.ink, width: 2),
                        shape: const RoundedRectangleBorder(),
                        padding: const EdgeInsets.all(12),
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () async {
                        Navigator.pop(context);
                        await _download(wallet);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wallet.name?.trim().isNotEmpty == true ? wallet.name!.trim() : '${wallet.currency} wallet',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text('${wallet.currency} ${wallet.availableBalance}', style: monoStyle()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          );
        },
      );
    } catch (error) {
      setState(() => _statementNotice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  Future<void> _download(Wallet wallet) async {
    setState(() {
      _pending = true;
      _statementNotice = '';
    });
    try {
      final bytes = await ref.read(apiClientProvider).downloadStatement(wallet.id);
      final dir = await getTemporaryDirectory();
      final label = wallet.name?.trim().isNotEmpty == true ? wallet.name!.trim() : '${wallet.currency} wallet';
      final file = File('${dir.path}/$label statement.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await OpenFilex.open(file.path);
    } catch (error) {
      setState(() => _statementNotice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: LogoLoader(label: 'Loading activity'));
    }

    final shown = _rows.where((row) => touristMatches(row, _filter)).toList();

    return RefreshIndicator(
      onRefresh: _load,
      color: VpColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('Activity', style: Theme.of(context).textTheme.titleLarge)),
              SizedBox(
                height: 40,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: VpColors.gold,
                    foregroundColor: VpColors.ink,
                    side: const BorderSide(color: VpColors.ink, width: 2),
                    shape: const RoundedRectangleBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: _pending ? null : _openStatementPicker,
                  child: Text(
                    _pending ? 'Generating' : 'Generate statement',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
          if (_statementNotice.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_statementNotice),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _filters)
                InkWell(
                  onTap: () => setState(() => _filter = item.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _filter == item.id ? VpColors.forest : Colors.white,
                      border: Border.all(color: VpColors.ink, width: 2),
                    ),
                    child: Text(
                      item.label.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: _filter == item.id ? Colors.white : VpColors.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_notice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_notice),
          ] else if (shown.isEmpty) ...[
            const SizedBox(height: 16),
            VpPanel(child: Text(touristEmptyCopy(_filter))),
          ] else
            for (final row in shown) ...[
              const SizedBox(height: 12),
              VpPanel(
                shadowColor: VpColors.gold,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.when.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Text(touristTitleFor(row), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(row.between),
                    const SizedBox(height: 4),
                    Text(row.amount, style: monoStyle()),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}
