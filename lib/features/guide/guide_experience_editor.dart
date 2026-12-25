import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';
import '../../data/experience_models.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/vp_panel.dart';

class GuideExperienceEditor extends ConsumerStatefulWidget {
  const GuideExperienceEditor({super.key, this.existing, required this.onBack});

  final Experience? existing;
  final VoidCallback onBack;

  @override
  ConsumerState<GuideExperienceEditor> createState() => _GuideExperienceEditorState();
}

class _GuideExperienceEditorState extends ConsumerState<GuideExperienceEditor> {
  static const _maxPhotos = 5;

  late final TextEditingController _title;
  late final TextEditingController _summary;
  late final TextEditingController _description;
  late final TextEditingController _region;
  late final TextEditingController _price;
  late final TextEditingController _party;
  late final TextEditingController _duration;
  late final TextEditingController _includes;
  String _policy = 'moderate';
  String _kind = 'tour';
  String _schedule = 'slot_based';
  late final TextEditingController _annualMonth;
  late final TextEditingController _annualDay;
  late final TextEditingController _startsAt;
  bool _pending = false;
  String _notice = '';
  late List<String> _media;
  int? _uploadingSlot;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _summary = TextEditingController(text: e?.summary ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _region = TextEditingController(text: e?.region ?? '');
    _price = TextEditingController(text: e != null ? '${e.priceMinor}' : '');
    _party = TextEditingController(text: '${e?.maxPartySize ?? 4}');
    _duration = TextEditingController(text: '${e?.durationMinutes ?? 120}');
    _includes = TextEditingController(text: e?.includes.join(', ') ?? '');
    _policy = e?.cancellationPolicy ?? 'moderate';
    _kind = e?.kind == 'event' ? 'event' : 'tour';
    _schedule = e?.scheduleType.isNotEmpty == true ? e!.scheduleType : (_kind == 'event' ? 'one_time' : 'slot_based');
    _annualMonth = TextEditingController(text: '${e?.annualMonth ?? 1}');
    _annualDay = TextEditingController(text: '${e?.annualDay ?? 1}');
    _startsAt = TextEditingController();
    _media = List<String>.from(e?.media.where((u) => u.trim().isNotEmpty) ?? const []);
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _description.dispose();
    _region.dispose();
    _price.dispose();
    _party.dispose();
    _duration.dispose();
    _includes.dispose();
    _annualMonth.dispose();
    _annualDay.dispose();
    _startsAt.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto({int? replaceAt}) async {
    if (_media.length >= _maxPhotos && replaceAt == null) {
      setState(() => _notice = 'You can upload at most $_maxPhotos pictures (remove one to replace).');
      return;
    }
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() {
      _uploadingSlot = replaceAt ?? _media.length;
      _notice = '';
    });
    try {
      final url = await ref.read(apiClientProvider).uploadImage(File(picked.path), purpose: 'experience');
      if (url.isEmpty) throw ApiError('Upload did not return a URL.', 'upload_failed');
      setState(() {
        if (replaceAt != null && replaceAt < _media.length) {
          _media[replaceAt] = url;
        } else {
          _media = [..._media, url];
        }
      });
    } catch (e) {
      setState(() => _notice = actionNotice(e));
    } finally {
      if (mounted) setState(() => _uploadingSlot = null);
    }
  }

