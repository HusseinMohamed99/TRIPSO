import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/app_search_bar.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/route_spine.dart';

import 'support/widget_fonts.dart';

final _city = CityModel(
  name: 'Luxor',
  cId: 'luxor',
  image: '',
  history: '',
  country: 'Egypt',
  isPopular: true,
);
final _place = PlaceModel(
  name: 'Karnak Temple',
  pId: 'Karnak Temple',
  image: '',
  history: 'Temple',
  location: '',
  timeOfDay: [],
  tickets: '600 EGP',
  address: '',
  rate: '4.8',
  isPopular: true,
);

class _CityNotifier extends TripsoNotifier {
  int retries = 0;
  final tabs = <int>[];

  void finishLoadingCities() {
    city = [_city];
    publish(GetCityDataSuccessState());
  }

  void loading() => publish(GetCityDataLoadingState());
  void fail() => publish(GetCityDataErrorState('offline'));

  @override
  Future<void> getCityData({bool forceRefresh = false}) async {
    retries++;
    loading();
  }

  @override
  void changeIndex(int index) {
    tabs.add(index);
    currentIndex = index;
    publish(ChangeBottomNavBarState());
  }

  @override
  void getUserData() {}
  @override
  void getDataPlaces(String? cId) {
    placesCityId = cId;
  }

  @override
  Future<void> getPopularPlace(String? cId) async {}
  @override
  void getDataForCity(String? cId) {
    cityModel = _city;
  }

