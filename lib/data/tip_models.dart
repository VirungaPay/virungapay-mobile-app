class GuideEntry {
  const GuideEntry({
    required this.id,
    required this.kind,
    required this.code,
    required this.label,
    required this.region,
    required this.currency,
    required this.minMinor,
    required this.suggestedMinor,
    required this.maxMinor,
    required this.unit,
    this.notes = '',
    this.source = '',
    this.reviewedAt,
    this.suggestedUsdMinor,
  });

  final String id;
  final String kind;
  final String code;
  final String label;
  final String region;
  final String currency;
  final int minMinor;
  final int suggestedMinor;
  final int maxMinor;
  final String unit;
  final String notes;
  final String source;
  final String? reviewedAt;
  final int? suggestedUsdMinor;

  factory GuideEntry.fromJson(Map<String, dynamic> json) {
    return GuideEntry(
      id: json['id'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      code: json['code'] as String? ?? '',
      label: json['label'] as String? ?? '',
      region: json['region'] as String? ?? '',
      currency: json['currency'] as String? ?? 'UGX',
      minMinor: (json['min_minor'] as num?)?.toInt() ?? 0,
      suggestedMinor: (json['suggested_minor'] as num?)?.toInt() ?? 0,
      maxMinor: (json['max_minor'] as num?)?.toInt() ?? 0,
      unit: json['unit'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      source: json['source'] as String? ?? '',
      reviewedAt: json['reviewed_at'] as String?,
      suggestedUsdMinor: (json['suggested_usd_minor'] as num?)?.toInt(),
    );
  }
}

class PublicPayee {
  const PublicPayee({
    required this.id,
    required this.displayName,
    required this.role,
    required this.photoUrl,
    required this.msisdnLast4,
    required this.status,
  });

  final String id;
  final String displayName;
  final String role;
  final String photoUrl;
  final String msisdnLast4;
  final String status;

  bool get isVerified => status == 'verified';

  factory PublicPayee.fromJson(Map<String, dynamic> json) {
    return PublicPayee(
      id: json['id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      role: json['role'] as String? ?? '',
      photoUrl: json['photo_url'] as String? ?? '',
      msisdnLast4: json['msisdn_last4'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}

class FairTip {
  const FairTip({
    required this.id,
    required this.payeeId,
    required this.amountMinor,
    required this.currency,
    required this.feeMinor,
    required this.message,
    required this.status,
    required this.createdAt,
    this.groupId,
  });

  final String id;
  final String? groupId;
  final String payeeId;
  final int amountMinor;
  final String currency;
  final int feeMinor;
  final String message;
  final String status;
  final String createdAt;

  factory FairTip.fromJson(Map<String, dynamic> json) {
    return FairTip(
      id: json['id'] as String? ?? '',
      groupId: json['group_id'] as String?,
      payeeId: json['payee_id'] as String? ?? '',
      amountMinor: (json['amount_minor'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'UGX',
      feeMinor: (json['fee_minor'] as num?)?.toInt() ?? 0,
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}
