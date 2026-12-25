import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/experience_models.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/logo_loader.dart';
import '../../widgets/vp_panel.dart';
import 'guide_experience_editor.dart';
import 'guide_slots_screen.dart';

/// Guide home: list and manage own tours (UGX).
class GuideHomeScreen extends ConsumerStatefulWidget {
  const GuideHomeScreen({super.key});

  @override
  ConsumerState<GuideHomeScreen> createState() => _GuideHomeScreenState();
}

class _GuideHomeScreenState extends ConsumerState<GuideHomeScreen> {
  List<Experience> _items = [];
  bool _loading = true;
  String _notice = '';
  var _showEditor = false;
  Experience? _editing;
  String? _slotsFor;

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
      final items = await ref.read(apiClientProvider).listGuideExperiences();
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
    if (_slotsFor != null) {
      return GuideSlotsScreen(
        experienceId: _slotsFor!,
        onBack: () {
          setState(() => _slotsFor = null);
          _reload();
        },
      );
    }
    if (_showEditor) {
      return GuideExperienceEditor(
        existing: _editing,
        onBack: () {
          setState(() {
            _showEditor = false;
            _editing = null;
          });
          _reload();
        },
      );
    }

    if (_loading) {
      return const Center(child: LogoLoader(label: 'Loading tours & events'));
    }

    return RefreshIndicator(
      onRefresh: _reload,
      color: VpColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('My tours & events', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Create listings in UGX. Staff review before they go live.'),
          const SizedBox(height: 12),
          VpButton(
            label: 'New listing',
            onPressed: () => setState(() {
              _editing = null;
              _showEditor = true;
            }),
          ),
          if (_notice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_notice),
          ],
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: VpPanel(child: Text('No tours or events yet. Create one to get listed.')),
            ),
          for (final exp in _items) ...[
            const SizedBox(height: 12),
            VpPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(exp.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      Text(
                        exp.status.replaceAll('_', ' ').toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${exp.region.isEmpty ? '—' : exp.region} · ${exp.priceMinor} ${exp.priceCurrency}'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => setState(() {
                          _editing = exp;
                          _showEditor = true;
                        }),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Slots',
                        onPressed: () => setState(() => _slotsFor = exp.id),
                        icon: const Icon(Icons.calendar_month_outlined),
                      ),
                      if (exp.status == 'draft')
                        IconButton(
                          tooltip: 'Submit',
                          onPressed: () async {
                            if (exp.media.where((u) => u.trim().isNotEmpty).isEmpty) {
                              setState(() => _notice = 'Add at least 1 picture before submitting.');
                              return;
                            }
                            try {
                              await ref.read(apiClientProvider).submitGuideExperience(exp.id);
                              await _reload();
                            } catch (e) {
                              setState(() => _notice = actionNotice(e));
                            }
                          },
                          icon: const Icon(Icons.send_outlined),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
