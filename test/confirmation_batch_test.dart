import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Confirmation-round regressions (2026-12-19): the last 3 defects
/// from the Mac confirmation report, fixed in one PR.
void main() {
  test('guest copy never claims saving needs an account', () {
    final lib = Directory('lib');
    final offenders = <String>[];
    for (final entity in lib.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final text = entity.readAsStringSync();
      if (text.contains('saving needs an account') ||
          text.contains('الحفظ محتاج حساب')) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty);
    final home = File('lib/mobile/screens/home/home_screen.dart')
        .readAsStringSync();
    expect(home, contains('plans and saved places stay on this device'));
    expect(home, contains('بتتحفظ على جهازك'));
  });

  testWidgets('untinted chevron defaults to a theme color, never black', (
    tester,
  ) async {
    const variant = Color(0xFFB9C4D6);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: const ColorScheme.dark(onSurfaceVariant: variant),
        ),
        home: const Scaffold(body: TripsoIcon(TripsoIconName.chevL, size: 24)),
      ),
    );
    final graphic = tester.widgetList(find.byType(TripsoIcon)).single;
    expect(graphic, isA<TripsoIcon>());
    // The VectorGraphic inside must carry the theme tint filter.
    final filters = tester
        .widgetList(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == 'VectorGraphic',
          ),
        )
        .map((w) => (w as dynamic).colorFilter as ColorFilter?)
        .toList();
    expect(filters, hasLength(1));
    expect(filters.single, const ColorFilter.mode(variant, BlendMode.srcIn));
  });

  test('seasonal cleanup is queued for onStop, not next cold launch', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/hsmsoftware/tripso/MainActivity.kt',
    ).readAsStringSync();
    expect(kotlin, contains('pendingAliasCleanup'));
    expect(kotlin, contains('override fun onStop()'));
    expect(kotlin, contains('isChangingConfigurations'));
  });

  test('seasonal switch: one icon AND resume same place', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/hsmsoftware/tripso/MainActivity.kt',
    ).readAsStringSync();
    // Every component toggle spares the process.
    final toggles = 'setComponentEnabledSetting'.allMatches(kotlin).length;
    final dontKill = 'PackageManager.DONT_KILL_APP'.allMatches(kotlin).length;
    expect(toggles, greaterThan(0));
    expect(
      dontKill,
      greaterThanOrEqualTo(toggles),
      reason: 'every setComponentEnabledSetting must use DONT_KILL_APP',
    );
    // DONT_KILL_APP alone still destroys the activity, so the
    // engine is retained and reattached on recreate: same screen.
    expect(kotlin, contains('FlutterEngineCache'));
    expect(kotlin, contains('override fun provideFlutterEngine'));
    expect(
      kotlin,
      contains('override fun shouldDestroyEngineWithHost(): Boolean = false'),
    );
    // getCachedEngineId throws on first launch when cache is empty.
    expect(kotlin, isNot(contains('override fun getCachedEngineId')));
  });
}