  @override
  void getAllBestPlan(String? cId) {
    bestPlansCityId = cId;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  Future<(_CityNotifier, ProviderContainer)> showHome(
    WidgetTester tester, {
    bool shell = false,
    bool loaded = true,
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tripso = _CityNotifier();
    final container = ProviderContainer(
      overrides: [tripsoProvider.overrideWith(() => tripso)],
    )..read(weatherProvider.notifier).beginLoading('Luxor');
    // Attach before finishLoadingCities() publishes state.
    container.read(tripsoProvider.notifier);
    if (loaded) tripso.finishLoadingCities();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
            home: shell ? const HomeLayout() : const CitiesScreen(),
            routes: {
              CityDetailsScreen.routeName: (_) => const CityDetailsScreen(),
              SearchScreen.routeName: (_) =>
                  const Scaffold(body: Text('Search destination')),
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return (tripso, container);
  }

  for (final shell in [false, true]) {
    testWidgets(
      '${shell ? 'shell tab zero' : 'CitiesScreen route'} renders the same Home with weather unavailable',
      (tester) async {
        final (tripso, container) = await showHome(tester, shell: shell);
        expect(container.read(weatherProvider).weatherData, isNull);
        expect(container.read(weatherProvider).isLoading, isTrue);
        expect(find.byType(HomeFeed), findsOneWidget);
        expect(find.byType(HomeLayout), findsOneWidget);
        expect(find.text('Surprise me'), findsOneWidget);
        final grid = find.byKey(const ValueKey('destination-spine'));
        await tester.scrollUntilVisible(
          find.text('1 destination waiting for you'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
        await tester.pump();
        expect(
          find.descendant(of: grid, matching: find.byType(StationCard)),
          findsOneWidget,
        );
        expect(find.text('1 destination waiting for you'), findsOneWidget);
        expect(tripso.city.single.name, 'Luxor');
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('loading, error, empty and Retry remain independent of weather', (
    tester,
  ) async {
    final (tripso, container) = await showHome(tester, loaded: false);
    expect(find.text('No destinations available yet.'), findsOneWidget);
    tripso.loading();
    await tester.pump();
    await tester.pump();
    expect(find.byType(AtlasSkeletonList), findsOneWidget);
    tripso.fail();
    await tester.pump();
    expect(find.textContaining('Unable to load destinations.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(tripso.retries, 1);
    expect(find.byType(AtlasSkeletonList), findsOneWidget);
    tripso.finishLoadingCities();
    await tester.pump();
    expect(find.byType(HomeFeed), findsOneWidget);
    expect(find.byType(DestinationCard), findsWidgets);
    expect(container.read(weatherProvider).weatherData, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'each standard nav item has its own label and calls the notifier',
    (tester) async {
      final (tripso, _) = await showHome(tester);
      tripso.screens[1] = const Center(child: Text('Plan content'));
      tripso.screens[2] = const Center(child: Text('Search content'));
      tripso.screens[3] = const Center(child: Text('Wishlist content'));
      tripso.screens[4] = const Center(child: Text('Profile content'));
      for (final label in [
        'Explore',
        'Plan',
        'Search',
        'Wishlist',
        'Profile',
      ]) {
        expect(find.text(label), findsWidgets);
      }
      for (var index = 1; index < 5; index++) {
        await tester.tap(find.text(tripso.titles[index]).last);
        await tester.pumpAndSettle();
        expect(tripso.currentIndex, index);
        expect(find.text('${tripso.titles[index]} content'), findsOneWidget);
      }
      await tester.tap(find.text('Explore').last);
      await tester.pumpAndSettle();
      expect(tripso.tabs, [1, 2, 3, 4, 0]);
      expect(find.byType(HomeFeed), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Surprise me opens dedicated details for a real notifier city', (
    tester,
  ) async {
    final (_, container) = await showHome(tester);
    // Quick tools sit below the location card + hero now (preview
    // order), so scroll the tile into view before tapping.
    await tester.scrollUntilVisible(
      find.text('Surprise me'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(find.text('Surprise me'));
    await tester.pumpAndSettle();
    expect(find.byType(CityDetailsScreen), findsOneWidget);
    expect(find.byType(HomeFeed), findsNothing);
    final context = tester.element(find.byType(CityDetailsScreen));
    final args = ModalRoute.of(context)!.settings.arguments! as ScreenArgs;
    expect(args.cityModel.cId, _city.cId);
    expect(container.read(weatherProvider).cityName, 'Luxor');
    expect(tester.takeException(), isNull);
  });

  testWidgets('search still opens SearchScreen route', (tester) async {
    await showHome(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AppSearchBar),
        matching: find.text('Where do you want to go?'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Search destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'real weather, photo carousel and ticket budget render in ${dark ? 'dark' : 'light'}',
      (tester) async {
        final (tripso, container) = await showHome(tester, dark: dark);
        tripso.cityModel = _city;
        tripso.place = [_place];
        tripso.popularPlace = [_place, _place];
        tripso.bestPlan = [
          BestPLanModel(
            city: 'Luxor',
            country: 'Egypt',
            name: 'Luxor in 1 Day',
            pId: 'plan',
            days: ['Karnak Temple'],
          ),
        ];
        container
            .read(weatherProvider.notifier)
            .setCityWeather(
              cityName: 'Luxor',
              weather: WeatherModel(
                date: DateTime.now(),
                temp: 21,
                minTemp: 10,
                maxTemp: 22,
                weatherStateName: 'Sunny',
                image: '',
              ),
            );
        await tester.pump();
        expect(
          find.text(DateFormat('EEEE, d MMMM').format(DateTime.now())),
          findsOneWidget,
        );
        expect(find.text('Luxor, 21° and sunny'), findsOneWidget);
        // Quick tools: ONE horizontally scrollable row (preview order).
        final row = find.ancestor(
          of: find.text('Surprise me'),
          matching: find.byType(SingleChildScrollView),
        );
        expect(row, findsOneWidget);
        expect(
          tester.widget<SingleChildScrollView>(row).scrollDirection,
          Axis.horizontal,
        );
        await tester.ensureVisible(find.byType(TicketCard));
        await tester.pump();
        expect(find.text('Estimated tickets EGP 600'), findsOneWidget);
        expect(find.text('Luxor / Egypt'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
