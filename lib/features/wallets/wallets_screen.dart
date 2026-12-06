import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/wallet_qr.dart';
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
                    _WalletIdentity(
                      wallet: wallet,
                      onSaved: (next) {
                        setState(() {
                          _wallets = _wallets
                              .map((item) => item.id == next.id
                                  ? item.copyWith(name: next.name, username: next.username)
                                  : item)
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(wallet.currency),
                    Text(wallet.balance, style: monoStyle(fontSize: 28, weight: FontWeight.w600)),
                    if (wallet.currency == 'UGX') ...[
                      const SizedBox(height: 16),
                      VpButton(
                        label: 'Show QR code',
                        filled: false,
                        gold: false,
                        onPressed: () => _showQr(wallet),
                      ),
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

  void _showQr(Wallet wallet) {
    final username = wallet.username?.trim() ?? '';
    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: VpColors.cream,
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: VpColors.ink, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text('Wallet Code', style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
                if (username.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Add a username so someone can send to this wallet.'),
                  )
                else ...[
                  const SizedBox(height: 8),
                  const Text('Show this code so someone can send UGX to this wallet.'),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: VpColors.ink, width: 2),
                    ),
                    child: Column(
                      children: [
                        QrImageView(
                          data: walletQrPayload(username),
                          size: 220,
                          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: VpColors.forest),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.circle,
                            color: VpColors.forest,
                          ),
                          embeddedImage: const AssetImage('assets/images/icon-512.png'),
                          embeddedImageStyle: const QrEmbeddedImageStyle(size: Size(48, 48)),
                        ),
                        const SizedBox(height: 12),
                        Text('@$username', style: monoStyle(color: VpColors.forest)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WalletIdentity extends ConsumerStatefulWidget {
  const _WalletIdentity({required this.wallet, required this.onSaved});

  final Wallet wallet;
  final ValueChanged<Wallet> onSaved;

  @override
  ConsumerState<_WalletIdentity> createState() => _WalletIdentityState();
}

class _WalletIdentityState extends ConsumerState<_WalletIdentity> {
  @override
  Widget build(BuildContext context) {
    final label = widget.wallet.name?.trim().isNotEmpty == true
        ? widget.wallet.name!.trim()
        : 'VirungaPass Wallet';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(
                '@${widget.wallet.username?.isNotEmpty == true ? widget.wallet.username : 'no username'}',
                style: monoStyle(color: VpColors.forest),
              ),
            ],
          ),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: VpColors.ink,
            side: const BorderSide(color: VpColors.ink, width: 2),
            shape: const RoundedRectangleBorder(),
          ),
          onPressed: _edit,
          child: const Text('Edit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
        ),
      ],
    );
  }

  Future<void> _edit() async {
    final username = TextEditingController(text: widget.wallet.username ?? '');
    String notice = '';
    bool pending = false;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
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
                        Text('Edit username', style: Theme.of(context).textTheme.titleMedium),
                        const Spacer(),
                        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('Senders find this wallet by the username.'),
                    const SizedBox(height: 12),
                    VpField(label: 'Username', controller: username, mono: true, maxLength: 30),
                    if (notice.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(notice),
                    ],
                    const SizedBox(height: 16),
                    VpButton(
                      label: 'Save',
                      pending: pending,
                      onPressed: () async {
                        if (username.text.trim().isEmpty) {
                          setLocal(() => notice = 'Enter a username.');
                          return;
                        }
                        setLocal(() {
                          pending = true;
                          notice = '';
                        });
                        try {
                          final saved = await ref.read(apiClientProvider).renameWallet(
                                widget.wallet.id,
                                name: '',
                                username: username.text.trim(),
                              );
                          widget.onSaved(saved);
                          if (context.mounted) Navigator.pop(context);
                        } catch (error) {
                          setLocal(() {
                            notice = actionNotice(error);
                            pending = false;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    username.dispose();
  }
}
