import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/styles/theme.dart';

void main() {
  testWidgets('Route identity tokens match DESIGN.md (no Atlas cream/serif)', (
    tester,
  ) async {
    // ThemeApp text sizes use ScreenUtil .sp, which needs initialization
    // before the theme getters run.
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => const SizedBox.shrink(),
      ),
    );
    expect(TripColors.lightBackground, const Color(0xFFEEF3FF));
    expect(TripColors.lightCard, const Color(0xFFFFFFFF));
    expect(TripColors.cobalt, const Color(0xFF2456E6));
    expect(TripColors.coral, const Color(0xFFFF5A3C));
    expect(TripColors.darkBackground, const Color(0xFF071426));
    expect(TripColors.darkCard, const Color(0xFF0E2242));
    expect(ThemeApp.lightTheme.scaffoldBackgroundColor, TripColors.mist);
    expect(ThemeApp.darkTheme.scaffoldBackgroundColor, TripColors.night);
    expect(
      ThemeApp.lightTheme.textTheme.headlineLarge!.fontWeight,
      FontWeight.w800,
    );
  });

  test('Arabic bottom-nav labels match the approved preview', () {
    appLocale.value = const Locale('ar');
    expect(trStatic('explore'), 'اكتشف');
    expect(trStatic('plan'), 'خطتي');
    expect(trStatic('search'), 'بحث');
    expect(trStatic('wishlist'), 'المحفوظة');
    expect(trStatic('profile'), 'حسابي');
    expect(trStatic('intro_0'), 'اختار وجهتك');
    expect(trStatic('intro_2'), 'رتّب أيامك على المسار');
  });

  test('no serif/mono display fonts and no passkey copy in auth screens', () {
    final lib = Directory('lib');
    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      expect(source, isNot(contains('dmSerifDisplay')), reason: file.path);
      expect(source, isNot(contains('ibmPlexMono')), reason: file.path);
    }
    for (final dir in ['sign_in', 'sign_up', 'password']) {
      for (final file in Directory(
        'lib/mobile/screens/$dir',
      ).listSync(recursive: true).whereType<File>()) {
        final source = file.readAsStringSync().toLowerCase();
        expect(source, isNot(contains('passkey')), reason: file.path);
        expect(source, isNot(contains('مفتاح المرور')), reason: file.path);
      }
    }
  });
}
