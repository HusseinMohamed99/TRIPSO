import 'package:flutter/material.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Persists the user's theme choice in SharedPreferences and exposes it as
/// a [ValueNotifier] so the whole app can switch themes instantly.
///
/// Stored under key `tripso_theme_mode`: `'dark'`, `'light'`, or absent
/// (null) which means "follow the system". The profile dark-mode toggle
/// calls [saveThemeMode]; [loadThemeMode] runs once in `main()` after
/// `CacheHelper.init()` so the saved choice is applied before the first
/// frame.
ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.system);

const String _themeModeKey = 'tripso_theme_mode';

Future<void> loadThemeMode() async {
  final String? stored = CacheHelper.getData(key: _themeModeKey) as String?;
  switch (stored) {
    case 'dark':
      appThemeMode.value = ThemeMode.dark;
      break;
    case 'light':
      appThemeMode.value = ThemeMode.light;
      break;
    default:
      appThemeMode.value = ThemeMode.system;
  }
}

Future<void> saveThemeMode(ThemeMode mode) async {
  final String value = switch (mode) {
    ThemeMode.dark => 'dark',
    ThemeMode.light => 'light',
    ThemeMode.system => 'system',
  };
  await CacheHelper.saveData(key: _themeModeKey, value: value);
  appThemeMode.value = mode;
}
