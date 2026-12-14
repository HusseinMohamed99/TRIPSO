import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripso/shared/service/weather_service.dart';

void main() {
  setUp(WeatherService.clearCacheForTest);
  const testKey = 'test-key-not-a-real-credential';
  Map<String, dynamic> forecast() => {
    'current': {
      'last_updated': '2026-12-05 12:00',
      'temp_c': 25,
      'condition': {'text': 'Sunny', 'icon': '//example.com/sun.png'},
    },
    'forecast': {
      'forecastday': [
        {
          'day': {'maxtemp_c': 29, 'mintemp_c': 18.5},
        },
      ],
    },
  };

  test(
    'successful forecast accepts numeric temperatures and encodes city names',
    () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['q'], 'Luxor City');
        expect(request.url.queryParameters['days'], '1');
        return http.Response(jsonEncode(forecast()), 200);
      });
      addTearDown(client.close);
      final weather = await WeatherService(
        client: client,
        apiKey: testKey,
      ).getWeather(cityName: 'Luxor City');
      expect(weather.temp, 25.0);
      expect(weather.maxTemp, 29.0);
      expect(weather.minTemp, 18.5);
    },
  );

  for (final status in [400, 401, 403, 500]) {
    test(
      'HTTP $status is an unavailable result, never a forecast parser crash',
      () async {
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {'message': testKey},
            }),
            status,
          ),
        );
        addTearDown(client.close);
        await expectLater(
          WeatherService(
            client: client,
            apiKey: testKey,
          ).getWeather(cityName: 'Luxor'),
          throwsA(
            isA<WeatherException>().having(
              (error) => error.toString(),
              'safe error',
              allOf(contains('HTTP $status'), isNot(contains(testKey))),
            ),
          ),
        );
      },
    );
  }

  for (final body in ['{}', 'not JSON', '{"forecast":{"forecastday":[]}}']) {
    test('malformed response is handled: $body', () async {
      final client = MockClient((_) async => http.Response(body, 200));
      addTearDown(client.close);
      await expectLater(
        WeatherService(
          client: client,
          apiKey: testKey,
        ).getWeather(cityName: 'Luxor'),
        throwsA(isA<WeatherException>()),
      );
    });
  }

  test('a request that never completes times out', () async {
    final client = MockClient((_) => Completer<http.Response>().future);
    addTearDown(client.close);
    await expectLater(
      WeatherService(
        client: client,
        apiKey: testKey,
        requestTimeout: const Duration(milliseconds: 20),
      ).getWeather(cityName: 'Luxor'),
      throwsA(
        isA<WeatherException>().having(
          (error) => error.message,
          'message',
          contains('timed out'),
        ),
      ),
    );
  });

  test('network errors do not expose credentials from request URLs', () async {
    final client = MockClient((request) async {
      throw http.ClientException('network failed', request.url);
    });
    addTearDown(client.close);
    await expectLater(
      WeatherService(
        client: client,
        apiKey: testKey,
      ).getWeather(cityName: 'Luxor'),
      throwsA(
        isA<WeatherException>().having(
          (error) => error.toString(),
          'safe error',
          isNot(contains(testKey)),
        ),
      ),
    );
  });

  test('second same-day open of a city uses cache, zero network', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      return http.Response(jsonEncode(forecast()), 200);
    });
    addTearDown(client.close);
    final fixed = DateTime(2026, 12, 14, 10);
    final a = await WeatherService(
      client: client,
      apiKey: testKey,
      now: () => fixed,
    ).getWeather(cityName: 'Luxor');
    final b = await WeatherService(
      client: client,
      apiKey: testKey,
      now: () => fixed,
    ).getWeather(cityName: ' luxor ');
    expect(calls, 1);
    expect(identical(a, b), isTrue);
    expect(b.fetchedAt, fixed);
    // Next calendar day refetches.
    await WeatherService(
      client: client,
      apiKey: testKey,
      now: () => fixed.add(const Duration(days: 1)),
    ).getWeather(cityName: 'Luxor');
    expect(calls, 2);
  });
}
