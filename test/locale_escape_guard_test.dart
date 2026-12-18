import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/localization/app_locale.dart';

void main() {
  test('country_days_stops has a real newline in both languages', () {
    for (final lang in ['en', 'ar']) {
      appLocale.value = Locale(lang);
      final text = trStatic('country_days_stops', {
        'country': 'UAE',
        'days': '1',
        'stops': '1',
      });
      expect(text, contains('\n'), reason: lang);
      expect(text, isNot(contains(r'\n')), reason: lang);
    }
    appLocale.value = const Locale('en');
  });

  test('no locale string contains a literal escape sequence', () {
    var audited = 0;
    for (final entry in appStringValues.entries) {
      for (final value in entry.value) {
        audited++;
        expect(value, isNot(contains(r'\n')), reason: '${entry.key}: $value');
        expect(value, isNot(contains(r'\t')), reason: '${entry.key}: $value');
      }
    }
    expect(audited, greaterThan(1000));
  });
}
