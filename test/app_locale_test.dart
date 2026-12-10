import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/network/cache_helper.dart';

void main() {
  testWidgets('arabic locale translates and is RTL', (tester) async {
    late String explore;
    late TextDirection direction;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) {
            explore = context.tr('explore');
            direction = Directionality.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(explore, 'استكشف');
    expect(direction, TextDirection.rtl);
  });

  test('saved locale persists', () async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    await saveAppLocale(const Locale('ar'));
    expect(appLocale.value.languageCode, 'ar');
    appLocale.value = const Locale('en');
    await loadAppLocale();
    expect(appLocale.value.languageCode, 'ar');
  });
}
