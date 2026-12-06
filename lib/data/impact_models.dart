class ReceiptLine {
  ReceiptLine({
    required this.id,
    required this.recipientType,
    required this.label,
    required this.category,
    required this.amountMinor,
    required this.currency,
    this.recipientRef = '',
    this.sortOrder = 0,
  });

  final String id;
  final String recipientType;
  final String recipientRef;
  final String label;
  final String category;
  final int amountMinor;
  final String currency;
  final int sortOrder;

  factory ReceiptLine.fromJson(Map<String, dynamic> json) {
    return ReceiptLine(
      id: json['id'] as String? ?? '',
      recipientType: json['recipient_type'] as String? ?? '',
      recipientRef: json['recipient_ref'] as String? ?? '',
      label: json['label'] as String? ?? '',
      category: json['category'] as String? ?? '',
      amountMinor: (json['amount_minor'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'UGX',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class ImpactReceipt {
  ImpactReceipt({
    required this.id,
    required this.userId,
    required this.sourceType,
    required this.sourceId,
    required this.reference,
    required this.currency,
    required this.totalMinor,
    required this.issuedAt,
    required this.status,
    this.voidReason = '',
    this.taxNote = '',
    this.lines = const [],
  });

  final String id;
  final String userId;
  final String sourceType;
  final String sourceId;
  final String reference;
  final String currency;
  final int totalMinor;
  final DateTime issuedAt;
  final String status;
  final String voidReason;
  final String taxNote;
  final List<ReceiptLine> lines;

  factory ImpactReceipt.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as List<dynamic>? ?? [];
    return ImpactReceipt(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      sourceType: json['source_type'] as String? ?? '',
      sourceId: json['source_id'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      currency: json['currency'] as String? ?? 'UGX',
      totalMinor: (json['total_minor'] as num?)?.toInt() ?? 0,
      issuedAt: DateTime.tryParse(json['issued_at'] as String? ?? '') ?? DateTime.now().toUtc(),
      status: json['status'] as String? ?? 'issued',
      voidReason: json['void_reason'] as String? ?? '',
      taxNote: json['tax_note'] as String? ?? '',
      lines: rawLines.map((e) => ReceiptLine.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class ImpactSummary {
  ImpactSummary({
    required this.currency,
    required this.totalMinor,
    required this.byCategory,
    required this.byRecipientType,
    required this.localPeoplePaid,
    required this.shareToIndividualsBps,
    this.projectNames = const [],
  });

  final String currency;
  final int totalMinor;
  final Map<String, int> byCategory;
  final Map<String, int> byRecipientType;
  final int localPeoplePaid;
  final int shareToIndividualsBps;
  final List<String> projectNames;

  factory ImpactSummary.fromJson(Map<String, dynamic> json) {
    int asInt(dynamic v) => (v as num?)?.toInt() ?? 0;
    Map<String, int> asMap(dynamic raw) {
      if (raw is! Map) return {};
      return raw.map((k, v) => MapEntry('$k', asInt(v)));
    }

    final names = json['project_names'] as List<dynamic>? ?? [];
    return ImpactSummary(
      currency: json['currency'] as String? ?? 'UGX',
      totalMinor: asInt(json['total_minor']),
      byCategory: asMap(json['by_category']),
      byRecipientType: asMap(json['by_recipient_type']),
      localPeoplePaid: asInt(json['local_people_paid']),
      shareToIndividualsBps: asInt(json['share_to_individuals_bps']),
      projectNames: names.map((e) => '$e').toList(),
    );
  }
}

class ImpactProject {
  ImpactProject({
    required this.id,
    required this.name,
    required this.description,
    required this.partnerOrg,
    required this.region,
    required this.status,
    this.imageUrl = '',
    this.updates = const [],
  });

  final String id;
  final String name;
  final String description;
  final String partnerOrg;
  final String region;
  final String status;
  final String imageUrl;
  final List<ImpactProjectUpdate> updates;

  factory ImpactProject.fromJson(Map<String, dynamic> json) {
    final raw = json['updates'] as List<dynamic>? ?? [];
    return ImpactProject(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      partnerOrg: json['partner_org'] as String? ?? '',
      region: json['region'] as String? ?? '',
      status: json['status'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      updates: raw.map((e) => ImpactProjectUpdate.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class ImpactProjectUpdate {
  ImpactProjectUpdate({
    required this.id,
    required this.projectId,
    required this.title,
    required this.body,
    required this.publishedAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String body;
  final DateTime publishedAt;

  factory ImpactProjectUpdate.fromJson(Map<String, dynamic> json) {
    return ImpactProjectUpdate(
      id: json['id'] as String? ?? '',
      projectId: json['project_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? '') ?? DateTime.now().toUtc(),
    );
  }
}

class Donation {
  Donation({
    required this.id,
    required this.projectId,
    required this.amountMinor,
    required this.currency,
    required this.isRoundup,
    required this.status,
    this.receipt,
  });

  final String id;
  final String projectId;
  final int amountMinor;
  final String currency;
  final bool isRoundup;
  final String status;
  final ImpactReceipt? receipt;

  factory Donation.fromJson(Map<String, dynamic> json) {
    final receiptRaw = json['receipt'];
    return Donation(
      id: json['id'] as String? ?? '',
      projectId: json['project_id'] as String? ?? '',
      amountMinor: (json['amount_minor'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'UGX',
      isRoundup: json['is_roundup'] as bool? ?? false,
      status: json['status'] as String? ?? '',
      receipt: receiptRaw is Map<String, dynamic> ? ImpactReceipt.fromJson(receiptRaw) : null,
    );
  }
}

class ShareLink {
  ShareLink({
    required this.id,
    required this.token,
    required this.scope,
    required this.expiresAt,
    this.urlPath = '',
    this.revokedAt,
  });

  final String id;
  final String token;
  final String scope;
  final DateTime expiresAt;
  final String urlPath;
  final DateTime? revokedAt;

  factory ShareLink.fromJson(Map<String, dynamic> json) {
    return ShareLink(
      id: json['id'] as String? ?? '',
      token: json['token'] as String? ?? '',
      scope: json['scope'] as String? ?? 'summary',
      expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '') ?? DateTime.now().toUtc(),
      urlPath: json['url_path'] as String? ?? '',
      revokedAt: json['revoked_at'] != null ? DateTime.tryParse(json['revoked_at'] as String) : null,
    );
  }
}
