import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/notification_service.dart';

void main() {
  test('reminder is 09:00 the day before start', () {
    final t = NotificationService.reminderTime(
      DateTime(2027, 1, 10),
      DateTime(2027, 1, 1),
    );
    expect(t, DateTime(2027, 1, 9, 9));
  });
  test('past reminder is null', () {
    expect(
      NotificationService.reminderTime(
        DateTime(2027, 1, 2),
        DateTime(2027, 1, 5),
      ),
      isNull,
    );
  });
}
