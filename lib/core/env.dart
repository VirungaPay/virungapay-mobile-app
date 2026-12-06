import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppEnv {
  static String get apiUrl {
    final value = dotenv.env['API_URL']?.trim();
    if (value == null || value.isEmpty) return 'http://localhost:8080';
    return value.replaceAll(RegExp(r'/$'), '');
  }
}
