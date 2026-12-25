import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'core/topup_links.dart';

class VirungaPayApp extends ConsumerWidget {
  const VirungaPayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'VirungaPay',
      debugShowCheckedModeBanner: false,
      theme: buildVirungaTheme(),
      routerConfig: router,
      builder: (context, child) => TopUpLinkBinder(child: SessionGate(child: child ?? const SizedBox.shrink())),
    );
  }
}
