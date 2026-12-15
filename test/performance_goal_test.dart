import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/search_debouncer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('أبحث بسرعة من غير طلبات مكررة', () {
    fakeAsync((async) {
      final debouncer = SearchDebouncer();
      var runs = 0;
      debouncer.schedule('c|History|null', () => runs++);
      async.elapse(const Duration(milliseconds: 100));
      debouncer.schedule('ca|History|null', () => runs++);
      async.elapse(const Duration(milliseconds: 100));
      debouncer.schedule('cai|History|null', () => runs++);
      async.elapse(const Duration(milliseconds: 349));
      expect(runs, 0);
      async.elapse(const Duration(milliseconds: 1));
      expect(runs, 1);
      debouncer.schedule('cai|History|null', () => runs++);
      async.elapse(const Duration(seconds: 1));
      expect(runs, 1);
      debouncer.dispose();
    });
  });

  test('تظهر هوية البوصلة من ملف متجهي مُجمّع وقت البناء', () async {
    final bytes = await rootBundle.load('assets/icons/compass_mark.svg');
    expect(bytes.lengthInBytes, greaterThan(0));
  });
}
