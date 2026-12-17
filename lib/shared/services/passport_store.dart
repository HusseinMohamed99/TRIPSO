import 'dart:convert';

import 'package:tripso/shared/network/cache_helper.dart';

/// Digital passport stored locally: visited stamps, personal ratings,
/// notes, want-to-go list and memories. User data only — nothing here
/// is invented or shared without the user sharing it.
class PassportStore {
  static const _key = 'tripso_passport_v1';

  static Map<String, dynamic> _load() {
    final raw = CacheHelper.getData(key: _key) as String?;
    if (raw == null || raw.isEmpty) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static Future<void> _save(Map<String, dynamic> data) =>
      CacheHelper.saveData(key: _key, value: jsonEncode(data));

  static List<String> _list(String field) =>
      ((_load()[field] as List?) ?? []).map((e) => e.toString()).toList();

  static List<String> get visitedCities => _list('visitedCities');
  static List<String> get visitedPlaces => _list('visitedPlaces');
  static List<String> get wantToGo => _list('wantToGo');
  static List<String> get memories => _list('memories');

  static Future<void> _toggle(String field, String value) async {
    final data = _load();
    final list = _list(field);
    list.contains(value) ? list.remove(value) : list.add(value);
    data[field] = list;
    await _save(data);
  }

  static Future<void> toggleVisitedCity(String name) =>
      _toggle('visitedCities', name);
  static Future<void> toggleVisitedPlace(String id) =>
      _toggle('visitedPlaces', id);
  static Future<void> toggleWantToGo(String name) => _toggle('wantToGo', name);

  static int ratingFor(String placeId) =>
      ((_load()['ratings'] as Map?)?[placeId] as num?)?.toInt() ?? 0;

  static Future<void> setRating(String placeId, int stars) async {
    final data = _load();
    final ratings = Map<String, dynamic>.from((data['ratings'] as Map?) ?? {});
    ratings[placeId] = stars.clamp(0, 5);
    data['ratings'] = ratings;
    await _save(data);
  }

  static String noteFor(String placeId) =>
      ((_load()['notes'] as Map?)?[placeId] as String?) ?? '';

  static Future<void> setNote(String placeId, String note) async {
    final data = _load();
    final notes = Map<String, dynamic>.from((data['notes'] as Map?) ?? {});
    notes[placeId] = note;
    data['notes'] = notes;
    await _save(data);
  }

  static Future<void> addMemory(String text) async {
    final data = _load();
    final list = _list('memories')..add(text);
    data['memories'] = list;
    await _save(data);
  }

  /// Challenge progress: visited places of [total] in a city.
  static double challengeProgress(int visited, int total) =>
      total <= 0 ? 0 : (visited / total).clamp(0, 1).toDouble();
}
