int availableMinorFromBalance(String balance) {
  final n = double.tryParse(balance) ?? 0;
  if (n < 0) return 0;
  return n.truncate();
}

String formatUgx(int minor) {
  final formatted = minor.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return 'UGX $formatted';
}
