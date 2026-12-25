import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/wallet_qr.dart';
import '../../l10n/impact_copy.dart';
import '../../l10n/tip_copy.dart';
import '../../widgets/toast.dart';
import '../../widgets/vp_panel.dart';
import 'impact_flow_screen.dart';
import 'tip_flow_screen.dart';

enum _PayAction { card, mobile, tip, fairTip, donate, impact }

class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({super.key});

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  _PayAction? _action;
  WalletLookup? _scanned;

  void _clearAction() {
    setState(() {
      _action = null;
      _scanned = null;
    });
    final uri = GoRouterState.of(context).uri;
    if (uri.queryParameters.containsKey('action')) {
      context.go(uri.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final queryAction = GoRouterState.of(context).uri.queryParameters['action'];
    final action = _action ?? (queryAction == 'add-money' ? _PayAction.card : null);

    final user = ref.watch(sessionProvider).value?.user;
    if (user != null && !user.isKycVerified) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Pay', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          VpPanel(
            shadowColor: VpColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Verify your identity before you pay or top up.',
                  style: TextStyle(fontWeight: FontWeight.bold),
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

    if (action == _PayAction.fairTip) {
      return TipFlowScreen(onBack: _clearAction);
    }
    if (action == _PayAction.donate) {
      return ImpactFlowScreen(onBack: _clearAction, startAt: ImpactFlowStart.projects);
    }
    if (action == _PayAction.impact) {
      return ImpactFlowScreen(onBack: _clearAction);
    }
    if (action == _PayAction.card) {
      return _AddMoney(onBack: _clearAction);
    }
    if (action == _PayAction.mobile) {
      return _MobileMoney(onBack: _clearAction);
    }
    if (action == _PayAction.tip) {
      return _TipCrew(
        initial: _scanned,
        onBack: _clearAction,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Pay', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Add UGX, scan a wallet code, or choose how to pay.'),
        const SizedBox(height: 16),
        VpButton(
          label: 'Add money',
          onPressed: () => setState(() => _action = _PayAction.card),
        ),
        const SizedBox(height: 12),
        VpButton(
          label: 'Scan wallet QR',
          filled: false,
          gold: false,
          onPressed: () async {
            final wallet = await _scanWallet(context, ref);
            if (wallet == null || !mounted) return;
            setState(() {
              _scanned = wallet;
              _action = _PayAction.tip;
            });
          },
        ),
        const SizedBox(height: 12),
        _ActionCard(
          title: TipCopy.payAndTip,
          text: TipCopy.payAndTipBlurb,
          onTap: () => setState(() => _action = _PayAction.fairTip),
        ),
        const SizedBox(height: 12),
        _ActionCard(
          title: ImpactCopy.donate,
          text: ImpactCopy.donateBlurb,
          onTap: () => setState(() => _action = _PayAction.donate),
        ),
        const SizedBox(height: 12),
        _ActionCard(
          title: ImpactCopy.tripImpact,
          text: ImpactCopy.tripImpactBlurb,
          onTap: () => setState(() => _action = _PayAction.impact),
        ),
        const SizedBox(height: 12),
        _ActionCard(
          title: 'Mobile money',
          text: 'Send UGX to Airtel or MTN in Uganda.',
          onTap: () => setState(() => _action = _PayAction.mobile),
        ),
        const SizedBox(height: 12),
        _ActionCard(
          title: 'Tip or pay a business',
          text: 'Tip a guide or driver, or pay a tour operator for a service.',
          onTap: () => setState(() => _action = _PayAction.tip),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.title, required this.text, required this.onTap});

  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: VpPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(text),
          ],
        ),
      ),
    );
  }
}

