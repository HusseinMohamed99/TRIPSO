import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Firebase Remote Config for TRIPSO.
///
/// Params to create in the Firebase console (project tripso-ac883 →
/// Remote Config), with the defaults below as fallback:
///   featured_city_id       (string, default '')     — city id shown as the
///     "destination of the day" hero on Home; empty = automatic pick.
///   maintenance_mode       (boolean, default false) — true shows the
///     maintenance screen instead of the app (wired in main.dart).
///   min_supported_version  (string, default '2.0.0') — oldest app version
///     allowed; enforcement UI (force-update dialog) is the next step and
///     reads this value from here.
///
/// init() never throws and never blocks startup: on any failure the defaults
/// above apply and the app runs normally.
class RemoteConfigService {
  RemoteConfigService._();

  static final RemoteConfigService instance = RemoteConfigService._();

  static const String featuredCityIdKey = 'featured_city_id';
  static const String maintenanceModeKey = 'maintenance_mode';
  static const String minSupportedVersionKey = 'min_supported_version';

  FirebaseRemoteConfig? _rc;

  Future<void> init() async {
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      await rc.setDefaults(const <String, Object>{
        featuredCityIdKey: '',
        maintenanceModeKey: false,
        minSupportedVersionKey: '2.0.0',
      });
      await rc.fetchAndActivate();
      _rc = rc;
    } catch (_) {
      // Remote Config must never break startup; defaults apply.
      _rc = null;
    }
  }

  String get featuredCityId =>
      _rc?.getString(featuredCityIdKey) ?? '';

  bool get maintenanceMode =>
      _rc?.getBool(maintenanceModeKey) ?? false;

  String get minSupportedVersion =>
      _rc?.getString(minSupportedVersionKey) ?? '2.0.0';
}
