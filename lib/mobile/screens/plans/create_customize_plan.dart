import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/styles/asset_path.dart';

/// Atlas Journal entry screen for building a custom plan.
///
/// Keeps class name and `routeName == 'CreatePlan'` and the existing
/// flow: the "Create" button navigates to [SelectDateScreen].
///
/// START-DATE DECISION (read before adding a picker here): NO second
/// date picker was added to this screen, deliberately. The start date
/// is ALREADY picked on [SelectDateScreen] — it has "Starts on" /
/// "Ends on" pickers (`_firstDate` / `_lastDate`). Adding another
/// picker here would create two sources of truth for the same date.
///
/// Instead the start date is threaded through the existing flow:
///   1. `SelectDateScreen` — its `NumOf` arguments object gains an
///      optional `startDate` holding the picked first date
///      (edit in select_date_screen.dart — NOT this file).
///   2. `PickPlans` — passes that date into the plan-adding call
///      (edit in pick_plan.dart — NOT this file).
///   3. `TripsoNotifier.addMyPlan(..., startDate: date)` — the optional
///      named param added by Group D; when provided on the Day 1 doc
///      it is stored as a `startDate` Timestamp.
///   4. `loadAllPlanDays()` exposes it as `currentTripStartDate`,
///      which `PlannerScreen` turns into the trip countdown. Old
///      trips without it simply show "No start date set".
///
/// If this screen ever needs its own picker (e.g. it stops routing
/// through SelectDateScreen), pass the picked date forward the same
/// way — `addMyPlan(startDate: ...)` — never store it anywhere else.
class CreateCustomizePlan extends StatelessWidget {
  const CreateCustomizePlan({super.key});
  static const String routeName = 'CreatePlan';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          title: Text(
            'Customize Plan',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(20).r,
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20).r,
                  child: Image.asset(
                    AssetPath.plan,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  ),
                ),
              ),
              SizedBox(height: 24.h),
              Card(
                elevation: 0,
                color: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6).r,
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: Container(
                  padding: const EdgeInsets.all(20).r,
                  width: double.infinity,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14).r,
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14).r,
                        ),
                        child: FaIcon(
                          FontAwesomeIcons.mapLocationDot,
                          size: 28.sp,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      Space(height: 0, width: 16.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Build it your way',
                              style: GoogleFonts.dmSerifDisplay(
                                fontSize: 20.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'Can\'t find what you\'re looking for? Create your plan from the start — pick a start date, then add places day by day.',
                              maxLines: 3,
                              style: GoogleFonts.outfit(fontSize: 14.sp),
                            ),
                            SizedBox(height: 12.h),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primary,
                                  foregroundColor: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ).r,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14).r,
                                  ),
                                ),
                                onPressed: () {
                                  navigateTo(
                                    context,
                                    routeName: SelectDateScreen.routeName,
                                  );
                                },
                                child: Text(
                                  'Create',
                                  style: GoogleFonts.outfit(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  FaIcon(
                    FontAwesomeIcons.calendarDays,
                    size: 15.sp,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  Space(height: 0, width: 8.w),
                  Expanded(
                    child: Text(
                      'You\'ll pick your trip\'s start date on the next screen.',
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
