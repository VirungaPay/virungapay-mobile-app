import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'experience_models.dart';

class BookingsCache {
  static const _fileName = 'virungapay_bookings_cache.json';

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<void> save(List<ExperienceBooking> items) async {
    final file = await _file();
    final payload = {
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'items': items.map((e) => e.toJson()).toList(),
    };
    await file.writeAsString(jsonEncode(payload));
  }

  Future<({List<ExperienceBooking> items, DateTime? updatedAt})> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return (items: <ExperienceBooking>[], updatedAt: null);
      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final list = (raw['items'] as List<dynamic>? ?? [])
          .map((e) => ExperienceBooking.fromJson(e as Map<String, dynamic>))
          .toList();
      final updated = DateTime.tryParse(raw['updated_at'] as String? ?? '');
      return (items: list, updatedAt: updated);
    } catch (_) {
      return (items: <ExperienceBooking>[], updatedAt: null);
    }
  }

  Future<void> upsert(ExperienceBooking booking) async {
    final current = await read();
    final next = [booking, ...current.items.where((b) => b.id != booking.id)];
    await save(next);
  }
}
