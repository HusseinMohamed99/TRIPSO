import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/trip_tools.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

/// Packing checklist + expense tracker (local, ar/en).
/// One horizontally scrollable category row per section; 48px buttons.
class TripToolsScreen extends StatefulWidget {
  const TripToolsScreen({super.key});
  static const routeName = 'TripToolsScreen';

  @override
  State<TripToolsScreen> createState() => _TripToolsScreenState();
}

class _TripToolsScreenState extends State<TripToolsScreen> {
  List<PackingItem> _packing = [];
  List<Expense> _expenses = [];
  String _packingFilter = 'all';
  String _expenseFilter = 'all';
  final _itemController = TextEditingController();
  final _expenseLabelController = TextEditingController();
  final _expenseAmountController = TextEditingController();
  String _newItemCategory = 'other';
  String _newExpenseCategory = 'food';

  String get _lang => Localizations.localeOf(context).languageCode;
  bool get _ar => _lang == 'ar';

  @override
  void initState() {
    super.initState();
    _packing = TripToolsStore.packing;
    _expenses = TripToolsStore.expenses;
  }

  @override
  void dispose() {
    _itemController.dispose();
    _expenseLabelController.dispose();
    _expenseAmountController.dispose();
    super.dispose();
  }

  Future<void> _savePacking() => TripToolsStore.savePacking(_packing);
  Future<void> _saveExpenses() => TripToolsStore.saveExpenses(_expenses);

