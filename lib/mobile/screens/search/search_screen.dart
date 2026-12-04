import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/app_search_bar.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// TRIPSO v3 Search (kept class + route name from the old SearchScreen).
///
/// Search field + recent searches (SharedPreferences, max 8, most recent
/// first) + category and max-ticket-price filter chips + results list.
///
/// HONEST SCOPE — read this before "fixing" it: `cubit.searchPlaces`
/// searches ONLY the places of the currently loaded city. The cubit has
/// no per-country place lists and there is no cross-city place loading,
/// so a search can never return places from another city. The caption
/// under the search field says so ("Searching places in {city}"), and
/// the empty-results copy repeats it. Do not try to load other cities'
/// places from here.
///
/// Contract (Group D cubit): `cubit.searchPlaces(query: q, category: cat,
/// maxPrice: price)`; results in `cubit.searchResults` (a list of PlaceModel objects).
/// Categories passed as 'History', 'Beaches', 'Food', 'Adventure',
/// 'Nature' or null for All.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  static const String routeName = 'SearchScreen';

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const String _recentKey = 'tripso_recent_searches';
  static const int _maxRecents = 8;

  final TextEditingController _controller = TextEditingController();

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

  String? get _selectedCategory =>
      _selectedCategoryIndex == 0 ? null : kTripCategories[_selectedCategoryIndex];

  void _runSearch() {
    final String query = _controller.text.trim();
    if (query.isEmpty) return;
    _saveRecent(query);
    TripsoCubit.get(context).searchPlaces(
      query: query,
      category: _selectedCategory,
      maxPrice: _selectedMaxPrice,
    );
    setState(() => _hasSearched = true);
  }

  /// Re-runs the current search when a filter changes (only if a search
  /// has already run — otherwise the chips just arm the next search).
  void _reRunIfSearched() {
    if (!_hasSearched || _controller.text.trim().isEmpty) return;
    TripsoCubit.get(context).searchPlaces(
      query: _controller.text.trim(),
      category: _selectedCategory,
      maxPrice: _selectedMaxPrice,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = TripsoCubit.get(context);
    final String? cityName = cubit.cityModel?.name;
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        final bool searching = state is SearchPlacesLoadingState;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: Theme.of(context).colorScheme.onSurface,
                size: 24.sp,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Search',
              style: GoogleFonts.fraunces(
                fontSize: 22.sp,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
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
                  AppSearchBar(
                    readOnly: false,
                    autofocus: true,
                    controller: _controller,
                    hintText: 'Search places…',
                    onSubmitted: (_) => _runSearch(),
                  ),
                  SizedBox(height: 8.h),
                  // Honest scope: search only covers the current city.
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 14.sp,
                        color: TripColors.sunset,
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          cityName == null
                              ? 'Searching places in your current city — open a destination first to set it.'
                              : 'Searching places in $cityName',
                          style: GoogleFonts.outfit(
                            fontSize: 12.sp,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withAlpha(160),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  FilterChipRow(
                    labels: kTripCategories,
                    selectedIndex: _selectedCategoryIndex,
                    onSelected: (index) {
                      setState(() => _selectedCategoryIndex = index);
                      _reRunIfSearched();
                    },
                  ),
                  SizedBox(height: 12.h),
                  PriceFilterChips(
                    selectedMaxPrice: _selectedMaxPrice,
                    onSelected: (price) {
                      setState(() => _selectedMaxPrice = price);
                      _reRunIfSearched();
                    },
                  ),
                  SizedBox(height: 16.h),
                  SizedBox(
                    width: double.infinity,
                    height: 52.h,
                    child: ElevatedButton(
                      onPressed: _runSearch,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TripColors.sunset,
                        foregroundColor: TripColors.warmWhite,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        elevation: 2,
                      ),
                      child: Text(
                        'Search',
                        style: GoogleFonts.outfit(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: TripColors.warmWhite,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 24.h),
                  if (!_hasSearched) ...[
                    if (_recents.isNotEmpty) ...[
                      SectionHeader(
                        title: 'Recent searches',
                        actionLabel: 'Clear all',
                        onActionTap: _clearRecents,
                      ),
                      SizedBox(height: 12.h),
                      ..._recents.map(
                        (recent) => Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16.r),
                            onTap: () {
                              _controller.text = recent;
                              _runSearch();
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 12.h,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16.r),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.history,
                                    size: 18.sp,
                                    color: TripColors.sunset,
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Text(
                                      recent,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        fontSize: 14.sp,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _removeRecent(recent),
                                    borderRadius: BorderRadius.circular(999.r),
                                    child: Padding(
                                      padding: EdgeInsets.all(4.w),
                                      child: Icon(
                                        Icons.close,
                                        size: 16.sp,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withAlpha(140),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ] else
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                        child: Text(
                          'Try a place name — e.g. “pyramids” or “beach”. '
                          'Your recent searches will show up here.',
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withAlpha(160),
                          ),
                        ),
                      ),
                  ] else if (searching)
                    Padding(
                      padding: EdgeInsets.only(top: 24.h),
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: TripColors.sunset,
                        ),
                      ),
                    )
                  else if (cubit.searchResults.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      child: Text(
                        cityName == null
                            ? 'No places found. Open a destination first, then search its places.'
                            : 'No places matching “${_controller.text.trim()}” in $cityName. Try another word or a different filter.',
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withAlpha(160),
                        ),
                      ),
                    )
                  else ...[
                    SectionHeader(
                      title:
                          '${cubit.searchResults.length} result${cubit.searchResults.length == 1 ? '' : 's'}',
                      subtitle: cityName == null
                          ? null
                          : 'In $cityName',
                    ),
                    SizedBox(height: 12.h),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cubit.searchResults.length,
                      separatorBuilder: (context, index) =>
                          SizedBox(height: 16.h),
                      itemBuilder: (context, index) => PlaceCardRow(
                        place: cubit.searchResults[index],
                        cityName: cityName,
                      ),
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
