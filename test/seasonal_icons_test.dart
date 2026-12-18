import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/app_gate.dart';

/// Guards the owner-controlled seasonal icon wiring: every variant the
/// Remote Config schema knows must ship real Android artwork and a
/// manifest alias pointing at it (not the default icon), so flipping
/// `seasonal_icon_variant` can never show the original icon under a
/// seasonal name.
void main() {
  const aliasByVariant = {
    'ramadan': '.MainActivityRamadan',
    'eid_fitr': '.MainActivityEidFitr',
    'eid_adha': '.MainActivityEidAdha',
  };

  test('known variants all have alias + artwork wired', () {
    expect(
      SeasonalConfig.knownIconVariants,
      aliasByVariant.keys.toSet(),
      reason: 'schema variants and shipped artwork must stay in sync',
    );

    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    for (final entry in aliasByVariant.entries) {
      final variant = entry.key;
      final icon = 'ic_launcher_$variant';

      expect(
        manifest,
        contains('android:name="${entry.value}"'),
        reason: 'missing activity-alias for $variant',
      );
      expect(
        manifest,
        contains('android:icon="@mipmap/$icon"'),
        reason: '$variant alias must use its own icon',
      );
      expect(
        manifest,
        contains('android:roundIcon="@mipmap/$icon"'),
        reason: '$variant alias must use its own round icon',
      );

      for (final path in [
        'android/app/src/main/res/mipmap-anydpi-v26/$icon.xml',
        'android/app/src/main/res/mipmap/$icon.xml',
        'android/app/src/main/res/drawable/${icon}_background.xml',
        'android/app/src/main/res/drawable/${icon}_foreground.xml',
        'design/seasonal-icons/$icon.svg',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: 'missing $path');
      }
    }
  });

  test('default launcher icon is untouched', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
  });
}
