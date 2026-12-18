import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/app_gate.dart';

/// Firebase Remote Config — Hussein's control panel for TRIPSO.
///
/// Full key catalogue with defaults and meaning: docs/REMOTE_CONFIG.md.
/// Every key has a safe default: if the network fails and nothing was
/// ever fetched, the app opens normally with the original icon and no
/// banner (fail-open). After a successful fetch, the last-known values
/// are cached on device and reused when a later fetch fails.
///
/// Params (project tripso-ac883 → Remote Config):
///   featured_city_id          string  ''      destination-of-the-day
///   maintenance_mode          bool    false   maintenance screen
///   maintenance_message       string  ''      shown as-is when set
///   maintenance_until         string  ''      ISO time, shown if valid
///   min_supported_version     string  '2.0.0' below = forced update
///   recommended_version       string  ''      below = optional prompt
///   update_url                string  ''      https update link
///   seasonal_icon_variant     string  ''      '' = original icon
///   occasion_banner_enabled   bool    false
///   occasion_banner_text_ar   string  ''
///   occasion_banner_text_en   string  ''
///   occasion_banner_start     string  ''      ISO, inclusive
///   occasion_banner_end       string  ''      ISO, exclusive
///   occasion_banner_max_shows int     1
class RemoteConfigService {
  RemoteConfigService._();

  static final RemoteConfigService instance = RemoteConfigService._();

  static const String featuredCityIdKey = 'featured_city_id';
  static const String maintenanceModeKey = 'maintenance_mode';
  static const String maintenanceMessageKey = 'maintenance_message';
  static const String maintenanceUntilKey = 'maintenance_until';
  static const String minSupportedVersionKey = 'min_supported_version';
  static const String recommendedVersionKey = 'recommended_version';
  static const String updateUrlKey = 'update_url';
  static const String seasonalIconVariantKey = 'seasonal_icon_variant';
  static const String occasionBannerEnabledKey = 'occasion_banner_enabled';
  static const String occasionBannerTextArKey = 'occasion_banner_text_ar';
  static const String occasionBannerTextEnKey = 'occasion_banner_text_en';
  static const String occasionBannerStartKey = 'occasion_banner_start';
  static const String occasionBannerEndKey = 'occasion_banner_end';
  static const String occasionBannerMaxShowsKey = 'occasion_banner_max_shows';

  static const Map<String, Object> defaults = <String, Object>{
    featuredCityIdKey: '',
    maintenanceModeKey: false,
    maintenanceMessageKey: '',
    maintenanceUntilKey: '',
    minSupportedVersionKey: '2.0.0',
    recommendedVersionKey: '',
    updateUrlKey: '',
    seasonalIconVariantKey: '',
    occasionBannerEnabledKey: false,
    occasionBannerTextArKey: '',
    occasionBannerTextEnKey: '',
    occasionBannerStartKey: '',
    occasionBannerEndKey: '',
    occasionBannerMaxShowsKey: 1,
  };

  static const String _cachePrefix = 'tripso_rc_cache_';
  static const String _snoozeKey = 'tripso_update_snoozed_until';
  static const String _snoozeVersionKey = 'tripso_update_snoozed_version';

  /// Values actually in effect (fetched, cached, or defaults).
  Map<String, Object> _values = Map<String, Object>.of(defaults);

