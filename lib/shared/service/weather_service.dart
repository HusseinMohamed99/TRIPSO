import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tripso/model/weather_model.dart';

class WeatherService {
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
    if (apiKey.isEmpty) {
      throw Exception(
        'Missing WeatherAPI key. Run with '
        '--dart-define=WEATHER_API_KEY=your_key_here',
      );
    }
    Uri url = Uri.parse(
      '$baseUrl/forecast.json?key=$apiKey&q=$cityName&days=7',
    );
    http.Response response = await http.get(url);
    if (response.statusCode == 400) {
      var data = jsonDecode(response.body);
      throw Exception(data['error']['message']);
    }
    Map<String, dynamic> data = jsonDecode(response.body);
    WeatherModel weather = WeatherModel.fromJson(data);
    return weather;
  }
}
