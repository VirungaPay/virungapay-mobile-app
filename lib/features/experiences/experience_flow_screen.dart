import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme.dart';
import '../../data/bookings_cache.dart';
import '../../data/experience_models.dart';
import '../../data/experience_money.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/tip_money.dart';
import '../../l10n/experience_copy.dart';
import '../../widgets/vp_panel.dart';

enum _Step { list, detail, checkout, topup, confirm, trips, trip }

class ExperienceFlowScreen extends ConsumerStatefulWidget {
  const ExperienceFlowScreen({super.key, this.onBack, this.onWallet});

  /// When null, the catalogue is treated as a root tab (no back control).
  final VoidCallback? onBack;
  final VoidCallback? onWallet;

  @override
  ConsumerState<ExperienceFlowScreen> createState() => _ExperienceFlowScreenState();
}

class _ExperienceFlowScreenState extends ConsumerState<ExperienceFlowScreen> {
  _Step _step = _Step.list;
  String? _slug;
  Experience? _experience;
  ExperienceSlot? _slot;
  int _party = 1;
  ExperienceBooking? _booking;
  String? _tripId;
  _CheckoutSnapshot? _checkout;

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _Step.list:
        return _ListView(
          onBack: widget.onBack,
          onWallet: widget.onWallet,
          onOpen: (slug) => setState(() {
            _slug = slug;
            _step = _Step.detail;
          }),
          onTrips: () => setState(() => _step = _Step.trips),
        );
      case _Step.detail:
        return _DetailView(
          slug: _slug!,
          onBack: () => setState(() => _step = _Step.list),
          onCheckout: (exp, slot, party) => setState(() {
            _experience = exp;
            _slot = slot;
            _party = party;
            _checkout = _CheckoutSnapshot(exp: exp, slot: slot, party: party);
            _step = _Step.checkout;
          }),
        );
      case _Step.checkout:
        final snap = _checkout!;
        return _CheckoutView(
          experience: snap.exp,
          slot: snap.slot,
          partySize: snap.party,
          onBack: () => setState(() => _step = _Step.detail),
          onTopUp: () => setState(() => _step = _Step.topup),
          onBooked: (b) => setState(() {
            _booking = b;
            _experience = snap.exp;
            _slot = snap.slot;
            _step = _Step.confirm;
          }),
        );
      case _Step.topup:
        return _TopUpView(
          onBack: () => setState(() => _step = _Step.checkout),
          onDone: () => setState(() => _step = _Step.checkout),
        );
      case _Step.confirm:
        return _ConfirmView(
          booking: _booking!,
          experience: _experience!,
          slot: _slot!,
          onTrips: () => setState(() => _step = _Step.trips),
          onDone: () => setState(() => _step = _Step.list),
        );
      case _Step.trips:
        return _TripsView(
          onBack: () => setState(() => _step = _Step.list),
          onOpen: (id) => setState(() {
            _tripId = id;
            _step = _Step.trip;
          }),
        );
      case _Step.trip:
        return _TripDetailView(
          bookingId: _tripId!,
          onBack: () => setState(() => _step = _Step.trips),
        );
    }
  }
}

class _CheckoutSnapshot {
  _CheckoutSnapshot({required this.exp, required this.slot, required this.party});
  final Experience exp;
  final ExperienceSlot slot;
  final int party;
}

class _ListView extends ConsumerStatefulWidget {
  const _ListView({this.onBack, this.onWallet, required this.onOpen, required this.onTrips});
  final VoidCallback? onBack;
  final VoidCallback? onWallet;
  final ValueChanged<String> onOpen;
  final VoidCallback onTrips;

  @override
  ConsumerState<_ListView> createState() => _ListViewState();
}

class _ListViewState extends ConsumerState<_ListView> {
  final _items = <Experience>[];
  final _regions = <String>{};
  var _page = 1;
  var _total = 0;
  var _loading = true;
  String? _error;
  String? _region;
  String? _kind;

  @override
  void initState() {
    super.initState();
    _load(replace: true);
  }

  /// Empty string is treated as "all regions" (hot reload can leave `''` in state).
  String? get _selectedRegion {
    final region = _region?.trim();
    return (region == null || region.isEmpty) ? null : region;
  }

