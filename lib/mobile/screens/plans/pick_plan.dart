import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/components/my_divider.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/grid_item.dart';
import 'package:tripso/shared/widget/destination_card.dart';

class PickPlans extends StatelessWidget {
  const PickPlans({super.key});
  static const String routeName = 'PickPlans';

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.listen<TripsoStates>(tripsoProvider, (previous, state) {
          if (state is AddPlanSuccessState) {
            showToast(
              text: context.tr('plan_added'),
              state: ToastStates.success,
            );
          }
        });
        ref.watch(tripsoProvider);
        return SafeArea(
          child: Scaffold(
            body: Stack(
              children: [
                const PickPlansWidget(),
                PositionedDirectional(
                  top: 10.sp,
                  start: 10.sp,
                  child: Card(
                    elevation: 0,
                    color: Theme.of(context).cardColor,
                    clipBehavior: Clip.antiAliasWithSaveLayer,
                    shape: StadiumBorder(
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    child: IconButton(
                      onPressed: () {
                        if (Navigator.canPop(context)) {
                          pop(context);
                          ref.read(tripsoProvider.notifier).currentIndex = 0;
                        }
                      },
                      icon: Icon(
                        Icons.arrow_back,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 24.sp,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class PickPlansWidget extends StatelessWidget {
  const PickPlansWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        final tripso = ref.watch(tripsoProvider.notifier);
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0).r,
            child: ListViewWidget(tripso: tripso),
          ),
        );
      },
    );
  }
}

class ListViewWidget extends StatelessWidget {
  const ListViewWidget({super.key, required this.tripso});

  final TripsoNotifier tripso;

  @override
  Widget build(BuildContext context) {
    final city = tripso.cityModel;
    if (city == null || tripso.placesLoading) {
      return const AtlasSkeletonList();
    }
    if (tripso.placesError != null) {
      return Center(child: Text(tripso.placesError!));
    }
    // Creating a custom itinerary does not require selecting a curated plan.
    // ScreenArgs still requires its navigation-only, empty plan context.
    final plan =
        tripso.bestPLanModel ??
        fallbackBestPlanModel(city: city.name, country: city.country);
    return Stack(
      children: [
        ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return GridPlans(placeModel: tripso.place[index], city, plan);
          },
          separatorBuilder: (context, index) {
            return Space(height: 10.h, width: 0);
          },
          itemCount: tripso.place.length,
        ),
      ],
    );
  }
}

class GridPlans extends StatelessWidget {
  const GridPlans(
    this.cityModel,
    this.bestPLanModel, {
    super.key,
    required this.placeModel,
  });

  final PlaceModel placeModel;
  final CityModel cityModel;

  final BestPLanModel bestPLanModel;

  @override
  Widget build(BuildContext context) {
    NumOf numOf = (ModalRoute.of(context)?.settings.arguments) as NumOf;

    return InkWell(
      borderRadius: BorderRadius.circular(20).r,
      onTap: () {
        navigateTo(
          context,
          routeName: SightDetailsScreen.routeName,
          arguments: ScreenArgs(
            placeModel: placeModel,
            cityModel: cityModel,
            bestPLanModel: bestPLanModel,
          ),
        );
      },
      child: Card(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
          side: BorderSide(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          children: [
            Stack(
              alignment: AlignmentDirectional.topEnd,
              children: [
                SizedBox(
                  height: 130.h,
                  width: 400.w,
                  child: AtlasNetworkImage(
                    imageUrl: placeModel.image,
                    fit: BoxFit.fill,
                    height: 200.h,
                    width: double.infinity,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0).r,
                  child: CircleAvatar(
                    radius: 20.r,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: IconButton(
                      onPressed: () {
                        final tripso = ProviderScope.containerOf(
                          context,
                          listen: false,
                        ).read(tripsoProvider.notifier);
                        if (tripso.userModel == null) {
                          Navigator.pushNamed(context, SignInScreen.routeName);
                          return;
                        }
                        tripso.addMyPlan(
                          dateTime: DateTime.now(),
                          index: numOf.index,
                          planCityID: cityModel.cId,
                          planName: placeModel.name,
                          planImage: placeModel.image,
                          planHistory: placeModel.history,
                          planLocation: placeModel.location,
                          planTimeOfDay: placeModel.timeOfDay,
                          planTickets: placeModel.tickets,
                          planId: placeModel.pId,
                          planAddress: placeModel.address,
                          planRate: placeModel.rate,
                          planIsPopular: placeModel.isPopular,
                          // v3: was numOf.numOfDays (total days), which
                          // lumped every day under one index; the day being
                          // picked is numOf.index.
                          indexOfDay: numOf.index,
                          // v3: store the trip start date on Day 1 docs so
                          // the planner can show a countdown.
                          startDate: numOf.startDate,
                        );
                        if (kDebugMode) {
                          print(placeModel.isPopular);
                        }
                        if (kDebugMode) {
                          print('CityID ===== ${cityModel.cId}');
                        }
                        if (kDebugMode) {
                          print('indexOfDay ===== ${numOf.numOfDays}');
                        }
                        if (kDebugMode) {
                          print('index ===== ${numOf.index}');
                        }
                      },
                      icon: Icon(
                        Icons.add,
                        size: 25.sp,
                        color: TripColors.paperWhite,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Space(height: 5, width: 0),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ArabicContent.placeName(
                      placeModel,
                      Localizations.localeOf(context).languageCode,
                    ),
                    style: GoogleFonts.dmSerifDisplay(
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18.sp,
                    ),
                  ),
                  Space(height: 6.h, width: 0),
                  if (placeModel.rate == '5')
                    Row(
                      children: icon5Star(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '4.5')
                    Row(
                      children: icon4halfStar(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '4')
                    Row(
                      children: icon4Star(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '3.5')
                    Row(
                      children: icon3halfStar(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '3')
                    Row(
                      children: icon3Star(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '2.5')
                    Row(
                      children: icon2halfStar(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '2')
                    Row(
                      children: icon2Star(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '1.5')
                    Row(
                      children: icon1halfStar(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  if (placeModel.rate == '1')
                    Row(
                      children: iconStar(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  const Space(height: 6, width: 0),
                  Text(
                    ArabicContent.displayHistory(
                      name: placeModel.name,
                      history: placeModel.history,
                      historyAr: placeModel.historyAr,
                      languageCode: Localizations.localeOf(
                        context,
                      ).languageCode,
                    ).text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                    style: GoogleFonts.outfit(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.normal,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  MyDivider(height: 1, color: Theme.of(context).dividerColor),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Align(
                            alignment: Alignment.center,
                            child: Text(
                              context.tr('plan_tickets', {
                                'price': context.ticketPrice(
                                  placeModel.tickets,
                                ),
                              }),
                              softWrap: true,
                              style: GoogleFonts.outfit(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 14.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          IconButton(
                            onPressed: () {
                              MapUtils.urlLauncher(
                                Uri.parse(placeModel.location),
                              );
                            },
                            padding: const EdgeInsets.all(8),
                            icon: CircleAvatar(
                              backgroundColor: Theme.of(context).cardColor,
                              child: FaIcon(
                                FontAwesomeIcons.locationArrow,
                                size: 24,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            context.tr('plan_go'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (placeModel.timeOfDay.isEmpty)
                        Flexible(
                          child: Text(
                            context.tr('plan_hours'),
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        placeModel.timeOfDay.take(7).contains('Closed')
                            ? Column(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      MyDialog.showAlertDialog(
                                        context,
                                        SizedBox(
                                          width: 280.w,
                                          height: 370.h,
                                          child: SingleChildScrollView(
                                            child: Column(
                                              children: [
                                                for (
                                                  var i = 0;
                                                  i <
                                                          placeModel
                                                              .timeOfDay
                                                              .length &&
                                                      i < 7;
                                                  i++
                                                )
                                                  Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          vertical: 12.h,
                                                        ),
                                                    child: Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            const [
                                                              'Saturday:',
                                                              'Sunday:',
                                                              'Monday:',
                                                              'Tuesday:',
                                                              'Wednesday:',
                                                              'Thursday:',
                                                              'Friday:',
                                                            ][i],
                                                            softWrap: true,
                                                            style:
                                                                Theme.of(
                                                                      context,
                                                                    )
                                                                    .textTheme
                                                                    .titleMedium,
                                                          ),
                                                        ),
                                                        SizedBox(width: 8.w),
                                                        Expanded(
                                                          child: Text(
                                                            placeModel
                                                                .timeOfDay[i],
                                                            softWrap: true,
                                                            style:
                                                                Theme.of(
                                                                      context,
                                                                    )
                                                                    .textTheme
                                                                    .titleMedium,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                TextButton(
                                                  onPressed: () {
                                                    MyDialog.hideDialog(
                                                      context,
                                                    );
                                                  },
                                                  child: Text(
                                                    MaterialLocalizations.of(
                                                      context,
                                                    ).closeButtonLabel,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                    padding: const EdgeInsets.all(8),
                                    icon: Icon(
                                      Icons.watch_later_outlined,
                                      size: 30,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                                  ),
                                  Text(
                                    context.tr('plan_closed'),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  IconButton(
                                    onPressed: () {},
                                    padding: const EdgeInsets.all(8),
                                    icon: Icon(
                                      Icons.watch_later_outlined,
                                      size: 30,
                                      color: TripColors.success,
                                    ),
                                  ),
                                  Text(
                                    context.tr('plan_open'),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      color: TripColors.success,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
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
