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
  }) : _client = client,
       _apiKey = apiKey ?? WeatherService.apiKey;

  final http.Client? _client;
  final String _apiKey;
  final Duration requestTimeout;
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
    if (_apiKey.isEmpty) {
      throw const WeatherException(
        'Missing WeatherAPI key. Run with '
        '--dart-define=WEATHER_API_KEY=your_key_here',
      );
    }
    final url = Uri.parse(
      '$baseUrl/forecast.json',
    ).replace(queryParameters: {'key': _apiKey, 'q': cityName, 'days': '7'});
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
      final weather = WeatherModel.fromJson(data);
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
