/// Version gate + seasonal/occasion config schema (Stage 1 trust work).
///
/// Pure logic, no Firebase/UI imports, so every rule is unit-testable.
/// Remote Config values arrive through [RemoteConfigService]; this file
/// decides what they mean. Fail-open everywhere: an unparsable version,
/// a bad URL or a missing value must never lock the user out.
library;

/// The shipped app version. Kept in sync with pubspec.yaml by a test
/// (no package_info dependency in this stage). A build may override it
/// with --dart-define=APP_VERSION=x.y.z.
const String appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '2.6.2',
);

/// Official update destination when Remote Config has no valid URL.
/// The landing page always links the current official download.
const String fallbackUpdateUrl = 'https://husseinmohamed99.github.io/tripso/';

/// Parses `x.y.z` (extra dot parts and a `+build` suffix are ignored).
/// Returns null for anything unparsable — callers fail open.
List<int>? parseVersion(String? raw) {
  if (raw == null) return null;
  final core = raw.trim().split('+').first.split('-').first;
  if (core.isEmpty) return null;
  final parts = core.split('.');
  if (parts.length > 4) return null;
  final numbers = <int>[];
  for (final part in parts) {
    final value = int.tryParse(part.trim());
    if (value == null || value < 0) return null;
    numbers.add(value);
  }
  while (numbers.length < 3) {
    numbers.add(0);
  }
  return numbers;
}

/// Negative when [a] < [b], 0 when equal, positive when [a] > [b].
/// Unparsable input compares equal (fail-open: never force an update
/// because a config value was typed wrong).
int compareVersions(String? a, String? b) {
  final left = parseVersion(a);
  final right = parseVersion(b);
  if (left == null || right == null) return 0;
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return left[i].compareTo(right[i]);
  }
  return 0;
}

enum AppGateState { open, optionalUpdate, forcedUpdate, maintenance }

class AppGateDecision {
  const AppGateDecision(this.state, {required this.updateUrl});

  final AppGateState state;

  /// Validated https update link (config value or [fallbackUpdateUrl]).
  final String updateUrl;

  bool get blocksApp =>
      state == AppGateState.forcedUpdate || state == AppGateState.maintenance;
}

/// Only https links with a real host may be opened from config; anything
/// else (http, javascript:, empty, garbage) falls back to the landing.
String validatedUpdateUrl(String? raw) {
  final uri = Uri.tryParse((raw ?? '').trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      !uri.host.contains('.')) {
    return fallbackUpdateUrl;
  }
  return uri.toString();
}

/// Decides the gate. Maintenance wins over forced update (the servers
/// are down; updating would not help), forced wins over optional.
/// [snoozedUntil] suppresses only the optional prompt.
AppGateDecision evaluateAppGate({
  required String currentVersion,
  String? minSupportedVersion,
  String? recommendedVersion,
  bool maintenanceMode = false,
  String? updateUrl,
  DateTime? snoozedUntil,
  DateTime? now,
}) {
  final url = validatedUpdateUrl(updateUrl);
  if (maintenanceMode) {
    return AppGateDecision(AppGateState.maintenance, updateUrl: url);
  }
  if (compareVersions(currentVersion, minSupportedVersion) < 0) {
    return AppGateDecision(AppGateState.forcedUpdate, updateUrl: url);
  }
  if (compareVersions(currentVersion, recommendedVersion) < 0) {
    final at = now ?? DateTime.now();
    if (snoozedUntil != null && snoozedUntil.isAfter(at)) {
      return AppGateDecision(AppGateState.open, updateUrl: url);
    }
    return AppGateDecision(AppGateState.optionalUpdate, updateUrl: url);
  }
  return AppGateDecision(AppGateState.open, updateUrl: url);
}

/// Seasonal app-icon variant + occasion banner, controlled by Hussein
/// through Remote Config (Stage 3 renders them; Stage 1 defines the
/// schema). The USER never changes the icon and no religious dates are
/// hardcoded: Hussein sets the variant/period himself per occasion
/// (Ramadan, Eid al-Fitr, Eid al-Adha, or anything else).
///
/// Remote Config keys (all optional, safe defaults):
///   seasonal_icon_variant   string  '' = original «المسار» icon;
///                                   otherwise a variant id shipped in
///                                   the app (e.g. 'ramadan', 'eid_fitr',
///                                   'eid_adha'). Unknown ids fall back
///                                   to the original icon.
///   occasion_banner_enabled bool    default false.
///   occasion_banner_text_ar string  short Arabic message.
///   occasion_banner_text_en string  short English message.
///   occasion_banner_start   string  ISO date/time, inclusive.
///   occasion_banner_end     string  ISO date/time, exclusive.
///   occasion_banner_max_shows int   default 1; <=0 means never show.
class SeasonalConfig {
  const SeasonalConfig({
    this.iconVariant = '',
    this.bannerEnabled = false,
    this.bannerTextAr = '',
    this.bannerTextEn = '',
    this.bannerStart,
    this.bannerEnd,
    this.bannerMaxShows = 1,
  });

  /// Variant ids Stage 3 will ship artwork for. Anything else from
  /// config is ignored (original icon) rather than crashing.
  static const Set<String> knownIconVariants = {
    'ramadan',
    'eid_fitr',
    'eid_adha',
  };

  final String iconVariant;
  final bool bannerEnabled;
  final String bannerTextAr;
  final String bannerTextEn;
  final DateTime? bannerStart;
  final DateTime? bannerEnd;
  final int bannerMaxShows;

  /// The variant that may actually be applied ('' = original icon).
  String get effectiveIconVariant =>
      knownIconVariants.contains(iconVariant.trim().toLowerCase())
      ? iconVariant.trim().toLowerCase()
      : '';

  String bannerText(String languageCode) =>
      languageCode == 'ar' ? bannerTextAr.trim() : bannerTextEn.trim();

  /// Whether the banner may show at [now] after [shownCount] shows.
  /// Off, empty text, outside the period Hussein set, or cap reached
  /// all mean no banner — never nag on every launch.
  bool bannerShouldShow({
    required DateTime now,
    required int shownCount,
    required String languageCode,
  }) {
    if (!bannerEnabled || bannerMaxShows <= 0) return false;
    if (bannerText(languageCode).isEmpty) return false;
    if (shownCount >= bannerMaxShows) return false;
    if (bannerStart != null && now.isBefore(bannerStart!)) return false;
    if (bannerEnd != null && !now.isBefore(bannerEnd!)) return false;
    return true;
  }

  factory SeasonalConfig.fromValues({
    String? iconVariant,
    bool? bannerEnabled,
    String? bannerTextAr,
    String? bannerTextEn,
    String? bannerStart,
    String? bannerEnd,
    int? bannerMaxShows,
  }) {
    return SeasonalConfig(
      iconVariant: iconVariant ?? '',
      bannerEnabled: bannerEnabled ?? false,
      bannerTextAr: bannerTextAr ?? '',
      bannerTextEn: bannerTextEn ?? '',
      bannerStart: DateTime.tryParse((bannerStart ?? '').trim()),
      bannerEnd: DateTime.tryParse((bannerEnd ?? '').trim()),
      bannerMaxShows: bannerMaxShows ?? 1,
    );
  }
}
