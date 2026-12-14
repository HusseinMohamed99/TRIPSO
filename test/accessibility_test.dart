import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/styles/colors.dart';

double _lum(Color c) => c.computeLuminance();

void main() {
  test('brassText meets WCAG AA 4.5:1 on paperCream', () {
    final ratio =
        (_lum(TripColors.paperCream) + 0.05) /
        (_lum(TripColors.brassText) + 0.05);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  testWidgets('text scaler clamp keeps 1.6 max, allows scaling up', (
    tester,
  ) async {
    late TextScaler seen;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: Builder(
          builder: (context) {
            seen = MediaQuery.textScalerOf(
              context,
            ).clamp(minScaleFactor: 0.8, maxScaleFactor: 1.6);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.scale(10), 16);
  });
}
