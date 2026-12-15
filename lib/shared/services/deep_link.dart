/// Stable, shareable TRIPSO links.
///
/// HTTPS links land on the public TRIPSO page when the app is not
/// installed and open the app on Android when it is. The custom scheme
/// is the deterministic in-app fallback on both mobile platforms.
/// Query parameters are used instead of dynamic paths because GitHub
/// Pages cannot serve an SPA fallback for arbitrary sub-paths.
enum DeepLinkKind { home, city, place, passport, plans }

class DeepLinkTarget {
  const DeepLinkTarget(this.kind, {this.cityId, this.placeId});

  final DeepLinkKind kind;
  final String? cityId;
  final String? placeId;

  @override
  bool operator ==(Object other) =>
      other is DeepLinkTarget &&
      other.kind == kind &&
      other.cityId == cityId &&
      other.placeId == placeId;

  @override
  int get hashCode => Object.hash(kind, cityId, placeId);
}

class TripsoDeepLink {
  TripsoDeepLink._();

  static const String httpsHost = 'husseinmohamed99.github.io';
  static const String httpsPath = '/TRIPSO/';
  static const String scheme = 'tripso';

  static final RegExp _safeId = RegExp(
    r'^[^\s/\\?#\x00-\x1F][^/\\?#\x00-\x1F]{0,127}$',
  );

  static bool isSafeId(String? value) =>
      value != null && _safeId.hasMatch(value.trim());

  static Uri city(String cityId) => _https({'city': cityId.trim()});

  static Uri place({required String cityId, required String placeId}) =>
      _https({'city': cityId.trim(), 'place': placeId.trim()});

  static Uri passport() => _https({'open': 'passport'});

  static Uri plans() => _https({'open': 'plans'});

  static Uri home() => _https(const {});

  static Uri _https(Map<String, String> query) => Uri(
    scheme: 'https',
    host: httpsHost,
    path: httpsPath,
    queryParameters: query.isEmpty ? null : query,
  );

  static DeepLinkTarget? parse(Uri uri) {
    final isHttps =
        uri.scheme == 'https' &&
        uri.host.toLowerCase() == httpsHost &&
        (uri.path == '/TRIPSO' || uri.path == httpsPath);
    final isCustom = uri.scheme == scheme;
    if (!isHttps && !isCustom) return null;
    if (uri.toString().contains('/../') || uri.toString().endsWith('/..')) {
      return null;
    }

    final query = uri.queryParameters;
    var cityId = query['city']?.trim();
    var placeId = query['place']?.trim();
    var open = query['open']?.trim().toLowerCase();

    if (isCustom) {
      final segments = <String>[
        if (uri.host.isNotEmpty) uri.host,
        ...uri.pathSegments.where((part) => part.isNotEmpty),
      ];
      if (segments.isNotEmpty) {
        switch (segments.first.toLowerCase()) {
          case 'city':
            if (segments.length != 2) return null;
            cityId ??= segments[1];
          case 'place':
            if (segments.length != 3) return null;
            cityId ??= segments[1];
            placeId ??= segments[2];
          case 'passport':
          case 'plans':
          case 'home':
            if (segments.length != 1) return null;
            open ??= segments.first.toLowerCase();
          case 'open':
            if (segments.length != 1) return null;
          default:
            return null;
        }
      }
    }

    if (placeId != null && placeId.isNotEmpty) {
      if (!isSafeId(cityId) || !isSafeId(placeId)) return null;
      return DeepLinkTarget(
        DeepLinkKind.place,
        cityId: cityId,
        placeId: placeId,
      );
    }
    if (cityId != null && cityId.isNotEmpty) {
      if (!isSafeId(cityId)) return null;
      return DeepLinkTarget(DeepLinkKind.city, cityId: cityId);
    }
    return switch (open) {
      'passport' => const DeepLinkTarget(DeepLinkKind.passport),
      'plans' => const DeepLinkTarget(DeepLinkKind.plans),
      null || '' || 'home' => const DeepLinkTarget(DeepLinkKind.home),
      _ => null,
    };
  }
}
