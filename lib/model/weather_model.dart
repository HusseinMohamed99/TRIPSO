import 'package:flutter/material.dart';

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.temp,
    required this.condition,
    required this.icon,
    this.chanceOfRain,
  });
  final DateTime time;
  final double temp;
  final String condition;
  final String icon;
  final int? chanceOfRain;
}

class WeatherModel {
  DateTime date;
  double temp;
  double maxTemp;
  double minTemp;
  String weatherStateName;
  String image;
  DateTime? fetchedAt;
  List<HourlyWeather> hours;

  WeatherModel({
    required this.date,
    required this.temp,
    required this.maxTemp,
    required this.minTemp,
    required this.weatherStateName,
    required this.image,
    this.fetchedAt,
    this.hours = const [],
  });

  factory WeatherModel.fromJson(dynamic data) {
    if (data is! Map || data['current'] is! Map || data['forecast'] is! Map) {
      throw const FormatException('Missing weather data');
    }
    final current = data['current'] as Map;
    final days = data['forecast']['forecastday'];
    if (days is! List ||
        days.isEmpty ||
        days.first is! Map ||
        days.first['day'] is! Map) {
      throw const FormatException('Missing weather forecast');
    }
    final day = days.first['day'] as Map;
    final condition = current['condition'];
    final updated = current['last_updated'];
    final date = updated is String ? DateTime.tryParse(updated) : null;
    if (date == null ||
        current['temp_c'] is! num ||
        day['maxtemp_c'] is! num ||
        day['mintemp_c'] is! num ||
        condition is! Map ||
        condition['text'] is! String ||
        condition['icon'] is! String) {
      throw const FormatException('Invalid weather forecast');
    }

    final rawHours = days.first['hour'];
    final hours = <HourlyWeather>[];
    if (rawHours is List) {
      for (final h in rawHours) {
        if (h is! Map) continue;
        final t = h['time'] is String ? DateTime.tryParse(h['time']) : null;
        final cond = h['condition'];
        if (t == null ||
            h['temp_c'] is! num ||
            cond is! Map ||
            cond['text'] is! String ||
            cond['icon'] is! String) {
          continue;
        }
        hours.add(
          HourlyWeather(
            time: t,
            temp: (h['temp_c'] as num).toDouble(),
            condition: cond['text'],
            icon: cond['icon'],
            chanceOfRain: h['chance_of_rain'] is num
                ? (h['chance_of_rain'] as num).round()
                : null,
          ),
        );
      }
      hours.sort((a, b) => a.time.compareTo(b.time));
    }
    return WeatherModel(
      hours: hours,
      date: date,
      temp: (current['temp_c'] as num).toDouble(),
      maxTemp: (day['maxtemp_c'] as num).toDouble(),
      minTemp: (day['mintemp_c'] as num).toDouble(),
      weatherStateName: condition['text'],
      image: condition['icon'],
    );
  }

  @override
  String toString() {
    return 'tem = $temp  minTemp = $minTemp  date = $date';
  }

  String getImage() {
    if (weatherStateName == 'Sunny' ||
        weatherStateName == 'Clear' ||
        weatherStateName == 'partly cloudy') {
      return image;
    } else if (weatherStateName == 'Blizzard' ||
        weatherStateName == 'Patchy snow possible' ||
        weatherStateName == 'Patchy sleet possible' ||
        weatherStateName == 'Patchy freezing drizzle possible' ||
        weatherStateName == 'Blowing snow') {
      return image;
    } else if (weatherStateName == 'Freezing fog' ||
        weatherStateName == 'Fog' ||
        weatherStateName == 'Heavy Cloud' ||
        weatherStateName == 'Mist' ||
        weatherStateName == 'Fog') {
      return image;
    } else if (weatherStateName == 'Patchy rain possible' ||
        weatherStateName == 'Heavy Rain' ||
        weatherStateName == 'Showers	') {
      return image;
    } else if (weatherStateName == 'Thundery outbreaks possible' ||
        weatherStateName == 'Moderate or heavy snow with thunder' ||
        weatherStateName == 'Patchy light snow with thunder' ||
        weatherStateName == 'Moderate or heavy rain with thunder' ||
        weatherStateName == 'Patchy light rain with thunder') {
      return image;
    } else {
      return image;
    }
  }

  MaterialColor getThemeColor() {
    if (weatherStateName == 'Sunny' ||
        weatherStateName == 'Clear' ||
        weatherStateName == 'partly cloudy') {
      return Colors.orange;
    } else if (weatherStateName == 'Blizzard' ||
        weatherStateName == 'Patchy snow possible' ||
        weatherStateName == 'Patchy sleet possible' ||
        weatherStateName == 'Patchy freezing drizzle possible' ||
        weatherStateName == 'Blowing snow') {
      return Colors.blue;
    } else if (weatherStateName == 'Freezing fog' ||
        weatherStateName == 'Fog' ||
        weatherStateName == 'Heavy Cloud' ||
        weatherStateName == 'Mist' ||
        weatherStateName == 'Fog') {
      return Colors.blueGrey;
    } else if (weatherStateName == 'Patchy rain possible' ||
        weatherStateName == 'Heavy Rain' ||
        weatherStateName == 'Showers	') {
      return Colors.blue;
    } else if (weatherStateName == 'Thundery outbreaks possible' ||
        weatherStateName == 'Moderate or heavy snow with thunder' ||
        weatherStateName == 'Patchy light snow with thunder' ||
        weatherStateName == 'Moderate or heavy rain with thunder' ||
        weatherStateName == 'Patchy light rain with thunder') {
      return Colors.deepPurple;
    } else {
      return Colors.red;
    }
  }
}