  Future<void> init() async {
    _loadCache();
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      await rc.setDefaults(defaults);
      final activated = await rc.fetchAndActivate();
      if (activated || rc.lastFetchStatus == RemoteConfigFetchStatus.success) {
        _readAll(rc);
        await _saveCache();
      }
    } catch (_) {
      // Fail-open: cached last-known values (or safe defaults) apply.
    }
  }

  void _readAll(FirebaseRemoteConfig rc) {
    _values = <String, Object>{
      featuredCityIdKey: rc.getString(featuredCityIdKey),
      maintenanceModeKey: rc.getBool(maintenanceModeKey),
      maintenanceMessageKey: rc.getString(maintenanceMessageKey),
      maintenanceUntilKey: rc.getString(maintenanceUntilKey),
      minSupportedVersionKey: rc.getString(minSupportedVersionKey),
      recommendedVersionKey: rc.getString(recommendedVersionKey),
      updateUrlKey: rc.getString(updateUrlKey),
      seasonalIconVariantKey: rc.getString(seasonalIconVariantKey),
      occasionBannerEnabledKey: rc.getBool(occasionBannerEnabledKey),
      occasionBannerTextArKey: rc.getString(occasionBannerTextArKey),
      occasionBannerTextEnKey: rc.getString(occasionBannerTextEnKey),
      occasionBannerStartKey: rc.getString(occasionBannerStartKey),
      occasionBannerEndKey: rc.getString(occasionBannerEndKey),
      occasionBannerMaxShowsKey: rc.getInt(occasionBannerMaxShowsKey),
    };
  }

  void _loadCache() {
    try {
      final prefs = CacheHelper.sharedPreferences;
      for (final key in defaults.keys) {
        final cached = prefs.get('$_cachePrefix$key');
        if (cached != null && cached.runtimeType == defaults[key].runtimeType) {
          _values[key] = cached;
        }
      }
    } catch (_) {
      // Cache is best-effort; defaults already in place.
    }
  }

  Future<void> _saveCache() async {
    try {
      final prefs = CacheHelper.sharedPreferences;
      for (final entry in _values.entries) {
        final value = entry.value;
        if (value is String) {
          await prefs.setString('$_cachePrefix${entry.key}', value);
        } else if (value is bool) {
          await prefs.setBool('$_cachePrefix${entry.key}', value);
        } else if (value is int) {
          await prefs.setInt('$_cachePrefix${entry.key}', value);
        }
      }
    } catch (_) {
      // Best-effort.
    }
  }

  String _string(String key) => _values[key] as String? ?? '';
  bool _bool(String key) => _values[key] as bool? ?? false;
  int _int(String key) => _values[key] as int? ?? 0;

  String get featuredCityId => _string(featuredCityIdKey);
  bool get maintenanceMode => _bool(maintenanceModeKey);
  String get maintenanceMessage => _string(maintenanceMessageKey).trim();
  DateTime? get maintenanceUntil =>
      DateTime.tryParse(_string(maintenanceUntilKey).trim());
  String get minSupportedVersion => _string(minSupportedVersionKey);
  String get recommendedVersion => _string(recommendedVersionKey);
  String get updateUrl => _string(updateUrlKey);

  SeasonalConfig get seasonal => SeasonalConfig.fromValues(
    iconVariant: _string(seasonalIconVariantKey),
    bannerEnabled: _bool(occasionBannerEnabledKey),
    bannerTextAr: _string(occasionBannerTextArKey),
    bannerTextEn: _string(occasionBannerTextEnKey),
    bannerStart: _string(occasionBannerStartKey),
    bannerEnd: _string(occasionBannerEndKey),
    bannerMaxShows: _int(occasionBannerMaxShowsKey),
  );

  /// Snooze for the optional-update prompt, per recommended version:
  /// snoozing 2.7.0 must not hide a later 2.8.0 prompt.
  DateTime? get updateSnoozedUntil {
    try {
      final prefs = CacheHelper.sharedPreferences;
      if (prefs.getString(_snoozeVersionKey) != recommendedVersion) {
        return null;
      }
      return DateTime.tryParse(prefs.getString(_snoozeKey) ?? '');
    } catch (_) {
      return null;
    }
  }

  Future<void> snoozeOptionalUpdate({
    Duration duration = const Duration(days: 3),
  }) async {
    try {
      final prefs = CacheHelper.sharedPreferences;
      await prefs.setString(_snoozeVersionKey, recommendedVersion);
      await prefs.setString(
        _snoozeKey,
        DateTime.now().add(duration).toIso8601String(),
      );
    } catch (_) {
      // Best-effort; worst case the prompt shows again next launch.
    }
  }

  /// The gate decision for the running app version.
  AppGateDecision get gate => evaluateAppGate(
    currentVersion: appVersion,
    minSupportedVersion: minSupportedVersion,
    recommendedVersion: recommendedVersion,
    maintenanceMode: maintenanceMode,
    updateUrl: updateUrl,
    snoozedUntil: updateSnoozedUntil,
  );

  /// Test hook: inject values without Firebase.
  void debugSetValues(Map<String, Object> values) {
    _values = <String, Object>{...defaults, ...values};
  }
}
