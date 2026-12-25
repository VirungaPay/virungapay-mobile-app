import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/models.dart';
import '../data/providers.dart';
import '../features/activity/activity_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/unsupported_role_screen.dart';
import '../features/guide/guide_bookings_screen.dart';
import '../features/guide/guide_home_screen.dart';
import '../features/home/home_screen.dart';
import '../features/pay/pay_screen.dart';
import '../features/pay/topup_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/wallets/wallets_screen.dart';
import '../widgets/logo_loader.dart';
import 'theme.dart';

String _sessionRouteKey(AsyncValue<Session?> value) {
  if (value.isLoading) return 'loading';
  final session = value.value;
  if (session == null) return 'anon';
  return session.user.isMobileUser ? 'mobile:${session.user.role}' : 'blocked';
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (previous, next) {
    if (previous == null || _sessionRouteKey(previous) != _sessionRouteKey(next)) {
      refresh.value++;
    }
  });

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final sessionAsync = ref.read(sessionProvider);
      if (sessionAsync.isLoading) return null;

      final session = sessionAsync.value;
      final loc = state.matchedLocation;
      final onAuth = loc == '/' || loc == '/signup';

      if (session == null) {
        return onAuth ? null : '/';
      }
      if (!session.user.isMobileUser) {
        return loc == '/unsupported' ? null : '/unsupported';
      }
      if (onAuth || loc == '/unsupported') {
        return '/wallets';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/unsupported',
        builder: (context, state) => const UnsupportedRoleScreen(),
      ),
      GoRoute(
        path: '/topup/return',
        builder: (context, state) {
          final orderId = state.uri.queryParameters['order'];
          return Scaffold(
            backgroundColor: VpColors.cream,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: TopUpScreen(
                    orderId: orderId,
                    onBack: () => context.go('/wallets'),
                    onDone: () => context.go('/wallets'),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wallets',
                builder: (context, state) {
                  final role = ref.read(sessionProvider).value?.user.role;
                  if (role == 'guide') return const GuideHomeScreen();
                  return const HomeScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) {
                  final role = ref.read(sessionProvider).value?.user.role;
                  if (role == 'guide') return const GuideBookingsScreen();
                  return const ActivityScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transact',
                builder: (context, state) {
                  final role = ref.read(sessionProvider).value?.user.role;
                  if (role == 'guide') {
                    return const WalletsScreen(title: 'Wallet');
                  }
                  return const PayScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return session.when(
      loading: () => const Scaffold(
        backgroundColor: VpColors.cream,
        body: Center(child: LogoLoader()),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: VpColors.cream,
        body: Center(child: Text('$error')),
      ),
      data: (_) => child,
    );
  }
}
