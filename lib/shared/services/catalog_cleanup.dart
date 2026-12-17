/// Display-layer catalog cleanup (owner-approved catalog plan, first safe
/// slice). Never deletes production records or changes IDs: it only cleans
/// names for display, labels geography correctly, and hides deterministic
/// duplicates in lists. The dry-run old->canonical mapping lives in
/// docs/catalog/CLEANUP_DRY_RUN.md.
class CatalogCleanup {
  static const _typos = <String, String>{
    'musueum': 'Museum',
    'musuem': 'Museum',
    'hashish': 'Hasheesh',
  };

  /// Canonical display names for duplicate groups (7 deterministic +
  /// semantic groups verified 2026-12-15, see CLEANUP_DRY_RUN.md).
  static const canonicalNames = <String, String>{
    'khan el khalili': 'Khan el-Khalili',
    'khan elkhalili': 'Khan el-Khalili',
    'luxor temple': 'Luxor Temple',
    'valley of the kings': 'Valley of the Kings',
    'eiffel tower': 'Eiffel Tower',
    'pantheon': 'Pantheon',
    'rialto bridge': 'Rialto Bridge',
    'burj khalifa': 'Burj Khalifa',
    // Semantic duplicates verified 2026-12-15 (stage 13) against the live
    // catalogue: same site under two names, hidden in lists only.
    'egyptian museum': 'The Egyptian Museum',
    'the egyptian museum': 'The Egyptian Museum',
    'the uffizi gallery': 'Uffizi Gallery',
    'uffizi gallery': 'Uffizi Gallery',
    'temple of hatshepsut': 'Mortuary Temple of Hatshepsut',
    'mortuary temple of hatshepsut': 'Mortuary Temple of Hatshepsut',
    'ponte vecchio bridge': 'Ponte Vecchio',
    'ponte vecchio': 'Ponte Vecchio',
    'philae temple complex': 'Philae Temple',
    'philae temple': 'Philae Temple',
    "saint mark's basilica": "St Mark's Basilica",
    "st mark's basilica": "St Mark's Basilica",
    'umm ubayda temple': 'Temple of Umm Ubayd',
    'temple of umm ubayd': 'Temple of Umm Ubayd',
    'basilica papale di santa maria maggiore': 'Santa Maria Maggiore',
    'santa maria maggiore': 'Santa Maria Maggiore',
    'karnak': 'Karnak Temple',
    'karnak temple': 'Karnak Temple',
    'saqqara': 'Saqqara Necropolis',
    'saqqara necropolis': 'Saqqara Necropolis',
    'pyramids': 'Pyramids of Giza',
    'pyramids of giza': 'Pyramids of Giza',
    'botanical garden': 'Rouen Botanical Garden',
    'rouen botanical garden': 'Rouen Botanical Garden',
    'roman museum': 'Gallo-Roman Museum of Lyon-Fourvière',
    'gallo-roman museum of lyon-fourvière':
        'Gallo-Roman Museum of Lyon-Fourvière',
  };

  /// Places physically in Vatican City, currently stored under Rome.
  static const vaticanPlaces = <String>{
    'vatican museums',
    'sistine chapel',
    "st. peter's basilica",
    'st peters basilica',
    "saint peter's basilica",
  };

  static String cleanName(String raw) {
    var name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    final canonical = canonicalNames[name.toLowerCase()];
    if (canonical != null) return canonical;
    name = name
        .split(' ')
        .map((word) {
          final fix = _typos[word.toLowerCase()];
          if (fix == null) return word;
          // Preserve all-caps context only for the typo fix itself.
          return word == word.toUpperCase() && word.length > 3
              ? fix.toUpperCase()
              : fix;
        })
        .join(' ');
    return name;
  }

  /// Comparison key: lowercase, punctuation/space-insensitive.
  static String duplicateKey(String name) =>
      cleanName(name)
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]'), '');

  /// Hide deterministic duplicates in a list, keeping the best record
  /// (popular first, then rated, then first seen). IDs are untouched;
  /// saved references to a hidden duplicate still resolve by name.
  static List<T> dedupePlaces<T>(
    List<T> places, {
    required String Function(T) nameOf,
    required int Function(T) scoreOf,
    String Function(T)? scopeOf,
  }) {
    final byKey = <String, T>{};
    final order = <String>[];
    for (final place in places) {
      final key =
          '${scopeOf?.call(place) ?? ''}|${duplicateKey(nameOf(place))}';
      final existing = byKey[key];
      if (existing == null) {
        byKey[key] = place;
        order.add(key);
      } else if (scoreOf(place) > scoreOf(existing)) {
        byKey[key] = place;
      }
    }
    return [for (final key in order) byKey[key]!];
  }

  /// Correct country label for a destination stored under another country.
  static String displayCountry(String cityName, String storedCountry) {
    if (cleanName(cityName).toLowerCase() == 'monaco') return 'Monaco';
    return storedCountry.trim();
  }

  /// Correct country label for a place (Vatican City places under Rome).
  static String placeCountry(String placeName, String storedCountry) {
    if (vaticanPlaces.contains(cleanName(placeName).toLowerCase())) {
      return 'Vatican City';
    }
    return storedCountry.trim();
  }
}
