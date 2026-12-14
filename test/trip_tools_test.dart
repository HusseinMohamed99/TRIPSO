import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/trip_tools.dart';

Expense _exp(String label, String category, double amount, String currency) =>
    Expense(
      id: label,
      label: label,
      category: category,
      amount: amount,
      currency: currency,
      date: DateTime(2026, 12, 14),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });

  group('packing', () {
    test('starter list is localized and categorized', () {
      final ar = TripTools.starterPacking('ar');
      final en = TripTools.starterPacking('en');
      expect(ar.length, en.length);
      expect(ar.first.label, contains('بطاقة'));
      expect(en.first.label, contains('passport'));
      expect(ar.every((i) => !i.packed), isTrue);
      expect(
        ar.every((i) => TripTools.packingCategories.contains(i.category)),
        isTrue,
      );
    });

    test('category labels ar/en', () {
      expect(TripTools.categoryLabel('food', 'ar'), 'أكل');
      expect(TripTools.categoryLabel('food', 'en'), 'Food');
      expect(TripTools.categoryLabel('unknown', 'en'), 'unknown');
    });
  });

  group('expenses totals', () {
    final expenses = [
      _exp('Taxi', 'transport', 150, 'EGP'),
      _exp('Lunch', 'food', 200.5, 'EGP'),
      _exp('Ticket', 'tickets', 60, 'EGP'),
      _exp('Hotel', 'stay', 50, 'USD'),
    ];

    test('totals per currency are never mixed', () {
      final totals = TripTools.totalsByCurrency(expenses);
      expect(totals['EGP'], 410.5);
      expect(totals['USD'], 50);
    });

    test('totals per category within one currency', () {
      final byCategory = TripTools.totalsByCategory(expenses, 'EGP');
      expect(byCategory['transport'], 150);
      expect(byCategory['food'], 200.5);
      expect(byCategory.containsKey('stay'), isFalse);
    });

    test('invalid expenses are rejected on load', () {
      expect(Expense.fromJson({'label': '', 'amount': 10}), isNull);
      expect(Expense.fromJson({'label': 'x', 'amount': -1}), isNull);
      expect(Expense.fromJson({'label': 'x', 'amount': 'abc'}), isNull);
    });
  });

  group('export text', () {
    test('Arabic export has checklist, expenses and total', () {
      final text = TripTools.exportText(
        packing: const [
          PackingItem(id: 'a', label: 'شاحن', category: 'tech', packed: true),
          PackingItem(
            id: 'b',
            label: 'قبعة',
            category: 'clothes',
            packed: false,
          ),
        ],
        expenses: [_exp('تاكسي', 'transport', 150, 'EGP')],
        languageCode: 'ar',
      );
      expect(text, contains('[x] شاحن'));
      expect(text, contains('[ ] قبعة'));
      expect(text, contains('تاكسي: 150 EGP'));
      expect(text, contains('الإجمالي: 150 EGP'));
    });

    test('English export mirrors it', () {
      final text = TripTools.exportText(
        packing: const [],
        expenses: [_exp('Taxi', 'transport', 150, 'EGP')],
        languageCode: 'en',
      );
      expect(text, contains('Total: 150 EGP'));
    });
  });

  group('store', () {
    test('packing and expenses persist locally', () async {
      await TripToolsStore.savePacking(TripTools.starterPacking('en'));
      await TripToolsStore.saveExpenses([
        _exp('Taxi', 'transport', 150, 'EGP'),
      ]);
      expect(TripToolsStore.packing, isNotEmpty);
      expect(TripToolsStore.expenses.single.label, 'Taxi');
      // Saving one does not clobber the other.
      await TripToolsStore.savePacking(const []);
      expect(TripToolsStore.packing, isEmpty);
      expect(TripToolsStore.expenses, hasLength(1));
    });
  });
}
