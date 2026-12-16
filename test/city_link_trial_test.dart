import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/service/weather_service.dart';
import 'package:tripso/shared/services/startup_links.dart';
import 'package:tripso/shared/widget/destination_card.dart';

void main() {
  final cairo = Uri.parse('tripso://city/Cairo');

  testWidgets(
    'I open Cairo from a closed app and Back returns directly to Explore',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      final opened = <String>[];
      final links = StartupLinks(
        startRoutes: {'explore'},
        open: (target) async {
          opened.add(target.cityId!);
          key.currentState!.pushNamed('city');
        },
      );
      links.receive(cairo);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          navigatorObservers: [links],
          home: const Text('Splash'),
          routes: {
            'explore': (_) => const Text('Explore'),
            'city': (_) => const Text('Cairo'),
          },
        ),
      );
      // Even a slow splash must not lose the launch link.
      await tester.pump(const Duration(seconds: 5));
      expect(opened, isEmpty);
      key.currentState!.pushNamedAndRemoveUntil('explore', (_) => false);
      await tester.pumpAndSettle();
      expect(opened, ['Cairo']);
      expect(find.text('Cairo'), findsOneWidget);
      key.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('Explore'), findsOneWidget);
      links.receive(cairo);
      await tester.pumpAndSettle();
      expect(opened, ['Cairo', 'Cairo']);
    },
  );

  testWidgets(
    'I see Cairo weather from a city link without opening a place, and reopening uses today’s forecast',
    (tester) async {
      WeatherService.clearCacheForTest();
      addTearDown(WeatherService.clearCacheForTest);
      final requests = <String?>[];
      final client = MockClient((request) async {
        requests.add(request.url.queryParameters['q']);
        return http.Response(
          jsonEncode({
            'current': {
              'last_updated': '2026-12-16 12:00',
              'temp_c': 14.2,
              'condition': {'text': 'Cloudy', 'icon': ''},
            },
            'forecast': {
              'forecastday': [
                {
                  'day': {'maxtemp_c': 15, 'mintemp_c': 10},
                },
              ],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);
      final container = ProviderContainer(
        overrides: [
          weatherServiceProvider.overrideWithValue(
            WeatherService(client: client, apiKey: 'fixture'),
          ),
        ],
      );
      addTearDown(container.dispose);
      final key = GlobalKey<NavigatorState>();
      final links = StartupLinks(
        startRoutes: {'/'},
        open: (target) => pushCityDetails(
          key.currentState!,
          ScreenArgs(
            cityModel: fallbackCityModel(name: target.cityId!),
            placeModel: fallbackPlaceModel(),
            bestPLanModel: fallbackBestPlanModel(),
          ),
        ),
      );
      links.receive(cairo);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            navigatorKey: key,
            navigatorObservers: [links],
            home: const Text('Explore'),
            routes: {
              CityDetailsScreen.routeName: (_) => const Text('City details'),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final weather = container.read(weatherProvider);
      expect(weather.cityName, 'Cairo');
      expect(weather.weatherData?.temp, 14.2);
      expect(weather.weatherData?.weatherStateName, 'Cloudy');
      links.receive(cairo);
      await tester.pumpAndSettle();
      expect(requests, ['Cairo']);
    },
  );

  testWidgets(
    'I can read Explore, Plan, Wishlist, Profile and the forecast in Arabic',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.element(find.byType(Scaffold));
      expect(Directionality.of(page), TextDirection.rtl);
      for (final label in [
        'passport_heading',
        'traveler',
        'places_saved',
        'trips_planned',
        'data_saver',
        'empty_saved',
        'empty_saved_tip',
        'explore_destinations',
        'no_trips',
        'no_trips_tip',
        'next_adventure',
        'my_trips',
        'morning',
        'afternoon',
        'evening',
        'guest_name',
        'surprise_me',
        'search_hint',
        'day_destination',
        'trending',
        'day_stamp',
        'weather_title',
        'weather_missing',
        'forecast_today',
        'filter_History',
      ]) {
        expect(
          page.tr(label),
          isNot(matches(RegExp('[A-Za-z]'))),
          reason: label,
        );
      }
      expect(page.tripMonth(0), 'يناير');
      expect(page.tripMonth(11), 'ديسمبر');
      expect(
        page.tripDate(DateTime(2026, 12, 16), short: true),
        'الأربعاء 16 ديسمبر',
      );
      expect(page.tripDate(DateTime(2026, 12, 16)), contains('ديسمبر'));
      expect(
        page.tr('greeting', {'hello': page.tr('morning'), 'name': 'علي'}),
        'صباح الخير،\nعلي.',
      );
      expect(page.weatherCondition('Cloudy'), 'غائم');
      expect(page.tr('forecast_cache', {'time': '14:12'}), contains('14:12'));
      expect(
        page.tr('summary', {'city': 'القاهرة', 'temp': '14', 'sky': 'غائم'}),
        'القاهرة، 14° والجو غائم',
      );
    },
  );
}
