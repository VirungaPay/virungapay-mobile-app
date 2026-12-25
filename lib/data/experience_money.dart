/// Display helpers for curated experiences.
const experienceDisplayUsdUgxRate = 3700; // PLACEHOLDER

String formatUsdMinor(int cents) {
  final n = cents < 0 ? 0 : cents;
  final dollars = n / 100;
  return '\$${dollars.toStringAsFixed(2)}';
}

/// Formats a listing price in its own currency (UGX majors or USD cents).
String formatExperiencePrice(int priceMinor, String currency) {
  final c = currency.toUpperCase();
  if (c == 'USD') return formatUsdMinor(priceMinor);
  if (c == 'UGX' || c == 'RWF') return formatUgxMinor(priceMinor).replaceFirst('UGX', c);
  if (c == 'KES') {
    final n = priceMinor < 0 ? 0 : priceMinor;
    return 'KES ${(n / 100).toStringAsFixed(2)}';
  }
  return '$priceMinor $c';
}

String touristDisplayPrice(int priceMinor, String currency, [num rate = experienceDisplayUsdUgxRate]) {
  if (currency.toUpperCase() == 'USD') return formatUgxMinor(usdMinorToUgx(priceMinor, rate));
  return formatExperiencePrice(priceMinor, currency);
}

String priceSecondaryLine(int priceMinor, String currency, [num rate = experienceDisplayUsdUgxRate]) {
  if (currency.toUpperCase() == 'USD') return formatExperiencePrice(priceMinor, currency);
  return '';
}

int usdMinorToUgx(int usdMinor, [num rate = experienceDisplayUsdUgxRate]) {
  if (usdMinor <= 0 || rate <= 0) return 0;
  return ((usdMinor / 100) * rate).round();
}

String formatUgxApproxFromUsd(int usdMinor, [num rate = experienceDisplayUsdUgxRate]) {
  final ugx = usdMinorToUgx(usdMinor, rate);
  return '≈ ${formatUgxMinor(ugx)}';
}

String formatUgxMinor(int minor) {
  final formatted = minor.abs().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );
  return 'UGX $formatted';
}

int estimateChargeUgx(int priceTotalUsdMinor, Object rate) {
  final r = rate is num ? rate : num.tryParse('$rate') ?? 0;
  return usdMinorToUgx(priceTotalUsdMinor, r);
}

String policyPlain(String policy) {
  switch (policy) {
    case 'flexible':
      return 'Full refund until 48 hours before the start time. After that, no refund.';
    case 'moderate':
      return 'Full refund until 7 days before. After that, 50% refund until start. No refund after start.';
    case 'strict':
      return 'Full refund until 14 days before the start time. Inside 14 days, no refund.';
    default:
      return 'See the operator for cancellation terms.';
  }
}

String durationLabel(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (m == 0) return h == 1 ? '1 hour' : '$h hours';
  return '${h}h ${m}m';
}

String newBookingIdempotencyKey() =>
    'booking-${DateTime.now().microsecondsSinceEpoch}-${DateTime.now().millisecondsSinceEpoch}';
