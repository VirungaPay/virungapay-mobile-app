const tipFeeFlatMinor = 500;
const tipFeeBps = 100;

int feeMinor(int amountMinor, {int flat = tipFeeFlatMinor, int bps = tipFeeBps}) {
  if (amountMinor < 0) amountMinor = 0;
  final percent = (amountMinor * bps) / 10000;
  return flat + percent.round();
}

int totalMinor(int amountMinor, {int flat = tipFeeFlatMinor, int bps = tipFeeBps}) {
  return amountMinor + feeMinor(amountMinor, flat: flat, bps: bps);
}

int availableMinorFromBalance(String balance) {
  final n = double.tryParse(balance) ?? 0;
  return n.truncate();
}

int? parseUgxInput(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^\d]'), '');
  if (digits.isEmpty) return null;
  final value = int.tryParse(digits);
  if (value == null || value <= 0) return null;
  return value;
}

String formatUgx(int minor) {
  final formatted = minor.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return 'UGX $formatted';
}

String? tokenFromTipQr(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final schemes = [
    RegExp(r'^virungapay://tip/([^?\s#]+)', caseSensitive: false),
    RegExp(r'^https?://[^/]+/tip/([^?\s#]+)', caseSensitive: false),
  ];
  for (final pattern in schemes) {
    final match = pattern.firstMatch(text);
    if (match != null) return Uri.decodeComponent(match.group(1)!);
  }
  if (RegExp(r'^[A-Za-z0-9_-]{8,}$').hasMatch(text)) return text;
  return null;
}
