import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';

/// TRIPSO v3 pill filter chips (category row, price row, ...).
///
/// Generic row: pass the labels and the selected index. [PriceFilterChips]
/// below is the ready-made ticket-price variant used by the Search screen.
class FilterChipRow extends StatelessWidget {
  const FilterChipRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(labels.length, (index) {
          final bool selected = index == selectedIndex;
          return Padding(
            padding: EdgeInsetsDirectional.only(end: 8.w),
            child: ChoiceChip(
              label: Text(labels[index]),
              selected: selected,
              onSelected: (_) => onSelected(index),
              showCheckmark: false,
              labelStyle: GoogleFonts.outfit(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: selected
                    ? TripColors.white
                    : Theme.of(context).colorScheme.onSurface,
              ),
              selectedColor: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).cardColor,
              side: BorderSide(
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).dividerColor,
                width: 1,
              ),
              elevation: 0,
              pressElevation: 0,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            ),
          );
        }),
      ),
    );
  }
}

/// One ticket-price filter option. [maxPrice] is the value passed to
/// `tripso.searchPlaces(maxPrice: ...)` — null means "Any price".
class PriceFilterOption {
  const PriceFilterOption(this.label, this.maxPrice);

  final String label;
  final double? maxPrice;
}

/// Price options for the Search screen. "Free" passes maxPrice 0, which
/// the search contract treats as free-only.
const List<PriceFilterOption> kPriceFilterOptions = <PriceFilterOption>[
  PriceFilterOption('Any', null),
  PriceFilterOption('Free', 0),
  PriceFilterOption('Under \$20', 20),
  PriceFilterOption('Under \$50', 50),
  PriceFilterOption('Under \$100', 100),
];

/// Horizontal price chips built on [FilterChipRow].
class PriceFilterChips extends StatelessWidget {
  const PriceFilterChips({
    super.key,
    required this.selectedMaxPrice,
    required this.onSelected,
  });

  final double? selectedMaxPrice;
  final ValueChanged<double?> onSelected;

  @override
  Widget build(BuildContext context) {
    final int selectedIndex = kPriceFilterOptions.indexWhere(
      (option) => option.maxPrice == selectedMaxPrice,
    );
    return FilterChipRow(
      labels: kPriceFilterOptions
          .map(
            (option) => option.maxPrice == null
                ? context.tr('price_any')
                : option.maxPrice == 0
                ? context.tr('price_free')
                : context.tr('price_under', {
                    'n': option.maxPrice!.toInt().toString(),
                  }),
          )
          .toList(),
      selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
      onSelected: (index) => onSelected(kPriceFilterOptions[index].maxPrice),
    );
  }
}
