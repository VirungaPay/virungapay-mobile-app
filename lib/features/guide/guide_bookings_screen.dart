import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/experience_models.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/logo_loader.dart';
import '../../widgets/vp_panel.dart';

class GuideBookingsScreen extends ConsumerStatefulWidget {
  const GuideBookingsScreen({super.key});

  @override
  ConsumerState<GuideBookingsScreen> createState() => _GuideBookingsScreenState();
}

class _GuideBookingsScreenState extends ConsumerState<GuideBookingsScreen> {
  List<ExperienceBooking> _items = [];
  bool _loading = true;
  String _notice = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _notice = '';
    });
    try {
      final items = await ref.read(apiClientProvider).listGuideBookings();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _notice = actionNotice(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: LogoLoader(label: 'Loading bookings'));
    }
    return RefreshIndicator(
      onRefresh: _reload,
      color: VpColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Bookings', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Reservations on your experiences. Payables accrue in UGX after fulfilment.'),
          if (_notice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_notice),
          ],
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: VpPanel(child: Text('No bookings yet.')),
            ),
          for (final b in _items) ...[
            const SizedBox(height: 12),
            VpPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.reference, style: monoStyle(weight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(b.experience?.title ?? b.experienceId),
                  Text('${b.partySize} guests · ${b.priceTotalMinor} ${b.priceCurrency}'),
                  Text(b.status.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
