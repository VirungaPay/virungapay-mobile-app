class TopUpQuote {
  const TopUpQuote({
    required this.id,
    required this.usdCents,
    required this.feeCents,
    required this.ugxMinor,
    required this.referenceRate,
    required this.markupBps,
    required this.expiresAt,
  });

  final String id;
  final int usdCents;
  final int feeCents;
  final int ugxMinor;
  final String referenceRate;
  final int markupBps;
  final DateTime expiresAt;

  factory TopUpQuote.fromJson(Map<String, dynamic> json) {
    return TopUpQuote(
      id: json['id'] as String? ?? '',
      usdCents: (json['usd_cents'] as num?)?.toInt() ?? 0,
      feeCents: (json['fee_cents'] as num?)?.toInt() ?? 0,
      ugxMinor: (json['ugx_minor'] as num?)?.toInt() ?? 0,
      referenceRate: '${json['reference_rate'] ?? ''}',
      markupBps: (json['markup_bps'] as num?)?.toInt() ?? 0,
      expiresAt: DateTime.tryParse('${json['expires_at'] ?? ''}') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class TopUpOrder {
  const TopUpOrder({
    required this.id,
    required this.status,
    required this.usdCents,
    required this.feeCents,
    required this.ugxMinor,
    this.paymentLink,
    this.reviewReason,
    this.expiresAt,
  });

  final String id;
  final String status;
  final int usdCents;
  final int feeCents;
  final int ugxMinor;
  final String? paymentLink;
  final String? reviewReason;
  final DateTime? expiresAt;

  factory TopUpOrder.fromJson(Map<String, dynamic> json) {
    return TopUpOrder(
      id: json['id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      usdCents: (json['usd_cents'] as num?)?.toInt() ?? 0,
      feeCents: (json['fee_cents'] as num?)?.toInt() ?? 0,
      ugxMinor: (json['ugx_minor'] as num?)?.toInt() ?? 0,
      paymentLink: json['payment_link'] as String?,
      reviewReason: json['review_reason'] as String?,
      expiresAt: DateTime.tryParse('${json['expires_at'] ?? ''}'),
    );
  }
}

class WalletSnapshot {
  const WalletSnapshot({
    required this.available,
    required this.pending,
    required this.frozen,
    required this.currency,
  });

  final String available;
  final String pending;
  final bool frozen;
  final String currency;

  factory WalletSnapshot.fromJson(Map<String, dynamic> json) {
    return WalletSnapshot(
      available: '${json['available'] ?? json['balance'] ?? '0'}',
      pending: '${json['pending'] ?? '0'}',
      frozen: json['frozen'] as bool? ?? false,
      currency: json['currency'] as String? ?? 'UGX',
    );
  }
}

String topUpStatusCopy(String status, {String? reviewReason, bool timedOut = false, bool offline = false}) {
  if (offline) return 'No network. Reconnect and we will check this payment again.';
  if (timedOut) return 'Checkout timed out. Open the app again and we will check the payment.';
  switch (status) {
    case 'PAID_PENDING_CLEARANCE':
      return 'Payment received. Funds stay pending until card settlement, usually about 2 business days.';
    case 'AVAILABLE':
      return 'This top-up is now available in your VirungaPass Wallet.';
    case 'FAILED':
      return 'The card payment failed. You can try again.';
    case 'EXPIRED':
      return 'This quote or checkout expired. Request a new quote.';
    case 'REVERSED':
      return 'This top-up was reversed.';
    case 'AWAITING_PAYMENT':
    case 'CREATED':
      if (reviewReason != null && reviewReason.isNotEmpty) {
        return 'This payment needs a staff review before it can be credited.';
      }
      return 'Waiting for the card payment to finish.';
    default:
      return 'Checking this top-up.';
  }
}

int usdInputToCents(String raw) {
  final value = double.tryParse(raw.trim());
  if (value == null || value <= 0) return 0;
  return (value * 100).round();
}

String formatUsdCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  return '$sign\$${(abs / 100).toStringAsFixed(2)}';
}

String formatTopUpRate(String rate) {
  final value = double.tryParse(rate.trim());
  if (value == null) return rate;
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(2);
}

String formatTopUpExpiry(DateTime expiresAt) {
  final local = expiresAt.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