class _Back extends StatelessWidget {
  const _Back({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: VpColors.ink,
          side: const BorderSide(color: VpColors.ink, width: 2),
          shape: const RoundedRectangleBorder(),
        ),
        onPressed: onBack,
        child: const Text('← Pay', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _AddMoney extends ConsumerStatefulWidget {
  const _AddMoney({required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<_AddMoney> createState() => _AddMoneyState();
}

class _AddMoneyState extends ConsumerState<_AddMoney> {
  final _name = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  final _amount = TextEditingController();
  String _notice = '';
  String _done = '';
  bool _pending = false;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvc.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pan = _number.text.replaceAll(RegExp(r'\D'), '');
    final problem = _cardProblem(_name.text, pan, _expiry.text, _cvc.text, _amount.text);
    if (problem != null) {
      setState(() {
        _notice = problem;
        _done = '';
      });
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
      _done = '';
    });
    try {
      await ref.read(apiClientProvider).topUpCard(amount: _amount.text.trim(), last4: pan.substring(pan.length - 4));
      setState(() {
        _done = 'UGX ${_amount.text.trim()} is on the way to your VirungaPass Wallet.';
        _number.clear();
        _cvc.clear();
        _amount.clear();
      });
    } catch (error) {
      setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _Back(onBack: widget.onBack),
        const SizedBox(height: 16),
        Text('Add money', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('The card payment is simulated. Only the last four digits leave this phone.'),
        const SizedBox(height: 12),
        VpField(label: 'Name on card', controller: _name, textCapitalization: TextCapitalization.words),
        const SizedBox(height: 12),
        VpField(label: 'Card number', controller: _number, keyboardType: TextInputType.number),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: VpField(label: 'Expiry', controller: _expiry, hint: 'MM/YY', keyboardType: TextInputType.datetime)),
            const SizedBox(width: 12),
            Expanded(child: VpField(label: 'CVC', controller: _cvc, keyboardType: TextInputType.number)),
          ],
        ),
        const SizedBox(height: 12),
        VpField(label: 'Amount in UGX', controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        VpToast(message: _notice, onClose: () => setState(() => _notice = '')),
        if (_done.isNotEmpty) ...[
          const SizedBox(height: 12),
          VpPanel(shadowColor: VpColors.gold, padding: const EdgeInsets.all(12), child: Text(_done)),
        ],
        const SizedBox(height: 16),
        VpButton(label: 'Add money', pending: _pending, onPressed: _submit),
      ],
    );
  }
}

class _MobileMoney extends ConsumerStatefulWidget {
  const _MobileMoney({required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<_MobileMoney> createState() => _MobileMoneyState();
}

class _MobileMoneyState extends ConsumerState<_MobileMoney> {
  String _network = 'mtn';
  final _phone = TextEditingController();
  final _amount = TextEditingController();
  String _notice = '';
  String _done = '';
  bool _pending = false;

  @override
  void dispose() {
    _phone.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_phone.text.trim().isEmpty || _amount.text.trim().isEmpty) {
      setState(() {
        _notice = 'Enter the mobile number and the amount.';
        _done = '';
      });
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
      _done = '';
    });
    try {
      await ref.read(apiClientProvider).sendMobileMoney(
            network: _network,
            phone: _phone.text.trim(),
            amount: _amount.text.trim(),
          );
      setState(() {
        _done = 'UGX ${_amount.text.trim()} is going to ${_network == 'mtn' ? 'MTN' : 'Airtel'}.';
        _phone.clear();
        _amount.clear();
      });
    } catch (error) {
      setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _Back(onBack: widget.onBack),
        const SizedBox(height: 16),
        Text('Mobile money', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Airtel and MTN numbers in Uganda.'),
        const SizedBox(height: 16),
        Text('Network', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: VpColors.ink, width: 2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _network,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: 'mtn', child: Text('MTN')),
                DropdownMenuItem(value: 'airtel', child: Text('Airtel')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _network = value);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Mobile number', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: VpColors.ink, width: 2),
          ),
          child: Row(
            children: [
              Container(
                width: 72,
                alignment: Alignment.center,
                decoration: const BoxDecoration(border: Border(right: BorderSide(color: VpColors.ink, width: 2))),
                child: Text('+256', style: monoStyle()),
              ),
              Expanded(
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: '771234567',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        VpField(label: 'Amount in UGX', controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        VpToast(message: _notice, onClose: () => setState(() => _notice = '')),
        if (_done.isNotEmpty) ...[
          const SizedBox(height: 12),
          VpPanel(shadowColor: VpColors.gold, padding: const EdgeInsets.all(12), child: Text(_done)),
        ],
        const SizedBox(height: 16),
        VpButton(label: 'Send', pending: _pending, onPressed: _submit),
      ],
    );
  }
}

class _TipCrew extends ConsumerStatefulWidget {
  const _TipCrew({required this.onBack, this.initial});

  final VoidCallback onBack;
  final WalletLookup? initial;

  @override
  ConsumerState<_TipCrew> createState() => _TipCrewState();
}

class _TipCrewState extends ConsumerState<_TipCrew> {
  late String _purpose = widget.initial?.kind == 'operator' ? 'service' : 'tip';
  late final _username = TextEditingController(text: widget.initial?.username ?? '');
  final _amount = TextEditingController();
  WalletLookup? _found;
  String _notice = '';
  String _done = '';
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _found = widget.initial;
  }

  @override
  void dispose() {
    _username.dispose();
    _amount.dispose();
    super.dispose();
  }

  bool get _service => _purpose == 'service';

  Future<void> _check() async {
    final handle = _username.text.trim().replaceFirst(RegExp(r'^@'), '');
    if (handle.isEmpty) {
      setState(() {
        _found = null;
        _notice = 'Enter a wallet username.';
      });
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
      _done = '';
      _found = null;
    });
    try {
      final wallet = await ref.read(apiClientProvider).lookupWallet(handle);
      if (_service && wallet.kind != 'operator') {
        setState(() => _notice = 'Payments for a service go to a tour operator.');
        return;
      }
      if (!_service && wallet.kind != 'personal') {
        setState(() => _notice = 'Tips go to a guide or a driver.');
        return;
      }
      setState(() => _found = wallet);
    } catch (error) {
      setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  Future<void> _submit() async {
    final found = _found;
    if (found == null) {
      setState(() => _notice = _service ? 'Check the username before you pay.' : 'Check the username before you send the tip.');
      return;
    }
    if (_amount.text.trim().isEmpty) {
      setState(() => _notice = _service ? 'Enter the amount to pay.' : 'Enter the tip amount.');
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
      _done = '';
    });
    try {
      await ref.read(apiClientProvider).sendTip(
            username: found.username,
            amount: _amount.text.trim(),
            purpose: _purpose,
          );
      setState(() {
        _done = 'UGX ${_amount.text.trim()} is on the way to ${found.name.isNotEmpty ? found.name : found.username}.';
        _amount.clear();
        _username.clear();
        _found = null;
      });
    } catch (error) {
      setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _Back(onBack: widget.onBack),
        const SizedBox(height: 16),
        Text('Tip or pay a business', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Scan a wallet code, or enter the username. Then check it before the money moves.'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _PurposeChip(
                label: 'Tip',
                selected: _purpose == 'tip',
                onTap: () => setState(() {
                  _purpose = 'tip';
                  _found = null;
                  _notice = '';
                  _done = '';
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PurposeChip(
                label: 'Payment for a service',
                selected: _purpose == 'service',
                onTap: () => setState(() {
                  _purpose = 'service';
                  _found = null;
                  _notice = '';
                  _done = '';
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        VpField(
          label: 'Username',
          controller: _username,
          mono: true,
          hint: _service ? 'kigezi-ugx' : 'peter-ugx',
          onChanged: (_) => setState(() => _found = null),
        ),
        const SizedBox(height: 12),
        VpButton(
          label: 'Scan wallet QR',
          filled: false,
          gold: false,
          onPressed: () async {
            final wallet = await _scanWallet(context, ref);
            if (wallet == null || !mounted) return;
            setState(() {
              _purpose = wallet.kind == 'operator' ? 'service' : 'tip';
              _username.text = wallet.username;
              _found = wallet;
              _notice = '';
              _done = '';
            });
          },
        ),
        const SizedBox(height: 12),
        VpButton(label: 'Check username', pending: _pending, filled: false, gold: false, onPressed: _check),
        if (_found != null) ...[
          const SizedBox(height: 12),
          VpPanel(
            shadowColor: VpColors.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _found!.name.isNotEmpty ? _found!.name : (_service ? 'Tour operator' : 'Guide or driver'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('@${_found!.username}', style: monoStyle(color: VpColors.forest)),
                Text('${_found!.currency} wallet'),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        VpField(label: 'Amount in UGX', controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        VpToast(message: _notice, onClose: () => setState(() => _notice = '')),
        if (_done.isNotEmpty) ...[
          const SizedBox(height: 12),
          VpPanel(shadowColor: VpColors.gold, padding: const EdgeInsets.all(12), child: Text(_done)),
        ],
        const SizedBox(height: 16),
        VpButton(
          label: _service ? 'Pay' : 'Send tip',
          pending: _pending,
          onPressed: _found == null ? null : _submit,
        ),
      ],
    );
  }
}

class _PurposeChip extends StatelessWidget {
  const _PurposeChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? VpColors.forest : Colors.white,
          border: Border.all(color: VpColors.ink, width: 2),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : VpColors.ink,
          ),
        ),
      ),
    );
  }
}

Future<WalletLookup?> _scanWallet(BuildContext context, WidgetRef ref) async {
  return showModalBottomSheet<WalletLookup>(
    context: context,
    isScrollControlled: true,
    backgroundColor: VpColors.cream,
    builder: (context) => _ScanSheet(ref: ref),
  );
}

class _ScanSheet extends StatefulWidget {
  const _ScanSheet({required this.ref});

  final WidgetRef ref;

  @override
  State<_ScanSheet> createState() => _ScanSheetState();
}

class _ScanSheetState extends State<_ScanSheet> {
  final _controller = MobileScannerController();
  bool _handling = false;
  String _notice = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleRaw(String raw) async {
    if (_handling) return;
    final username = usernameFromQr(raw);
    if (username.isEmpty) {
      setState(() => _notice = 'That code is not a VirungaPay wallet.');
      return;
    }
    setState(() {
      _handling = true;
      _notice = '';
    });
    try {
      final wallet = await widget.ref.read(apiClientProvider).lookupWallet(username);
      if (wallet.currency != 'UGX') {
        setState(() {
          _notice = 'This payment uses a UGX wallet.';
          _handling = false;
        });
        return;
      }
      if (mounted) Navigator.pop(context, wallet);
    } catch (error) {
      setState(() {
        _notice = actionNotice(error);
        _handling = false;
      });
    }
  }

  Future<void> _fromGallery() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final capture = await _controller.analyzeImage(file.path);
    final raw = capture?.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.isEmpty) {
      setState(() => _notice = 'No QR code found in that photo.');
      return;
    }
    await _handleRaw(raw);
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.75;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('Scan wallet', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(border: Border.all(color: VpColors.ink, width: 2)),
                child: MobileScanner(
                  controller: _controller,
                  onDetect: (capture) {
                    final raw = capture.barcodes.firstOrNull?.rawValue;
                    if (raw != null) _handleRaw(raw);
                  },
                ),
              ),
            ),
            if (_notice.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_notice),
            ],
            const SizedBox(height: 12),
            VpButton(label: 'Choose photo', filled: false, gold: false, onPressed: _fromGallery),
          ],
        ),
      ),
    );
  }
}

