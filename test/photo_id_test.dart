import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/photo_id.dart';

void main() {
  test('confident pyramid label matches', () {
    final m = matchPhoto({'pyramid': 0.92, 'sky': 0.8});
    expect(m.isSure, isTrue);
    expect(m.entry!.id, 'pyramid');
  });
  test('low confidence is honestly not sure', () {
    final m = matchPhoto({'pyramid': 0.4});
    expect(m.isSure, isFalse);
    expect(m.entry, isNull);
  });
  test('unknown labels are not sure', () {
    expect(matchPhoto({'cat': 0.99}).isSure, isFalse);
  });
}
