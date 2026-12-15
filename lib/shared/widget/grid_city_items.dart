import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/service/weather_service.dart';
import 'package:tripso/shared/widget/destination_card.dart';

class GridCitiesItem extends StatelessWidget {
  const GridCitiesItem(
    this.placeModel,
    this.bestPLanModel, {
    super.key,
    required this.cityModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return DestinationCard(
      city: cityModel,
      onTap: () async {
        final tripso = ProviderScope.containerOf(
          context,
        ).read(tripsoProvider.notifier);

        // استدعاءات متزامنة قبل أي await
        tripso.getUserData();
        tripso.getDataPlaces(cityModel.cId);
        tripso.getPopularPlace(cityModel.cId);
        tripso.getDataForCity(cityModel.cId);
        tripso.getAllBestPlan(cityModel.cId);

        navigateTo(
          context,
          routeName: HomeLayout.routeName,
          arguments: ScreenArgs(
            cityModel: cityModel,
            placeModel: placeModel,
            bestPLanModel: bestPLanModel,
          ),
        );

        debugPrint('City ID = ${cityModel.cId}');

        // async gap يبدأ هنا 👇
        final weather = await WeatherService().getWeather(
          cityName: cityModel.name,
        );

        // ✅ تحقق أن الـ context لسه موجود
        if (!context.mounted) return;

        final weatherNotifier = ProviderScope.containerOf(
          context,
        ).read(weatherProvider.notifier);
        weatherNotifier.setCityWeather(
          cityName: cityModel.name,
          weather: weather,
        );
      },
    );
  }
}

class GridEGItem extends StatelessWidget {
  const GridEGItem(
    this.placeModel,
    this.bestPLanModel, {
    super.key,
    required this.cityModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return DestinationCard(
      city: cityModel,
      onTap: () async {
        final tripso = ProviderScope.containerOf(
          context,
        ).read(tripsoProvider.notifier);

        tripso.getUserData();
        tripso.getDataPlaces(cityModel.cId);
        tripso.getPopularPlace(cityModel.cId);
        tripso.getDataForCity(cityModel.cId);
        tripso.getAllBestPlan(cityModel.cId);

        navigateTo(
          context,
          routeName: HomeLayout.routeName,
          arguments: ScreenArgs(
            cityModel: cityModel,
            placeModel: placeModel,
            bestPLanModel: bestPLanModel,
          ),
        );

        debugPrint('City ID = ${cityModel.cId}');

        final service = WeatherService();
        final weather = await service.getWeather(cityName: cityModel.name);

        if (!context.mounted) return; // ✅ تأكد من أن الـ context ما زال موجودًا

        final weatherNotifier = ProviderScope.containerOf(
          context,
        ).read(weatherProvider.notifier);
        weatherNotifier.setCityWeather(
          cityName: cityModel.name,
          weather: weather,
        );
      },
    );
  }
}

class GridITItem extends StatelessWidget {
  const GridITItem(
    this.placeModel,
    this.bestPLanModel, {
    super.key,
    required this.cityModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return DestinationCard(
      city: cityModel,
      onTap: () async {
        final tripso = ProviderScope.containerOf(
          context,
        ).read(tripsoProvider.notifier);
        final weatherNotifier = ProviderScope.containerOf(
          context,
        ).read(weatherProvider.notifier);

        // تحميل البيانات المتزامنة
        tripso.getUserData();
        tripso.getDataPlaces(cityModel.cId);
        tripso.getPopularPlace(cityModel.cId);
        tripso.getDataForCity(cityModel.cId);
        tripso.getAllBestPlan(cityModel.cId);

        // الانتقال للشاشة التالية مباشرة
        navigateTo(
          context,
          routeName: HomeLayout.routeName,
          arguments: ScreenArgs(
            cityModel: cityModel,
            placeModel: placeModel,
            bestPLanModel: bestPLanModel,
          ),
        );

        debugPrint('City ID = ${cityModel.cId}');

        // تحميل بيانات الطقس بعد الانتقال
        final weather = await WeatherService().getWeather(
          cityName: cityModel.name,
        );

        if (!context.mounted) return; // ✅ منع استخدام context بعد await

        weatherNotifier.setCityWeather(
          cityName: cityModel.name,
          weather: weather,
        );
      },
    );
  }
}

class GridUAEItem extends StatelessWidget {
  const GridUAEItem(
    this.placeModel,
    this.bestPLanModel, {
    super.key,
    required this.cityModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return DestinationCard(
      city: cityModel,
      onTap: () async {
        final tripso = ProviderScope.containerOf(
          context,
        ).read(tripsoProvider.notifier);
        final weatherNotifier = ProviderScope.containerOf(
          context,
        ).read(weatherProvider.notifier);

        // ✅ تحميل البيانات المرتبطة بالمدينة
        tripso.getUserData();
        tripso.getDataPlaces(cityModel.cId);
        tripso.getPopularPlace(cityModel.cId);
        tripso.getDataForCity(cityModel.cId);
        tripso.getAllBestPlan(cityModel.cId);

        // ✅ التنقل فورًا للشاشة التالية
        navigateTo(
          context,
          routeName: HomeLayout.routeName,
          arguments: ScreenArgs(
            cityModel: cityModel,
            placeModel: placeModel,
            bestPLanModel: bestPLanModel,
          ),
        );

        // ✅ تحميل الطقس في الخلفية
        debugPrint('City ID = ${cityModel.cId}');
        final weather = await WeatherService().getWeather(
          cityName: cityModel.name,
        );

        if (!context.mounted) return;

        weatherNotifier.setCityWeather(
          cityName: cityModel.name,
          weather: weather,
        );
      },
    );
  }
}

class GridFRItem extends StatelessWidget {
  const GridFRItem(
    this.placeModel,
    this.bestPLanModel, {
    super.key,
    required this.cityModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return DestinationCard(
      city: cityModel,
      onTap: () async {
        final tripso = ProviderScope.containerOf(
          context,
        ).read(tripsoProvider.notifier);
        final weatherNotifier = ProviderScope.containerOf(
          context,
        ).read(weatherProvider.notifier);

        // ✅ تحميل البيانات المرتبطة بالمدينة
        tripso.getUserData();
        tripso.getDataPlaces(cityModel.cId);
        tripso.getPopularPlace(cityModel.cId);
        tripso.getDataForCity(cityModel.cId);
        tripso.getAllBestPlan(cityModel.cId);

        // ✅ التنقل فورًا للشاشة التالية
        navigateTo(
          context,
          routeName: HomeLayout.routeName,
          arguments: ScreenArgs(
            cityModel: cityModel,
            placeModel: placeModel,
            bestPLanModel: bestPLanModel,
          ),
        );

        // ✅ تحميل الطقس في الخلفية
        debugPrint('City ID = ${cityModel.cId}');
        final weather = await WeatherService().getWeather(
          cityName: cityModel.name,
        );

        if (!context.mounted) return;

        weatherNotifier.setCityWeather(
          cityName: cityModel.name,
          weather: weather,
        );
      },
    );
  }
}

class GridPopularItem extends StatelessWidget {
  const GridPopularItem(
    this.placeModel,
    this.bestPLanModel, {
    super.key,
    required this.cityModel,
  });

