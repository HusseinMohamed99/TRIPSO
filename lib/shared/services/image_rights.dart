import 'package:tripso/shared/services/egypt_image_overrides.dart';
import 'package:tripso/shared/services/image_overrides_generated.dart';

/// Display-layer image-rights gate (stage 3).
///
/// Catalogue images whose rights are unknown (Google-collected or
/// third-party sites, see docs/catalog/image-rights-*-inventory.json)
/// must never display. A catalogue image displays only when it is:
///  * a licensed Wikimedia Commons replacement (Egypt overrides or the
///    generated non-Egypt overrides), or
///  * already hosted on Wikimedia (upload/thumb.wikimedia.org).
/// Everything else becomes '' and the UI shows the compass placeholder.
/// Firestore records are not changed.
class ImageRights {
  ImageRights._();

  static const Set<String> _licensedHosts = {
    'upload.wikimedia.org',
    'thumb.wikimedia.org',
  };

  static bool isLicensedHost(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        _licensedHosts.contains(uri.host);
  }

  /// Licensed replacement for [place] in [city], if one was sourced.
  static String? overrideFor(String city, String place) {
    final key = '${city.trim().toLowerCase()}|${place.trim().toLowerCase()}';
    return EgyptImageOverrides.byCityAndPlace[key] ??
        ImageOverridesGenerated.byCityAndPlace[key];
  }

  /// The image URL that may display for a catalogue record.
  static String catalogImage(String url, {String? city, String? place}) {
    if (city != null && place != null) {
      final override = overrideFor(city, place);
      if (override != null) return override;
    }
    return isLicensedHost(url) ? url.trim() : '';
  }
}
