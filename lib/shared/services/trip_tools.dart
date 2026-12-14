import 'dart:convert';

import 'package:tripso/shared/network/cache_helper.dart';

/// Packing checklist + expense tracker, stored locally only.
/// User data only — totals are sums of what the user entered,
/// currencies are never converted or invented.
class PackingItem {
  const PackingItem({
    required this.id,
    required this.label,
    required this.category,
    required this.packed,
  });

  final String id;
  final String label;
  final String category;
  final bool packed;

  PackingItem copyWith({bool? packed}) => PackingItem(
    id: id,
    label: label,
    category: category,
    packed: packed ?? this.packed,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'category': category,
    'packed': packed,
  };

  static PackingItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final label = '${raw['label'] ?? ''}'.trim();
    if (label.isEmpty) return null;
    return PackingItem(
      id: '${raw['id'] ?? label}',
      label: label,
      category: '${raw['category'] ?? 'other'}',
      packed: raw['packed'] == true,
    );
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.label,
    required this.category,
    required this.amount,
    required this.currency,
    required this.date,
  });

  final String id;
  final String label;
  final String category;
  final double amount;
  final String currency;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'category': category,
    'amount': amount,
    'currency': currency,
    'date': date.toIso8601String(),
  };

  static Expense? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final label = '${raw['label'] ?? ''}'.trim();
    final amount = raw['amount'] is num
        ? (raw['amount'] as num).toDouble()
        : double.tryParse('${raw['amount'] ?? ''}');
    if (label.isEmpty || amount == null || amount < 0) return null;
    return Expense(
      id: '${raw['id'] ?? label}',
      label: label,
      category: '${raw['category'] ?? 'other'}',
      amount: amount,
      currency: '${raw['currency'] ?? 'EGP'}'.trim().isEmpty
          ? 'EGP'
          : '${raw['currency']}'.trim(),
      date: DateTime.tryParse('${raw['date'] ?? ''}') ?? DateTime(2000),
    );
  }
}

class TripTools {
  TripTools._();

  static const packingCategories = [
    'documents',
    'clothes',
    'health',
    'tech',
    'other',
  ];
  static const expenseCategories = [
    'transport',
    'food',
    'tickets',
    'stay',
    'shopping',
    'other',
  ];

  static String categoryLabel(String category, String languageCode) {
    const ar = {
      'documents': 'أوراق',
      'clothes': 'ملابس',
      'health': 'صحة',
      'tech': 'تقنية',
      'transport': 'مواصلات',
      'food': 'أكل',
      'tickets': 'تذاكر',
      'stay': 'إقامة',
      'shopping': 'تسوق',
      'other': 'أخرى',
    };
    const en = {
      'documents': 'Documents',
      'clothes': 'Clothes',
      'health': 'Health',
      'tech': 'Tech',
      'transport': 'Transport',
      'food': 'Food',
      'tickets': 'Tickets',
      'stay': 'Stay',
      'shopping': 'Shopping',
      'other': 'Other',
    };
    return (languageCode == 'ar' ? ar : en)[category] ?? category;
  }

  /// Starter checklist (generic travel items, user-editable).
  static List<PackingItem> starterPacking(String languageCode) {
    final ar = languageCode == 'ar';
    final items = <(String, String, String)>[
      (
        'id-card',
        ar ? 'بطاقة الهوية / جواز السفر' : 'ID / passport',
        'documents',
      ),
      (
        'tickets-doc',
        ar ? 'التذاكر والحجوزات' : 'Tickets & bookings',
        'documents',
      ),
      ('charger', ar ? 'شاحن الهاتف' : 'Phone charger', 'tech'),
      ('power-bank', ar ? 'باور بانك' : 'Power bank', 'tech'),
      ('sunscreen', ar ? 'واقي شمس' : 'Sunscreen', 'health'),
      ('meds', ar ? 'الأدوية الشخصية' : 'Personal medication', 'health'),
      ('water', ar ? 'زجاجة مياه' : 'Water bottle', 'other'),
      (
        'shoes',
        ar ? 'حذاء مريح للمشي' : 'Comfortable walking shoes',
        'clothes',
      ),
      ('hat', ar ? 'قبعة' : 'Hat', 'clothes'),
      ('cash', ar ? 'نقود وبطاقة دفع' : 'Cash & payment card', 'documents'),
    ];
    return [
      for (final (id, label, category) in items)
        PackingItem(id: id, label: label, category: category, packed: false),
    ];
  }

  /// Totals per currency — never mixed or converted.
  static Map<String, double> totalsByCurrency(List<Expense> expenses) {
    final totals = <String, double>{};
    for (final e in expenses) {
      totals[e.currency] = (totals[e.currency] ?? 0) + e.amount;
    }
    return totals;
  }

  static Map<String, double> totalsByCategory(
    List<Expense> expenses,
    String currency,
  ) {
    final totals = <String, double>{};
    for (final e in expenses.where((e) => e.currency == currency)) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  static String formatAmount(double amount) =>
      amount % 1 == 0 ? '${amount.toInt()}' : amount.toStringAsFixed(2);

  /// Plain-text export for share/copy.
  static String exportText({
    required List<PackingItem> packing,
    required List<Expense> expenses,
    required String languageCode,
  }) {
    final ar = languageCode == 'ar';
    final buffer = StringBuffer()
      ..writeln(ar ? 'قائمة التجهيز — TRIPSO' : 'Packing list — TRIPSO');
    for (final item in packing) {
      buffer.writeln(
        '${item.packed ? '[x]' : '[ ]'} ${item.label} (${categoryLabel(item.category, languageCode)})',
      );
    }
    buffer
      ..writeln()
      ..writeln(ar ? 'المصاريف — TRIPSO' : 'Expenses — TRIPSO');
    for (final e in expenses) {
      buffer.writeln(
        '- ${e.label}: ${formatAmount(e.amount)} ${e.currency} (${categoryLabel(e.category, languageCode)})',
      );
    }
    final totals = totalsByCurrency(expenses);
    for (final entry in totals.entries) {
      buffer.writeln(
        '${ar ? 'الإجمالي' : 'Total'}: ${formatAmount(entry.value)} ${entry.key}',
      );
    }
    return buffer.toString().trim();
  }
}

/// Local persistence for packing + expenses.
class TripToolsStore {
  TripToolsStore._();

  static const _key = 'tripso_trip_tools_v1';

  static Map<String, dynamic> _load() {
    try {
      final raw = CacheHelper.getData(key: _key) as String?;
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> _save(Map<String, dynamic> data) =>
      CacheHelper.saveData(key: _key, value: jsonEncode(data));

  static List<PackingItem> get packing {
    final raw = _load()['packing'];
    if (raw is! List) return [];
    return raw.map(PackingItem.fromJson).whereType<PackingItem>().toList();
  }

  static List<Expense> get expenses {
    final raw = _load()['expenses'];
    if (raw is! List) return [];
    final list = raw.map(Expense.fromJson).whereType<Expense>().toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<void> savePacking(List<PackingItem> items) async {
    final data = _load();
    data['packing'] = items.map((i) => i.toJson()).toList();
    await _save(data);
  }

  static Future<void> saveExpenses(List<Expense> items) async {
    final data = _load();
    data['expenses'] = items.map((i) => i.toJson()).toList();
    await _save(data);
  }
}
