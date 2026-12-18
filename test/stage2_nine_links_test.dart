import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/analytics_service.dart';
import 'package:tripso/shared/services/catalogue_snapshot.dart';
import 'package:tripso/shared/services/push_service.dart';
import 'package:tripso/shared/services/silent_restore.dart';
import 'package:tripso/shared/services/speed_tools.dart';
import 'package:tripso/shared/services/transfer_jobs.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

class FakeAnalyticsSink implements AnalyticsSink {
  final List<(String, Map<String, Object>)> events = [];
  @override
  Future<void> log(String event, Map<String, Object> parameters) async =>
      events.add((event, parameters));
}

class FakePushGateway implements PushGateway {
  bool grant = true;
  final List<String> subscribed = [];
  final List<String> unsubscribed = [];
  bool tokenDeleted = false;
  @override
  Future<bool> requestPermission() async => grant;
  @override
  Future<String?> token() async => 'fake-token';
  @override
  Stream<String> get tokenRefreshes => const Stream.empty();
  @override
  Future<void> subscribe(String topic) async => subscribed.add(topic);
  @override
  Future<void> unsubscribe(String topic) async => unsubscribed.add(topic);
  @override
  Future<void> deleteToken() async => tokenDeleted = true;
}

class FakeRestoreGateway implements RestoreGateway {
  bool configured = true;
  bool signedIn = false;
  int created = 0;
  int cleared = 0;
  String? restoreUid = 'uid-restored';
  @override
  bool get isConfigured => configured;
  @override
  bool get isSignedIn => signedIn;
  @override
  Future<void> createRestoreCredential() async => created++;
  @override
  Future<String?> restoreSignIn() async => restoreUid;
  @override
  Future<void> clearRestoreCredential() async => cleared++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });

  group('analytics whitelist (no personal data)', () {
    test('unknown events and parameters are dropped', () async {
      final sink = FakeAnalyticsSink();
      final analytics = AnalyticsService(sink: sink);
      await analytics.log('totally_made_up', {'locale': 'ar'});
      await analytics.log('search', {
        'locale': 'ar',
        'query': 'my secret search text',
        'email': 'a@b.com',
        'result_bucket': '1_5',
      });
      expect(sink.events, hasLength(1));
      expect(sink.events.single.$2, {'locale': 'ar', 'result_bucket': '1_5'});
    });

    test('free-text / email shaped values are stripped', () {
      final clean = AnalyticsService.sanitize('city_open', {
        'locale': 'en',
        'city_id': 'Cairo',
        'source': 'user@example.com',
      });
      expect(clean, {'locale': 'en', 'city_id': 'Cairo'});
    });
  });

  group('push payload + topics', () {
    test('deep link payloads parse, junk is rejected', () {
      expect(
        PushPayload.parse({'link': 'tripso://city/Cairo', 'kind': 'update'})
            ?.target
            .cityId,
        'Cairo',
      );
      expect(PushPayload.parse({'link': 'https://evil.example/phish'}), isNull);
      expect(PushPayload.parse({'kind': 'update'}), isNull);
      expect(
        PushPayload.parse({'link': 'tripso://plans', 'kind': 'weird'})?.kind,
        'info',
      );
    });

    test('topics are per-locale', () {
      expect(pushTopicsForLocale('ar'), contains('tripso_update_ar'));
      expect(pushTopicsForLocale('en'), contains('tripso_occasion_en'));
    });

    test('denied permission is respected; sign-out cleans up', () async {
      final gateway = FakePushGateway()..grant = false;
      final push = PushService(gateway: gateway);
      expect(await push.requestInContext('ar'), PushPermissionState.denied);
      expect(gateway.subscribed, isEmpty);

      gateway.grant = true;
      expect(await push.requestInContext('ar'), PushPermissionState.granted);
      expect(gateway.subscribed, hasLength(3));
      await push.onLocaleChanged('en');
      expect(gateway.unsubscribed, contains('tripso_update_ar'));
      expect(gateway.subscribed, contains('tripso_update_en'));
      await push.onSignOut();
      expect(gateway.tokenDeleted, isTrue);
    });
  });

  group('silent zero-touch restore', () {
    test('created silently once after sign-in', () async {
      final gateway = FakeRestoreGateway();
      final restore = SilentRestore(gateway: gateway);
      expect(await restore.ensureCreatedAfterSignIn(), isTrue);
      expect(await restore.ensureCreatedAfterSignIn(), isTrue);
      expect(gateway.created, 1);
    });

    test('new phone: restored once, then already signed in', () async {
      final gateway = FakeRestoreGateway();
      String? restoredUid;
      final restore = SilentRestore(
        gateway: gateway,
        onRestored: (uid) async => restoredUid = uid,
      );
      expect(await restore.attemptOnFirstOpen(), SilentRestoreOutcome.restored);
      expect(restoredUid, 'uid-restored');
      expect(CacheHelper.getData(key: 'uId'), 'uid-restored');
      expect(
        await restore.attemptOnFirstOpen(),
        SilentRestoreOutcome.alreadySignedIn,
      );
    });

    test('guest without credential continues; attempt not repeated', () async {
      final gateway = FakeRestoreGateway()..restoreUid = null;
      final restore = SilentRestore(gateway: gateway);
      expect(await restore.attemptOnFirstOpen(), SilentRestoreOutcome.failed);
      expect(
        await restore.attemptOnFirstOpen(),
        SilentRestoreOutcome.notAvailable,
      );
    });

    test('sign-out clears credential and flags', () async {
      final gateway = FakeRestoreGateway();
      final restore = SilentRestore(gateway: gateway);
      await restore.ensureCreatedAfterSignIn();
      await restore.clearOnSignOut();
      expect(gateway.cleared, 1);
      expect(
        CacheHelper.getData(key: 'tripso_restore_credential_created'),
        isNull,
      );
    });
  });

  group('speed tools', () {
    test('retry with backoff succeeds after transient failures', () async {
      var attempts = 0;
      final backoff = RetryBackoff(sleep: (_) async {});
      final result = await backoff.run(() async {
        attempts++;
        if (attempts < 3) throw StateError('transient');
        return 'ok';
      });
      expect(result, 'ok');
      expect(attempts, 3);
    });

    test('non-transient errors are not retried', () async {
      var attempts = 0;
      final backoff = RetryBackoff(sleep: (_) async {});
      await expectLater(
        backoff.run(() async {
          attempts++;
          throw ArgumentError('bad');
        }, isTransient: (e) => e is StateError),
        throwsArgumentError,
      );
      expect(attempts, 1);
    });

    test('paginator bounds visible items', () {
      final paginator = Paginator(List.generate(45, (i) => i), pageSize: 20);
      expect(paginator.visible, hasLength(20));
      expect(paginator.hasMore, isTrue);
      paginator.loadMore();
      paginator.loadMore();
      expect(paginator.visible, hasLength(45));
      expect(paginator.hasMore, isFalse);
    });

    test('latest request guard drops stale work', () {
      final guard = LatestRequest();
      final first = guard.begin();
      final second = guard.begin();
      expect(guard.isCurrent(first), isFalse);
      expect(guard.isCurrent(second), isTrue);
    });
  });

  group('transfer jobs survive kill', () {
    test(
      'running job left by killed process is interrupted + retryable',
      () async {
        await TransferJobs.instance.upsert(
          const TransferJob(
            id: 'backup-1',
            kind: TransferKind.driveBackup,
            status: TransferStatus.running,
            percent: 40,
            updatedAtMs: 1,
          ),
        );
        expect(TransferJobs.instance.interrupted(), hasLength(1));
        final result = await TransferJobs.instance.runWithRetry(
          'backup-1',
          () async => 'done',
          backoff: RetryBackoff(sleep: (_) async {}),
        );
        expect(result, 'done');
        expect(TransferJobs.instance.load().single.status, TransferStatus.done);
        expect(TransferJobs.instance.load().single.percent, 100);
      },
    );
  });

  group('static catalogue snapshot', () {
    test('parse + version pick', () async {
      final snapshot = CatalogueSnapshot.parse(
        '{"version":2,"cities":[{"name":"Cairo","cId":"Cairo"}]}',
      );
      expect(snapshot?.version, 2);
      expect(snapshot?.cities.single['name'], 'Cairo');
      expect(CatalogueSnapshot.parse('junk'), isNull);
      await CatalogueSnapshot.cacheSnapshot(snapshot!);
      expect(CatalogueSnapshot.loadCached()?.version, 2);
    });
  });

  group('45 build-time duotone icons render', () {
    test('every icon has a unique asset path', () {
      final paths = TripsoIconName.values.map((i) => i.assetPath).toSet();
      expect(TripsoIconName.values, hasLength(45));
      expect(paths, hasLength(45));
    });

    for (final brightness in [Brightness.light, Brightness.dark]) {
      for (final size in [19.0, 24.0, 32.0]) {
        testWidgets('all icons at $size $brightness', (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Scaffold(
                body: Wrap(
                  children: [
                    for (final icon in TripsoIconName.values)
                      TripsoIcon(icon, size: size),
                    const TripsoIcon(
                      TripsoIconName.compass,
                      size: 26,
                      desaturated: true,
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();
          expect(find.byType(TripsoIcon), findsNWidgets(46));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
