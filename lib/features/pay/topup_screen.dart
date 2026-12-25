import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/tip_money.dart';
import '../../data/topup_models.dart';
import '../../widgets/toast.dart';
import '../../widgets/vp_panel.dart';

class PendingTopUpOrder extends Notifier<String?> {
  @override
  String? build() => null;

  void setOrder(String? id) => state = id;
}

final pendingTopUpOrderProvider = NotifierProvider<PendingTopUpOrder, String?>(PendingTopUpOrder.new);

class TopUpScreen extends ConsumerStatefulWidget {
  const TopUpScreen({super.key, required this.onBack, this.onDone, this.orderId});

  final VoidCallback onBack;
  final VoidCallback? onDone;
  final String? orderId;

  @override
  ConsumerState<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends ConsumerState<TopUpScreen> with WidgetsBindingObserver {
  final _amount = TextEditingController();
  TopUpQuote? _quote;
  TopUpOrder? _order;
  String _notice = '';
  bool _pending = false;
  bool _offline = false;
  bool _timedOut = false;
  bool _needPhone = false;
  Timer? _poll;
  DateTime? _pollUntil;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final hinted = widget.orderId ?? ref.read(pendingTopUpOrderProvider);
    if (hinted != null && hinted.isNotEmpty) {
      _order = TopUpOrder(id: hinted, status: 'AWAITING_PAYMENT', usdCents: 0, feeCents: 0, ugxMinor: 0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshStatus());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _amount.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _requestQuote() async {
    final cents = usdInputToCents(_amount.text);
    if (cents <= 0) {
      setState(() => _notice = 'Enter the USD amount to add.');
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
      _offline = false;
      _needPhone = false;
    });
    try {
      final quote = await ref.read(apiClientProvider).quoteTopUp(cents);
      if (!mounted) return;
      setState(() => _quote = quote);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _offline = error is ApiError && error.code == 'network_error';
        _needPhone = error is ApiError && error.code == 'phone_required';
        _notice = _offline ? topUpStatusCopy('', offline: true) : actionNotice(error);
      });
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  Future<void> _pay() async {
    final quote = _quote;
    if (quote == null) return;
    if (!quote.expiresAt.toUtc().isAfter(DateTime.now().toUtc())) {
      setState(() => _notice = topUpStatusCopy('EXPIRED'));
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
    });
    try {
      final order = await ref.read(apiClientProvider).createTopUp(
            quoteId: quote.id,
            idempotencyKey: 'topup-${quote.id}',
          );
      ref.read(pendingTopUpOrderProvider.notifier).setOrder(order.id);
      if (!mounted) return;
      setState(() => _order = order);
      final link = order.paymentLink;
      if (link != null && link.isNotEmpty) {
        final uri = Uri.parse(link);
        final launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        if (!launched) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
      _startPolling();
      await _refreshStatus();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _offline = error is ApiError && error.code == 'network_error';
        _notice = _offline ? topUpStatusCopy('', offline: true) : actionNotice(error);
      });
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  void _startPolling() {
    _pollUntil = DateTime.now().add(const Duration(minutes: 3));
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _refreshStatus());
  }

  Future<void> _refreshStatus() async {
    final id = _order?.id ?? ref.read(pendingTopUpOrderProvider);
    if (id == null || id.isEmpty) return;
    try {
      final order = await ref.read(apiClientProvider).getTopUp(id);
      if (!mounted) return;
      setState(() {
        _order = order;
        _offline = false;
        _notice = topUpStatusCopy(order.status, reviewReason: order.reviewReason);
      });
      if (_isTerminal(order.status)) {
        _poll?.cancel();
        if (order.status == 'AVAILABLE' || order.status == 'PAID_PENDING_CLEARANCE') {
          widget.onDone?.call();
        }
      } else if (_pollUntil != null && DateTime.now().isAfter(_pollUntil!)) {
        _poll?.cancel();
        setState(() {
          _timedOut = true;
          _notice = topUpStatusCopy(order.status, timedOut: true);
        });
      }
    } catch (error) {
      if (!mounted) return;
      if (error is ApiError && error.code == 'not_found') {
        _poll?.cancel();
        ref.read(pendingTopUpOrderProvider.notifier).setOrder(null);
        setState(() {
          _order = null;
          _offline = false;
          _notice = 'that top-up was not found';
        });
        return;
      }
      setState(() {
        _offline = error is ApiError && error.code == 'network_error';
        _notice = _offline ? topUpStatusCopy('', offline: true) : actionNotice(error);
      });
    }
  }

  bool _isTerminal(String status) {
    return status == 'PAID_PENDING_CLEARANCE' ||
        status == 'AVAILABLE' ||
        status == 'FAILED' ||
        status == 'EXPIRED' ||
        status == 'REVERSED';
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    final order = _order;
    return Material(
      color: VpColors.cream,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          TextButton(
            onPressed: () {
              ref.read(pendingTopUpOrderProvider.notifier).setOrder(null);
              widget.onBack();
            },
            child: const Align(alignment: Alignment.centerLeft, child: Text('← Back')),
          ),
          Text('Add money', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Pay in USD on the card checkout page. Card details stay with the payment partner.'),
          const SizedBox(height: 8),
          const Text('Funds are available after card settlement, usually about 2 business days.'),
          const SizedBox(height: 12),
          if (order == null) ...[
            VpField(
              label: 'Amount in USD',
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            VpButton(label: 'Add money', pending: _pending, onPressed: _requestQuote),
          ],
          if (quote != null && order == null) ...[
            const SizedBox(height: 16),
            VpPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('You pay ${formatUsdCents(quote.usdCents)}', style: monoStyle(weight: FontWeight.bold)),
                  Text('Fee ${formatUsdCents(quote.feeCents)}'),
                  Text('Rate ${formatTopUpRate(quote.referenceRate)}'),
                  Text('You receive ${formatUgx(quote.ugxMinor)}', style: monoStyle(weight: FontWeight.bold, fontSize: 18)),
                  Text('Quote expires ${formatTopUpExpiry(quote.expiresAt)}'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            VpButton(label: 'Pay by card', pending: _pending, onPressed: _pay),
          ],
          if (order != null) ...[
            const SizedBox(height: 16),
            VpPanel(
              shadowColor: VpColors.gold,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.status.replaceAll('_', ' '), style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (order.ugxMinor > 0) Text(formatUgx(order.ugxMinor)),
                  const SizedBox(height: 8),
                  Text(_notice.isEmpty ? topUpStatusCopy(order.status, reviewReason: order.reviewReason, timedOut: _timedOut, offline: _offline) : _notice),
                ],
              ),
            ),
            const SizedBox(height: 12),
            VpButton(label: 'Check status', pending: _pending, onPressed: _refreshStatus),
          ],
          VpToast(message: order == null ? _notice : '', onClose: () => setState(() => _notice = '')),
          if (_needPhone) ...[
            const SizedBox(height: 12),
            VpButton(label: 'Go to profile', filled: false, gold: false, onPressed: () => context.go('/profile')),
          ],
        ],
      ),
    );
  }
}
