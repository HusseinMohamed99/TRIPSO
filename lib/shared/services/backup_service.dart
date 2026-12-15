import 'dart:convert';
import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/network/cache_helper.dart';

class BackupException implements Exception {
  const BackupException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

class TripsoBackup {
  const TripsoBackup({
    required this.exportedAt,
    required this.firebaseUid,
    required this.preferences,
    required this.revision,
  });

  static const int schemaVersion = 1;
  static const String appId = 'com.hsmsoftware.tripso';

  final DateTime exportedAt;
  final String? firebaseUid;
  final Map<String, Object?> preferences;
  final int revision;

  int get itemCount => preferences.length;

  Map<String, Object?> toJson() => <String, Object?>{
    'app': appId,
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'firebaseUid': firebaseUid,
    'revision': revision,
    'preferences': preferences,
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static TripsoBackup decode(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const BackupException('invalid', 'Backup file is not valid JSON.');
    }
    if (decoded is! Map) {
      throw const BackupException('invalid', 'Backup file is malformed.');
    }
    final map = Map<String, Object?>.from(decoded);
    if (map['app'] != appId || map['schemaVersion'] != schemaVersion) {
      throw const BackupException(
        'unsupported',
        'This backup belongs to another app or an unsupported version.',
      );
    }
    final exportedAt = DateTime.tryParse('${map['exportedAt'] ?? ''}');
    final prefsRaw = map['preferences'];
    if (exportedAt == null || prefsRaw is! Map) {
      throw const BackupException('invalid', 'Backup file is incomplete.');
    }
    final prefs = <String, Object?>{};
    for (final entry in prefsRaw.entries) {
      final key = '${entry.key}';
      if (!BackupService.isAllowedKey(key) ||
          !BackupService.isSupportedValue(entry.value)) {
        throw const BackupException(
          'invalid',
          'Backup contains unsupported data.',
        );
      }
      prefs[key] = entry.value;
    }
    return TripsoBackup(
      exportedAt: exportedAt,
      firebaseUid: map['firebaseUid'] as String?,
      preferences: prefs,
      revision: map['revision'] is int ? map['revision'] as int : 0,
    );
  }
}

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  static const String driveFileName = 'tripso-backup-v1.json';
  static const String driveScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const String _webClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const String _lastDriveBackupKey = 'tripso_last_drive_backup_at';
  static const String _driveConnectedKey = 'tripso_drive_backup_connected';
  static const String _revisionKey = 'tripso_backup_revision';

  static const Set<String> _allowedKeys = <String>{
    'Pref',
    'tripso_data_saver',
    'tripso_locale',
    'tripso_notifications_enabled',
    'tripso_offline_data_saver',
    'tripso_passport_v1',
    'tripso_plan_snapshot',
    'tripso_recent_searches',
    'tripso_story_trails_v1',
    'tripso_theme_mode',
    'tripso_travel_journal_v1',
    'tripso_trip_checkins_v1',
    'tripso_trip_tools_v1',
  };

  bool _googleInitialized = false;

  static bool isAllowedKey(String key) =>
      _allowedKeys.contains(key) || key.startsWith('tripso_packing_');

  static bool isSupportedValue(Object? value) =>
      value is String ||
      value is bool ||
      value is int ||
      value is double ||
      (value is List && value.every((item) => item is String));

  bool get driveConfigured => _webClientId.isNotEmpty;
  bool get driveConnected =>
      CacheHelper.sharedPreferences.getBool(_driveConnectedKey) ?? false;
  DateTime? get lastDriveBackupAt => DateTime.tryParse(
    CacheHelper.sharedPreferences.getString(_lastDriveBackupKey) ?? '',
  );

  Future<TripsoBackup> createBackup({bool advanceRevision = true}) async {
    final prefs = CacheHelper.sharedPreferences;
    final values = <String, Object?>{};
    for (final key in prefs.getKeys()) {
      if (!isAllowedKey(key)) continue;
      final value = prefs.get(key);
      if (isSupportedValue(value)) values[key] = value;
    }
    var revision = prefs.getInt(_revisionKey) ?? 0;
    if (advanceRevision) {
      revision++;
      await prefs.setInt(_revisionKey, revision);
    }
    return TripsoBackup(
      exportedAt: DateTime.now().toUtc(),
      firebaseUid: prefs.getString('uId'),
      preferences: values,
      revision: revision,
    );
  }

  Future<File> exportToFile() async {
    final backup = await createBackup();
    final dir = await getApplicationDocumentsDirectory();
    final stamp = backup.exportedAt
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File('${dir.path}/tripso-backup-$stamp.json');
    await file.writeAsString(backup.encode(), flush: true);
    return file;
  }

  Future<void> shareBackupFile() async {
    final file = await exportToFile();
    await Share.shareXFiles(<XFile>[
      XFile(file.path, mimeType: 'application/json'),
    ], text: 'Tripso backup');
  }

