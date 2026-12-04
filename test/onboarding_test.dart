import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/shared/network/cache_helper.dart';

// Supply test font assets so gesture tests never fetch Google Fonts.
class _FontManifest implements AssetManifest {
  @override
  List<String> listAssets() => [
    'test-fonts/Poppins-Regular.ttf',
    'test-fonts/Poppins-SemiBold.ttf',
  ];

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    GoogleFonts.config.allowRuntimeFetching = false;
    fonts.assetManifest = _FontManifest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          if (key.startsWith('test-fonts/')) return ByteData(0);
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  tearDown(() {
    fonts.clearCache();
    fonts.assetManifest = null;
    GoogleFonts.config.allowRuntimeFetching = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  Future<void> showIntro(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => MaterialApp(
          home: const PrefScreen(),
          routes: {
            CitiesScreen.routeName: (_) =>
                const Scaffold(body: Text('Home destination')),
          },
        ),
      ),
    );
    // FadeAnimation starts after a timer; pumpAndSettle alone can finish
    // before the delayed footer animation has even started.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Next and swipe advance slides; Skip persists completion and opens Home',
    (tester) async {
      await showIntro(tester);
      final pageView = tester.widget<PageView>(find.byType(PageView));
      expect(pageView.controller!.page, 0);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(pageView.controller!.page, 1);

      await tester.drag(find.byType(PageView), const Offset(-350, 0));
      await tester.pumpAndSettle();
      expect(pageView.controller!.page, 2);

      await tester.tap(find.text('skip'));
      await tester.pumpAndSettle();
      expect(CacheHelper.getData(key: 'Pref'), isTrue);
      expect(find.text('Home destination'), findsOneWidget);
      expect(find.byType(PrefScreen), findsNothing);
    },
  );

  testWidgets('Get Started completes the last slide and opens Home', (
    tester,
  ) async {
    await showIntro(tester);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(CacheHelper.getData(key: 'Pref'), isTrue);
    expect(find.text('Home destination'), findsOneWidget);
  });
}