  List<String> get _regionChoices {
    final choices = <String>{
      if (_selectedRegion != null) _selectedRegion!,
      ..._regions.where((region) => region.trim().isNotEmpty),
    }.toList()
      ..sort();
    return choices;
  }

  Future<void> _load({required bool replace}) async {
    setState(() {
      _loading = true;
      _error = null;
      if (_region != null && _region!.trim().isEmpty) _region = null;
    });
    try {
      final res = await ref.read(apiClientProvider).listExperiences(
            region: _selectedRegion,
            kind: _kind,
            page: replace ? 1 : _page + 1,
          );
      setState(() {
        if (replace) {
          _items
            ..clear()
            ..addAll(res.items);
        } else {
          _items.addAll(res.items);
        }
        for (final exp in res.items) {
          final region = exp.region.trim();
          if (region.isNotEmpty) _regions.add(region);
        }
        _page = res.page;
        _total = res.total;
      });
    } catch (e) {
      setState(() => _error = e is ApiError ? e.message : ExperienceCopy.errorGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (widget.onBack != null)
          TextButton(
            onPressed: widget.onBack,
            child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}')),
          ),
        Text(ExperienceCopy.experiences, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        const Text(ExperienceCopy.experiencesBlurb),
        const SizedBox(height: 12),
        Row(
          children: [
            if (widget.onWallet != null) ...[
              Expanded(
                child: _HeaderAction(label: ExperienceCopy.wallet, onPressed: widget.onWallet!),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _HeaderAction(label: ExperienceCopy.myTrips, onPressed: widget.onTrips),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Type',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    isExpanded: true,
                    value: _kind,
                    hint: const Text(ExperienceCopy.allKinds),
                    items: const [
                      DropdownMenuItem<String?>(value: null, child: Text(ExperienceCopy.allKinds)),
                      DropdownMenuItem<String?>(value: 'tour', child: Text(ExperienceCopy.kindTour)),
                      DropdownMenuItem<String?>(value: 'event', child: Text(ExperienceCopy.kindEvent)),
                    ],
                    onChanged: (value) {
                      setState(() => _kind = value);
                      _load(replace: true);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Region',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    isExpanded: true,
                    value: _selectedRegion,
                    hint: const Text('All regions'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('All regions')),
                      for (final region in _regionChoices)
                        DropdownMenuItem<String?>(value: region, child: Text(region)),
                    ],
                    onChanged: (value) {
                      final next = value?.trim();
                      setState(() => _region = (next == null || next.isEmpty) ? null : next);
                      _load(replace: true);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          VpPanel(child: Text(_error!, style: const TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(height: 8),
          VpButton(label: ExperienceCopy.retry, onPressed: () => _load(replace: true)),
        ],
        if (_loading && _items.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator())),
        if (!_loading && _items.isEmpty && _error == null)
          const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text(ExperienceCopy.emptyList)),
        for (final exp in _items) ...[
          const SizedBox(height: 12),
          _ExperienceCard(experience: exp, onTap: () => widget.onOpen(exp.slug)),
        ],
        if (_items.length < _total) ...[
          const SizedBox(height: 12),
          VpButton(
            label: _loading ? ExperienceCopy.loading : ExperienceCopy.loadMore,
            onPressed: _loading ? null : () => _load(replace: false),
            gold: false,
          ),
        ],
      ],
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(border: Border.all(color: VpColors.ink, width: 2)),
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _KindLabel extends StatelessWidget {
  const _KindLabel({required this.kind});
  final String kind;

  @override
  Widget build(BuildContext context) {
    final isEvent = kind == 'event';
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isEvent ? VpColors.gold : VpColors.forest,
          border: Border.all(color: VpColors.ink, width: 2),
        ),
        child: Text(
          ExperienceCopy.kindLabel(kind),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.4,
            color: isEvent ? VpColors.ink : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.experience, required this.onTap});
  final Experience experience;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photo = experience.media.isNotEmpty ? experience.media.first : null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: VpPanel(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ExperiencePhoto(
                url: photo,
                region: experience.region,
                height: 148,
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _KindLabel(kind: experience.kind),
                    const SizedBox(height: 8),
                    Text(experience.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 4),
                    Text('${experience.region} · ${durationLabel(experience.durationMinutes)}'),
                    const SizedBox(height: 8),
                    Text(
                      [
                        formatExperiencePrice(experience.priceMinor, experience.priceCurrency),
                        if (priceSecondaryLine(experience.priceMinor, experience.priceCurrency).isNotEmpty)
                          priceSecondaryLine(experience.priceMinor, experience.priceCurrency),
                      ].join('  '),
                      style: monoStyle(weight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (experience.supplier != null) Expanded(child: Text(experience.supplier!.name)),
                        if (experience.guideName.isNotEmpty && experience.supplier == null)
                          Expanded(child: Text(experience.guideName)),
                        if (experience.supplier?.licenceNumber.isNotEmpty == true)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: VpColors.gold,
                              border: Border.all(color: VpColors.ink, width: 2),
                            ),
                            child: const Text(ExperienceCopy.licensed, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: VpColors.gold,
                        border: Border.all(color: VpColors.ink, width: 2),
                      ),
                      child: const Text(
                        ExperienceCopy.viewDetails,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExperiencePhoto extends StatelessWidget {
  const _ExperiencePhoto({required this.url, required this.region, this.height = 148});
  final String? url;
  final String region;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (url != null && url!.isNotEmpty) {
      return Image.network(
        url!,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      height: height,
      width: double.infinity,
      color: const Color(0xFFE8E2D6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 40, color: VpColors.forest.withValues(alpha: 0.85)),
          const SizedBox(height: 8),
          const Text(
            ExperienceCopy.photoPlaceholder,
            style: TextStyle(fontWeight: FontWeight.bold, color: VpColors.ink),
          ),
          const SizedBox(height: 2),
          Text(
            ExperienceCopy.photoComingSoon,
            style: TextStyle(fontSize: 12, color: VpColors.ink.withValues(alpha: 0.7)),
          ),
          if (region.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(region, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: VpColors.forest)),
          ],
        ],
      ),
    );
  }
}

class _DetailView extends ConsumerStatefulWidget {
  const _DetailView({required this.slug, required this.onBack, required this.onCheckout});
  final String slug;
  final VoidCallback onBack;
  final void Function(Experience, ExperienceSlot, int) onCheckout;

  @override
  ConsumerState<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends ConsumerState<_DetailView> {
  Experience? _exp;
  String? _error;
  var _loading = true;
  String? _slotId;
  var _party = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final exp = await ref.read(apiClientProvider).getExperience(widget.slug);
      setState(() {
        _exp = exp;
        _slotId = exp.nextSlots.isNotEmpty ? exp.nextSlots.first.id : null;
        _party = 1;
      });
    } catch (e) {
      setState(() => _error = e is ApiError ? e.message : ExperienceCopy.errorGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _exp == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
          Text(_error ?? ExperienceCopy.errorGeneric),
        ],
      );
    }
    final exp = _exp!;
    ExperienceSlot? slot;
    for (final s in exp.nextSlots) {
      if (s.id == _slotId) {
        slot = s;
        break;
      }
    }
    final selectedSlot = slot;
    final maxParty = selectedSlot == null
        ? exp.maxPartySize
        : (selectedSlot.remaining < exp.maxPartySize ? selectedSlot.remaining : exp.maxPartySize);
    final total = exp.priceMinor * _party;

    final photos = exp.media.where((url) => url.trim().isNotEmpty).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
        if (photos.isEmpty)
          VpPanel(
            padding: EdgeInsets.zero,
            child: _ExperiencePhoto(url: null, region: exp.region, height: 180),
          )
        else
          SizedBox(
            height: 180,
            child: PageView.builder(
              itemCount: photos.length,
              itemBuilder: (_, i) => VpPanel(
                padding: EdgeInsets.zero,
                child: _ExperiencePhoto(url: photos[i], region: exp.region, height: 180),
              ),
            ),
          ),
        const SizedBox(height: 16),
        _KindLabel(kind: exp.kind),
        const SizedBox(height: 8),
        Text(exp.title, style: Theme.of(context).textTheme.titleLarge),
        Text('${exp.region} · ${durationLabel(exp.durationMinutes)}'),
        if (exp.guideName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Guide · ${exp.guideName}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
        if (exp.supplier?.licenceNumber.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          Text('${exp.supplier!.name} · ${ExperienceCopy.licensed}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
        const SizedBox(height: 12),
        Text(exp.summary.isNotEmpty ? exp.summary : exp.description),
        if (exp.description.isNotEmpty && exp.summary.isNotEmpty && exp.description != exp.summary) ...[
          const SizedBox(height: 8),
          Text(exp.description),
        ],
        const SizedBox(height: 16),
        Text(ExperienceCopy.included, style: Theme.of(context).textTheme.titleMedium),
        for (final item in (exp.includes.isEmpty ? ['Details from the operator'] : exp.includes))
          Text('• $item'),
        const SizedBox(height: 16),
        Text(ExperienceCopy.cancellation, style: Theme.of(context).textTheme.titleMedium),
        Text(policyPlain(exp.cancellationPolicy)),
        const SizedBox(height: 16),
        Text(ExperienceCopy.pickSlot, style: Theme.of(context).textTheme.titleMedium),
        if (exp.nextSlots.isEmpty) const Text(ExperienceCopy.noSlots),
        for (final s in exp.nextSlots)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Material(
              color: _slotId == s.id ? VpColors.forest : Colors.white,
              child: InkWell(
                onTap: s.remaining <= 0 ? null : () => setState(() => _slotId = s.id),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(border: Border.all(color: VpColors.ink, width: 2)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _slotLabel(s.startsAt),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _slotId == s.id ? Colors.white : VpColors.ink,
                        ),
                      ),
                      Text(
                        '${s.remaining} seats left',
                        style: TextStyle(color: _slotId == s.id ? Colors.white70 : VpColors.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(ExperienceCopy.partySize, style: Theme.of(context).textTheme.titleMedium),
        Row(
          children: [
            IconButton(
              onPressed: _party <= 1 ? null : () => setState(() => _party--),
              icon: const Icon(Icons.remove),
            ),
            Text('$_party', style: monoStyle(fontSize: 18, weight: FontWeight.bold)),
            IconButton(
              onPressed: _party >= maxParty ? null : () => setState(() => _party++),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        VpPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ExperienceCopy.total, style: Theme.of(context).textTheme.titleMedium),
              Text(formatExperiencePrice(total, exp.priceCurrency), style: monoStyle(fontSize: 18, weight: FontWeight.bold)),
              if (priceSecondaryLine(total, exp.priceCurrency).isNotEmpty) Text(priceSecondaryLine(total, exp.priceCurrency)),
              const SizedBox(height: 4),
              const Text(ExperienceCopy.rateLockNote, style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        VpButton(
          label: ExperienceCopy.continueCheckout,
          onPressed: selectedSlot == null || selectedSlot.remaining < _party
              ? null
              : () => widget.onCheckout(exp, selectedSlot, _party),
        ),
      ],
    );
  }

  String _slotLabel(DateTime starts) {
    final local = starts.toLocal();
    final weekday = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][local.weekday - 1];
    final month = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$weekday, $month ${local.day} · $hour:$minute';
  }
}

class _CheckoutView extends ConsumerStatefulWidget {
  const _CheckoutView({
    required this.experience,
    required this.slot,
    required this.partySize,
    required this.onBack,
    required this.onTopUp,
    required this.onBooked,
  });

  final Experience experience;
  final ExperienceSlot slot;
  final int partySize;
  final VoidCallback onBack;
  final VoidCallback onTopUp;
  final ValueChanged<ExperienceBooking> onBooked;

  @override
  ConsumerState<_CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends ConsumerState<_CheckoutView> {
  var _available = 0;
  var _pending = false;
  String? _notice;
  late final String _idem = newBookingIdempotencyKey();

  @override
  void initState() {
    super.initState();
    _refreshBalance();
  }

  Future<void> _refreshBalance() async {
    try {
      final wallets = await ref.read(apiClientProvider).myWallets();
      Wallet? ugx;
      for (final w in wallets) {
        if (w.currency == 'UGX') {
          ugx = w;
          break;
        }
      }
      ugx ??= wallets.isEmpty ? null : wallets.first;
      if (ugx != null && mounted) {
        setState(() => _available = availableMinorFromBalance(ugx!.balance));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.experience.priceMinor * widget.partySize;
    final currency = widget.experience.priceCurrency.toUpperCase();
    final charge = currency == 'UGX' || currency == 'RWF'
        ? total
        : estimateChargeUgx(total, experienceDisplayUsdUgxRate);
    final insufficient = charge > _available;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
        Text(ExperienceCopy.checkout, style: Theme.of(context).textTheme.titleLarge),
        Text(widget.experience.title),
        Text('${widget.slot.startsAt} · ${widget.partySize} guests'),
        const SizedBox(height: 12),
        VpPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ExperienceCopy.priceBreakdown, style: Theme.of(context).textTheme.titleMedium),
              Text('${formatExperiencePrice(widget.experience.priceMinor, currency)} × ${widget.partySize}'),
              Text(formatExperiencePrice(total, currency), style: monoStyle(weight: FontWeight.bold, fontSize: 18)),
              if (currency == 'USD') ...[
                Text(formatUgxApproxFromUsd(total)),
                Text('Display rate: 1 USD ≈ $experienceDisplayUsdUgxRate UGX', style: const TextStyle(fontSize: 12)),
              ],
              const Text(ExperienceCopy.rateLockNote, style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        VpPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${ExperienceCopy.available}: ${formatUgxMinor(_available)}', style: monoStyle(weight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(ExperienceCopy.pendingExplain, style: TextStyle(fontSize: 12)),
              if (insufficient) ...[
                const SizedBox(height: 12),
                const Text(ExperienceCopy.insufficient, style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                VpButton(label: ExperienceCopy.topUpCta, onPressed: widget.onTopUp),
              ],
            ],
          ),
        ),
        if (_notice != null) ...[
          const SizedBox(height: 8),
          Text(_notice!, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
        const SizedBox(height: 16),
        VpButton(
          label: ExperienceCopy.bookNow,
          pending: _pending,
          onPressed: insufficient
              ? null
              : () async {
                  setState(() {
                    _pending = true;
                    _notice = null;
                  });
                  try {
                    final booking = await ref.read(apiClientProvider).createBooking(
                          experienceId: widget.experience.id,
                          slotId: widget.slot.id,
                          partySize: widget.partySize,
                          idempotencyKey: _idem,
                        );
                    await BookingsCache().upsert(booking);
                    widget.onBooked(booking);
                  } catch (e) {
                    setState(() => _notice = e is ApiError ? e.message : ExperienceCopy.errorGeneric);
                  } finally {
                    if (mounted) setState(() => _pending = false);
                  }
                },
        ),
      ],
    );
  }
}

class _TopUpView extends ConsumerStatefulWidget {
  const _TopUpView({required this.onBack, required this.onDone});
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  ConsumerState<_TopUpView> createState() => _TopUpViewState();
}

class _TopUpViewState extends ConsumerState<_TopUpView> {
  final _amount = TextEditingController();
  final _card = TextEditingController();
  var _pending = false;
  String? _notice;

  @override
  void dispose() {
    _amount.dispose();
    _card.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
        Text(ExperienceCopy.topUpCta, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(ExperienceCopy.topUpReturn),
        const SizedBox(height: 12),
        TextField(controller: _card, decoration: const InputDecoration(labelText: 'Card number'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        TextField(controller: _amount, decoration: const InputDecoration(labelText: 'Amount (UGX)'), keyboardType: TextInputType.number),
        if (_notice != null) Text(_notice!),
        const SizedBox(height: 16),
        VpButton(
          label: ExperienceCopy.topUpCta,
          pending: _pending,
          onPressed: () async {
            final pan = _card.text.replaceAll(RegExp(r'\D'), '');
            if (pan.length < 4 || _amount.text.trim().isEmpty) {
              setState(() => _notice = 'Enter a card number and amount.');
              return;
            }
            setState(() {
              _pending = true;
              _notice = null;
            });
            try {
              await ref.read(apiClientProvider).topUpCard(amount: _amount.text.trim(), last4: pan.substring(pan.length - 4));
              widget.onDone();
            } catch (e) {
              setState(() => _notice = e is ApiError ? e.message : ExperienceCopy.errorGeneric);
            } finally {
              if (mounted) setState(() => _pending = false);
            }
          },
        ),
      ],
    );
  }
}

class _ConfirmView extends StatelessWidget {
  const _ConfirmView({
    required this.booking,
    required this.experience,
    required this.slot,
    required this.onTrips,
    required this.onDone,
  });

  final ExperienceBooking booking;
  final Experience experience;
  final ExperienceSlot slot;
  final VoidCallback onTrips;
  final VoidCallback onDone;

  Future<void> _ics() async {
    final start = slot.startsAt.toUtc();
    final end = start.add(Duration(minutes: experience.durationMinutes > 0 ? experience.durationMinutes : 60));
    String stamp(DateTime d) =>
        d.toIso8601String().replaceAll('-', '').replaceAll(':', '').replaceFirst(RegExp(r'\.\d+'), '');
    final ics = [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'BEGIN:VEVENT',
      'UID:${booking.id}@virungapay',
      'DTSTAMP:${stamp(DateTime.now().toUtc())}',
      'DTSTART:${stamp(start)}',
      'DTEND:${stamp(end)}',
      'SUMMARY:${experience.title}',
      'DESCRIPTION:Booking ${booking.reference}',
      'LOCATION:${experience.region}',
      'END:VEVENT',
      'END:VCALENDAR',
    ].join('\r\n');
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${booking.reference}.ics');
    await file.writeAsString(ics);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(ExperienceCopy.confirmation, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Reference ${booking.reference}', style: monoStyle(weight: FontWeight.bold)),
        const SizedBox(height: 16),
        Center(
          child: QrImageView(
            data: 'virungapay://booking/${booking.reference}',
            size: 180,
            backgroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Text(experience.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text('${slot.startsAt}'),
        const SizedBox(height: 8),
        Text(ExperienceCopy.meetingPoint, style: Theme.of(context).textTheme.titleMedium),
        Text('Details will be shared by the operator before the start time. Region: ${experience.region}.'),
        const SizedBox(height: 8),
        const Text(ExperienceCopy.receiptPending, style: TextStyle(fontSize: 12)),
        const SizedBox(height: 16),
        VpButton(label: ExperienceCopy.addToCalendar, onPressed: _ics, gold: false),
        const SizedBox(height: 8),
        VpButton(label: ExperienceCopy.myTrips, onPressed: onTrips),
        const SizedBox(height: 8),
        VpButton(label: ExperienceCopy.experiences, onPressed: onDone, gold: false),
      ],
    );
  }
}

class _TripsView extends ConsumerStatefulWidget {
  const _TripsView({required this.onBack, required this.onOpen});
  final VoidCallback onBack;
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<_TripsView> createState() => _TripsViewState();
}

class _TripsViewState extends ConsumerState<_TripsView> {
  var _items = <ExperienceBooking>[];
  var _loading = true;
  var _offline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await ref.read(apiClientProvider).listBookings();
      await BookingsCache().save(items);
      setState(() {
        _items = items;
        _offline = false;
      });
    } catch (_) {
      final cached = await BookingsCache().read();
      setState(() {
        _items = cached.items;
        _offline = true;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = _items.where((b) => b.status == 'confirmed' && (b.slot == null || !b.slot!.startsAt.isBefore(now))).toList();
    final past = _items.where((b) => !upcoming.contains(b)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
        Text(ExperienceCopy.myTrips, style: Theme.of(context).textTheme.titleLarge),
        if (_offline)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(ExperienceCopy.offlineBanner, style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (!_loading && _items.isEmpty) const Text(ExperienceCopy.emptyTrips),
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(ExperienceCopy.upcoming, style: Theme.of(context).textTheme.titleMedium),
          for (final b in upcoming) _tripTile(b),
        ],
        if (past.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(ExperienceCopy.past, style: Theme.of(context).textTheme.titleMedium),
          for (final b in past) _tripTile(b),
        ],
      ],
    );
  }

  Widget _tripTile(ExperienceBooking b) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: () => widget.onOpen(b.id),
        child: VpPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (b.experience != null) ...[
                _KindLabel(kind: b.experience!.kind),
                const SizedBox(height: 6),
              ],
              Text(b.experience?.title ?? b.reference, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(b.reference, style: monoStyle(fontSize: 12)),
              Text(b.status.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripDetailView extends ConsumerStatefulWidget {
  const _TripDetailView({required this.bookingId, required this.onBack});
  final String bookingId;
  final VoidCallback onBack;

  @override
  ConsumerState<_TripDetailView> createState() => _TripDetailViewState();
}

class _TripDetailViewState extends ConsumerState<_TripDetailView> {
  ExperienceBooking? _booking;
  CancelPreview? _preview;
  var _confirming = false;
  var _pending = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cached = await BookingsCache().read();
    ExperienceBooking? local;
    for (final b in cached.items) {
      if (b.id == widget.bookingId) {
        local = b;
        break;
      }
    }
    if (local != null) setState(() => _booking = local);
    try {
      final items = await ref.read(apiClientProvider).listBookings();
      await BookingsCache().save(items);
      ExperienceBooking? found;
      for (final b in items) {
        if (b.id == widget.bookingId) {
          found = b;
          break;
        }
      }
      if (found != null && mounted) setState(() => _booking = found);
    } catch (_) {
      if (_booking == null) setState(() => _notice = ExperienceCopy.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    if (b == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
          Text(_notice ?? ExperienceCopy.loading),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextButton(onPressed: widget.onBack, child: const Align(alignment: Alignment.centerLeft, child: Text('← ${ExperienceCopy.back}'))),
        if (b.experience != null) ...[
          _KindLabel(kind: b.experience!.kind),
          const SizedBox(height: 8),
        ],
        Text(b.experience?.title ?? b.reference, style: Theme.of(context).textTheme.titleLarge),
        Text(b.reference, style: monoStyle()),
        Text(b.status.toUpperCase()),
        if (b.slot != null) Text('${b.slot!.startsAt}'),
        Text('${formatUsdMinor(b.priceTotalMinor)} · ${formatUgxMinor(b.chargedMinor)}', style: monoStyle()),
        if (b.fxRate.isNotEmpty) Text('Locked rate: 1 USD ≈ ${b.fxRate} ${b.chargedCurrency}', style: const TextStyle(fontSize: 12)),
        if (b.status == 'confirmed') ...[
          const SizedBox(height: 16),
          if (!_confirming)
            VpButton(
              label: ExperienceCopy.cancel,
              gold: false,
              pending: _pending,
              onPressed: () async {
                setState(() => _pending = true);
                try {
                  final preview = await ref.read(apiClientProvider).cancelPreview(b.id);
                  setState(() {
                    _preview = preview;
                    _confirming = true;
                  });
                } catch (e) {
                  setState(() => _notice = e is ApiError ? e.message : ExperienceCopy.errorGeneric);
                } finally {
                  if (mounted) setState(() => _pending = false);
                }
              },
            )
          else
            VpPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ExperienceCopy.cancelPreview, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    '${formatUgxMinor(_preview?.refundableMinor ?? 0)} ${_preview?.refundCurrency ?? ''}',
                    style: monoStyle(fontSize: 18, weight: FontWeight.bold),
                  ),
                  if (_preview?.reason != null) Text(_preview!.reason!),
                  const SizedBox(height: 12),
                  VpButton(
                    label: ExperienceCopy.cancelConfirm,
                    pending: _pending,
                    onPressed: _preview?.canCancel == false
                        ? null
                        : () async {
                            setState(() => _pending = true);
                            try {
                              final updated = await ref.read(apiClientProvider).cancelBooking(b.id);
                              await BookingsCache().upsert(updated);
                              setState(() {
                                _booking = updated;
                                _confirming = false;
                              });
                            } catch (e) {
                              setState(() => _notice = e is ApiError ? e.message : ExperienceCopy.errorGeneric);
                            } finally {
                              if (mounted) setState(() => _pending = false);
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                  VpButton(label: ExperienceCopy.cancelKeep, gold: false, onPressed: () => setState(() => _confirming = false)),
                ],
              ),
            ),
        ],
        if (_notice != null) Text(_notice!),
      ],
    );
  }
}
