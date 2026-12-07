import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

class BestPlanDetailsScreen extends StatelessWidget {
  const BestPlanDetailsScreen({
    super.key,
    required this.pId,
    required this.cId,
  });
  final String pId;
  final String cId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        final cubit = TripsoCubit.get(context);
        final best = cubit.best;
        final error = state is GetPlaceDataErrorState ? state.error : null;
        if (error != null ||
            state is GetPlaceDataLoadingState ||
            best == null ||
            best.pId != pId.trim()) {
          return Scaffold(
            appBar: AppBar(title: const Text('Place details')),
            body: Center(
              child: error == null
                  ? AdaptiveIndicator(os: getOs())
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Could not load this place.'),
                        Text(error),
                        TextButton(
                          onPressed: () =>
                              cubit.getDataPlaceForBestPlan(cId, pId),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
            ),
          );
        }
        final theme = Theme.of(context);
        return SafeArea(
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () async {
                  if (Navigator.canPop(context)) {
                    pop(context);
                  }
                },
                icon: const Icon(Icons.arrow_back),
              ),
              title: Text(
                best.name,
                style: GoogleFonts.dmSerifDisplay(fontSize: 22.sp),
              ),
            ),
            body: SingleChildScrollView(
              padding: EdgeInsets.all(20.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: CachedNetworkImage(
                      imageUrl: best.image,
                      fit: BoxFit.cover,
                      height: 240.h,
                      width: double.infinity,
                      progressIndicatorBuilder: (context, url, progress) =>
                          Center(child: AdaptiveIndicator(os: getOs())),
                      errorWidget: (context, url, error) =>
                          Center(child: AdaptiveIndicator(os: getOs())),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    best.name,
                    style: GoogleFonts.dmSerifDisplay(fontSize: 28.sp),
                  ),
                  SizedBox(height: 16.h),
                  TicketCard(
                    route: MonoData(best.tickets),
                    title: const Text('Admission'),
                    subtitle: const Text('Tickets'),
                  ),
                  SizedBox(height: 24.h),
                  Text(
                    'Field notes',
                    style: GoogleFonts.dmSerifDisplay(fontSize: 22.sp),
                  ),
                  SizedBox(height: 8.h),
                  ExpandableText(text: best.history),
                  SizedBox(height: 16.h),
                  const RouteDivider(),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    child: Row(
                      children: [
                        Icon(
                          Icons.public,
                          size: 22.sp,
                          color: theme.colorScheme.primary,
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            best.address.trim(),
                            style: GoogleFonts.outfit(fontSize: 16.sp),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.schedule,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Open',
                      style: GoogleFonts.outfit(fontSize: 16.sp),
                    ),
                    children: [
                      if (best.timeOfDay.isEmpty)
                        const ListTile(
                          title: Text('Opening hours unavailable.'),
                        ),
                      for (var i = 0; i < best.timeOfDay.length && i < 7; i++)
                        ListTile(
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  const [
                                    'Saturday',
                                    'Sunday',
                                    'Monday',
                                    'Tuesday',
                                    'Wednesday',
                                    'Thursday',
                                    'Friday',
                                  ][i],
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  best.timeOfDay[i],
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class ExpandableText extends StatefulWidget {
  const ExpandableText({super.key, required this.text});

  final String text;

  @override
  ExpandableTextState createState() => ExpandableTextState();
}

class ExpandableTextState extends State<ExpandableText>
    with TickerProviderStateMixin {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: ConstrainedBox(
            constraints: expanded
                ? const BoxConstraints()
                : const BoxConstraints(maxHeight: 85),
            child: Text(
              widget.text,
              style: GoogleFonts.outfit(fontSize: 16.sp, height: 1.6),
              overflow: TextOverflow.fade,
            ),
          ),
        ),
        expanded
            ? OutlinedButton.icon(
                icon: Icon(
                  Icons.arrow_upward,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: Text(
                  'Close Text / Read Less',
                  style: GoogleFonts.outfit(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                onPressed: () => setState(() => expanded = false),
              )
            : OutlinedButton.icon(
                icon: Icon(
                  Icons.arrow_downward,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: Text(
                  'Read More Here',
                  style: GoogleFonts.outfit(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                onPressed: () => setState(() => expanded = true),
              ),
      ],
    );
  }
}
