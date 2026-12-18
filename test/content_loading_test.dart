// SDK query interfaces are intentionally faked at the Firestore boundary.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/shared/styles/theme.dart';

import 'support/widget_fonts.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/services/content_quality.dart';
import 'package:tripso/shared/services/verified_image_failures.dart';

Map<String, dynamic> city() => {
  'cId': 'Luxor',
  'name': 'Luxor',
  'history': 'A city on the Nile.',
  'country': 'Egypt',
  'image': 'https://photos.example/luxor.jpg',
  'isPopular': true,
};
Map<String, dynamic> place() => {
  'pId': 'Karnak Temple',
  'name': 'Karnak Temple',
  'history': 'Temple complex in Luxor.',
  'location': 'Luxor',
  'address': 'Luxor, Egypt',
  'tickets': '600 EGP',
  'rate': '4.8',
  'image': 'https://photos.example/karnak.jpg',
  'isPopular': true,
  'category': 'History',
  'timeOfDay': List.filled(7, '06:00 - 17:30'),
};
Map<String, dynamic> saved(String prefix) => {
  'uId': 'owner',
  '${prefix}CityID': 'Luxor',
  '${prefix}Id': 'Karnak Temple',
  for (final entry in place().entries.where(
    (e) => e.key != 'category' && e.key != 'pId',
  ))
    '$prefix${entry.key[0].toUpperCase()}${entry.key.substring(1)}':
        entry.value,
  'indexOfDays': 1,
  'dateTime': DateTime(2026, 12, 10).millisecondsSinceEpoch,
  'planAdded': true,
  'isWishList': true,
};

