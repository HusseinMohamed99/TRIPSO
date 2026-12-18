import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/speak.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/section_header.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// This route receives a CityModel and presents its history, not a place query.
/// Keep that source and its existing narration/back actions intact.
class HistoricalCity extends StatelessWidget {
  const HistoricalCity({super.key});
  static const String routeName = 'HistoricalCity';

  @override
  Widget build(BuildContext context) {
    final cityModel = ModalRoute.of(context)!.settings.arguments as CityModel;
    final theme = Theme.of(context);
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        return Scaffold(
          appBar: AppBar(
            title: Text(cityModel.name),
            leading: IconButton(
              tooltip: context.tr('back'),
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
                  child: AtlasNetworkImage(
                    imageUrl: cityModel.image,
                    height: 180.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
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
                SectionHeader(
                  title: context.tr('field_notes'),
                  subtitle: context.tr('description_label'),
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
                    label: Text(context.tr('listen')),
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
