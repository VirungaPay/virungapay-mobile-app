import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/experience_models.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/logo_loader.dart';
import '../../widgets/vp_panel.dart';

class GuideSlotsScreen extends ConsumerStatefulWidget {
  const GuideSlotsScreen({super.key, required this.experienceId, required this.onBack});

  final String experienceId;
  final VoidCallback onBack;

  @override
  ConsumerState<GuideSlotsScreen> createState() => _GuideSlotsScreenState();
}

class _GuideSlotsScreenState extends ConsumerState<GuideSlotsScreen> {
  List<ExperienceSlot> _slots = [];
  bool _loading = true;
  String _notice = '';
  final _capacity = TextEditingController(text: '6');
  final _time = TextEditingController(text: '09:00');
  DateTime _startsOn = DateTime.now().toUtc().add(const Duration(days: 1));
  DateTime _endsOn = DateTime.now().toUtc().add(const Duration(days: 14));
  final _weekdays = <int>{1, 2, 3, 4, 5};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _capacity.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _notice = '';
    });
    try {
      final slots = await ref.read(apiClientProvider).listGuideSlots(widget.experienceId);
      if (!mounted) return;
      setState(() {
        _slots = slots;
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

  Future<void> _bulk() async {
    final cap = int.tryParse(_capacity.text.trim()) ?? 0;
    if (cap <= 0) {
      setState(() => _notice = 'Capacity must be positive.');
      return;
    }
    final start = DateTime.utc(_startsOn.year, _startsOn.month, _startsOn.day);
    final end = DateTime.utc(_endsOn.year, _endsOn.month, _endsOn.day, 23, 59, 59);
    try {
      await ref.read(apiClientProvider).bulkCreateGuideSlots(
            widget.experienceId,
            startsAt: start,
            endsAt: end,
            capacity: cap,
            dailyTimes: [_time.text.trim()],
            weekdays: _weekdays.toList()..sort(),
          );
      await _reload();
    } catch (e) {
      setState(() => _notice = actionNotice(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextButton(
          onPressed: widget.onBack,
          child: const Align(alignment: Alignment.centerLeft, child: Text('← Back')),
        ),
        Text('Slots', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        VpPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Bulk create', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              VpField(label: 'Capacity', controller: _capacity, keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              VpField(label: 'Daily time (HH:MM UTC)', controller: _time),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('From ${_startsOn.toIso8601String().substring(0, 10)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _startsOn,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => _startsOn = d);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('To ${_endsOn.toIso8601String().substring(0, 10)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _endsOn,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => _endsOn = d);
                },
              ),
              Wrap(
                spacing: 4,
                children: [
                  for (final entry in const [
                    (0, 'Sun'),
                    (1, 'Mon'),
                    (2, 'Tue'),
                    (3, 'Wed'),
                    (4, 'Thu'),
                    (5, 'Fri'),
                    (6, 'Sat'),
                  ])
                    FilterChip(
                      label: Text(entry.$2),
                      selected: _weekdays.contains(entry.$1),
                      onSelected: (on) => setState(() {
                        if (on) {
                          _weekdays.add(entry.$1);
                        } else {
                          _weekdays.remove(entry.$1);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              VpButton(label: 'Create slots', onPressed: _bulk),
            ],
          ),
        ),
        if (_notice.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_notice),
        ],
        const SizedBox(height: 16),
        if (_loading) const LogoLoader(label: 'Loading slots'),
        for (final s in _slots) ...[
          const SizedBox(height: 8),
          VpPanel(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s.startsAt}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${s.bookedCount}/${s.capacity} booked · ${s.remaining} left'),
                    ],
                  ),
                ),
                if (s.bookedCount == 0)
                  IconButton(
                    onPressed: () async {
                      try {
                        await ref.read(apiClientProvider).deleteGuideSlot(s.id);
                        await _reload();
                      } catch (e) {
                        setState(() => _notice = actionNotice(e));
                      }
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
