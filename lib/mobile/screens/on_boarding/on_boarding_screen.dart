import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/route_motif.dart';
import 'package:tripso/shared/localization/app_locale.dart';

class OnBoard extends StatelessWidget {
  static const String routeName = 'onBoard_screen';

  const OnBoard({super.key});

  @override
  Widget build(BuildContext context) {
    final atlas = Theme.of(context).copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: TripColors.deepInk,
      dividerColor: TripColors.darkDivider,
      colorScheme: const ColorScheme.dark(
        primary: TripColors.darkAirmailRed,
        surface: TripColors.deepInk,
        onSurface: TripColors.paperText,
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: atlas,
        child: Scaffold(
          backgroundColor: TripColors.deepInk,
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Center(
                                child: AppmarkRouteMotif(size: 190, tile: true),
                              ),
                              SizedBox(height: 28.h),
                              welcomeText(),
                              SizedBox(height: 24.h),
                              const RouteDivider(),
                              SizedBox(height: 24.h),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  button(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget welcomeText() => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: trStatic('onboard_ready')),
        TextSpan(
          text: trStatic('onboard_adventure'),
          style: TextStyle(color: TripColors.darkAirmailRed),
        ),
      ],
    ),
    style: GoogleFonts.outfit(
      fontSize: 34.sp,
      height: 1.12,
      fontWeight: FontWeight.w400,
      color: TripColors.paperText,
    ),
  );

  Widget button(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14.r),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: () {
              navigateAndFinish(context, routeName: SignInScreen.routeName);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: TripColors.darkAirmailRed,
              foregroundColor: TripColors.white,
              elevation: 0,
              shape: shape,
              textStyle: GoogleFonts.outfit(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(context.tr('sign_in')),
          ),
        ),
        SizedBox(height: 12.h),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            onPressed: () {
              navigateTo(context, routeName: SignUpScreen.routeName);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: TripColors.paperText,
              side: const BorderSide(color: TripColors.darkDivider, width: 1),
              shape: shape,
              textStyle: GoogleFonts.outfit(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(context.tr('sign_up')),
          ),
        ),
      ],
    );
  }
}
