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

/// One journal photo carried inside the backup file (base64), so
/// memories survive a phone change — before schema v2 only the
/// device-local file paths were backed up, which pointed nowhere on
/// a new phone.
class BackupJournalPhoto {
  const BackupJournalPhoto({
    required this.entryId,
    required this.fileName,
    required this.base64,
  });

  final String entryId;

  /// Basename only (no directories) — validated on decode/restore.
  final String fileName;
  final String base64;

  Map<String, Object?> toJson() => <String, Object?>{
    'entryId': entryId,
    'fileName': fileName,
    'base64': base64,
  };

  static BackupJournalPhoto? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final entryId = raw['entryId'];
    final fileName = raw['fileName'];
    final base64 = raw['base64'];
    if (entryId is! String || fileName is! String || base64 is! String) {
      return null;
    }
    if (entryId.isEmpty ||
        fileName.isEmpty ||
        fileName.contains('/') ||
        fileName.contains('\\') ||
        fileName.contains('..')) {
      return null;
    }
    return BackupJournalPhoto(
      entryId: entryId,
      fileName: fileName,
      base64: base64,
    );
  }
}

class TripsoBackup {
  const TripsoBackup({
    required this.exportedAt,
    required this.firebaseUid,
    required this.preferences,
    required this.revision,
    this.journalPhotos = const <BackupJournalPhoto>[],
    this.skippedJournalPhotos = 0,
  });

  /// v1: preferences only. v2: + journal photo files (base64).
  /// Decode accepts both; encode always writes v2.
  static const int schemaVersion = 2;
  static const String appId = 'com.hsmsoftware.tripso';

  final DateTime exportedAt;
  final String? firebaseUid;
  final Map<String, Object?> preferences;
  final int revision;
  final List<BackupJournalPhoto> journalPhotos;

  /// Photos left out for size/readability — surfaced honestly in UI.
  final int skippedJournalPhotos;

  int get itemCount => preferences.length + journalPhotos.length;

  Map<String, Object?> toJson() => <String, Object?>{
    'app': appId,
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'firebaseUid': firebaseUid,
    'revision': revision,
    'preferences': preferences,
    'journalPhotos': journalPhotos.map((p) => p.toJson()).toList(),
    'skippedJournalPhotos': skippedJournalPhotos,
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
    if (map['app'] != appId ||
        (map['schemaVersion'] != 1 && map['schemaVersion'] != schemaVersion)) {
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
    final photosRaw = map['journalPhotos'];
    final photos = <BackupJournalPhoto>[];
    if (photosRaw != null) {
      if (photosRaw is! List) {
        throw const BackupException(
          'invalid',
          'Backup contains unsupported data.',
        );
      }
      for (final raw in photosRaw) {
        final photo = BackupJournalPhoto.fromJson(raw);
        if (photo == null) {
          throw const BackupException(
            'invalid',
            'Backup contains unsupported data.',
          );
        }
        photos.add(photo);
      }
    }
    return TripsoBackup(
      exportedAt: exportedAt,
      firebaseUid: map['firebaseUid'] as String?,
      preferences: prefs,
      revision: map['revision'] is int ? map['revision'] as int : 0,
      journalPhotos: photos,
      skippedJournalPhotos: map['skippedJournalPhotos'] is int
          ? map['skippedJournalPhotos'] as int
          : 0,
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
    'tripso_guest_plans_v1',
    'tripso_guest_wishlist_v1',
    'tripso_travel_journal_v1',
    'tripso_trip_checkins_v1',
    'tripso_trip_tools_v1',
  };

  /// Journal-photo size sanity: a single huge photo or an unbounded
  /// total must not produce an unshareable backup file. Oversize
  /// photos are skipped and counted, never silently dropped.
  static const int maxJournalPhotoBytes = 3 * 1024 * 1024;
  static const int maxJournalPhotosTotalBytes = 10 * 1024 * 1024;
  static const int maxBackupFileBytes = 20 * 1024 * 1024;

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

  Future<TripsoBackup> createBackup({
    bool advanceRevision = true,
    Directory? journalPhotosDir,
  }) async {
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
    final photos = await _collectJournalPhotos(
      values['tripso_travel_journal_v1'] as String?,
      journalPhotosDir: journalPhotosDir,
    );
    return TripsoBackup(
      exportedAt: DateTime.now().toUtc(),
      firebaseUid: prefs.getString('uId'),
      preferences: values,
      revision: revision,
      journalPhotos: photos.$1,
      skippedJournalPhotos: photos.$2,
    );
  }

  /// Reads journal photo files referenced by the journal JSON.
  /// Returns (included, skippedCount).
  Future<(List<BackupJournalPhoto>, int)> _collectJournalPhotos(
    String? journalJson, {
    Directory? journalPhotosDir,
  }) async {
    if (journalJson == null || journalJson.isEmpty) {
      return (const <BackupJournalPhoto>[], 0);
    }
    Object? decoded;
    try {
      decoded = jsonDecode(journalJson);
    } catch (_) {
      return (const <BackupJournalPhoto>[], 0);
    }
    if (decoded is! List) return (const <BackupJournalPhoto>[], 0);
    final photos = <BackupJournalPhoto>[];
    var skipped = 0;
    var total = 0;
    for (final raw in decoded) {
      if (raw is! Map) continue;
      final entryId = '${raw['id'] ?? ''}';
      final paths = raw['photoPaths'];
      if (entryId.isEmpty || paths is! List) continue;
      for (final path in paths.whereType<String>()) {
        try {
          final file = journalPhotosDir == null
              ? File(path)
              : File('${journalPhotosDir.path}/${path.split('/').last}');
          final bytes = await file.readAsBytes();
          if (bytes.length > maxJournalPhotoBytes ||
              total + bytes.length > maxJournalPhotosTotalBytes) {
            skipped++;
            continue;
          }
          total += bytes.length;
          photos.add(
            BackupJournalPhoto(
              entryId: entryId,
              fileName: path.split('/').last,
              base64: base64Encode(bytes),
            ),
          );
        } catch (_) {
          skipped++;
        }
      }
    }
    return (photos, skipped);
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
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/json')],
        text: 'Tripso backup',
      ),
    );
  }

