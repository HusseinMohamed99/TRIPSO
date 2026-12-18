import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/mobile/screens/splash/splash_screen.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';

import 'support/widget_fonts.dart';

class _AtlasFonts implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in ['Outfit', 'Fraunces', 'DMSerifDisplay'])
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ])
        'test-fonts/$family-$weight.ttf',
  ];

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();
  var probeCalls = 0;
  const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
  const events = MethodChannel('dev.fluttercommunity.plus/connectivity_status');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    uId = null;
    probeCalls = 0;
    fonts.assetManifest = _AtlasFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          if (key == 'AssetManifest.bin') {
            return const StandardMessageCodec().encodeMessage(
              <String, Object>{},
            );
          }
          if (key.startsWith('test-fonts/')) return ByteData(0);
          final file = File(key);
          return file.existsSync()
              ? ByteData.sublistView(file.readAsBytesSync())
              : null;
        });
    for (final channel in [connectivity, events]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            probeCalls++;
            return ['none'];
          });
    }
  });

  tearDown(() {
    for (final channel in [connectivity, events]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    }
    uId = null;
  });

  Widget splash({GlobalKey<NavigatorState>? navigatorKey}) => ScreenUtilInit(
    designSize: const Size(360, 690),
    builder: (_, child) => MaterialApp(
      navigatorKey: navigatorKey,
      home: const SplashScreen(),
      routes: {
        CitiesScreen.routeName: (_) =>
            const Scaffold(body: Text('Home destination')),
        PrefScreen.routeName: (_) =>
            const Scaffold(body: Text('Intro destination')),
      },
    ),
  );

  for (final destination in ['intro', 'completed intro', 'signed in']) {
    testWidgets('two-second routing is unchanged: $destination', (
      tester,
    ) async {
      if (destination == 'completed intro') {
        await CacheHelper.saveData(key: 'Pref', value: true);
      }
      if (destination == 'signed in') uId = 'signed-in-user';
      await tester.pumpWidget(splash());
      await tester.pump(const Duration(milliseconds: 1999));
      expect(find.byType(SplashScreenBody), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(
        find.text(
          destination == 'intro' ? 'Intro destination' : 'Home destination',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect(probeCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('leaving splash cancels its delayed callbacks', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(splash(navigatorKey: navigator));
    await tester.pump(const Duration(seconds: 1));
    navigator.currentState!.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('External destination')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('External destination'), findsOneWidget);
    expect(uId, isNull);
    expect(probeCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home renders cities without a reachability modal', (
    tester,
  ) async {
    final tripso = TripsoNotifier();
    tripso.city = [
      CityModel(
        name: 'Milan',
        cId: 'Milan',
        image: '',
        history: '',
        country: 'Italy',
        isPopular: true,
      ),
    ];
    final container = ProviderContainer(
      overrides: [tripsoProvider.overrideWith(() => tripso)],
    );
    container.read(tripsoProvider.notifier);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: CitiesScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    // Hero, station card and section all name the featured city.
    expect(find.text('Milan'), findsWidgets);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(probeCalls, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });
}
