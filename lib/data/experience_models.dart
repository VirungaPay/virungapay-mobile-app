class ExperienceSupplier {
  ExperienceSupplier({
    required this.id,
    required this.name,
    required this.licenceNumber,
  });

  final String id;
  final String name;
  final String licenceNumber;

  factory ExperienceSupplier.fromJson(Map<String, dynamic> json) {
    return ExperienceSupplier(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      licenceNumber: json['licence_number'] as String? ?? '',
    );
  }
}

class ExperienceSlot {
  ExperienceSlot({
    required this.id,
    required this.experienceId,
    required this.startsAt,
    required this.capacity,
    required this.bookedCount,
    required this.remaining,
  });

  final String id;
  final String experienceId;
  final DateTime startsAt;
  final int capacity;
  final int bookedCount;
  final int remaining;

  factory ExperienceSlot.fromJson(Map<String, dynamic> json) {
    return ExperienceSlot(
      id: json['id'] as String? ?? '',
      experienceId: json['experience_id'] as String? ?? '',
      startsAt: DateTime.tryParse(json['starts_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      bookedCount: (json['booked_count'] as num?)?.toInt() ?? 0,
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'experience_id': experienceId,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'capacity': capacity,
        'booked_count': bookedCount,
        'remaining': remaining,
      };
}

class Experience {
  Experience({
    required this.id,
    required this.supplierId,
    required this.guideUserId,
    this.organisationId = '',
    this.kind = 'tour',
    this.scheduleType = 'slot_based',
    this.annualMonth,
    this.annualDay,
    required this.title,
    required this.slug,
    required this.summary,
    required this.description,
    required this.region,
    required this.category,
    required this.durationMinutes,
    required this.priceMinor,
    required this.priceCurrency,
    required this.maxPartySize,
    required this.includes,
    required this.cancellationPolicy,
    required this.status,
    required this.commissionBps,
    required this.media,
    this.nextSlots = const [],
    this.supplier,
    this.guideName = '',
  });

  final String id;
  final String supplierId;
  final String guideUserId;
  final String organisationId;
  final String kind;
  final String scheduleType;
  final int? annualMonth;
  final int? annualDay;
  final String title;
  final String slug;
  final String summary;
  final String description;
  final String region;
  final String category;
  final int durationMinutes;
  final int priceMinor;
  final String priceCurrency;
  final int maxPartySize;
  final List<String> includes;
  final String cancellationPolicy;
  final String status;
  final int commissionBps;
  final List<String> media;
  final List<ExperienceSlot> nextSlots;
  final ExperienceSupplier? supplier;
  final String guideName;

  bool get isEvent => kind == 'event';

  factory Experience.fromJson(Map<String, dynamic> json) {
    final slots = (json['next_slots'] as List<dynamic>? ?? [])
        .map((e) => ExperienceSlot.fromJson(e as Map<String, dynamic>))
        .toList();
    final includes = (json['includes'] as List<dynamic>? ?? []).map((e) => '$e').toList();
    final media = (json['media'] as List<dynamic>? ?? []).map((e) => '$e').toList();
    final supplierRaw = json['supplier'];
    return Experience(
      id: json['id'] as String? ?? '',
      supplierId: json['supplier_id'] as String? ?? '',
      guideUserId: json['guide_user_id'] as String? ?? '',
      organisationId: json['organisation_id'] as String? ?? '',
      kind: json['kind'] as String? ?? 'tour',
      scheduleType: json['schedule_type'] as String? ?? 'slot_based',
      annualMonth: (json['annual_month'] as num?)?.toInt(),
      annualDay: (json['annual_day'] as num?)?.toInt(),
      title: json['title'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      description: json['description'] as String? ?? '',
      region: json['region'] as String? ?? '',
      category: json['category'] as String? ?? '',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      priceMinor: (json['price_minor'] as num?)?.toInt() ?? 0,
      priceCurrency: json['price_currency'] as String? ?? 'UGX',
      maxPartySize: (json['max_party_size'] as num?)?.toInt() ?? 1,
      includes: includes,
      cancellationPolicy: json['cancellation_policy'] as String? ?? 'moderate',
      status: json['status'] as String? ?? 'draft',
      commissionBps: (json['commission_bps'] as num?)?.toInt() ?? 0,
      media: media,
      nextSlots: slots,
      supplier: supplierRaw is Map<String, dynamic> ? ExperienceSupplier.fromJson(supplierRaw) : null,
      guideName: json['guide_name'] as String? ?? '',
    );
  }
}

class ExperienceBooking {
  ExperienceBooking({
    required this.id,
    required this.experienceId,
    required this.slotId,
    required this.partySize,
    required this.status,
    required this.reference,
    required this.priceTotalMinor,
    required this.priceCurrency,
    required this.chargedMinor,
    required this.chargedCurrency,
    required this.fxRate,
    required this.refundedMinor,
    required this.createdAt,
    this.experience,
    this.slot,
  });

  final String id;
  final String experienceId;
  final String slotId;
  final int partySize;
  final String status;
  final String reference;
  final int priceTotalMinor;
  final String priceCurrency;
  final int chargedMinor;
  final String chargedCurrency;
  final String fxRate;
  final int refundedMinor;
  final DateTime createdAt;
  final Experience? experience;
  final ExperienceSlot? slot;

  factory ExperienceBooking.fromJson(Map<String, dynamic> json) {
    final exp = json['experience'];
    final slot = json['slot'];
    return ExperienceBooking(
      id: json['id'] as String? ?? '',
      experienceId: json['experience_id'] as String? ?? '',
      slotId: json['slot_id'] as String? ?? '',
      partySize: (json['party_size'] as num?)?.toInt() ?? 1,
      status: json['status'] as String? ?? 'confirmed',
      reference: json['reference'] as String? ?? '',
      priceTotalMinor: (json['price_total_minor'] as num?)?.toInt() ?? 0,
      priceCurrency: json['price_currency'] as String? ?? 'USD',
      chargedMinor: (json['charged_minor'] as num?)?.toInt() ?? 0,
      chargedCurrency: json['charged_currency'] as String? ?? 'UGX',
      fxRate: json['fx_rate'] as String? ?? '',
      refundedMinor: (json['refunded_minor'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      experience: exp is Map<String, dynamic> ? Experience.fromJson(exp) : null,
      slot: slot is Map<String, dynamic> ? ExperienceSlot.fromJson(slot) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'experience_id': experienceId,
        'slot_id': slotId,
        'party_size': partySize,
        'status': status,
        'reference': reference,
        'price_total_minor': priceTotalMinor,
        'price_currency': priceCurrency,
        'charged_minor': chargedMinor,
        'charged_currency': chargedCurrency,
        'fx_rate': fxRate,
        'refunded_minor': refundedMinor,
        'created_at': createdAt.toUtc().toIso8601String(),
        if (experience != null)
          'experience': {
            'id': experience!.id,
            'title': experience!.title,
            'slug': experience!.slug,
            'region': experience!.region,
            'duration_minutes': experience!.durationMinutes,
            'price_minor': experience!.priceMinor,
            'price_currency': experience!.priceCurrency,
            'max_party_size': experience!.maxPartySize,
            'includes': experience!.includes,
            'cancellation_policy': experience!.cancellationPolicy,
            'media': experience!.media,
            'summary': experience!.summary,
            'description': experience!.description,
            'category': experience!.category,
            'supplier_id': experience!.supplierId,
          },
        if (slot != null) 'slot': slot!.toJson(),
      };
}

class CancelPreview {
  CancelPreview({
    required this.bookingId,
    required this.refundableMinor,
    required this.refundCurrency,
    required this.canCancel,
    this.reason,
  });

  final String bookingId;
  final int refundableMinor;
  final String refundCurrency;
  final bool canCancel;
  final String? reason;

  factory CancelPreview.fromJson(Map<String, dynamic> json) {
    return CancelPreview(
      bookingId: json['booking_id'] as String? ?? '',
      refundableMinor: (json['refundable_minor'] as num?)?.toInt() ?? 0,
      refundCurrency: json['refund_currency'] as String? ?? 'UGX',
      canCancel: json['can_cancel'] as bool? ?? false,
      reason: json['reason'] as String?,
    );
  }
}
