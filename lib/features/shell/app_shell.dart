import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../widgets/mark.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _touristTabs = [
    (label: 'Home', path: '/wallets'),
    (label: 'Activity', path: '/transactions'),
    (label: 'Pay', path: '/transact'),
    (label: 'Profile', path: '/profile'),
  ];

  static const _guideTabs = [
    (label: 'Home', path: '/wallets'),
    (label: 'Bookings', path: '/transactions'),
    (label: 'Wallet', path: '/transact'),
    (label: 'Profile', path: '/profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guide = ref.watch(sessionProvider).value?.user.isGuide == true;
    final tabs = guide ? _guideTabs : _touristTabs;
    return Scaffold(
      backgroundColor: VpColors.cream,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: VpColors.ink, width: 2)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Mark(size: 36),
                  const Spacer(),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VpColors.ink,
                      side: const BorderSide(color: VpColors.ink, width: 2),
                      shape: const RoundedRectangleBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onPressed: () async {
                      await ref.read(sessionProvider.notifier).clear();
                      if (context.mounted) context.go('/');
                    },
                    child: Text(
                      'Log out',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: navigationShell,
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: VpColors.ink, width: 2)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: List.generate(tabs.length, (index) {
                    final active = navigationShell.currentIndex == index;
                    return Expanded(
                      child: InkWell(
                        onTap: () => navigationShell.goBranch(
                          index,
                          initialLocation: index == navigationShell.currentIndex,
                        ),
                        child: Container(
                          height: 64,
                          alignment: Alignment.center,
                          color: active ? VpColors.forest : Colors.white,
                          child: Text(
                            tabs[index].label,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: active ? Colors.white : VpColors.ink,
                                  fontSize: 11,
                                ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
