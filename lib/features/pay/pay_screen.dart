import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../l10n/impact_copy.dart';
import '../../widgets/vp_panel.dart';
import 'impact_flow_screen.dart';
import 'topup_screen.dart';

enum _PayAction { card, donate, impact }

class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({super.key});

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  _PayAction? _action;

  void _clearAction() {
    setState(() => _action = null);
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

    if (action == _PayAction.donate) {
      return ImpactFlowScreen(onBack: _clearAction, startAt: ImpactFlowStart.projects);
    }
    if (action == _PayAction.impact) {
      return ImpactFlowScreen(onBack: _clearAction);
    }
    if (action == _PayAction.card) {
      return TopUpScreen(onBack: _clearAction);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Pay', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Top up your VirungaPass Wallet, donate, or review donor impact.'),
        const SizedBox(height: 16),
        VpButton(
          label: 'Add money',
          onPressed: () => setState(() => _action = _PayAction.card),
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

