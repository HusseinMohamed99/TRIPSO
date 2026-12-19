import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/mobile/screens/historical_city/historical_city.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/weather_strip.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/mobile/screens/sights/sights_screen.dart';
import 'package:tripso/mobile/screens/sights/popular_sights.dart';

import 'support/widget_fonts.dart';

final _city = CityModel(
  name: 'Luxor',
  cId: 'luxor',
  image: '',
  history: 'Ancient city.',
  country: 'Egypt',
  isPopular: true,
);
final _place = PlaceModel(
  name: 'Karnak',
  pId: 'karnak',
  image: '',
  history: 'A temple.',
  location: 'Luxor',
  timeOfDay: [],
  tickets: 'Free',
  address: 'Luxor',
  rate: '4.8',
  isPopular: true,
);
final _plan = BestPLanModel(
  city: 'Luxor',
  country: 'Egypt',
  name: 'Luxor tour',
  pId: 'luxor-tour',
  days: ['karnak'],
);

class _NavigationNotifier extends TripsoNotifier {
  final loads = <String>[];
  final saved = <String>[];
  final removed = <String>[];
  @override
  void addWishList({
    required String wishListCityID,
    required String wishListName,
    required String wishListImage,
    required String wishListHistory,
    required String wishListLocation,
    required List<String> wishListTimeOfDay,
    required String wishListTickets,
    required String wishListId,
    required String wishListAddress,
    required String wishListRate,
    required bool wishListIsPopular,
    String wishListCityName = '',
    String wishListCityNameAr = '',
  }) {
    saved.add(wishListId);
    wishList = [
      WishListModel(
        uId: 'test-user',
        wishListCityID: wishListCityID,
        wishListCityName: wishListCityName,
        wishListCityNameAr: wishListCityNameAr,
        wishListName: wishListName,
        wishListHistory: wishListHistory,
        wishListTimeOfDay: wishListTimeOfDay,
        wishListImage: wishListImage,
        wishListLocation: wishListLocation,
        wishListTickets: wishListTickets,
        wishListId: wishListId,
        wishListIsPopular: wishListIsPopular,
        wishListAddress: wishListAddress,
        wishListRate: wishListRate,
      ),
    ];
    publish(GetUserDataSuccessState());
  }

  @override
  void deleteWishList(String id) {
    removed.add(id);
    wishList = [];
    publish(GetUserDataSuccessState());
  }

  @override
  void getUserData() {}
  @override
  void getDataPlaces(String? cId) {
    loads.add('places/$cId');
    placesCityId = cId;
    placesLoading = true;
    publish(GetPlaceDataLoadingState());
  }

  @override
  Future<void> getPopularPlace(String? cId) async {}
  @override
  void getDataForCity(String? cId) {
    cityModel = _city;
  }

  @override
  void getAllBestPlan(String? cId) {
    loads.add('plans/$cId');
    bestPlansCityId = cId;
    bestPlansLoading = true;
    publish(GetBestPlanLoadingState());
  }

  @override
  void getWishListData(String? cId, String? userID) {}

