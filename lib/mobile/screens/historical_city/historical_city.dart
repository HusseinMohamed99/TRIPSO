import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/speak.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// This route receives a CityModel and presents its history, not a place query.
/// Keep that source and its existing narration/back actions intact.
class HistoricalCity extends StatelessWidget {
  const HistoricalCity({super.key});
  static const String routeName = 'HistoricalCity';

  @override
  Widget build(BuildContext context) {
    final cityModel = ModalRoute.of(context)!.settings.arguments as CityModel;
    final theme = Theme.of(context);
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(cityModel.name),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () async {
              if (Navigator.canPop(context)) {
                pop(context);
              }
              await flutterTts.pause();
            },
            icon: const Icon(Icons.arrow_back),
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
                  imageUrl: cityModel.image,
                  height: 180.h,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (_, url) => SizedBox(
                    height: 180.h,
                    child: Center(
                      child: Icon(
                        Icons.landscape_outlined,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ),
                  errorWidget: (_, url, error) => SizedBox(
                    height: 180.h,
                    child: Center(
                      child: Icon(
                        Icons.landscape_outlined,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                cityModel.country.trim(),
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 20.h),
              const RouteDivider(),
              SizedBox(height: 20.h),
              const SectionHeader(
                title: 'Field notes',
                subtitle: 'Description',
              ),
              SizedBox(height: 12.h),
              Text(
                cityModel.history.trim(),
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  height: 1.5,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton.icon(
                  onPressed: () {
                    speak(cityModel.history);
                  },
                  icon: const Icon(Icons.record_voice_over_outlined),
                  label: const Text('Listen'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