String? _cardProblem(String name, String pan, String expiry, String cvc, String amount) {
  if (name.trim().length < 2) return 'Enter the name on the card.';
  if (pan.length < 13 || pan.length > 19 || !_luhn(pan)) return 'Enter a valid card number.';
  final match = RegExp(r'^(\d{2})\s*/\s*(\d{2})$').firstMatch(expiry.trim());
  if (match == null) return 'Enter the expiry as MM/YY.';
  final month = int.parse(match.group(1)!);
  final year = 2000 + int.parse(match.group(2)!);
  if (month < 1 || month > 12) return 'Enter the expiry as MM/YY.';
  final end = DateTime(year, month + 1, 1);
  if (!end.isAfter(DateTime.now())) return 'This card has expired.';
  if (!RegExp(r'^\d{3,4}$').hasMatch(cvc.trim())) return 'Enter the CVC.';
  if (amount.trim().isEmpty || (double.tryParse(amount) ?? 0) <= 0) return 'Enter the amount to add.';
  return null;
}

bool _luhn(String pan) {
  var sum = 0;
  var alternate = false;
  for (var index = pan.length - 1; index >= 0; index -= 1) {
    var digit = pan.codeUnitAt(index) - 48;
    if (alternate) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }
    sum += digit;
    alternate = !alternate;
  }
  return sum % 10 == 0;
}