class Store implements FirebaseFirestore {
  String? failure;
  final lists = <String, List<Map<String, dynamic>>>{};
  final documents = <String, Map<String, dynamic>>{};
  final events =
      StreamController<QuerySnapshot<Map<String, dynamic>>>.broadcast();
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      Collection(this, path);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Snapshot implements QuerySnapshot<Map<String, dynamic>> {
  Snapshot(List<Map<String, dynamic>> records)
    : docs = [
        for (var i = 0; i < records.length; i++)
          QueryDocument(records[i], records[i]['cId'] as String? ?? '$i'),
      ];
  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class QueryDocument implements QueryDocumentSnapshot<Map<String, dynamic>> {
  const QueryDocument(this.value, this.id);
  final Map<String, dynamic> value;
  @override
  final String id;
  @override
  Map<String, dynamic> data() => value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class QueryFake implements Query<Map<String, dynamic>> {
  const QueryFake(this.store, this.path);
  final Store store;
  final String path;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #where) {
      return this;
    }
    if (invocation.memberName == #get) {
      if (store.failure != null) {
        return Future<QuerySnapshot<Map<String, dynamic>>>.error(
          FirebaseException(plugin: 'cloud_firestore', code: store.failure!),
        );
      }
      return Future<QuerySnapshot<Map<String, dynamic>>>.value(
        Snapshot(store.lists[path] ?? []),
      );
    }
    if (invocation.memberName == #snapshots) {
      return store.events.stream;
    }
    return super.noSuchMethod(invocation);
  }
}

class Collection extends QueryFake
    implements CollectionReference<Map<String, dynamic>> {
  const Collection(super.store, super.path);
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      Document(store, '${this.path}/$path');
}

class Document implements DocumentReference<Map<String, dynamic>> {
  const Document(this.store, this.path);
  final Store store;
  @override
  final String path;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      Collection(store, '${this.path}/$path');
  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async => DocumentData(store.documents[path]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DocumentData implements DocumentSnapshot<Map<String, dynamic>> {
  const DocumentData(this.value);
  final Map<String, dynamic>? value;
  @override
  Map<String, dynamic>? data() => value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Attaches a [TripsoNotifier] to a container (a notifier can only
/// publish state once attached) with the fake store injected.
({ProviderContainer container, TripsoNotifier tripso}) harness(
  Store store, {
  ContentFilter? contentFilter,
}) {
  final container = ProviderContainer(
    overrides: [
      tripsoProvider.overrideWith(
        () => TripsoNotifier(
          firestore: store,
          authenticatedUid: () => 'owner',
          contentFilter:
              contentFilter ??
              ContentFilter(
                imageAvailable: (url) async => !url.endsWith('dead.jpg'),
              ),
        ),
      ),
    ],
  );
  return (
    container: container,
    tripso: container.read(tripsoProvider.notifier),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('catalogue search', () {
    setUpWidgetFonts();
    testWidgets(
      'backend denial shows retry, not no matches, and retry recovers',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({});
        final store = Store()..failure = 'permission-denied';
        final h = harness(store);
        addTearDown(h.container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: h.container,
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                theme: ThemeApp.lightTheme,
                home: const SearchScreen(),
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'Cairo');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        expect(
          find.text('Could not load places. Please try again.'),
          findsOneWidget,
        );
        expect(find.textContaining('No places found'), findsNothing);
        store.failure = null;
        await tester.tap(find.text('Retry'));
        await tester.pump();
        await tester.pump();
        expect(h.tripso.searchFailed, isFalse);
        expect(find.textContaining('No places found'), findsOneWidget);
      },
    );
    test('fresh Arabic and English search read public city places without a prior visit', () async {
      final store = Store();
      store.lists['cities'] = [
        {...city(), 'cId': 'Cairo', 'name': 'Cairo'},
      ];
      store.lists['cities/Cairo/places'] = [
        {...place(), 'name': 'Tower', 'address': 'Egypt', 'location': 'Egypt'},
      ];
      final h = harness(store);
      addTearDown(h.container.dispose);
      for (final query in ['القاهرة', 'Cairo', 'Tower']) {
        await h.tripso.searchPlaces(query: query);
        expect(h.tripso.searchResults.single.name, 'Tower');
        expect(h.tripso.searchCities[h.tripso.searchResults.single], 'Cairo');
      }
    });
    test('only an offline failure with loaded places can fall back', () async {
      final store = Store()..failure = 'unavailable';
      final h = harness(store);
      addTearDown(h.container.dispose);
      final c = h.tripso;
      await c.searchPlaces(query: 'Karnak');
      expect(c.searchFailed, isTrue);
      c.getDataPlaces('Luxor');
      store.events.add(Snapshot([place()]));
      await Future<void>.delayed(Duration.zero);
      await c.searchPlaces(query: 'Karnak');
      expect(c.searchOffline, isTrue);
      expect(c.searchResults.single.name, 'Karnak Temple');
      store.failure = 'permission-denied';
      await c.searchPlaces(query: 'Karnak');
      expect(c.searchFailed, isTrue);
      expect(c.searchResults, isEmpty);
      await store.events.close();
    });
  });
  tearDown(() => uId = null);
  test('city admission and displayed ID/count lists exclude incomplete and dead photos', () async {
    final store = Store();
    store.lists['cities'] = [
      city(),
      {...city(), 'cId': 'bad', 'name': ' '},
      {...city(), 'cId': 'dead', 'image': 'https://photos.example/dead.jpg'},
    ];
    final (:container, tripso: c) = harness(store);
    await c.getCityData();
    expect(c.city.map((e) => e.name), [
      'Luxor',
      'Sharm El Sheikh',
      'Dahab',
      'Marsa Alam',
      'Fayoum',
      'El Gouna',
    ]);
    expect(c.cId, [
      'Luxor',
      'Sharm El Sheikh',
      'Dahab',
      'Marsa Alam',
      'Fayoum',
      'El Gouna',
    ]);
    expect(c.city.length, c.cId.length);
    container.dispose();
    await store.events.close();
  });
  test('places stream filters malformed data before model parsing and picker/search consumption', () async {
    final store = Store();
    final (:container, tripso: actual) = harness(store);
    actual.getDataPlaces('Luxor');
    store.events.add(
      Snapshot([
        place(),
        {...place(), 'name': null},
        {
          ...place(),
          'pId': 'short-hours',
          'name': 'Luxor Temple',
          'timeOfDay': ['Closed'],
        },
        {...place(), 'image': 'https://photos.example/dead.jpg'},
      ]),
    );
    await Future<void>.delayed(Duration.zero);
    expect(actual.place.map((p) => p.name), ['Karnak Temple', 'Luxor Temple']);
    expect(actual.place.last.timeOfDay, ['Closed']);
    expect(actual.pId.length, 2);
    await actual.searchPlaces(query: 'Karnak');
    expect(actual.searchResults.length, 1);
    container.dispose();
    await store.events.close();
  });
  test('filtered public place leaves saved plan entry and stored ticket totals intact', () async {
    uId = 'owner';
    final store = Store();
    store.documents['cities/Luxor'] = city();
    store.documents['cities/Luxor/places/Karnak Temple'] = {
      ...place(),
      'image': '',
    };
    store.lists['customizePlan/owner/Day1'] = [saved('plan')];
    final (:container, tripso: c) = harness(store);
    await c.loadAllPlanDays();
    final entries = c.allDaysPlans[1]!;
    expect(entries.length, 1);
    expect(entries.single.planName, 'Karnak Temple');
    expect(entries.single.planTickets, '600 EGP');
    expect(entries.single.unavailableReason, 'Place unavailable');
    expect(
      entries.single.toFireStore().containsKey('unavailableReason'),
      isFalse,
    );
    expect(c.plansError, isNull);
    container.dispose();
    await store.events.close();
  });
  test('missing optional rating keeps a Keepsakes entry available without a rating', () async {
    final store = Store();
    store.documents['cities/Luxor'] = city();
    store.documents['cities/Luxor/places/Karnak Temple'] = place();
    final (:container, tripso: c) = harness(store);
    c.getWishListData('Luxor', 'owner');
    await Future<void>.delayed(Duration.zero);
    final data = saved('wishList')..remove('wishListRate');
    store.events.add(Snapshot([data]));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.wishList.length, 1);
    expect(c.wishList.single.wishListName, 'Karnak Temple');
    expect(c.wishList.single.unavailableReason, isNull);
    expect(c.wishList.single.wishListRate, isEmpty);
    expect(
      c.wishList.single.toFireStore().containsKey('unavailableReason'),
      isFalse,
    );
    expect(c.wishListError, isNull);
    container.dispose();
    await store.events.close();
  });
  test(
    'audited non-image photos never reach picker or search during rate limits',
    () async {
      final store = Store();
      final (:container, tripso: actual) = harness(
        store,
        contentFilter: ContentFilter(
          imageAvailable: ImageAvailability(
            cachedImageAvailable: (_) async => false,
          ).check,
        ),
      );
      actual.getDataPlaces('Luxor');
      store.events.add(
        Snapshot([
          {
            ...place(),
            'image': verifiedUnavailableImageUrls.firstWhere(
              (url) => Uri.parse(url).host == 'comingsoon.ae',
            ),
          },
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      expect(actual.place, isEmpty);
      expect(actual.pId, isEmpty);
      await actual.searchPlaces(query: 'Karnak');
      expect(actual.searchResults, isEmpty);
      container.dispose();
      await store.events.close();
    },
  );
}
