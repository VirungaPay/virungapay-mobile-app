import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../features/pay/topup_screen.dart';
import 'router.dart';

/// Listens for virungapay://topup/return and app resume, then opens the status screen.
class TopUpLinkBinder extends ConsumerStatefulWidget {
  const TopUpLinkBinder({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TopUpLinkBinder> createState() => _TopUpLinkBinderState();
}

class _TopUpLinkBinderState extends ConsumerState<TopUpLinkBinder> with WidgetsBindingObserver {
  final _links = AppLinks();
  StreamSubscription<Uri>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_bindLinks());
  }

  Future<void> _bindLinks() async {
    try {
      // Probe the native plugin first. A hot restart cannot register plugins
      // that were added after the last full rebuild, and uriLinkStream.listen
      // would otherwise surface MissingPluginException as an uncaught error.
      final initial = await _links.getInitialLink();
      if (!mounted) return;
      if (initial != null) _handle(initial);
      _sub = _links.uriLinkStream.listen(_handle, onError: (_) {});
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final orderId = ref.read(pendingTopUpOrderProvider);
    if (orderId == null || orderId.isEmpty) return;
    final session = ref.read(sessionProvider).value;
    if (session == null) return;
    ref.read(routerProvider).go('/topup/return?order=$orderId');
  }

  void _handle(Uri uri) {
    if (uri.scheme != 'virungapay') return;
    final orderId = uri.queryParameters['order'] ?? '';
    if (!_looksLikeOrderId(orderId)) return;
    ref.read(pendingTopUpOrderProvider.notifier).setOrder(orderId);
    final session = ref.read(sessionProvider).value;
    if (session == null) return;
    ref.read(routerProvider).go('/topup/return?order=$orderId');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider, (previous, next) {
      final session = next.value;
      final orderId = ref.read(pendingTopUpOrderProvider);
      if (session == null || orderId == null || orderId.isEmpty) return;
      ref.read(routerProvider).go('/topup/return?order=$orderId');
    });
    return widget.child;
  }
}

bool _looksLikeOrderId(String value) {
  return RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(value);
}
