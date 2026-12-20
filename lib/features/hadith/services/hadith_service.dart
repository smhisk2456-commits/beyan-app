import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/hadith_model.dart';

/// HadeethEnc.com (IslamHouse) çevrimdışı Türkçe hadis servisi.
/// Herkese tamamen ücretsizdir ve metinleri değiştirmeden sunar.
class HadithService {
  static final HadithService instance = HadithService._internal();
  factory HadithService() => instance;
  HadithService._internal();

  static const String _assetPath = 'assets/data/hadeethenc_tr.json';

  List<HadithEntry>? _cache;

  Future<List<HadithEntry>> loadAllHadiths() async {
    if (_cache != null && _cache!.isNotEmpty) return _cache!;
    try {
      final raw = await rootBundle.loadString(_assetPath);
      final decoded = json.decode(raw) as Map<String, dynamic>;
      final list = (decoded['hadiths'] as List<dynamic>? ?? const [])
          .map((e) => HadithEntry.fromMap(e as Map<String, dynamic>))
          .where((h) => h.hadeeth.isNotEmpty)
          .toList();
      if (list.isNotEmpty) {
        _cache = list;
        return list;
      }
    } catch (_) {}
    _cache = const [HadithEntry.fallbackSahurHadith];
    return _cache!;
  }

  Future<HadithEntry> getDailyHadith([DateTime? date]) async {
    final all = await loadAllHadiths();
    if (all.isEmpty) return HadithEntry.fallbackSahurHadith;
    final target = date ?? DateTime.now();
    // 20 Aralık 2026 başlangıç referansıyla ilk gün doğrudan #4498 (Sahur hadisi) gelir
    final baseDate = DateTime(2026, 12, 20);
    final diffDays = DateTime(target.year, target.month, target.day)
        .difference(baseDate)
        .inDays;
    final index = ((diffDays % all.length) + all.length) % all.length;
    return all[index];
  }
}

final allHadithsProvider = FutureProvider<List<HadithEntry>>((ref) async {
  return HadithService.instance.loadAllHadiths();
});

final dailyHadithProvider = FutureProvider<HadithEntry>((ref) async {
  return HadithService.instance.getDailyHadith();
});