  Future<TripsoBackup?> pickBackupFile() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    if (bytes.length > maxBackupFileBytes) {
      throw const BackupException('invalid', 'Backup file is too large.');
    }
    return TripsoBackup.decode(utf8.decode(bytes));
  }

  Future<void> restore(
    TripsoBackup backup, {
    Directory? journalPhotosDir,
  }) async {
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
      await _restoreJournalPhotos(backup, journalPhotosDir: journalPhotosDir);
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

  /// Writes backed-up journal photos into the journal photos folder
  /// and rewrites the journal JSON paths to this device's locations.
  /// Entries whose photo was skipped keep their text; the dangling
  /// path is dropped rather than pointing at a missing file.
  Future<void> _restoreJournalPhotos(
    TripsoBackup backup, {
    Directory? journalPhotosDir,
  }) async {
    if (backup.journalPhotos.isEmpty) return;
    final prefs = CacheHelper.sharedPreferences;
    final journalJson = prefs.getString('tripso_travel_journal_v1');
    if (journalJson == null || journalJson.isEmpty) return;
    final dir =
        journalPhotosDir ??
        Directory(
          '${(await getApplicationDocumentsDirectory()).path}/journal_photos',
        );
    if (!await dir.exists()) await dir.create(recursive: true);
    final restoredByEntry = <String, List<String>>{};
    for (final photo in backup.journalPhotos) {
      try {
        final bytes = base64Decode(photo.base64);
        if (bytes.length > maxJournalPhotoBytes) continue;
        final file = File('${dir.path}/${photo.fileName}');
        await file.writeAsBytes(bytes, flush: true);
        restoredByEntry.putIfAbsent(photo.entryId, () => []).add(file.path);
      } catch (_) {
        // One bad photo must not fail the whole restore.
      }
    }
    Object? decoded;
    try {
      decoded = jsonDecode(journalJson);
    } catch (_) {
      return;
    }
    if (decoded is! List) return;
    final entries = <Object?>[];
    for (final raw in decoded) {
      if (raw is Map) {
        final entry = Map<String, Object?>.from(raw);
        final restored = restoredByEntry['${entry['id'] ?? ''}'];
        if (restored != null) entry['photoPaths'] = restored;
        entries.add(entry);
      } else {
        entries.add(raw);
      }
    }
    await prefs.setString('tripso_travel_journal_v1', jsonEncode(entries));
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
    final media = await api.files.get(
      existing.first.id!,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;
    final bytes = await media.stream.fold<List<int>>(
      <int>[],
      (all, chunk) => all..addAll(chunk),
    );
    if (bytes.length > maxBackupFileBytes) {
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