  Future<void> _save() async {
    final price = int.tryParse(_price.text.trim()) ?? 0;
    if (_title.text.trim().isEmpty || price <= 0) {
      setState(() => _notice = 'Title and a positive UGX price are required.');
      return;
    }
    if (_media.length > _maxPhotos) {
      setState(() => _notice = 'Tours can have at most $_maxPhotos pictures.');
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
    });
    final body = <String, dynamic>{
      'kind': _kind,
      'schedule_type': _schedule,
      'title': _title.text.trim(),
      'summary': _summary.text.trim(),
      'description': _description.text.trim(),
      'region': _region.text.trim(),
      'price_minor': price,
      'price_currency': 'UGX',
      'max_party_size': int.tryParse(_party.text.trim()) ?? 4,
      'duration_minutes': int.tryParse(_duration.text.trim()) ?? 120,
      'cancellation_policy': _policy,
      'includes': _includes.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      'media': _media,
      'capacity': int.tryParse(_party.text.trim()) ?? 4,
    };
    if (_schedule == 'annual') {
      body['annual_month'] = int.tryParse(_annualMonth.text.trim()) ?? 1;
      body['annual_day'] = int.tryParse(_annualDay.text.trim()) ?? 1;
    }
    final startsRaw = _startsAt.text.trim();
    if (startsRaw.isNotEmpty && (_schedule == 'one_time' || _schedule == 'annual')) {
      final parsed = DateTime.tryParse(startsRaw);
      if (parsed != null) body['starts_at'] = parsed.toUtc().toIso8601String();
    }
    try {
      final api = ref.read(apiClientProvider);
      if (widget.existing == null) {
        await api.createGuideExperience(body);
      } else {
        await api.updateGuideExperience(widget.existing!.id, body);
      }
      if (mounted) widget.onBack();
    } catch (e) {
      setState(() => _notice = actionNotice(e));
    } finally {
      if (mounted) setState(() => _pending = false);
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
        Text(
          widget.existing == null ? 'New listing' : 'Edit listing',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text('Tours and events, priced in UGX. Tourists pay from their VirungaPass Wallet.'),
        const SizedBox(height: 12),
        Text('Type', style: Theme.of(context).textTheme.labelSmall),
        DropdownButton<String>(
          value: _kind,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'tour', child: Text('Tour')),
            DropdownMenuItem(value: 'event', child: Text('Event')),
          ],
          onChanged: (v) => setState(() {
            _kind = v ?? 'tour';
            if (_kind == 'event' && _schedule == 'slot_based') _schedule = 'one_time';
            if (_kind == 'tour' && _schedule != 'slot_based') _schedule = 'slot_based';
          }),
        ),
        const SizedBox(height: 8),
        Text('Schedule', style: Theme.of(context).textTheme.labelSmall),
        DropdownButton<String>(
          value: _schedule,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'slot_based', child: Text('Multiple dates')),
            DropdownMenuItem(value: 'one_time', child: Text('One-time')),
            DropdownMenuItem(value: 'annual', child: Text('Annual')),
          ],
          onChanged: (v) => setState(() => _schedule = v ?? 'slot_based'),
        ),
        if (_schedule == 'annual') ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: VpField(label: 'Month', controller: _annualMonth, keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: VpField(label: 'Day', controller: _annualDay, keyboardType: TextInputType.number)),
            ],
          ),
        ],
        if (_schedule == 'one_time' || _schedule == 'annual') ...[
          const SizedBox(height: 8),
          VpField(
            label: _schedule == 'one_time' ? 'Starts at (ISO, e.g. 2026-07-01T09:00:00Z)' : 'Next occurrence (optional ISO)',
            controller: _startsAt,
          ),
        ],
        const SizedBox(height: 12),
        VpField(label: 'Title', controller: _title),
        const SizedBox(height: 8),
        VpField(label: 'Summary', controller: _summary),
        const SizedBox(height: 8),
        VpField(label: 'Description', controller: _description),
        const SizedBox(height: 8),
        VpField(label: 'Region', controller: _region),
        const SizedBox(height: 8),
        VpField(label: 'Price (UGX)', controller: _price, keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        VpField(label: 'Max party size', controller: _party, keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        VpField(label: 'Duration (minutes)', controller: _duration, keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        VpField(label: 'Includes (comma-separated)', controller: _includes),
        const SizedBox(height: 8),
        Text('Cancellation', style: Theme.of(context).textTheme.labelSmall),
        DropdownButton<String>(
          value: _policy,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'flexible', child: Text('Flexible')),
            DropdownMenuItem(value: 'moderate', child: Text('Moderate')),
            DropdownMenuItem(value: 'strict', child: Text('Strict')),
          ],
          onChanged: (v) => setState(() => _policy = v ?? 'moderate'),
        ),
        const SizedBox(height: 16),
        Text('Photos (${_media.length}/$_maxPhotos)', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Add at least 1 photo (up to $_maxPhotos). You can save with one and add more later.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _media.length; i++)
              Stack(
                children: [
                  GestureDetector(
                    onTap: _uploadingSlot != null ? null : () => _pickPhoto(replaceAt: i),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _media[i],
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 88,
                          height: 88,
                          color: const Color(0xFFE7F0EB),
                          child: const Icon(Icons.broken_image),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: InkWell(
                      onTap: _uploadingSlot != null
                          ? null
                          : () => setState(() => _media = [..._media]..removeAt(i)),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.close, size: 16),
                      ),
                    ),
                  ),
                  if (_uploadingSlot == i)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black45,
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            if (_media.length < _maxPhotos)
              InkWell(
                onTap: _uploadingSlot != null ? null : () => _pickPhoto(),
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    border: Border.all(color: VpColors.forest),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _uploadingSlot == _media.length
                      ? const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.add_a_photo_outlined, color: VpColors.forest),
                ),
              ),
          ],
        ),
        if (_notice.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_notice),
        ],
        const SizedBox(height: 16),
        VpButton(label: 'Save', pending: _pending, onPressed: _save),
      ],
    );
  }
}
