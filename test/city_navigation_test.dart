import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/mobile/screens/explore/explore.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/weather_strip.dart';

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

class _NavigationCubit extends TripsoCubit {
  final loads = <String>[];

  @override
  void getUserData() {}
  @override
  void getDataPlaces(String? cId) {
    loads.add('places/$cId');
    placesCityId = cId;
    placesLoading = true;
    emit(GetPlaceDataLoadingState());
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
    emit(GetBestPlanLoadingState());
  }

  @override
  void getWishListData(String? cId, String? userID) {}

  void completeSelectedCity() {
    place = [_place];
    placesLoading = false;
    bestPlan = [_plan];
    bestPlansLoading = false;
    emit(GetPlacesSuccessState());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  Future<(_NavigationCubit, WeatherProvider)> showApp(
    WidgetTester tester, {
    bool legacy = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cubit = _NavigationCubit();
    final weather = WeatherProvider();
    addTearDown(cubit.close);
    addTearDown(weather.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => ChangeNotifierProvider.value(
          value: weather,
          child: BlocProvider<TripsoCubit>.value(
            value: cubit,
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
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    return (cubit, weather);
  }

  testWidgets(
    'city tap opens selected details, updates places/weather, and place tap opens place details',
    (tester) async {
      final (cubit, weather) = await showApp(tester);
      await tester.tap(find.text('Luxor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CityDetailsScreen), findsOneWidget);
      expect(find.byType(ExploreScreen), findsNothing);
      expect(cubit.loads, ['places/luxor', 'plans/luxor']);

      cubit.completeSelectedCity();
      weather.cityName = 'Luxor';
      weather.weatherData = WeatherModel(
        date: DateTime(2026, 12, 5),
        temp: 24.5,
        maxTemp: 27,
        minTemp: 18,
        weatherStateName: 'Sunny',
        image: '',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('Karnak'), findsOneWidget);
      expect(find.text('Luxor tour'), findsOneWidget);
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
      final (cubit, weather) = await showApp(tester, legacy: true);
      cubit.placesCityId = 'luxor';
      cubit.bestPlansCityId = 'luxor';
      cubit.completeSelectedCity();
      await tester.tap(find.text('Open legacy city'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.byType(CityDetailsScreen), findsOneWidget);
      expect(find.byType(ExploreScreen), findsNothing);
      expect(find.text('Karnak'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
