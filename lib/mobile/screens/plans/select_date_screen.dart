import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/pick_plan.dart';
import 'package:tripso/shared/components/date_time.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/widget/route_placeholder.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

class SelectDateScreen extends StatefulWidget {
  const SelectDateScreen({super.key});

  static const String routeName = 'SelectDateScreen';

  @override
  SelectDateScreenState createState() => SelectDateScreenState();
}

class SelectDateScreenState extends State<SelectDateScreen> {
  DateTime? _firstDate;
  DateTime? _lastDate;

  int _numberOfDays() {
    if (_firstDate == null || _lastDate == null) {
      return 0;
    } else {
      return _lastDate!.difference(_firstDate!).inDays + 1;
    }
  }

  List<Widget> _buildDateCheckboxes() {
    List<Widget> checkboxes = [];
    for (int i = 0; i < _numberOfDays(); i++) {
      int index = i + 1;
      checkboxes.add(
        Padding(
          padding: const EdgeInsets.all(8.0).r,
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6.r),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            tileColor: Theme.of(context).cardColor,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.tr('plan_day', {'n': '$index'})),
                Icon(Icons.arrow_forward, size: 24.sp),
              ],
            ),
            onTap: () {
              Navigator.pushNamed(
                context,
                PickPlans.routeName,
                arguments: NumOf(
                  numOfDays: _numberOfDays(),
                  index: index,
                  // v3: the trip start date picked above travels with the
                  // day selection so the plan doc can store it (countdown).
                  startDate: _firstDate,
                ),
              );
              if (kDebugMode) {
                print(index);
              }
            },
          ),
        ),
      );
    }
    return checkboxes;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                pop(context);
              }
            },
            icon: Icon(
              Icons.arrow_back,
              size: 28.sp,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          elevation: 0,
          centerTitle: true,
          backgroundColor: Theme.of(context).cardColor,
          title: Text(
            context.tr('plan_custom'),
            style: GoogleFonts.outfit(
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(10.0).r,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0).r,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('plan_from'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        context.tr('plan_to'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.all(10).r,
                      padding: const EdgeInsets.all(10).r,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(6).r,
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                      child: InkWell(
                        onTap: () async {
                          buildFirstDatePicker(context);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Expanded(
                              child: Text(
                                _firstDate == null
                                    ? context.tr('plan_date')
                                    : DateTimeUtils.formatTasksDate(_firstDate),
                                style: GoogleFonts.outfit(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Icon(
                              Icons.calendar_month,
                              size: 24.sp,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.all(10).r,
                      padding: const EdgeInsets.all(10).r,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(6).r,
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                      child: InkWell(
                        onTap: () {
                          buildLastDatePicker(context);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Expanded(
                              child: Text(
                                _lastDate == null
                                    ? context.tr('plan_date')
                                    : DateTimeUtils.formatTasksDate(_lastDate),
                                style: GoogleFonts.outfit(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Icon(
                              Icons.calendar_month,
                              size: 24.sp,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Space(height: 16.h, width: 0),
              Text(
                context.tr('plan_days', {'n': _numberOfDays().toString()}),
                style: GoogleFonts.outfit(fontSize: 20.sp),
              ),
              if (_numberOfDays() >= 8)
                Padding(
                  padding: const EdgeInsets.only(top: 60.0).r,
                  child: Text(
                    context.tr('plan_limit'),
                    style: GoogleFonts.outfit(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              // Identity route placeholder while no valid range is
              // picked — never a broken-image placeholder.
              _numberOfDays() == 0 || _numberOfDays() >= 8
                  ? Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: RoutePlaceholder(
                          icon: TripsoIconName.cal,
                          title: context.tr('route_placeholder'),
                          message: context.tr('choose_dates_first'),
                        ),
                      ),
                    )
                  : Expanded(child: ListView(children: _buildDateCheckboxes())),
            ],
          ),
        ),
      ),
    );
  }

  void buildLastDatePicker(BuildContext context) async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _firstDate ?? DateTime.now(),
      firstDate: _firstDate ?? DateTime.now(),
      lastDate:
          _firstDate?.add(const Duration(days: 6)) ??
          DateTime.now().add(const Duration(days: 60)),
    );
    if (selectedDate != null) {
      setState(() {
        _lastDate = selectedDate;
      });
    }
  }

  void buildFirstDatePicker(BuildContext context) async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _firstDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: _lastDate ?? DateTime.now().add(const Duration(days: 60)),
    );
    if (selectedDate != null) {
      setState(() {
        _firstDate = selectedDate;
      });
    }
  }
}

class NumOf {
  int numOfDays;
  int index;

  /// Trip start date picked on this screen (v3, nullable: old callers
  /// and old plans simply have none).
  DateTime? startDate;

  NumOf({required this.numOfDays, required this.index, this.startDate});
}
