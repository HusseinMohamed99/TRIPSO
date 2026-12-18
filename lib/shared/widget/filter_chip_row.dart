import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// One preview filter pill (DESIGN.md §6): pill shape, chipBg when
/// unselected, cobalt + white when selected, ≥48 touch target. Optional
/// duotone [icon] at the reading-start side (19px, preview chip size).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final TripsoIconName? icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, maxWidth: 240),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? TripColors.cobalt
                : (dark ? TripColors.nightSurface : TripColors.chipBg),
            border: Border.all(
              color: selected
                  ? TripColors.cobalt
                  : (dark ? TripColors.nightLine : TripColors.line),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                // On the cobalt selected pill the literal-color duotone
                // icon sits on a white disc so it never loses contrast
                // (preview inverts icon palettes on selected chips).
                if (selected)
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: TripColors.surface,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: TripsoIcon(icon!, size: 17),
                  )
                else
                  TripsoIcon(icon!, size: 19),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? TripColors.white
                        : (dark ? TripColors.paperSoft : TripColors.inkSoft),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «المسار» filter chips: ONE horizontally scrollable row, never
/// wrapping, never stacked, never an orphan (DESIGN.md §6). The row
/// follows reading direction — first chip at the right in Arabic, at
/// the left in English.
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
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 2),
        itemCount: labels.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) => FilterPill(
          label: labels[index],
          selected: index == selectedIndex,
          onTap: () => onSelected(index),
        ),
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
