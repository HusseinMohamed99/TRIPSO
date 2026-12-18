// Home photo hero / route spine / location map card states
// (preview steps 5/12/14/20). Widget-rendered only — not a device.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/near_me.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/location_map_card.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/route_spine.dart';

import 'support/widget_fonts.dart';

final _cairo = CityModel(
  name: 'Cairo',
  cId: 'cairo',
  image: '',
  history: '',
  country: 'Egypt',
  isPopular: true,
  nameAr: 'القاهرة',
);
final _luxor = CityModel(
  name: 'Luxor',
  cId: 'luxor',
  // Empty on purpose: a network photo would pull CachedNetworkImage's
  // path_provider into the test; photo rendering itself is the
  // existing AtlasNetworkImage path, covered elsewhere.
  image: '',
  history: '',
  country: 'Egypt',
  isPopular: true,
  nameAr: 'الأقصر',
);
final _karnak = PlaceModel(
  name: 'Karnak Temple',
  pId: 'karnak',
  image: '',
  history: '',
  location: 'Luxor',
  timeOfDay: const [],
  tickets: '',
  address: '',
  rate: '4.8',
  isPopular: true,
  latitude: 25.7188,
  longitude: 32.6573,
  verifiedAt: DateTime(2026, 12, 1),
);

class _SeedNotifier extends TripsoNotifier {
  void seed() {
    city = [_cairo, _luxor];
    cityModel = _luxor;
    place = [_karnak];
    popularPlace = [_karnak];
    userModel = UserModel(
      firstName: 'Hussein',
      lastName: 'Mohamed',
      email: 'traveller@example.com',
      phone: '',
    );
    publish(GetCityDataSuccessState());
  }

