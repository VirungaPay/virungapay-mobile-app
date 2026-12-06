final _handle = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');

String walletQrPayload(String username) {
  return 'virungapay://pay/${username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase()}';
}

String usernameFromQr(String raw) {
  final text = raw.trim();
  final scheme = RegExp(r'^virungapay://pay/([^/?#]+)$', caseSensitive: false).firstMatch(text);
  if (scheme != null) {
    return _clean(Uri.decodeComponent(scheme.group(1)!));
  }
  if (text.startsWith('http://') || text.startsWith('https://')) {
    try {
      final url = Uri.parse(text);
      final query = url.queryParameters['username'] ?? url.queryParameters['u'];
      if (query != null) return _clean(query);
      final parts = url.pathSegments.where((p) => p.isNotEmpty).toList();
      final pay = parts.indexOf('pay');
      if (pay >= 0 && pay + 1 < parts.length) return _clean(parts[pay + 1]);
    } catch (_) {
      return '';
    }
    return '';
  }
  return _clean(text);
}

String _clean(String raw) {
  final username = raw.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
  if (username.length < 3 || username.length > 30 || !_handle.hasMatch(username)) {
    return '';
  }
  return username;
}
