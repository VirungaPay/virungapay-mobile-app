import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/mark.dart';
import '../../widgets/vp_panel.dart';

class UnsupportedRoleScreen extends ConsumerWidget {
  const UnsupportedRoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final label = roleLabel(session?.user.role ?? '');

    return Scaffold(
      backgroundColor: VpColors.cream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Mark(),
              const SizedBox(height: 24),
              Text('Mobile app for tourists and guides', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              VpPanel(
                shadowColor: VpColors.gold,
                child: Text(
                  session == null
                      ? 'This build supports tourists and guides.'
                      : 'You signed in as $label. Use the VirungaPay web app for operator and driver tools.',
                ),
              ),
              const SizedBox(height: 24),
              VpButton(
                label: 'Log out',
                gold: false,
                filled: false,
                onPressed: () async {
                  await ref.read(sessionProvider.notifier).clear();
                  if (context.mounted) context.go('/');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
