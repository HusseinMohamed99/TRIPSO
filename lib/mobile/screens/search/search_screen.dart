import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/services/search_debouncer.dart';
import 'package:tripso/shared/widget/route_placeholder.dart';
import 'package:tripso/shared/widget/section_header.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// TRIPSO v3 Search (kept class + route name from the old SearchScreen).
///
/// Search field + recent searches (SharedPreferences, max 8, most recent
/// first) + category and max-ticket-price filter chips + results list.
///
/// Contract (Group D tripso): `tripso.searchPlaces(query: q, category: cat,
/// maxPrice: price)`; results in `tripso.searchResults` (a list of PlaceModel objects).
/// Categories passed as 'History', 'Beaches', 'Food', 'Adventure',
/// 'Nature' or null for All.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  static const String routeName = 'SearchScreen';

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const String _recentKey = 'tripso_recent_searches';
  static const int _maxRecents = 8;

  final TextEditingController _controller = TextEditingController();
  final SearchDebouncer _debouncer = SearchDebouncer();

  /// Category chip selection: index into [kTripCategories] ('All' = 0).
  int _selectedCategoryIndex = 0;

  /// Selected max ticket price (null = Any). See [kPriceFilterOptions].
  double? _selectedMaxPrice;

  List<String> _recents = <String>[];

  /// True once a search has run; false shows recents + hints instead.
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _loadRecents();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecents() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _recents = prefs.getStringList(_recentKey) ?? <String>[];
    });
  }

  Future<void> _saveRecent(String query) async {
    final String text = query.trim();
    if (text.isEmpty) return;
    final List<String> updated = <String>[
      text,
      ..._recents.where((item) => item.toLowerCase() != text.toLowerCase()),
    ].take(_maxRecents).toList();
    setState(() => _recents = updated);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, updated);
  }

  Future<void> _removeRecent(String query) async {
    final List<String> updated = _recents
        .where((item) => item != query)
        .toList();
    setState(() => _recents = updated);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, updated);
  }

  Future<void> _clearRecents() async {
    setState(() => _recents = <String>[]);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentKey);
  }

  String? get _selectedCategory => _selectedCategoryIndex == 0
      ? null
      : kTripCategories[_selectedCategoryIndex];

  String get _searchSignature =>
      '${_controller.text.trim().toLowerCase()}|$_selectedCategory|$_selectedMaxPrice';

  void _scheduleSearch() {
    if (_controller.text.trim().isEmpty) {
      _debouncer.reset();
      return;
    }
    _debouncer.schedule(_searchSignature, () => _runSearch(saveRecent: false));
  }

  void _runSearch({bool saveRecent = true}) {
    final String query = _controller.text.trim();
    if (query.isEmpty) return;
    if (saveRecent && !_debouncer.claim(_searchSignature)) return;
    if (saveRecent) _saveRecent(query);
    ref
        .read(tripsoProvider.notifier)
        .searchPlaces(
          query: query,
          category: _selectedCategory,
          maxPrice: _selectedMaxPrice,
        );
    setState(() => _hasSearched = true);
  }

  String _priceLabel(BuildContext context, double? price) => price == null
      ? context.tr('price_any')
      : price == 0
      ? context.tr('price_free')
      : context.tr('price_under', {'n': price.toInt().toString()});

  String _filterSummary(
    BuildContext context,
    int categoryIndex,
    double? maxPrice,
  ) =>
      '${context.tr('filter_${kTripCategories[categoryIndex]}')} · '
      '${_priceLabel(context, maxPrice)}';

  /// Grouped filters live in a bottom sheet (preview step 35): type +
  /// ticket groups, each its own scroll row, a live summary, apply and
  /// clear. Editing is staged — nothing re-runs until "Show results".
  Future<void> _openFiltersSheet() async {
    var categoryIndex = _selectedCategoryIndex;
    var maxPrice = _selectedMaxPrice;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final theme = Theme.of(sheetContext);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sheetContext.tr('filters_label'),
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    sheetContext.tr('filter_type'),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilterChipRow(
                    labels: [
                      for (final category in kTripCategories)
                        sheetContext.tr('filter_$category'),
                    ],
                    selectedIndex: categoryIndex,
                    onSelected: (index) =>
                        setSheetState(() => categoryIndex = index),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    sheetContext.tr('filter_ticket'),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  PriceFilterChips(
                    selectedMaxPrice: maxPrice,
                    onSelected: (price) =>
                        setSheetState(() => maxPrice = price),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const TripsoIcon(TripsoIconName.check, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sheetContext.tr('filters_summary', {
                            'summary': _filterSummary(
                              sheetContext,
                              categoryIndex,
                              maxPrice,
                            ),
                          }),
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(sheetContext, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TripColors.cobalt,
                        foregroundColor: TripColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        sheetContext.tr('show_results'),
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: TripColors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: TextButton(
                      onPressed: () => setSheetState(() {
                        categoryIndex = 0;
                        maxPrice = null;
                      }),
                      child: Text(
                        sheetContext.tr('clear_filters'),
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (applied != true || !mounted) return;
    setState(() {
      _selectedCategoryIndex = categoryIndex;
      _selectedMaxPrice = maxPrice;
    });
    _reRunIfSearched();
  }

  /// Re-runs the current search when a filter changes (only if a search
  /// has already run — otherwise the chips just arm the next search).
  void _reRunIfSearched() {
    if (!_hasSearched || _controller.text.trim().isEmpty) return;
    if (!_debouncer.claim(_searchSignature)) return;
    ref
        .read(tripsoProvider.notifier)
        .searchPlaces(
          query: _controller.text.trim(),
          category: _selectedCategory,
          maxPrice: _selectedMaxPrice,
        );
  }

  @override
  Widget build(BuildContext context) {
    final tripso = ref.read(tripsoProvider.notifier);

    final theme = Theme.of(context);
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        final bool searching = tripso.searchLoading;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(
                Icons.arrow_back,
                color: theme.colorScheme.onSurface,
                size: 24.sp,
              ),
              // Search is both a bottom-nav tab and a pushed route.
              // As a tab it sits on the root route, so popping would
              // remove the root and crash (_history.isNotEmpty);
              // go to the Explore tab instead. Pushed, pop normally.
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  tripso.changeIndex(0);
                }
              },
            ),
            title: Text(
              context.tr('search'),
              style: GoogleFonts.outfit(
                fontSize: 28.sp,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 8.h),
                  // Preview searchbar: pill, duotone search icon, one
                  // compact cobalt search action (no oversized button).
                  Container(
                    height: 60,
                    padding: const EdgeInsetsDirectional.only(
                      start: 18,
                      end: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      border: Border.all(color: theme.dividerColor, width: 1.5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        const TripsoIcon(TripsoIconName.search, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            autofocus: true,
                            controller: _controller,
                            onChanged: (_) => _scheduleSearch(),
                            onSubmitted: (_) => _runSearch(),
                            textInputAction: TextInputAction.search,
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText: context.tr('find_hint'),
                              hintStyle: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: context.tr('search'),
                          child: InkWell(
                            onTap: _runSearch,
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: TripColors.cobalt,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              // arrow_forward mirrors with reading
                              // direction: left in Arabic, right in
                              // English (DESIGN.md §8).
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 22,
                                color: TripColors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10.h),
                  // The search catalogue spans destinations.
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 14.sp,
                        color: theme.colorScheme.secondary,
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          context.tr('find_scope'),
                          style: GoogleFonts.outfit(
                            fontSize: 12.sp,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  // ONE horizontally scrollable row (never wrapping,
                  // stacked or orphaned): the filter summary pill opens
                  // the grouped-filters bottom sheet, then the quick
                  // category pills. First item is at the right in
                  // Arabic, at the left in English.
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      key: const ValueKey('search-filter-row'),
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      itemCount: kTripCategories.length + 1,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return FilterPill(
                            key: const ValueKey('search-filter-summary'),
                            icon: TripsoIconName.gear,
                            label: context.tr('filters_summary', {
                              'summary': _filterSummary(
                                context,
                                _selectedCategoryIndex,
                                _selectedMaxPrice,
                              ),
                            }),
                            selected:
                                _selectedCategoryIndex != 0 ||
                                _selectedMaxPrice != null,
                            onTap: _openFiltersSheet,
                          );
                        }
                        final categoryIndex = index - 1;
                        return FilterPill(
                          label: context.tr(
                            'filter_${kTripCategories[categoryIndex]}',
                          ),
                          selected: categoryIndex == _selectedCategoryIndex,
                          onTap: () {
                            setState(
                              () => _selectedCategoryIndex = categoryIndex,
                            );
                            _reRunIfSearched();
                          },
                        );
                      },
                    ),
                  ),
                  SizedBox(height: 24.h),
                  if (!_hasSearched) ...[
                    if (_recents.isNotEmpty) ...[
                      SectionHeader(
                        title: context.tr('find_recent'),
                        actionLabel: context.tr('find_clear'),
                        onActionTap: _clearRecents,
                      ),
                      SizedBox(height: 12.h),
                      const RouteDivider(),
                      ..._recents.map(
                        (recent) => Column(
                          children: [
                            InkWell(
                              onTap: () {
                                _controller.text = recent;
                                _runSearch();
                              },
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 2.w,
                                  vertical: 12.h,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.history,
                                      size: 18.sp,
                                      color: theme.colorScheme.secondary,
                                    ),
                                    SizedBox(width: 10.w),
                                    Expanded(
                                      child: Text(
                                        recent,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.outfit(
                                          fontSize: 14.sp,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => _removeRecent(recent),
                                      borderRadius: BorderRadius.circular(
                                        999.r,
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.all(4.w),
                                        child: Icon(
                                          Icons.close,
                                          size: 16.sp,
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const RouteDivider(),
                          ],
                        ),
                      ),
                    ] else
                      _SearchEmptyState(message: context.tr('find_tip')),
                  ] else if (searching)
                    Padding(
                      padding: EdgeInsets.only(top: 24.h),
                      child: const AtlasSkeletonList(rows: 3),
                    )
                  else if (tripso.searchFailed || tripso.searchOffline) ...[
                    Text(
                      context.tr(
                        tripso.searchFailed
                            ? 'search_failed'
                            : 'search_partial',
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _debouncer.reset();
                        _runSearch();
                      },
                      child: Text(context.tr('shared_retry')),
                    ),
                  ],
                  if (_hasSearched &&
                      !searching &&
                      !tripso.searchFailed &&
                      tripso.searchResults.isEmpty &&
                      !tripso.searchOffline)
                    _SearchEmptyState(message: context.tr('find_empty'))
                  else if (_hasSearched &&
                      !searching &&
                      !tripso.searchFailed &&
                      tripso.searchResults.isNotEmpty) ...[
                    SectionHeader(
                      title:
                          Localizations.localeOf(context).languageCode == 'ar'
                          ? '${tripso.searchResults.length} نتيجة'
                          : '${tripso.searchResults.length} result${tripso.searchResults.length == 1 ? '' : 's'}',
                    ),
                    SizedBox(height: 12.h),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: tripso.visibleSearchResults.length,
                      separatorBuilder: (context, index) => Divider(
                        height: 1,
                        thickness: 1,
                        color: theme.dividerColor,
                      ),
                      itemBuilder: (context, index) => _JournalResultRow(
                        place: tripso.visibleSearchResults[index],
                        cityName: tripso
                            .searchCities[tripso.visibleSearchResults[index]],
                      ),
                    ),
                    if (tripso.hasMoreSearchResults)
                      TextButton(
                        onPressed: tripso.loadMoreSearchResults,
                        child: Text(context.tr('load_more')),
                      ),
                  ],
                  SizedBox(height: 24.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: RoutePlaceholder(
      icon: TripsoIconName.search,
      title: context.tr('route_placeholder'),
      message: message,
    ),
  );
}

/// Search's journal presentation of PlaceCardRow. The shared navigation helper
/// and ticket-label rules remain the same; other screens' cards are untouched.
class _JournalResultRow extends StatelessWidget {
  const _JournalResultRow({required this.place, this.cityName});
  final PlaceModel place;
  final String? cityName;

  String _ticketLabel(BuildContext context) {
    final tickets = place.tickets.trim();
    if (tickets.isEmpty) return context.tr('price_site');
    if (TripBudget.parseTicketPrice(tickets) == 0 &&
        tickets.toLowerCase().contains('free')) {
      return context.ticketPrice(tickets);
    }
    return tickets;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final city =
        cityName ??
        ProviderScope.containerOf(context)
            .read(tripsoProvider.notifier)
            .cityModel
            ?.name ??
        '';
    return InkWell(
      onTap: () =>
          openPlaceDetails(context, place, cityName: city, cityId: city),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6.r),
              child: SizedBox(
                width: 88.w,
                height: 96.h,
                child: AtlasNetworkImage(
                  imageUrl: place.image,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ArabicContent.placeName(
                      place,
                      Localizations.localeOf(context).languageCode,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 18.sp,
                      height: 1.15,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    place.address.trim().isNotEmpty
                        ? place.address.trim()
                        : context.cityLabel(city),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 12.w,
                    runSpacing: 4.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (place.rate.trim().isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star,
                              size: 14.sp,
                              color: theme.colorScheme.tertiary,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              place.rate.trim(),
                              style: GoogleFonts.outfit(
                                fontSize: 12.sp,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      Text(
                        _ticketLabel(context),
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
