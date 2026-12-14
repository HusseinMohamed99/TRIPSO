import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:tripso/model/weather_model.dart';

class WeatherException implements Exception {
  const WeatherException(this.message);
  final String message;

  @override
  String toString() => 'WeatherException: $message';
}

class WeatherService {
  WeatherService({
    http.Client? client,
    String? apiKey,
    this.requestTimeout = const Duration(seconds: 10),
    DateTime Function()? now,
  }) : _client = client,
       _now = now ?? DateTime.now,
       _apiKey = apiKey ?? WeatherService.apiKey;

  final http.Client? _client;
  final String _apiKey;
  final Duration requestTimeout;
  final DateTime Function() _now;

  // Per-city same-day cache shared across the many short-lived
  // WeatherService instances created by widgets. A second open of the
  // same city on the same calendar day makes zero network calls.
  static final Map<String, WeatherModel> _cache = {};
  static void clearCacheForTest() => _cache.clear();
  String baseUrl = 'https://api.weatherapi.com/v1';

  // No API key in source any more. Pass it at build/run time:
  //   flutter run --dart-define=WEATHER_API_KEY=your_key_here
  // The old key used to be hard-coded here and this repo is public, so it
  // must be rotated in the WeatherAPI dashboard and never committed again.
  static const String apiKey = String.fromEnvironment(
    'WEATHER_API_KEY',
    defaultValue: '',
  );

  Future<WeatherModel> getWeather({required String cityName}) async {
    final cacheKey = cityName.trim().toLowerCase();
    final cached = _cache[cacheKey];
    final now = _now();
    if (cached?.fetchedAt != null &&
        cached!.fetchedAt!.year == now.year &&
        cached.fetchedAt!.month == now.month &&
        cached.fetchedAt!.day == now.day) {
      return cached;
    }
    if (_apiKey.isEmpty) {
      throw const WeatherException(
        'Missing WeatherAPI key. Run with '
        '--dart-define=WEATHER_API_KEY=your_key_here',
      );
    }
    final url = Uri.parse(
      '$baseUrl/forecast.json',
    ).replace(queryParameters: {'key': _apiKey, 'q': cityName, 'days': '1'});
    final client = _client ?? http.Client();
    debugPrint(
      'Weather fetch started: city=$cityName, timeout=${requestTimeout.inSeconds}s',
    );
    try {
      final response = await client.get(url).timeout(requestTimeout);
      debugPrint(
        'Weather fetch response: city=$cityName, HTTP ${response.statusCode}',
      );
      if (response.statusCode != 200) {
        // Never log the request URL, response body, or API key.
        throw WeatherException(
          'Weather unavailable (HTTP ${response.statusCode})',
        );
      }
      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic> || data.containsKey('error')) {
        throw const WeatherException('Invalid weather response');
      }
      final weather = WeatherModel.fromJson(data)..fetchedAt = _now();
      _cache[cacheKey] = weather;
      debugPrint('Weather fetch succeeded: city=$cityName');
      return weather;
    } on TimeoutException {
      throw WeatherException(
        'Weather request timed out after ${requestTimeout.inSeconds}s',
      );
    } on http.ClientException {
      // ClientException often embeds the full URL, including credentials.
      throw const WeatherException('Weather network request failed');
    } on FormatException {
      throw const WeatherException('Invalid weather response');
    } finally {
      if (_client == null) client.close();
    }
  }
}
