import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory photosDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tripso_backup_test');
    photosDir = Directory('${tempDir.path}/journal_photos');
    await photosDir.create(recursive: true);
    // Two journal photos with known bytes.
    await File('${photosDir.path}/a.jpg').writeAsBytes([1, 2, 3, 4, 5]);
    await File('${photosDir.path}/b.jpg')
        .writeAsBytes(List<int>.generate(256, (i) => i));
    final journal = jsonEncode([
      {
        'id': 'j1',
        'title': 'Cairo day',
        'body': 'Pyramids',
        'city': 'Giza',
        'date': '2026-12-01T00:00:00.000',
        'photoPaths': ['${photosDir.path}/a.jpg', '${photosDir.path}/b.jpg'],
      },
    ]);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'uId': 'user-1',
      'tripso_passport_v1': '{"visitedCities":["Cairo"],"memories":["x"]}',
      'tripso_travel_journal_v1': journal,
      'tripso_guest_plans_v1': '[]',
    });
    await CacheHelper.init();
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('المذكرات بصورها والجواز يرجعوا زي ما كانوا على موبايل جديد', () async {
    final backup = await BackupService.instance.createBackup(
      journalPhotosDir: photosDir,
    );
    expect(backup.journalPhotos.length, 2);
    expect(backup.skippedJournalPhotos, 0);

    // Simulate a new phone: wipe prefs + photo files, restore elsewhere.
    final newPhotos = Directory('${tempDir.path}/new_phone/journal_photos');
    await CacheHelper.sharedPreferences.clear();
    await photosDir.delete(recursive: true);

    final decoded = TripsoBackup.decode(backup.encode());
    await BackupService.instance.restore(decoded, journalPhotosDir: newPhotos);

    // Passport stamps back, byte-identical.
    expect(
      CacheHelper.sharedPreferences.getString('tripso_passport_v1'),
      '{"visitedCities":["Cairo"],"memories":["x"]}',
    );
    // Journal text back; photo paths rewritten to the new device.
    final journal = jsonDecode(
      CacheHelper.sharedPreferences.getString('tripso_travel_journal_v1')!,
    ) as List;
    final entry = journal.single as Map;
    expect(entry['title'], 'Cairo day');
    final paths = (entry['photoPaths'] as List).cast<String>();
    expect(paths.length, 2);
    expect(paths.first, startsWith(newPhotos.path));
    // Photo bytes identical.
    expect(await File(paths[0]).readAsBytes(), [1, 2, 3, 4, 5]);
    expect(
      await File(paths[1]).readAsBytes(),
      List<int>.generate(256, (i) => i),
    );
  });

  test('oversize/missing photos are skipped and counted, not silent', () async {
    final journal = jsonEncode([
      {
        'id': 'j1',
        'title': 'Big',
        'body': '',
        'city': '',
        'date': '2026-12-01T00:00:00.000',
        'photoPaths': ['${photosDir.path}/missing.jpg'],
      },
    ]);
    await CacheHelper.sharedPreferences.setString(
      'tripso_travel_journal_v1',
      journal,
    );
    final backup = await BackupService.instance.createBackup(
      journalPhotosDir: photosDir,
    );
    expect(backup.journalPhotos, isEmpty);
    expect(backup.skippedJournalPhotos, 1);
  });

  test('v1 backups (preferences only) still decode and restore', () async {
    final decoded = TripsoBackup.decode(
      '{"app":"com.hsmsoftware.tripso","schemaVersion":1,'
      '"exportedAt":"2026-12-15T00:00:00Z","revision":3,'
      '"preferences":{"tripso_passport_v1":"{\\"visitedCities\\":[\\"Luxor\\"]}"}}',
    );
    expect(decoded.journalPhotos, isEmpty);
    await BackupService.instance.restore(decoded);
    expect(
      CacheHelper.sharedPreferences.getString('tripso_passport_v1'),
      contains('Luxor'),
    );
  });

  test('path-traversal photo names are rejected on decode', () {
    expect(
      () => TripsoBackup.decode(
        '{"app":"com.hsmsoftware.tripso","schemaVersion":2,'
        '"exportedAt":"2026-12-15T00:00:00Z","revision":1,'
        '"preferences":{},'
        '"journalPhotos":[{"entryId":"j1","fileName":"../evil.jpg","base64":"AA=="}]}',
      ),
      throwsA(isA<BackupException>()),
    );
  });
}
