import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/logo_loader.dart';
import '../../widgets/vp_panel.dart';

class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key, this.onBack, this.title});

  /// When set (e.g. opened from Home), shows a back control and titles as Wallet.
  final VoidCallback? onBack;
  final String? title;

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen> {
  List<Wallet> _wallets = [];
  List<Payment> _payments = [];
  String _notice = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _notice = '';
    });
    final api = ref.read(apiClientProvider);
    try {
      final wallets = await api.myWallets();
      List<Payment> payments = [];
      try {
        payments = await api.payments();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _wallets = wallets;
        _payments = payments;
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

  String _sum(String direction) {
    final currency = _wallets.isNotEmpty ? _wallets.first.currency : 'UGX';
    var total = 0.0;
    for (final payment in _payments) {
      if (payment.direction != direction || payment.currency != currency) continue;
      total += double.tryParse(payment.amount) ?? 0;
    }
    return total.toStringAsFixed(2);
  }

  String get _title => widget.title ?? (widget.onBack != null ? 'Wallet' : 'Home');

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider).value?.user;
    if (user != null && !user.isKycVerified) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (widget.onBack != null)
            TextButton(
              onPressed: widget.onBack,
              child: const Align(alignment: Alignment.centerLeft, child: Text('← Back')),
            ),
          Text(_title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          VpPanel(
            shadowColor: VpColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Verify your identity to unlock your VirungaPass Wallet.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  user.kycStatus == 'pending'
                      ? 'Your documents are under review. You can check progress in Profile.'
                      : user.kycStatus == 'rejected'
                          ? 'Verification was rejected. Open Profile to try again.'
                          : 'Open Profile and tap Verify identity to continue.',
                ),
                const SizedBox(height: 16),
                VpButton(
                  label: 'Go to profile',
                  onPressed: () => context.go('/profile'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_loading) {
      return const Center(child: LogoLoader(label: 'Loading wallets'));
    }

    final currency = _wallets.isNotEmpty ? _wallets.first.currency : 'UGX';

    return RefreshIndicator(
      onRefresh: _reload,
      color: VpColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (widget.onBack != null)
            TextButton(
              onPressed: widget.onBack,
              child: const Align(alignment: Alignment.centerLeft, child: Text('← Back')),
            ),
          Text(_title, style: Theme.of(context).textTheme.titleLarge),
          if (_notice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_notice),
          ] else if (_wallets.isEmpty) ...[
            const SizedBox(height: 16),
            const VpPanel(child: Text('Your VirungaPass Wallet is not ready yet.')),
          ] else ...[
            for (final wallet in _wallets) ...[
              const SizedBox(height: 16),
              VpPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _WalletIdentity(wallet: wallet),
                    const SizedBox(height: 8),
                    Text('Available'),
                    Text('${wallet.currency} ${wallet.availableBalance}', style: monoStyle(fontSize: 28, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Pending'),
                    Text('${wallet.currency} ${wallet.pendingBalance}', style: monoStyle(fontSize: 18, weight: FontWeight.w600)),
                    if (wallet.frozen) ...[
                      const SizedBox(height: 8),
                      const Text('This wallet is frozen.', style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: VpPanel(
                    shadowColor: VpColors.gold,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Money in', style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 8),
                        Text('$currency ${_sum('in')}', style: monoStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: VpPanel(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Money out', style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 8),
                        Text('$currency ${_sum('out')}', style: monoStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          VpButton(
            label: 'Add money',
            onPressed: () => context.go('/transact?action=add-money'),
          ),
        ],
      ),
    );
  }
}

class _WalletIdentity extends StatelessWidget {
  const _WalletIdentity({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final label = wallet.name?.trim().isNotEmpty == true
        ? wallet.name!.trim()
        : 'VirungaPass Wallet';
    return Text(label.toUpperCase(), style: Theme.of(context).textTheme.labelSmall);
  }
}
