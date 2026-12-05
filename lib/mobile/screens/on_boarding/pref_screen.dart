import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/model/on_board_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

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
      motif: BoardingMotif.compass,
      title: 'Chart your route',
      body: 'Build an itinerary you can adjust as plans change.',
    ),
    BoardingModel(
      motif: BoardingMotif.stamp,
      title: 'Real places, real travellers',
      body: 'Explore real ratings and plans shared by real travellers.',
    ),
    BoardingModel(
      motif: BoardingMotif.journal,
      title: 'Your journal, everywhere',
      body: 'Keep your saved plans and wishlist with you, even offline.',
    ),
  ];
  bool isLast = false;
  int _pageIndex = 0;

  void submit() async {
    final value = await CacheHelper.saveData(key: 'Pref', value: true);

    if (!mounted) return; // ✅ تأكد أن الـ Widget ما زال موجود

    if (value) {
      navigateAndFinish(context, routeName: CitiesScreen.routeName);
    }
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
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: submit,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    textStyle: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Skip'),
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
                      buildBoardingItem(boarding[index]),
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
                'Page ${_pageIndex + 1} of ${boarding.length}',
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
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
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    textStyle: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(isLast ? 'Get Started' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _motif(BoardingMotif motif) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return switch (motif) {
      BoardingMotif.compass => const CompassMark(size: 118),
      BoardingMotif.stamp => const StampBadge(text: 'TRIPSO\n★ ★ ★', size: 118),
      BoardingMotif.journal => SizedBox(
        width: 220.w,
        child: TicketCard(
          route: const MonoData('CAI → LXR'),
          title: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Icon(Icons.book_outlined, size: 42.r, color: ink),
          ),
          subtitle: const RouteDivider(),
        ),
      ),
    };
  }

  Widget buildBoardingItem(BoardingModel model) {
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
                  model.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w400,
                    height: 1.12,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  model.body,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 16.sp,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
