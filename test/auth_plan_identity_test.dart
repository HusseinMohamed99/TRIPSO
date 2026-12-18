// Firestore marks query interfaces sealed; private test fakes intentionally
// implement these SDK boundaries to exercise real Future/Stream error handling.
// ignore_for_file: subtype_of_sealed_class

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/auth_identity.dart';

class _Snapshot implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Store implements FirebaseFirestore {
  final paths = <String>[];
  final reads = <String>[];
  final events =
      StreamController<QuerySnapshot<Map<String, dynamic>>>.broadcast();
  Object? error;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    paths.add(path);
    return _Collection(this, path);
  }

  Future<QuerySnapshot<Map<String, dynamic>>> read(String path) async {
    reads.add(path);
    if (error != null) throw error!;
    return _Snapshot();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Query implements Query<Map<String, dynamic>> {
  const _Query(this.store, this.path);
  final _Store store;
  final String path;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #where) return this;
    if (invocation.memberName == #get) return store.read(path);
    if (invocation.memberName == #snapshots) return store.events.stream;
    return super.noSuchMethod(invocation);
  }
}

class _Collection extends _Query
    implements CollectionReference<Map<String, dynamic>> {
  const _Collection(super.store, super.path);
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    if (path == null || path.isEmpty) {
      throw StateError('A real owner UID is required');
    }
    return _Document(store, '${this.path}/$path');
  }
}

class _Document implements DocumentReference<Map<String, dynamic>> {
  const _Document(this.store, this.path);
  final _Store store;
  @override
  final String path;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Collection(store, '${this.path}/$path');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    uId = null;
  });
  tearDown(() => uId = null);

  test(
    'Auth user with missing cached UID restores global identity and cache',
    () async {
      await reconcileAuthIdentity(authenticatedUid: () => 'auth-user');
      expect(uId, 'auth-user');
      expect(CacheHelper.getData(key: 'uId'), 'auth-user');
    },
  );

  test('Auth user replaces a different cached account', () async {
    await CacheHelper.saveData(key: 'uId', value: 'stale-user');
    await reconcileAuthIdentity(authenticatedUid: () => 'auth-user');
    expect(uId, 'auth-user');
    expect(CacheHelper.getData(key: 'uId'), 'auth-user');
  });

  test('No Auth user clears stale cached and global UID', () async {
    await CacheHelper.saveData(key: 'uId', value: 'stale-user');
    uId = 'stale-user';
    await reconcileAuthIdentity(authenticatedUid: () => null);
    expect(uId, isNull);
    expect(CacheHelper.getData(key: 'uId'), isNull);
  });

  for (final uid in [null, '', '  ']) {
    test(
      'Plan loads with UID $uid are empty without any Firestore access',
      () async {
        final store = _Store();
        final container = ProviderContainer(
          overrides: [
            tripsoProvider.overrideWith(() => TripsoNotifier(firestore: store)),
          ],
        );
        addTearDown(container.dispose);
        final tripso = container.read(tripsoProvider.notifier);
        addTearDown(store.events.close);
        uId = uid;
        tripso.plansError = 'previous account error';
        await tripso.getMyAllPlan('Luxor', uid, 1);
        await tripso.loadAllPlanDays();
        expect(
          container.read(tripsoProvider),
          isA<LoadAllPlanDaysSuccessState>(),
        );
        expect(tripso.allPlan, isEmpty);
        // Guest plans load from device storage: 7 empty days when the
        // guest has planned nothing, still zero Firestore access.
        expect(tripso.allDaysPlans.length, 7);
        expect(
          tripso.allDaysPlans.values.every((plans) => plans.isEmpty),
          isTrue,
        );
        expect(tripso.currentTripStartDate, isNull);
        expect(tripso.plansError, isNull);
        expect(store.paths, isEmpty);
        expect(store.reads, isEmpty);
      },
    );
  }

  test('Plan get permission denial is an error state and Retry uses the same owner paths', () async {
    final store = _Store()
      ..error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    final container = ProviderContainer(
      overrides: [
        tripsoProvider.overrideWith(() => TripsoNotifier(firestore: store)),
      ],
    );
    addTearDown(container.dispose);
    final tripso = container.read(tripsoProvider.notifier);
    addTearDown(store.events.close);
    uId = 'auth-user';
    await tripso.loadAllPlanDays();
    expect(container.read(tripsoProvider), isA<LoadAllPlanDaysErrorState>());
    expect(tripso.plansError, contains('permission-denied'));
    expect(tripso.plansLoading, isFalse);
    expect(store.reads, ['customizePlan/auth-user/Day1']);
    store.error = null;
    await tripso.retryPlanLoading();
    expect(container.read(tripsoProvider), isA<LoadAllPlanDaysSuccessState>());
    expect(tripso.plansError, isNull);
    expect(store.reads.skip(1), [
      for (var day = 1; day <= 7; day++) 'customizePlan/auth-user/Day$day',
    ]);
  });

  test('Plan snapshot permission denial is handled instead of escaping the listener', () async {
    final store = _Store();
    final container = ProviderContainer(
      overrides: [
        tripsoProvider.overrideWith(() => TripsoNotifier(firestore: store)),
      ],
    );
    addTearDown(container.dispose);
    final tripso = container.read(tripsoProvider.notifier);
    addTearDown(store.events.close);
    uId = 'auth-user';
    await tripso.getMyAllPlan('Luxor', uId, 1);
    store.events.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(container.read(tripsoProvider), isA<LoadAllPlanDaysErrorState>());
    expect(tripso.plansError, contains('permission-denied'));
    expect(tripso.allPlan, isEmpty);
  });

  test('Signed-out wishlist never accesses Firestore', () async {
    final store = _Store();
    final container = ProviderContainer(
      overrides: [
        tripsoProvider.overrideWith(
          () => TripsoNotifier(firestore: store, authenticatedUid: () => null),
        ),
      ],
    );
    addTearDown(container.dispose);
    final tripso = container.read(tripsoProvider.notifier);
    addTearDown(store.events.close);
    tripso.getWishListData('Luxor', null);
    await Future<void>.delayed(Duration.zero);
    expect(store.paths, isEmpty);
    expect(container.read(tripsoProvider), isA<GetWishListSuccessState>());
  });

  test(
    'Wishlist snapshot permission denial becomes a retryable error state',
    () async {
      final store = _Store();
      final container = ProviderContainer(
        overrides: [
          tripsoProvider.overrideWith(
            () => TripsoNotifier(
              firestore: store,
              authenticatedUid: () => 'auth-user',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final tripso = container.read(tripsoProvider.notifier);
      addTearDown(store.events.close);
      tripso.getWishListData('Luxor', 'stale-cache');
      await Future<void>.delayed(Duration.zero);
      store.events.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(tripsoProvider), isA<GetWishListErrorState>());
      expect(tripso.wishListError, contains('permission-denied'));
      tripso.getWishListData('Luxor', 'auth-user');
      await Future<void>.delayed(Duration.zero);
      store.events.add(_Snapshot());
      await Future<void>.delayed(Duration.zero);
      expect(container.read(tripsoProvider), isA<GetWishListSuccessState>());
      expect(tripso.wishListError, isNull);
    },
  );
}
