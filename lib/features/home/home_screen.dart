import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../experiences/experience_flow_screen.dart';
import '../wallets/wallets_screen.dart';

/// Tourist home: browse and pay for curated experiences. Wallet is one tap away.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  var _showWallet = false;

  @override
  Widget build(BuildContext context) {
    if (_showWallet) {
      return WalletsScreen(onBack: () => setState(() => _showWallet = false));
    }
    return ExperienceFlowScreen(
      onWallet: () => setState(() => _showWallet = true),
    );
  }
}