  Future<TripsoBackup?> pickBackupFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    final bytes =
        picked.bytes ??
        (picked.path == null ? null : await File(picked.path!).readAsBytes());
    if (bytes == null || bytes.length > 5 * 1024 * 1024) {
      throw const BackupException('invalid', 'Backup file is too large.');
    }
    return TripsoBackup.decode(utf8.decode(bytes));
  }

  Future<void> restore(TripsoBackup backup) async {
    final prefs = CacheHelper.sharedPreferences;
    final previous = <String, Object?>{};
    for (final key in prefs.getKeys()) {
      if (isAllowedKey(key)) previous[key] = prefs.get(key);
    }
    try {
      for (final key in previous.keys) {
        await prefs.remove(key);
      }
      for (final entry in backup.preferences.entries) {
        await _write(prefs, entry.key, entry.value);
      }
      await prefs.setInt(_revisionKey, backup.revision);
    } catch (_) {
      for (final key in prefs.getKeys().where(isAllowedKey).toList()) {
        await prefs.remove(key);
      }
      for (final entry in previous.entries) {
        await _write(prefs, entry.key, entry.value);
      }
      rethrow;
    }
  }

  Future<void> _write(
    SharedPreferences prefs,
    String key,
    Object? value,
  ) async {
    if (value is String) await prefs.setString(key, value);
    if (value is bool) await prefs.setBool(key, value);
    if (value is int) await prefs.setInt(key, value);
    if (value is double) await prefs.setDouble(key, value);
    if (value is List) {
      await prefs.setStringList(
        key,
        value.map((item) => '$item').toList(growable: false),
      );
    }
  }

  Future<void> _initializeGoogle() async {
    if (!driveConfigured) {
      throw const BackupException(
        'drive_not_configured',
        'Google Drive backup is not configured for this build yet.',
      );
    }
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
    _googleInitialized = true;
  }

  Future<drive.DriveApi> _driveApi({required bool interactive}) async {
    await _initializeGoogle();
    final signIn = GoogleSignIn.instance;
    var account = await signIn.attemptLightweightAuthentication();
    if (account == null && interactive) {
      account = await signIn.authenticate();
    }
    if (account == null) {
      throw const BackupException(
        'drive_reconnect',
        'Reconnect Google Drive to continue.',
      );
    }
    var authorization = await account.authorizationClient
        .authorizationForScopes(const <String>[driveScope]);
    if (authorization == null && interactive) {
      authorization = await account.authorizationClient.authorizeScopes(
        const <String>[driveScope],
      );
    }
    if (authorization == null) {
      throw const BackupException(
        'drive_reconnect',
        'Reconnect Google Drive to continue.',
      );
    }
    await CacheHelper.sharedPreferences.setBool(_driveConnectedKey, true);
    return drive.DriveApi(
      authorization.authClient(scopes: const <String>[driveScope]),
    );
  }

  Future<List<drive.File>> _driveBackups(drive.DriveApi api) async {
    final result = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$driveFileName' and trashed = false",
      orderBy: 'modifiedTime desc',
      $fields: 'files(id,name,modifiedTime,appProperties)',
    );
    return result.files ?? const <drive.File>[];
  }

  Future<DateTime> backupToDrive({bool interactive = true}) async {
    final api = await _driveApi(interactive: interactive);
    final backup = await createBackup();
    final bytes = utf8.encode(backup.encode());
    final media = drive.Media(
      Stream<List<int>>.value(bytes),
      bytes.length,
      contentType: 'application/json',
    );
    final metadata = drive.File()
      ..name = driveFileName
      ..mimeType = 'application/json'
      ..appProperties = <String, String>{
        'schemaVersion': '${TripsoBackup.schemaVersion}',
        'revision': '${backup.revision}',
        if (backup.firebaseUid != null) 'firebaseUid': backup.firebaseUid!,
      };
    final existing = await _driveBackups(api);
    if (existing.isEmpty) {
      metadata.parents = const <String>['appDataFolder'];
      await api.files.create(metadata, uploadMedia: media);
    } else {
      await api.files.update(metadata, existing.first.id!, uploadMedia: media);
      for (final duplicate in existing.skip(1)) {
        if (duplicate.id != null) await api.files.delete(duplicate.id!);
      }
    }
    await CacheHelper.sharedPreferences.setString(
      _lastDriveBackupKey,
      backup.exportedAt.toIso8601String(),
    );
    return backup.exportedAt;
  }

  Future<TripsoBackup?> downloadDriveBackup() async {
    final api = await _driveApi(interactive: true);
    final existing = await _driveBackups(api);
    if (existing.isEmpty || existing.first.id == null) return null;
    final media =
        await api.files.get(
              existing.first.id!,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media;
    final bytes = await media.stream.fold<List<int>>(
      <int>[],
      (all, chunk) => all..addAll(chunk),
    );
    if (bytes.length > 5 * 1024 * 1024) {
      throw const BackupException('invalid', 'Drive backup is too large.');
    }
    return TripsoBackup.decode(utf8.decode(bytes));
  }

  Future<bool> backupToDriveInBackground() async {
    if (!driveConfigured || !driveConnected) return true;
    try {
      await backupToDrive(interactive: false);
      return true;
    } catch (error) {
      debugPrint('Tripso Drive background backup deferred: $error');
      return false;
    }
  }
}
