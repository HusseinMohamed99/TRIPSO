import 'package:tripso/shared/service/weather_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/model/weather_model.dart';

/// Immutable snapshot of the single-city weather the app currently holds.
///
/// This replaces the old mutable `WeatherProvider` ChangeNotifier fields
/// one-for-one: [weatherData], [cityName] and [isLoading] keep their names
/// and meanings, and every update publishes a new state instance (no `==`
/// override, so listeners are notified on every update exactly as
/// `notifyListeners()` did).
class WeatherState {
  const WeatherState({this.weatherData, this.cityName, this.isLoading = false});

  final WeatherModel? weatherData;
  final String? cityName;
  final bool isLoading;

  WeatherState copyWith({
    WeatherModel? weatherData,
    String? cityName,
    bool? isLoading,
    bool clearWeatherData = false,
  }) {
    return WeatherState(
      weatherData: clearWeatherData ? null : (weatherData ?? this.weatherData),
      cityName: cityName ?? this.cityName,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Riverpod replacement for the old `WeatherProvider` ChangeNotifier.
///
/// Method names and behavior are preserved: [beginLoading] clears the
/// previous weather and marks [WeatherState.isLoading], [setWeatherData]
/// stores the result and clears loading, and [finishWithoutWeather] only
/// clears loading when it still belongs to the same city.
class WeatherNotifier extends Notifier<WeatherState> {
  @override
  WeatherState build() => const WeatherState();

  // Other screens can set the loading indicator without starting a request.
  // Only coalesce requests that this notifier actually started.
  final _pending = <String, Future<void>>{};

  Future<void> loadCity(String city) {
    beginLoading(city);
    return _pending.putIfAbsent(
      city,
      () => _fetch(city).whenComplete(() {
        _pending.remove(city);
      }),
    );
  }

  Future<void> _fetch(String city) async {
    try {
      final forecast = await ref
          .read(weatherServiceProvider)
          .getWeather(cityName: city);
      if (ref.mounted && state.cityName == city) setWeatherData(forecast);
    } on WeatherException {
      if (ref.mounted) finishWithoutWeather(city);
    }
  }

  void beginLoading(String city) {
    state = WeatherState(cityName: city, isLoading: true);
  }

  void finishWithoutWeather(String city) {
    if (state.cityName != city) return;
    state = state.copyWith(isLoading: false);
  }

  /// Equivalent of the old `weatherData = ...` setter.
  void setWeatherData(WeatherModel? weather) {
    state = WeatherState(
      weatherData: weather,
      cityName: state.cityName,
      isLoading: false,
    );
  }

  /// Equivalent of the old `cityName = ...; weatherData = ...;` pair,
  /// published as a single state update so listeners never observe the new
  /// city paired with the previous city's weather.
  void setCityWeather({
    required String cityName,
    required WeatherModel? weather,
  }) {
    state = WeatherState(
      weatherData: weather,
      cityName: cityName,
      isLoading: false,
    );
  }
}

/// App-scoped (not auto-dispose), matching the old root
/// `ChangeNotifierProvider` lifetime.
final weatherProvider = NotifierProvider<WeatherNotifier, WeatherState>(
  WeatherNotifier.new,
);

final weatherServiceProvider = Provider((ref) => WeatherService());
