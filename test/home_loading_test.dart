import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:provider/provider.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';

class _CityCubit extends TripsoCubit {
  void finishLoadingCities() {
    city = [
      CityModel(
        name: 'Luxor',
        cId: 'luxor',
        image: '',
        history: '',
        country: 'Egypt',
        isPopular: true,
      ),
    ];
    emit(GetCityDataSuccessState());
  }
}

class _FontManifest implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in ['Outfit', 'Fraunces'])
      for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        'test-fonts/$family-$weight.ttf',
  ];

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('city result renders Explore while weather remains unavailable', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    fonts.assetManifest = _FontManifest();
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (message) async {
        final key = utf8.decode(
          message!.buffer.asUint8List(
            message.offsetInBytes,
            message.lengthInBytes,
          ),
        );
        if (key.startsWith('test-fonts/')) return ByteData(0);
        final file = File(key);
        return file.existsSync()
            ? ByteData.sublistView(file.readAsBytesSync())
            : null;
      },
    );
    addTearDown(() {
      fonts.clearCache();
      fonts.assetManifest = null;
      GoogleFonts.config.allowRuntimeFetching = true;
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      );
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cubit = _CityCubit();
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
            child: const MaterialApp(home: HomeLayout()),
          ),
        ),
      ),
    );
    await tester.pump();
    cubit.finishLoadingCities();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(weather.weatherData, isNull);
    expect(find.text('1 destinations waiting for you'), findsOneWidget);
    expect(find.text('Luxor'), findsOneWidget);
    expect(find.text('Surprise me'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
