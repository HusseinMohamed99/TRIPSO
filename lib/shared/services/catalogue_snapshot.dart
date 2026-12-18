import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Versioned static catalogue distribution (scale hardening).
///
/// The public catalogue (cities) changes rarely, so reading ~77
/// Firestore documents on every cold open is the main per-user cost.
/// Strategy implemented here, as far as the repo allows without the
/// owner's hosting step:
/// 1. Bundled versioned JSON asset ships with the app (zero reads,
///    works offline on first open).
/// 2. A newer snapshot can be cached on device (cache-first) after a
///    successful Firestore refresh, stamped with its version.
/// 3. Firestore remains the fallback/source of truth; when the owner
///    publishes the snapshot to static hosting (docs/SCALE.md), the
///    same version check fetches one static file instead of 77 reads.
class CatalogueSnapshot {
  const CatalogueSnapshot({required this.version, required this.cities});
  final int version;
  final List<Map<String, dynamic>> cities;

  static const String assetPath = 'assets/catalogue/cities_snapshot.json';
  static const String _cacheKey = 'tripso_catalogue_snapshot';

  static CatalogueSnapshot? parse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final version = decoded['version'];
      final cities = decoded['cities'];
      if (version is! int || cities is! List) return null;
      return CatalogueSnapshot(
        version: version,
        cities: [
          for (final city in cities)
            if (city is Map) Map<String, dynamic>.from(city),
        ],
      );
    } catch (_) {
      return null;
    }
  }

  static Future<CatalogueSnapshot?> loadBundled({AssetBundle? bundle}) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(assetPath);
      return parse(raw);
    } catch (_) {
      return null;
    }
  }

  static CatalogueSnapshot? loadCached() {
    final raw = CacheHelper.getData(key: _cacheKey) as String?;
    return raw == null ? null : parse(raw);
  }

  /// Cache-first pick: newest of bundled/cached wins.
  static Future<CatalogueSnapshot?> loadBest({AssetBundle? bundle}) async {
    final bundled = await loadBundled(bundle: bundle);
    final cached = loadCached();
    if (bundled == null) return cached;
    if (cached == null) return bundled;
    return cached.version >= bundled.version ? cached : bundled;
  }

  static Future<void> cacheSnapshot(CatalogueSnapshot snapshot) async {
    await CacheHelper.saveData(
      key: _cacheKey,
      value: jsonEncode({
        'version': snapshot.version,
        'cities': snapshot.cities,
      }),
    );
  }
}
