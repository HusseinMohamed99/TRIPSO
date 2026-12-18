// Standalone Settings / Notifications / Fingerprint (preview 61/62/66),
// onboarding interests (step 4) and the appmark route motif (steps 2-4).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/mobile/screens/profile/my_profile.dart';
import 'package:tripso/mobile/screens/profile/settings_screens.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/interests.dart';
import 'package:tripso/shared/services/notification_service.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/theme_mode.dart';
import 'package:tripso/shared/widget/route_motif.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

import 'support/widget_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    appLocale.value = const Locale('en');
    appThemeMode.value = ThemeMode.light;
  });

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    String locale = 'en',
    bool dark = false,
    TripsoNotifier? tripso,
  }) async {
    appLocale.value = Locale(locale);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, _) => ProviderScope(
          overrides: [
            if (tripso != null) tripsoProvider.overrideWith(() => tripso),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            supportedLocales: supportedLocales,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
            home: home,
            routes: {
              SettingsScreen.routeName: (_) => const SettingsScreen(),
              NotificationsScreen.routeName: (_) => const NotificationsScreen(),
              FingerprintScreen.routeName: (_) => const FingerprintScreen(),
              CitiesScreen.routeName: (_) =>
                  const Scaffold(body: Text('Home destination')),
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Flush async vector-icon/font callbacks before disposal.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  testWidgets('profile rows navigate to settings and notifications', (
    tester,
  ) async {
    final tripso = TripsoNotifier()
      ..userModel = UserModel(
        firstName: 'Test',
        lastName: 'Traveller',
        email: 'traveller@example.com',
        phone: '',
      );
    await pump(tester, const Scaffold(body: MyProfileScreen()), tripso: tripso);
    // Toggles no longer live inside profile.
    expect(find.byType(Switch), findsNothing);
    await tester.ensureVisible(find.text('Settings'));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Data saver'), findsOneWidget);
    // Settings -> notifications row.
    await tester.ensureVisible(find.text('Notifications & reminders'));
    await tester.tap(find.text('Notifications & reminders'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notifications categories persist locally, gated by master', (
    tester,
  ) async {
    await CacheHelper.saveData(
      key: 'tripso_notifications_enabled',
      value: true,
    );
    await pump(tester, const NotificationsScreen());
    expect(find.text('Reminder before your trip'), findsOneWidget);
    final weekend = find.byKey(const ValueKey('notif-weekend-switch'));
    await tester.ensureVisible(weekend);
    await tester.tap(weekend);
    await tester.pumpAndSettle();
    expect(NotificationService.instance.categoryEnabled('weekend'), isFalse);
    expect(CacheHelper.getData(key: 'tripso_notif_weekend'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fingerprint screen is plain language only, ar + en', (
    tester,
  ) async {
    var enabled = false;
    await pump(
      tester,
      FingerprintScreen(
        initialEnabled: false,
        onEnable: () async => enabled = true,
      ),
      locale: 'ar',
    );
    expect(find.text('الدخول بالبصمة'), findsWidgets);
    expect(find.textContaining('مفتاح المرور'), findsNothing);
    expect(find.textContaining('passkey'), findsNothing);
    await tester.tap(find.text('فعّل الدخول بالبصمة'));
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
    expect(CacheHelper.getData(key: FingerprintScreen.enabledKey), isTrue);
    expect(find.text('مفعّل'), findsOneWidget);
    expect(find.text('إلغاء الدخول بالبصمة'), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('settings back chevron points right in ar, left in en', (
    tester,
  ) async {
    await pump(tester, const SettingsScreen(), locale: 'ar', dark: true);
    expect(find.text('الإعدادات'), findsOneWidget);
    final arIcons = tester
        .widgetList<TripsoIcon>(find.byType(TripsoIcon))
        .map((i) => i.icon);
    expect(arIcons, contains(TripsoIconName.chevR)); // back
    expect(arIcons, contains(TripsoIconName.chevL)); // forward row
    expect(tester.takeException(), isNull);

    await pump(tester, const SettingsScreen());
    final enIcons = tester
        .widgetList<TripsoIcon>(find.byType(TripsoIcon))
        .map((i) => i.icon);
    expect(enIcons, contains(TripsoIconName.chevL)); // back
    expect(enIcons, contains(TripsoIconName.chevR)); // forward row
    expect(tester.takeException(), isNull);
  });

  testWidgets('interests select and persist from onboarding page 2', (
    tester,
  ) async {
    await pump(tester, const PrefScreen(), locale: 'ar');
    expect(find.byType(AppmarkRouteMotif), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('إيه اللي يشدّك؟'), findsOneWidget);
    final row = find.byKey(const ValueKey('interests-row'));
    expect(row, findsOneWidget);
    // One horizontal row, never wrapping.
    final list = tester.widget<ListView>(row);
    expect(list.scrollDirection, Axis.horizontal);
    await tester.tap(find.text('تاريخ وآثار'));
    await tester.pumpAndSettle();
    expect(TripInterests.load(), {'history'});
    await tester.drag(row, const Offset(300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بحر وشواطئ'));
    await tester.pumpAndSettle();
    expect(TripInterests.load(), {'history', 'sea'});
    expect(CacheHelper.getData(key: TripInterests.storageKey), 'history,sea');
    await tester.tap(find.text('ابدأ كضيف'));
    await tester.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
    expect(TripInterests.load(), {'history', 'sea'});
  });

  testWidgets('settings screens fit 320px width without overflow', (
    tester,
  ) async {
    for (final screen in [
      const SettingsScreen(),
      const NotificationsScreen(),
      const FingerprintScreen(initialEnabled: true),
    ]) {
      await pump(tester, screen, locale: 'ar');
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$screen');
    }
  });

  test('zero passkey copy in auth flows (DESIGN.md §14)', () {
    for (final dir in [
      'lib/mobile/screens/sign_in',
      'lib/mobile/screens/sign_up',
      'lib/mobile/screens/password',
      'lib/mobile/screens/on_boarding',
      'lib/mobile/screens/splash',
    ]) {
      for (final file in Directory(dir).listSync().whereType<File>()) {
        final text = file.readAsStringSync().toLowerCase();
        expect(text, isNot(contains('passkey')), reason: file.path);
        expect(text, isNot(contains('مفتاح المرور')), reason: file.path);
        expect(text, isNot(contains('بصمة')), reason: file.path);
      }
    }
    // Fingerprint screen copy stays plain too.
    final settings = File('lib/mobile/screens/profile/settings_screens.dart')
        .readAsStringSync();
    expect(settings, contains('الدخول بالبصمة'));
    expect(settings.toLowerCase(), isNot(contains('passkey_title')));
    expect(settings, isNot(contains('مفتاح المرور')));
  });
}
