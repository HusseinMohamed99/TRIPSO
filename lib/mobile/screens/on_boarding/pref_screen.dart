import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/model/on_board_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/interests.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/route_motif.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Five-screen start (§13): splash → onboarding 1 → onboarding 2
/// (interests merged in, preview step 4) → Home as guest.
class PrefScreen extends StatefulWidget {
  const PrefScreen({super.key});
  static const String routeName = 'PrefScreen';

  @override
  State<PrefScreen> createState() => _PrefScreenState();
}

class _PrefScreenState extends State<PrefScreen> {
  var pageController = PageController();

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  final List<BoardingModel> boarding = const [
    BoardingModel(
      motif: BoardingMotif.routeStart,
      title: 'intro_0',
      body: 'intro_1',
    ),
    BoardingModel(
      motif: BoardingMotif.routePlan,
      title: 'intro_2',
      body: 'intro_3',
    ),
  ];
  bool isLast = false;
  int _pageIndex = 0;
  late final Set<String> _interests = TripInterests.load();

  void submit() async {
    await TripInterests.save(_interests);
    final value = await CacheHelper.saveData(key: 'Pref', value: true);

    if (!mounted) return;

    if (value) {
      navigateAndFinish(context, routeName: CitiesScreen.routeName);
    }
  }

  Future<void> _toggleInterest(String id) async {
    setState(() {
      if (!_interests.remove(id)) _interests.add(id);
    });
    await TripInterests.save(_interests);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: TextButton(
                  onPressed: submit,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    minimumSize: const Size(48, 48),
                    textStyle: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(context.tr('intro_skip')),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (int index) {
                    setState(() {
                      isLast = index == boarding.length - 1;
                      _pageIndex = index;
                    });
                  },
                  controller: pageController,
                  itemBuilder: (context, index) =>
                      buildBoardingItem(boarding[index], index),
                  itemCount: boarding.length,
                ),
              ),
              SizedBox(height: 16.h),
              SmoothPageIndicator(
                controller: pageController,
                count: boarding.length,
                effect: ExpandingDotsEffect(
                  dotWidth: 7.r,
                  dotHeight: 7.r,
                  dotColor: theme.dividerColor,
                  activeDotColor: theme.colorScheme.primary,
                  radius: 999.r,
                  spacing: 7.w,
                  expansionFactor: 2.75,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                context.tr('intro_page', {
                  'n': (_pageIndex + 1).toString(),
                  'total': boarding.length.toString(),
                }),
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    if (isLast) {
                      submit();
                    } else {
                      pageController.nextPage(
                        duration: const Duration(milliseconds: 780),
                        curve: Curves.ease,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: TripColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isLast
                            ? context.tr('intro_start')
                            : context.tr('intro_next'),
                      ),
                      const SizedBox(width: 8),
                      // Next points left in Arabic, right in English (§8).
                      TripsoIcon(
                        Directionality.of(context) == TextDirection.rtl
                            ? TripsoIconName.chevL
                            : TripsoIconName.chevR,
                        size: 20,
                        color: TripColors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _motif(BoardingMotif motif) {
    return switch (motif) {
      BoardingMotif.routeStart => const AppmarkRouteMotif(
        size: 190,
        tile: true,
      ),
      BoardingMotif.routePlan => const AppmarkRouteMotif(size: 170),
    };
  }

  /// Interests merged into onboarding page 2 (preview step 4): one
  /// horizontally scrollable row, never wrapping (§6).
  Widget _interestsSection() {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                context.tr('interests_title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              context.tr('interests_optional'),
              style: GoogleFonts.outfit(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        SizedBox(
          height: 48,
          child: ListView.separated(
            key: const ValueKey('interests-row'),
            scrollDirection: Axis.horizontal,
            itemCount: TripInterests.all.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final interest = TripInterests.all[index];
              final selected = _interests.contains(interest.id);
              return Semantics(
                button: true,
                selected: selected,
                label: context.tr(interest.labelKey),
                child: Material(
                  color: selected
                      ? TripColors.cobalt
                      : (dark ? TripColors.nightSurface : TripColors.chipBg),
                  borderRadius: BorderRadius.circular(999),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _toggleInterest(interest.id),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TripsoIcon(interest.icon, size: 19),
                          const SizedBox(width: 8),
                          Text(
                            context.tr(interest.labelKey),
                            style: GoogleFonts.outfit(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? TripColors.white
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: 6),
                            const TripsoIcon(TripsoIconName.check, size: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 14.h),
        Text(
          context.tr('intro_location_note'),
          style: GoogleFonts.outfit(
            fontSize: 13.sp,
            height: 1.6,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget buildBoardingItem(BoardingModel model, int index) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _motif(model.motif),
                SizedBox(height: 28.h),
                Text(
                  context.tr(model.title),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  context.tr(model.body),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 16.sp,
                    height: 1.6,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (index == boarding.length - 1) ...[
                  SizedBox(height: 28.h),
                  _interestsSection(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