  void completeSelectedCity() {
    place = [_place];
    placesLoading = false;
    bestPlan = [_plan];
    bestPlansLoading = false;
    publish(GetPlacesSuccessState());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  Future<(_NavigationNotifier, ProviderContainer)> showApp(
    WidgetTester tester, {
    bool legacy = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tripso = _NavigationNotifier();
    final container = ProviderContainer(
      overrides: [tripsoProvider.overrideWith(() => tripso)],
    );
    // Attach before any publish() call: a notifier can only publish
    // state once it belongs to a container.
    container.read(tripsoProvider.notifier);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => legacy
                    ? TextButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          HomeLayout.routeName,
                          arguments: ScreenArgs(
                            cityModel: _city,
                            placeModel: _place,
                            bestPLanModel: _plan,
                          ),
                        ),
                        child: const Text('Open legacy city'),
                      )
                    : DestinationCard(city: _city),
              ),
            ),
            routes: {
              CityDetailsScreen.routeName: (_) => const CityDetailsScreen(),
              HomeLayout.routeName: (_) => const HomeLayout(),
              SightDetailsScreen.routeName: (_) => const SightDetailsScreen(),
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    return (tripso, container);
  }

  testWidgets(
    'city tap opens selected details, updates places/weather, and place tap opens place details',
    (tester) async {
      final (tripso, container) = await showApp(tester);
      await tester.tap(find.text('Luxor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CityDetailsScreen), findsOneWidget);
      expect(find.byType(CitiesScreen), findsNothing);
      expect(tripso.loads, ['places/luxor', 'plans/luxor']);

      tripso.completeSelectedCity();
      container
          .read(weatherProvider.notifier)
          .setCityWeather(
            cityName: 'Luxor',
            weather: WeatherModel(
              date: DateTime(2026, 12, 5),
              temp: 24.5,
              maxTemp: 27,
              minTemp: 18,
              weatherStateName: 'Sunny',
              image: '',
            ),
          );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('Karnak'), findsOneWidget);
      expect(find.text('Luxor tour'), findsOneWidget);
      expect(find.byType(TicketCard), findsOneWidget);
      expect(find.byType(PlaceCardRow), findsOneWidget);
      expect(
        tester.widget<WeatherStrip>(find.byType(WeatherStrip)).days.single.temp,
        24.5,
      );

      await tester.ensureVisible(find.text('Karnak'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      await tester.tap(find.text('Karnak'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.byType(SightDetailsScreen), findsOneWidget);
      final route = ModalRoute.of(
        tester.element(find.byType(SightDetailsScreen)),
      )!;
      final args = route.settings.arguments as ScreenArgs;
      expect(args.cityModel.cId, 'luxor');
      expect(args.placeModel.pId, 'karnak');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'legacy HomeLayout city arguments open details rather than Explore',
    (tester) async {
      final (tripso, weather) = await showApp(tester, legacy: true);
      tripso.placesCityId = 'luxor';
      tripso.bestPlansCityId = 'luxor';
      tripso.completeSelectedCity();
      await tester.tap(find.text('Open legacy city'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.byType(CityDetailsScreen), findsOneWidget);
      expect(find.byType(CitiesScreen), findsNothing);
      expect(find.text('Karnak'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      'weather field log grows without overflow at 360x690 in ${dark ? 'dark' : 'light'}',
      (tester) async {
        tester.view.physicalSize = const Size(360, 690);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 690),
            builder: (_, child) => MaterialApp(
              theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 690),
                  textScaler: TextScaler.linear(1.5),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: WeatherStrip(
                        days: [
                          WeatherModel(
                            date: DateTime(2026, 12, 6),
                            temp: 24.5,
                            minTemp: 18,
                            maxTemp: 27,
                            weatherStateName:
                                'Moderate or heavy rain with thunder',
                            image: '',
                          ),
                          WeatherModel(
                            date: DateTime(2026, 12, 7),
                            temp: -12.7,
                            minTemp: -18.5,
                            maxTemp: -9,
                            weatherStateName: 'Light snow showers',
                            image: '',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('24.5°'), findsOneWidget);
        expect(find.text('-12.7°'), findsOneWidget);
        expect(
          find.text('Moderate or heavy rain with thunder'),
          findsOneWidget,
        );
        expect(find.byType(RouteDivider), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final popular in [false, true]) {
    testWidgets(
      '${popular ? 'popular' : 'all'} sights uses shared journal rows and keeps selected-place arguments',
      (tester) async {
        final (tripso, _) = await showApp(tester);
        tripso.cityModel = _city;
        tripso.bestPLanModel = _plan;
        tripso.completeSelectedCity();
        tripso.popularPlace = [_place];
        final context = tester.element(find.byType(DestinationCard));
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: RouteSettings(
              arguments: ScreenArgs(
                cityModel: _city,
                placeModel: _place,
                bestPLanModel: _plan,
              ),
            ),
            builder: (_) =>
                popular ? const PopularSightsScreen() : const SightsScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        expect(find.byType(PlaceJournalList), findsOneWidget);
        expect(find.byType(PlaceCardRow), findsOneWidget);
        await tester.tap(find.text('Karnak'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        expect(find.byType(SightDetailsScreen), findsOneWidget);
        final args =
            ModalRoute.of(tester.element(find.byType(SightDetailsScreen)))!
                    .settings
                    .arguments
                as ScreenArgs;
        expect(args.cityModel, same(_city));
        expect(args.placeModel, same(_place));
        expect(args.bestPLanModel, same(_plan));
        expect(find.text('Field notes'), findsOneWidget);
        expect(find.text('Admission'), findsOneWidget);
        expect(find.text('Listen'), findsOneWidget);
        expect(find.text('Map'), findsOneWidget);
        if (!popular) {
          await tester.pumpAndSettle();
          final speechCalls = <MethodCall>[];
          const tts = MethodChannel('flutter_tts');
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(tts, (call) async {
                speechCalls.add(call);
                return 1;
              });
          addTearDown(
            () => TestDefaultBinaryMessengerBinding
                .instance
                .defaultBinaryMessenger
                .setMockMethodCallHandler(tts, null),
          );
          await tester.ensureVisible(find.text('Listen'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Listen'));
          await tester.pump();
          await tester.pump();
          final spoken = speechCalls
              .singleWhere((call) => call.method == 'speak')
              .arguments;
          expect(spoken is Map ? spoken['text'] : spoken, _place.history);
          await tester.tap(find.byTooltip('Save to wishlist'));
          await tester.pump();
          await tester.pump();
          expect(tripso.saved, [_place.pId]);
          expect(tripso.wishList.single.wishListHistory, _place.history);
          expect(tripso.wishList.single.wishListTickets, _place.tickets);
          expect(find.byTooltip('Remove from wishlist'), findsOneWidget);
          await tester.tap(find.byTooltip('Remove from wishlist'));
          await tester.pump();
          await tester.pump();
          expect(tripso.removed, [_place.pId]);
          expect(find.byTooltip('Save to wishlist'), findsOneWidget);
        }

        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'HistoricalCity retains its CityModel history and narration source',
    (tester) async {
      await showApp(tester);
      final context = tester.element(find.byType(DestinationCard));
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(arguments: _city),
          builder: (_) => const HistoricalCity(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Description'), findsOneWidget);
      expect(find.text(_city.history), findsOneWidget);
      expect(find.text(_city.country), findsOneWidget);
      final calls = <MethodCall>[];
      const tts = MethodChannel('flutter_tts');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(tts, (call) async {
            calls.add(call);
            return 1;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(tts, null),
      );
      await tester.ensureVisible(find.text('Listen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Listen'));
      await tester.pump();
      await tester.pump();
      final text = calls
          .singleWhere((call) => call.method == 'speak')
          .arguments;
      expect(text is Map ? text['text'] : text, _city.history);
      expect(tester.takeException(), isNull);
    },
  );
}
