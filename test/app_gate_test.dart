import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/app_gate.dart';
import 'package:tripso/shared/services/remote_config_service.dart';
import 'package:tripso/shared/widget/app_gate_screens.dart';

Widget _wrap(Widget child, {String lang = 'ar', bool dark = false}) {
  return MaterialApp(
    locale: Locale(lang),
    supportedLocales: supportedLocales,
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(brightness: Brightness.light),
    darkTheme: ThemeData(brightness: Brightness.dark),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: child,
  );
}

void main() {
  group('version comparison', () {
    test('orders versions numerically, not lexically', () {
      expect(compareVersions('2.6.2', '2.6.10'), lessThan(0));
      expect(compareVersions('2.7.0', '2.6.9'), greaterThan(0));
      expect(compareVersions('2.6.2', '2.6.2'), 0);
      expect(compareVersions('2.6', '2.6.0'), 0);
      expect(compareVersions('2.6.2+13', '2.6.2'), 0);
    });

    test('unparsable versions fail open (compare equal)', () {
      expect(compareVersions('2.6.2', 'banana'), 0);
      expect(compareVersions('2.6.2', ''), 0);
      expect(compareVersions('2.6.2', null), 0);
      expect(parseVersion('1.2.x'), isNull);
    });

    test('appVersion const matches pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      expect(appVersion, match!.group(1));
    });
  });

  group('gate decision', () {
    test('below min supported = forced update', () {
      final gate = evaluateAppGate(
        currentVersion: '2.6.1',
        minSupportedVersion: '2.6.2',
      );
      expect(gate.state, AppGateState.forcedUpdate);
      expect(gate.blocksApp, isTrue);
    });

    test('below recommended = optional, snooze suppresses it', () {
      final now = DateTime(2026, 12, 18);
      expect(
        evaluateAppGate(
          currentVersion: '2.6.2',
          minSupportedVersion: '2.0.0',
          recommendedVersion: '2.7.0',
          now: now,
        ).state,
        AppGateState.optionalUpdate,
      );
      expect(
        evaluateAppGate(
          currentVersion: '2.6.2',
          recommendedVersion: '2.7.0',
          snoozedUntil: now.add(const Duration(days: 1)),
          now: now,
        ).state,
        AppGateState.open,
      );
      expect(
        evaluateAppGate(
          currentVersion: '2.6.2',
          recommendedVersion: '2.7.0',
          snoozedUntil: now.subtract(const Duration(days: 1)),
          now: now,
        ).state,
        AppGateState.optionalUpdate,
      );
    });

    test('maintenance wins over forced update', () {
      final gate = evaluateAppGate(
        currentVersion: '1.0.0',
        minSupportedVersion: '9.9.9',
        maintenanceMode: true,
      );
      expect(gate.state, AppGateState.maintenance);
    });

    test('empty/garbage config fails open', () {
      expect(evaluateAppGate(currentVersion: '2.6.2').state, AppGateState.open);
      expect(
        evaluateAppGate(
          currentVersion: '2.6.2',
          minSupportedVersion: 'oops',
          recommendedVersion: 'also-oops',
        ).state,
        AppGateState.open,
      );
    });

    test('update URL must be https with a host, else landing fallback', () {
      expect(
        validatedUpdateUrl('https://example.com/app'),
        'https://example.com/app',
      );
      expect(validatedUpdateUrl('http://example.com'), fallbackUpdateUrl);
      expect(validatedUpdateUrl('javascript:alert(1)'), fallbackUpdateUrl);
      expect(validatedUpdateUrl(''), fallbackUpdateUrl);
      expect(validatedUpdateUrl(null), fallbackUpdateUrl);
    });

    test('fallback update URL is the live uppercase TRIPSO landing', () {
      // GitHub Pages paths are case-sensitive: /tripso/ returns 404,
      // /TRIPSO/ is the published landing (verified live 2026-12-18).
      expect(fallbackUpdateUrl, 'https://husseinmohamed99.github.io/TRIPSO/');
    });
  });

  group('seasonal icon + occasion banner schema (Stage 3 renders)', () {
    test('safe defaults: original icon, banner off', () {
      const config = SeasonalConfig();
      expect(config.effectiveIconVariant, '');
      expect(
        config.bannerShouldShow(
          now: DateTime(2026, 3, 1),
          shownCount: 0,
          languageCode: 'ar',
        ),
        isFalse,
      );
    });

    test('known variants pass, unknown fall back to original', () {
      expect(
        const SeasonalConfig(iconVariant: 'ramadan').effectiveIconVariant,
        'ramadan',
      );
      expect(
        const SeasonalConfig(iconVariant: 'Eid_Fitr').effectiveIconVariant,
        'eid_fitr',
      );
      expect(
        const SeasonalConfig(iconVariant: 'halloween').effectiveIconVariant,
        '',
      );
    });

    test('banner respects period, cap and language text', () {
      final config = SeasonalConfig.fromValues(
        bannerEnabled: true,
        bannerTextAr: 'رمضان كريم',
        bannerTextEn: 'Ramadan Kareem',
        bannerStart: '2026-02-18',
        bannerEnd: '2026-03-20',
        bannerMaxShows: 1,
      );
      bool show(DateTime now, int count, [String lang = 'ar']) => config
          .bannerShouldShow(now: now, shownCount: count, languageCode: lang);
      expect(show(DateTime(2026, 2, 17), 0), isFalse); // before period
      expect(show(DateTime(2026, 2, 18), 0), isTrue); // first day
      expect(show(DateTime(2026, 3, 1), 1), isFalse); // cap reached
      expect(show(DateTime(2026, 3, 20), 0), isFalse); // end exclusive
      expect(show(DateTime(2026, 3, 1), 0, 'en'), isTrue);
    });

    test('garbage dates/max-shows never show the banner', () {
      final config = SeasonalConfig.fromValues(
        bannerEnabled: true,
        bannerTextAr: 'x',
        bannerStart: 'not-a-date',
        bannerMaxShows: 0,
      );
      expect(
        config.bannerShouldShow(
          now: DateTime(2026, 3, 1),
          shownCount: 0,
          languageCode: 'ar',
        ),
        isFalse,
      );
    });

    test('remote config defaults are the safe defaults', () {
      final rc = RemoteConfigService.instance;
      rc.debugSetValues(const {});
      expect(rc.maintenanceMode, isFalse);
      expect(rc.seasonal.effectiveIconVariant, '');
      expect(rc.seasonal.bannerEnabled, isFalse);
      expect(rc.gate.state, AppGateState.open);
    });
  });

  group('gate screens ar/en light/dark', () {
    for (final lang in ['ar', 'en']) {
      for (final dark in [false, true]) {
        testWidgets('forced update $lang dark=$dark', (tester) async {
          await tester.pumpWidget(
            _wrap(
              const ForcedUpdateScreen(updateUrl: fallbackUpdateUrl),
              lang: lang,
              dark: dark,
            ),
          );
          await tester.pump();
          expect(
            find.text(
              lang == 'ar' ? 'وقت تحديث TRIPSO' : 'Time to update TRIPSO',
            ),
            findsOneWidget,
          );
          expect(
            find.text(lang == 'ar' ? 'حدّث دلوقتي' : 'Update now'),
            findsOneWidget,
          );
        });

        testWidgets('maintenance $lang dark=$dark', (tester) async {
          await tester.pumpWidget(
            _wrap(
              MaintenanceGateScreen(until: DateTime(2026, 12, 19, 9, 30)),
              lang: lang,
              dark: dark,
            ),
          );
          await tester.pump();
          expect(
            find.text(
              lang == 'ar'
                  ? 'التطبيق تحت الصيانة'
                  : 'TRIPSO is under maintenance',
            ),
            findsOneWidget,
          );
          expect(find.textContaining('2026-12-19'), findsOneWidget);
        });
      }
    }

    testWidgets('maintenance shows Hussein message when provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const MaintenanceGateScreen(message: 'بنرجع قريب')),
      );
      await tester.pump();
      expect(find.text('بنرجع قريب'), findsOneWidget);
    });

    testWidgets('optional prompt is dismissible with Later', (tester) async {
      var later = false;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showOptionalUpdatePrompt(
                  context,
                  updateUrl: fallbackUpdateUrl,
                  onLater: () => later = true,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('في نسخة أحدث من TRIPSO'), findsOneWidget);
      await tester.tap(find.text('بعدين'));
      await tester.pumpAndSettle();
      expect(later, isTrue);
      expect(find.text('في نسخة أحدث من TRIPSO'), findsNothing);
    });
  });
}
