import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../l10n/experience_copy.dart';
import '../experiences/experience_flow_screen.dart';
import '../wallets/wallets_screen.dart';

/// Tourist home: wallet is primary; Tours & Events is a secondary tab.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

enum _HomeTab { wallet, tours }

class _HomeScreenState extends ConsumerState<HomeScreen> {
  _HomeTab _tab = _HomeTab.wallet;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _HomeTabBar(
            tab: _tab,
            onChanged: (next) => setState(() => _tab = next),
          ),
        ),
        Expanded(
          child: switch (_tab) {
            _HomeTab.wallet => const WalletsScreen(title: 'Wallet'),
            // Wallet is the sibling tab — no nested Wallet CTA on the list.
            _HomeTab.tours => const ExperienceFlowScreen(),
          },
        ),
      ],
    );
  }
}

class _HomeTabBar extends StatelessWidget {
  const _HomeTabBar({required this.tab, required this.onChanged});

  final _HomeTab tab;
  final ValueChanged<_HomeTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: VpColors.ink, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: _HomeTabButton(
              label: 'Wallet',
              selected: tab == _HomeTab.wallet,
              onTap: () => onChanged(_HomeTab.wallet),
            ),
          ),
          Expanded(
            child: _HomeTabButton(
              label: ExperienceCopy.experiences,
              selected: tab == _HomeTab.tours,
              onTap: () => onChanged(_HomeTab.tours),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTabButton extends StatelessWidget {
  const _HomeTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        color: selected ? VpColors.forest : Colors.white,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: selected ? Colors.white : VpColors.ink,
          ),
        ),
      ),
    );
  }
}