  final CityModel cityModel;
  final PlaceModel placeModel;
  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    return DestinationCard(
      city: cityModel,
      onTap: () async {
        final tripso = ProviderScope.containerOf(
          context,
        ).read(tripsoProvider.notifier);
        final weatherNotifier = ProviderScope.containerOf(
          context,
        ).read(weatherProvider.notifier);

        // ✅ تحميل البيانات المرتبطة بالمدينة
        tripso.getUserData();
        tripso.getDataPlaces(cityModel.cId);
        tripso.getPopularPlace(cityModel.cId);
        tripso.getDataForCity(cityModel.cId);
        tripso.getAllBestPlan(cityModel.cId);

        // ✅ التنقل فورًا للشاشة التالية
        navigateTo(
          context,
          routeName: HomeLayout.routeName,
          arguments: ScreenArgs(
            cityModel: cityModel,
            placeModel: placeModel,
            bestPLanModel: bestPLanModel,
          ),
        );

        // ✅ تحميل الطقس في الخلفية
        debugPrint('City ID = ${cityModel.cId}');
        final weather = await WeatherService().getWeather(
          cityName: cityModel.name,
        );

        if (!context.mounted) return;

        weatherNotifier.setCityWeather(
          cityName: cityModel.name,
          weather: weather,
        );
      },
    );
  }
}
