import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'uId': 'user-1',
      'tripso_passport_v1': '{"stamps":["Cairo"]}',
      'tripso_recent_searches': <String>['Cairo'],
      'tripso_packing_Cairo': '[{"name":"Passport","done":true}]',
      'secret_token': 'must-not-export',
    });
    await CacheHelper.init();
  });

  test('أصدّر نسخة احتياطية كملف وأستوردها فترجع بياناتي', () async {
    final backup = await BackupService.instance.createBackup();
    final decoded = TripsoBackup.decode(backup.encode());

    expect(decoded.firebaseUid, 'user-1');
    expect(decoded.preferences['tripso_passport_v1'], contains('Cairo'));
    expect(decoded.preferences, isNot(contains('secret_token')));
    expect(decoded.preferences, isNot(contains('uId')));

    await CacheHelper.sharedPreferences.setString(
      'tripso_passport_v1',
      '{"stamps":[]}',
    );
    await BackupService.instance.restore(decoded);
    expect(
      CacheHelper.sharedPreferences.getString('tripso_passport_v1'),
      contains('Cairo'),
    );
    expect(
      CacheHelper.sharedPreferences.getStringList('tripso_recent_searches'),
      <String>['Cairo'],
    );
  });

  test('أرفض ملف نسخة تالف من غير ما تضيع بياناتي', () async {
    expect(
      () => TripsoBackup.decode('{"app":"other","schemaVersion":1}'),
      throwsA(isA<BackupException>()),
    );
    expect(
      CacheHelper.sharedPreferences.getString('tripso_passport_v1'),
      contains('Cairo'),
    );
  });

  test('أرفض نسخة فيها مفتاح غير مسموح', () {
    expect(
      () => TripsoBackup.decode(
        '{"app":"com.hsmsoftware.tripso","schemaVersion":1,'
        '"exportedAt":"2026-12-15T00:00:00Z","revision":1,'
        '"preferences":{"uId":"attacker"}}',
      ),
      throwsA(isA<BackupException>()),
    );
  });
}
