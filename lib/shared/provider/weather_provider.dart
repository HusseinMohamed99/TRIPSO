import 'package:flutter/material.dart';
import 'package:tripso/model/weather_model.dart';

class WeatherProvider extends ChangeNotifier {
  WeatherModel? _weatherData;
  String? cityName;
  bool isLoading = false;

  void beginLoading(String city) {
    cityName = city;
    _weatherData = null;
    isLoading = true;
    notifyListeners();
  }

  void finishWithoutWeather(String city) {
    if (cityName != city) return;
    isLoading = false;
    notifyListeners();
  }

  set weatherData(WeatherModel? weather) {
    _weatherData = weather;
    isLoading = false;
    notifyListeners();
  }

  WeatherModel? get weatherData => _weatherData;
}
