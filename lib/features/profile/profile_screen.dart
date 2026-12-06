import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/vp_panel.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final user = session?.user;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        VpPanel(
          shadowColor: VpColors.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Name', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(user?.name ?? ''),
              const SizedBox(height: 12),
              Text('Email', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(user?.email ?? ''),
              const SizedBox(height: 12),
              Text('Role', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(roleLabel(user?.role ?? '')),
            ],
          ),
        ),
        const SizedBox(height: 16),
        VpButton(
          label: 'Log out',
          filled: false,
          gold: false,
          onPressed: () async {
            await ref.read(sessionProvider.notifier).clear();
            if (context.mounted) context.go('/');
          },
        ),
      ],
    );
  }
}
