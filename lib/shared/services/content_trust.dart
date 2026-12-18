import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/image_rights.dart';

/// Content-trust helpers (Stage 1): photo attribution, verified-date
/// honesty, report-wrong-info text, and catalogue completeness checks.
/// Pure logic — the UI only renders what these return, and nothing here
/// invents a date, author, license or coordinate.
class ContentTrust {
  ContentTrust._();

  /// Attribution line for a catalogue photo, or null when the photo
  /// itself is gated off (unknown rights → placeholder, no credit owed
  /// for an image we do not show).
  static String? photoAttribution({
    required String imageUrl,
    String? author,
    String? license,
    required String languageCode,
  }) {
    if (imageUrl.trim().isEmpty) return null;
    final ar = languageCode == 'ar';
    final cleanAuthor = (author ?? '').trim();
    final cleanLicense = (license ?? '').trim();
    if (cleanAuthor.isNotEmpty && cleanLicense.isNotEmpty) {
      return ar
          ? 'الصورة: $cleanAuthor · $cleanLicense'
          : 'Photo: $cleanAuthor · $cleanLicense';
    }
    if (cleanLicense.isNotEmpty) {
      return ar ? 'الصورة: $cleanLicense' : 'Photo: $cleanLicense';
    }
    if (ImageRights.isLicensedHost(imageUrl)) {
      // Licensed host but per-file author/license not recorded on this
      // record: say where it came from, never invent the rest.
      return ar ? 'الصورة من ويكيميديا كومنز' : 'Photo from Wikimedia Commons';
    }
    return null;
  }

  /// `yyyy-mm-dd` for a verified date, or null when unverified.
  static String? verifiedDateLabel(DateTime? verifiedAt) {
    if (verifiedAt == null) return null;
    final d = verifiedAt.toLocal();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  /// Report text a user can share/copy through any channel they choose
  /// (no new backend): place context included so Hussein can find the
  /// record and check it against the official source.
  static String reportText({
    required String placeName,
    required String cityName,
    required String placeId,
    required String languageCode,
  }) {
    if (languageCode == 'ar') {
      return 'بلاغ عن معلومة غلط في TRIPSO\n'
          'المكان: $placeName\n'
          'المدينة: $cityName\n'
          'رقم المكان: $placeId\n'
          'إيه الغلط: ';
    }
    return 'TRIPSO wrong-info report\n'
        'Place: $placeName\n'
        'City: $cityName\n'
        'Place id: $placeId\n'
        'What is wrong: ';
  }
}

/// One catalogue record's completeness gaps. Empty list = complete.
class CatalogGaps {
  const CatalogGaps(this.record, this.missing);

  final String record;
  final List<String> missing;

  bool get isComplete => missing.isEmpty;

  @override
  String toString() => '$record missing: ${missing.join(', ')}';
}

/// Automated completeness check over catalogue records: Arabic +
/// English name, description, displayable (rights-cleared) image, and
/// coordinates for places. Used by tests over the on-device seed
/// catalogue and reusable over a Firestore export before publishing.
class CatalogCompleteness {
  CatalogCompleteness._();

  static bool _hasArabicName(String englishName, String? nameAr) {
    if ((nameAr ?? '').trim().isNotEmpty) return true;
    return ArabicContent.entryFor(englishName) != null;
  }

  static CatalogGaps forCity(CityModel city) {
    final missing = <String>[
      if (city.name.trim().isEmpty) 'name_en',
      if (!_hasArabicName(city.name, city.nameAr)) 'name_ar',
      if (city.history.trim().isEmpty && (city.historyAr ?? '').trim().isEmpty)
        'description',
      if (city.image.trim().isEmpty) 'image_rights_cleared',
      if (city.country.trim().isEmpty) 'country',
    ];
    return CatalogGaps('city:${city.name}', missing);
  }

  static CatalogGaps forPlace(PlaceModel place, {required String city}) {
    final missing = <String>[
      if (place.name.trim().isEmpty) 'name_en',
      if (!_hasArabicName(place.name, place.nameAr)) 'name_ar',
      if (place.history.trim().isEmpty &&
          (place.historyAr ?? '').trim().isEmpty)
        'description',
      if (place.image.trim().isEmpty) 'image_rights_cleared',
      if (place.latitude == null || place.longitude == null) 'coordinates',
      if (place.verifiedAt == null) 'verified_date',
    ];
    return CatalogGaps('place:$city/${place.name}', missing);
  }

  /// Human-readable report: totals + every incomplete record.
  static String report(List<CatalogGaps> gaps) {
    final incomplete = gaps.where((g) => !g.isComplete).toList();
    final buffer = StringBuffer(
      'catalogue records: ${gaps.length}, complete: '
      '${gaps.length - incomplete.length}, incomplete: ${incomplete.length}',
    );
    for (final gap in incomplete) {
      buffer.write('\n- $gap');
    }
    return buffer.toString();
  }
}