  Widget _categoryRow({
    required List<String> categories,
    required String selected,
    required ValueChanged<String> onSelected,
    bool includeAll = true,
  }) {
    final options = [if (includeAll) 'all', ...categories];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options) ...[
            ChoiceChip(
              label: Text(
                option == 'all'
                    ? (_ar ? 'الكل' : 'All')
                    : TripTools.categoryLabel(option, _lang),
              ),
              selected: selected == option,
              onSelected: (_) => onSelected(option),
              visualDensity: const VisualDensity(vertical: 2),
            ),
            SizedBox(width: 8.w),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visiblePacking = _packingFilter == 'all'
        ? _packing
        : _packing.where((i) => i.category == _packingFilter).toList();
    final visibleExpenses = _expenseFilter == 'all'
        ? _expenses
        : _expenses.where((e) => e.category == _expenseFilter).toList();
    final packedCount = _packing.where((i) => i.packed).length;
    final totals = TripTools.totalsByCurrency(_expenses);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('trip_tools')),
        actions: [
          IconButton(
            tooltip: _ar ? 'مشاركة' : 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text: TripTools.exportText(
                  packing: _packing,
                  expenses: _expenses,
                  languageCode: _lang,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: _ar ? 'نسخ' : 'Copy',
            icon: const Icon(Icons.copy_outlined),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: TripTools.exportText(
                    packing: _packing,
                    expenses: _expenses,
                    languageCode: _lang,
                  ),
                ),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(_ar ? 'اتنسخ' : 'Copied')),
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('packing_list'),
              style: GoogleFonts.dmSerifDisplay(fontSize: 24.sp),
            ),
            SizedBox(height: 4.h),
            Text(
              _packing.isEmpty
                  ? (_ar
                        ? 'ابدأ بقائمة جاهزة أو أضف عناصر بنفسك.'
                        : 'Start from a starter list or add your own items.')
                  : (_ar
                        ? 'جهزت $packedCount من ${_packing.length}'
                        : 'Packed $packedCount of ${_packing.length}'),
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 12.h),
            _categoryRow(
              categories: TripTools.packingCategories,
              selected: _packingFilter,
              onSelected: (v) => setState(() => _packingFilter = v),
            ),
            SizedBox(height: 8.h),
            if (_packing.isEmpty)
              FilledButton.icon(
                onPressed: () async {
                  setState(() => _packing = TripTools.starterPacking(_lang));
                  await _savePacking();
                },
                icon: const Icon(Icons.playlist_add_check_outlined),
                label: Text(_ar ? 'ابدأ بقائمة جاهزة' : 'Use starter list'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              )
            else
              for (final item in visiblePacking)
                Row(
                  children: [
                    Checkbox(
                      value: item.packed,
                      onChanged: (value) async {
                        setState(() {
                          _packing = [
                            for (final i in _packing)
                              i.id == item.id
                                  ? i.copyWith(packed: value ?? false)
                                  : i,
                          ];
                        });
                        await _savePacking();
                      },
                    ),
                    Expanded(
                      child: Text(
                        item.label,
                        style: GoogleFonts.outfit(
                          fontSize: 15.sp,
                          decoration: item.packed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    MonoData(TripTools.categoryLabel(item.category, _lang)),
                    IconButton(
                      tooltip: _ar ? 'حذف' : 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        setState(
                          () => _packing = _packing
                              .where((i) => i.id != item.id)
                              .toList(),
                        );
                        await _savePacking();
                      },
                    ),
                  ],
                ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _itemController,
                    decoration: InputDecoration(
                      hintText: _ar ? 'عنصر جديد' : 'New item',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                FilledButton(
                  onPressed: () async {
                    final label = _itemController.text.trim();
                    if (label.isEmpty) return;
                    setState(() {
                      _packing = [
                        ..._packing,
                        PackingItem(
                          id: 'item-${DateTime.now().microsecondsSinceEpoch}',
                          label: label,
                          category: _newItemCategory,
                          packed: false,
                        ),
                      ];
                      _itemController.clear();
                    });
                    await _savePacking();
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  child: Text(_ar ? 'إضافة' : 'Add'),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            _categoryRow(
              categories: TripTools.packingCategories,
              selected: _newItemCategory,
              onSelected: (v) => setState(() => _newItemCategory = v),
              includeAll: false,
            ),
            SizedBox(height: 24.h),
            const RouteDivider(),
            SizedBox(height: 24.h),
            Text(
              context.tr('expenses'),
              style: GoogleFonts.dmSerifDisplay(fontSize: 24.sp),
            ),
            SizedBox(height: 4.h),
            Text(
              totals.isEmpty
                  ? (_ar
                        ? 'لسه مفيش مصاريف مسجلة.'
                        : 'No expenses recorded yet.')
                  : totals.entries
                        .map(
                          (e) =>
                              '${_ar ? 'الإجمالي' : 'Total'}: ${TripTools.formatAmount(e.value)} ${e.key}',
                        )
                        .join(' · '),
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 12.h),
            _categoryRow(
              categories: TripTools.expenseCategories,
              selected: _expenseFilter,
              onSelected: (v) => setState(() => _expenseFilter = v),
            ),
            SizedBox(height: 8.h),
            for (final expense in visibleExpenses)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.label,
                          style: GoogleFonts.outfit(fontSize: 15.sp),
                        ),
                        MonoData(
                          '${TripTools.categoryLabel(expense.category, _lang)} · ${expense.date.year}-${expense.date.month.toString().padLeft(2, '0')}-${expense.date.day.toString().padLeft(2, '0')}',
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${TripTools.formatAmount(expense.amount)} ${expense.currency}',
                    style: GoogleFonts.outfit(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  IconButton(
                    tooltip: _ar ? 'حذف' : 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      setState(
                        () => _expenses = _expenses
                            .where((e) => e.id != expense.id)
                            .toList(),
                      );
                      await _saveExpenses();
                    },
                  ),
                ],
              ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _expenseLabelController,
                    decoration: InputDecoration(
                      hintText: _ar ? 'المصروف' : 'Expense',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _expenseAmountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'EGP',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                FilledButton(
                  onPressed: () async {
                    final label = _expenseLabelController.text.trim();
                    final amount = double.tryParse(
                      _expenseAmountController.text.trim(),
                    );
                    if (label.isEmpty || amount == null || amount < 0) return;
                    setState(() {
                      _expenses = [
                        Expense(
                          id: 'exp-${DateTime.now().microsecondsSinceEpoch}',
                          label: label,
                          category: _newExpenseCategory,
                          amount: amount,
                          currency: 'EGP',
                          date: DateTime.now(),
                        ),
                        ..._expenses,
                      ];
                      _expenseLabelController.clear();
                      _expenseAmountController.clear();
                    });
                    await _saveExpenses();
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  child: Text(_ar ? 'إضافة' : 'Add'),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            _categoryRow(
              categories: TripTools.expenseCategories,
              selected: _newExpenseCategory,
              onSelected: (v) => setState(() => _newExpenseCategory = v),
              includeAll: false,
            ),
          ],
        ),
      ),
    );
  }
}
