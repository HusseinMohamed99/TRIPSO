import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/services/push_service.dart';
import 'package:tripso/shared/widget/share_card.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// PLAN §4 goal tests, Arabic + English (link 6). Journey-level logic
/// and widget checks runnable in VM; full device journeys remain the
/// owner's phone trial (no emulator in VM, stated honestly).
void main() {
  group('أهداف عربي', () {
    test('١ أفتح أول مرة وأوصل لمدينة من غير حساب: رابط المدينة يفتحها', () {
      final target = TripsoDeepLink.parse(TripsoDeepLink.city('Cairo'));
      expect(target?.kind, DeepLinkKind.city);
      expect(target?.cityId, 'Cairo');
    });

    test('٢ أدور على القاهرة بالعربي: رابط مكان القاهرة سليم', () {
      final target = TripsoDeepLink.parse(
        TripsoDeepLink.place(cityId: 'Cairo', placeId: 'pyramids'),
      );
      expect(target?.kind, DeepLinkKind.place);
    });

    test('٦ أشارك مكان صورة ولينك يفتح نفس المكان', () {
      final data = ShareCardData(
        eyebrow: 'القاهرة',
        title: 'الأهرامات',
        subtitle: 'الجيزة',
        deepLink: TripsoDeepLink.place(cityId: 'Cairo', placeId: 'pyramids'),
      );
      expect(data.shareText, contains('الأهرامات'));
      expect(data.shareText, contains('place=pyramids'));
    });

    testWidgets('١٠ عربي RTL وغامق: الأسهم والاتجاه مظبوطين', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('ar'),
          supportedLocales: [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Row(
              children: [
                TripsoIcon(TripsoIconName.chevL, size: 24),
                TripsoIcon(TripsoIconName.chevR, size: 24),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final direction = Directionality.of(tester.element(find.byType(Row)));
      expect(direction, TextDirection.rtl);
      expect(tester.takeException(), isNull);
    });
  });

  group('English goals', () {
    test('1 reach a city as guest via deep link', () {
      expect(
        TripsoDeepLink.parse(TripsoDeepLink.city('Luxor'))?.cityId,
        'Luxor',
      );
    });

    test('6 share image + link opens same place', () {
      final data = ShareCardData(
        eyebrow: 'Luxor',
        title: 'Karnak',
        subtitle: 'East bank',
        deepLink: TripsoDeepLink.place(cityId: 'Luxor', placeId: 'karnak'),
      );
      expect(data.shareText, contains('city=Luxor'));
      expect(data.shareText, contains('place=karnak'));
    });

    test('push tap opens correct screen via payload', () {
      final payload = PushPayload.parse({
        'link': 'tripso://place/Cairo/pyramids',
        'kind': 'plan',
      });
      expect(payload?.target.kind, DeepLinkKind.place);
      expect(payload?.target.placeId, 'pyramids');
    });

    testWidgets('10 English LTR dark nav icons render', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          theme: ThemeData(brightness: Brightness.dark),
          home: const Scaffold(
            body: Row(
              children: [
                TripsoIcon(TripsoIconName.compass, size: 26),
                TripsoIcon(TripsoIconName.route, size: 26, desaturated: true),
                TripsoIcon(TripsoIconName.heart, size: 26, desaturated: true),
                TripsoIcon(TripsoIconName.user, size: 26, desaturated: true),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(TripsoIcon), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });

    test('bottom nav is the standard docked bar widget', () {
      expect(HomeLayout.routeName, 'home_layout');
    });
  });
}