  @override
  void getUserData() {}
  @override
  void getDataPlaces(String? cId) => placesCityId = cId;
  @override
  Future<void> getPopularPlace(String? cId) async {}
  @override
  void getDataForCity(String? cId) => cityModel = _luxor;
  @override
  void getAllBestPlan(String? cId) => bestPlansCityId = cId;
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  String locale = 'ar',
  bool dark = false,
}) async {
  appLocale.value = Locale(locale);
  final notifier = _SeedNotifier();
  final container = ProviderContainer(
    overrides: [tripsoProvider.overrideWith(() => notifier)],
  );
  container.read(tripsoProvider.notifier);
  notifier.seed();
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, _) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(locale),
          supportedLocales: supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
          home: Scaffold(
            body: SafeArea(child: SingleChildScrollView(child: child)),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  // Flush the system-fonts relayout callback so it is not still
  // pending when the tree is disposed (VM Flutter artifact; the
  // untouched splash test fails the same way on this toolchain).
  addTearDown(() async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  });
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  testWidgets('hero: identity placeholder, name on photo area, no rating', (
    tester,
  ) async {
    await _pump(
      tester,
      DestinationCard(city: _cairo, isHero: true, temperature: 24),
    );
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.textContaining('24'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('spine: station cards hang off it with start tag', (
    tester,
  ) async {
    await _pump(
      tester,
      RouteSpine(
        children: [
          StationCard(
            title: 'القاهرة',
            subtitle: 'مصر',
            imageUrl: '',
            tag: 'ابدأ من هنا',
            onTap: () {},
          ),
          StationCard(
            title: 'الأقصر',
            subtitle: 'مصر',
            imageUrl: '',
            onTap: () {},
          ),
        ],
      ),
    );
    expect(find.byType(StationCard), findsNWidgets(2));
    expect(find.text('ابدأ من هنا'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('location card idle: privacy words + skip, schematic caption', (
    tester,
  ) async {
    await _pump(tester, const LocationMapCard());
    expect(find.text('استخدم موقعي'), findsOneWidget);
    expect(find.textContaining('مش دلوقتي'), findsOneWidget);
    expect(find.textContaining('مش بيتحفظ ولا بيتبعت لحد'), findsOneWidget);
    expect(find.textContaining('توضيحية'), findsOneWidget);
    expect(find.byType(DrawnLocationMap), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('location card skip: manual city fallback appears', (
    tester,
  ) async {
    await _pump(tester, const LocationMapCard());
    await tester.tap(find.textContaining('مش دلوقتي'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('اختار مدينة بنفسك'), findsOneWidget);
    expect(find.byType(ManualCityPicker), findsOneWidget);
    expect(find.text('القاهرة'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('location card denied: honest fallback, no guessed location', (
    tester,
  ) async {
    await _pump(
      tester,
      LocationMapCard(
        locate: () async =>
            throw const LocationAccessException(LocationAccessProblem.denied),
      ),
    );
    await tester.tap(find.text('استخدم موقعي'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('مش هنخمّن مكانك'), findsOneWidget);
    expect(find.byType(ManualCityPicker), findsOneWidget);
    expect(find.text('انت هنا'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('location card granted: user pin + real distance to nearest', (
    tester,
  ) async {
    // Standing in Luxor, ~1-2 km from Karnak's verified coordinates.
    await _pump(
      tester,
      LocationMapCard(locate: () async => const LocationFix(25.6872, 32.6396)),
    );
    await tester.tap(find.text('استخدم موقعي'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('انت هنا'), findsOneWidget);
    expect(find.textContaining('أقرب مكان موثق'), findsOneWidget);
    expect(find.textContaining('كم'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('projection: east is right, north is up, never mirrored', () {
    final east = projectPins(
      userLat: 30.0,
      userLng: 31.0,
      points: [(lat: 30.0, lng: 32.0)],
    ).single;
    final north = projectPins(
      userLat: 30.0,
      userLng: 31.0,
      points: [(lat: 31.0, lng: 31.0)],
    ).single;
    final alexandriaFromCairo = projectPins(
      userLat: 30.0444,
      userLng: 31.2357,
      points: [(lat: 31.2001, lng: 29.9187)],
    ).single;
    expect(east.x, greaterThan(0.5));
    expect(north.y, lessThan(0.46));
    // Alexandria is NW of Cairo: left and up, in both languages.
    expect(alexandriaFromCairo.x, lessThan(0.5));
    expect(alexandriaFromCairo.y, lessThan(0.46));
  });

  // Mac emulator finding 2026-12-18: from Cairo the three Giza
  // pyramids projected within ~15px and obscured each other.
  List<MapPinData> cairoPyramidPins({VoidCallback? onKhafre}) {
    final projected = projectPins(
      userLat: 30.0444,
      userLng: 31.2357,
      points: const [
        (lat: 29.97917, lng: 31.13417), // Great Pyramid of Khufu
        (lat: 29.97611, lng: 31.13083), // Pyramid of Khafre
        (lat: 29.97250, lng: 31.12833), // Pyramid of Menkaure
      ],
    );
    return [
      const MapPinData(label: 'انت هنا', x: 0.5, y: 0.46, isUser: true),
      MapPinData(
        label: 'هرم خوفو الأكبر',
        x: projected[0].x,
        y: projected[0].y,
      ),
      MapPinData(
        label: 'هرم خفرع',
        x: projected[1].x,
        y: projected[1].y,
        onTap: onKhafre,
      ),
      MapPinData(label: 'هرم منكاورع', x: projected[2].x, y: projected[2].y),
    ];
  }

  test('declustering: Cairo pyramids cluster, no footprint overlap', () {
    const size = Size(330, 190);
    final clusters = clusterMapPins(cairoPyramidPins(), size);
    // User pin + one cluster holding all three pyramids.
    expect(clusters, hasLength(2));
    final cluster = clusters.singleWhere((c) => c.isCluster);
    expect(cluster.pins, hasLength(3));
    // Cluster sits west/south-west of the user: geography unmirrored.
    final user = clusters.singleWhere((c) => c.isUser);
    expect(cluster.center.dx, lessThan(user.center.dx));
    expect(cluster.center.dy, greaterThan(user.center.dy));
    for (var i = 0; i < clusters.length; i++) {
      for (var j = i + 1; j < clusters.length; j++) {
        expect(
          clusters[i].rect.overlaps(clusters[j].rect),
          isFalse,
          reason: 'rendered pin footprints must not intersect',
        );
      }
      // Fully inside the map.
      expect(clusters[i].rect.left, greaterThanOrEqualTo(0));
      expect(clusters[i].rect.top, greaterThanOrEqualTo(0));
      expect(clusters[i].rect.right, lessThanOrEqualTo(size.width));
      expect(clusters[i].rect.bottom, lessThanOrEqualTo(size.height));
    }
    // Deterministic.
    final again = clusterMapPins(cairoPyramidPins(), size);
    expect(
      [for (final c in again) c.center],
      [for (final c in clusters) c.center],
    );
  });

  testWidgets('cluster pin lists every pyramid, rows keep tap targets', (
    tester,
  ) async {
    var khafreTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: DrawnLocationMap(
            pins: cairoPyramidPins(onKhafre: () => khafreTaps++),
            routeTo: 1,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    // One readable count pin instead of three obscured labels.
    expect(find.text('3 أماكن قريبة'), findsOneWidget);
    expect(find.text('هرم خوفو الأكبر'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('3 أماكن قريبة'));
    await tester.pumpAndSettle();
    expect(find.text('هرم خوفو الأكبر'), findsOneWidget);
    expect(find.text('هرم خفرع'), findsOneWidget);
    expect(find.text('هرم منكاورع'), findsOneWidget);

    await tester.tap(find.text('هرم خفرع'));
    await tester.pumpAndSettle();
    expect(khafreTaps, 1);
    expect(tester.takeException(), isNull);
  });

  // Mac emulator finding 2026-12-18: cluster sheet rows were dead —
  // curated Giza points never match a catalogue place (the catalogue
  // carries the complex as one place, loaded only with its city), so
  // onTap was null. Real matching path, no injected callback: every
  // pyramid resolves and its row opens place details.
  testWidgets('pyramid cluster rows resolve and open details', (tester) async {
    // Catalogue as loaded on guest home: another city's places only.
    final points = NearMe.verifiedPoints(places: [_karnak]);
    final ranked = NearMe.rankAll(points, lat: 30.0444, lng: 31.2357);
    final shown = ranked.take(3).toList();
    expect(
      [for (final n in shown) n.point.nameEn],
      ['Great Pyramid of Khufu', 'Pyramid of Khafre', 'Pyramid of Menkaure'],
    );
    final projected = projectPins(
      userLat: 30.0444,
      userLng: 31.2357,
      points: [for (final n in shown) (lat: n.point.lat, lng: n.point.lng)],
    );

    String? openedRoute;
    ScreenArgs? openedArgs;
    final notifier = _SeedNotifier();
    final container = ProviderContainer(
      overrides: [tripsoProvider.overrideWith(() => notifier)],
    );
    container.read(tripsoProvider.notifier);
    notifier.seed();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          onGenerateRoute: (settings) {
            openedRoute = settings.name;
            openedArgs = settings.arguments as ScreenArgs?;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const Scaffold(body: Text('details')),
            );
          },
          home: Scaffold(
            body: Builder(
              builder: (context) => DrawnLocationMap(
                pins: [
                  const MapPinData(
                    label: 'انت هنا',
                    x: 0.5,
                    y: 0.46,
                    isUser: true,
                  ),
                  for (var i = 0; i < shown.length; i++)
                    () {
                      final place = placeForVerifiedPoint(shown[i].point, [
                        _karnak,
                      ]);
                      return MapPinData(
                        label: shown[i].point.name(true),
                        x: projected[i].x,
                        y: projected[i].y,
                        imageUrl: place.image,
                        onTap: () =>
                            openPlaceDetails(context, place, cityName: 'Giza'),
                      );
                    }(),
                ],
                routeTo: 1,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('3 أماكن قريبة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // Rows are clickable now, not dead.
    final khufuTile = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('هرم خوفو الأكبر'),
        matching: find.byType(ListTile),
      ),
    );
    expect(khufuTile.onTap, isNotNull);

    await tester.tap(find.text('هرم خوفو الأكبر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(openedRoute, 'SightDetailsScreen');
    expect(openedArgs?.placeModel.name, 'Great Pyramid of Khufu');
    expect(openedArgs?.placeModel.history, contains('Khufu'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('location card en + dark renders without overflow', (
    tester,
  ) async {
    await _pump(tester, const LocationMapCard(), locale: 'en', dark: true);
    expect(find.text('Use my location'), findsOneWidget);
    expect(find.textContaining('Not now'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
