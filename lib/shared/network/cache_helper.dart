import 'package:shared_preferences/shared_preferences.dart';

class CacheHelper {
  static late SharedPreferences sharedPreferences;
  static Future<void> Function()? onBackupDataChanged;

  static Future<void> init() async {
    sharedPreferences = await SharedPreferences.getInstance();
  }

  static Future<bool> putBoolean({
    required String key,
    required bool value,
  }) async {
    return await sharedPreferences.setBool(key, value);
  }

  static bool? getBoolean({required String key}) {
    return sharedPreferences.getBool(key);
  }

  static dynamic getData({required String key}) {
    return sharedPreferences.get(key);
  }

  static Future<bool> saveData({
    required String key,
    required dynamic value,
  }) async {
    final bool saved;
    if (value is String) {
      saved = await sharedPreferences.setString(key, value);
    } else if (value is bool) {
      saved = await sharedPreferences.setBool(key, value);
    } else if (value is int) {
      saved = await sharedPreferences.setInt(key, value);
    } else {
      saved = await sharedPreferences.setDouble(key, value);
    }
    if (saved &&
        (key.startsWith('tripso_') || key == 'Pref') &&
        onBackupDataChanged != null) {
      // Debounced by Workmanager's unique replacement policy.
      onBackupDataChanged!();
    }
    return saved;
  }

  static Future<bool> removeData({required String key}) {
    return sharedPreferences.remove(key);
  }
}
