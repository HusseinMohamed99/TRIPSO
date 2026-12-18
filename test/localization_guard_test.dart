import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// Guard against hardcoded UI strings creeping back (Stage 1 Arabic
/// completeness). This app has no ARB files: the map in app_locale.dart
/// is the single localization source, reached via context.tr/trStatic.
///
/// The scan targets the shapes that actually shipped English-only text
/// before: literal arguments to Text/title/label/hint/tooltip and
/// toast/dialog text. Bilingual `ar ? '…' : '…'` ternaries, data keys
/// (categories, route names, country names), file stems and brand text
/// are not flagged — they are either already bilingual or not UI copy.
void main() {
  test('ar/en key parity (sky_* weather keys are Arabic-only by design)', () {
    final sets = appStringKeySets;
    final en = sets['en']!;
    final ar = sets['ar']!;
    final missingAr = en.difference(ar);
    final missingEn = ar.difference(en).where((k) => !k.startsWith('sky_'));
    expect(missingAr, isEmpty, reason: 'keys missing Arabic: $missingAr');
    expect(missingEn, isEmpty, reason: 'keys missing English: $missingEn');
    // ignore: avoid_print
    print('localization keys: en=${en.length} ar=${ar.length}');
  });

  test('no hardcoded English/Arabic UI literals in screens/widgets', () {
    final roots = [
      Directory('lib/mobile'),
      Directory('lib/layout'),
      Directory('lib/shared/widget'),
      Directory('lib/shared/components'),
    ];
    // Literal directly in a UI-text position.
    final uiLiteral = RegExp(
      r"""(?:Text|title|label|hint|hintText|labelText|tooltip|semanticsLabel|text|message|subtitle|eyebrow|negActionTitle|posActionTitle)\s*[:\(]\s*(?:const\s+)?'([^']*[A-Za-z\u0600-\u06FF]{3,}[^']*)'""",
    );
    const allowed = <String>{
      'TRIPSO',
      'EGP',
      'Compass', // semantics fallback in atlas_widgets (localized below)
    };
    final violations = <String>[];
    for (final root in roots) {
      for (final entity in root.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trim().startsWith('//')) continue;
          // Bilingual ternary on the same line is already localized.
          if (line.contains('ar ?') || line.contains('_ar ?')) continue;
          for (final match in uiLiteral.allMatches(line)) {
            final literal = match.group(1)!.trim();
            if (allowed.contains(literal)) continue;
            // Localization keys passed as data, and brand wordmark.
            if (RegExp(r'^[a-z]+_\d+$').hasMatch(literal)) continue;
            if (literal.startsWith('TRIPSO') || literal == 'TRIPS') continue;
            if (literal.contains(r'${')) continue; // interpolated data
            violations.add('${entity.path}:${i + 1}: $literal');
          }
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason:
          'Hardcoded UI strings must go through context.tr/trStatic:\n'
          '${violations.join('\n')}',
    );
  });

  test('reminder + gate strings exist in Arabic', () {
    final previous = appLocale.value;
    addTearDown(() => appLocale.value = previous);
    appLocale.value = const Locale('ar');
    expect(trStatic('reminder_title', {'city': 'القاهرة'}), contains('بكره'));
    expect(trStatic('update_now'), 'حدّث دلوقتي');
    appLocale.value = const Locale('en');
    expect(trStatic('reminder_title', {'city': 'Cairo'}), contains('tomorrow'));
  });
}
