import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tripso/shared/components/re_usable_select_photo_button.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/styles/theme.dart';

class SelectPhotoOptions extends StatelessWidget {
  const SelectPhotoOptions({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20).r,
      child: Stack(
        alignment: AlignmentDirectional.topCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -30.h,
            child: Container(
              width: 50.w,
              height: 6.h,
              margin: const EdgeInsets.only(bottom: 20).r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2.5).r,
                color: ThemeApp.secondaryColor,
              ),
            ),
          ),
          Space(height: 20.h, width: 0.w),
          Column(
            children: [
              SelectPhoto(
                onTap: () {
                  final owner = ProviderScope.containerOf(
                    context,
                    listen: false,
                  ).read(tripsoProvider.notifier);
                  Navigator.pop(context);
                  owner.getProfileImage(ImageSource.gallery);
                },
                icon: Icons.image,
                textLabel: context.tr('photo_gallery'),
              ),
              Space(height: 10.h, width: 0.w),
              Center(
                child: Text(
                  context.tr('photo_or'),
                  style: GoogleFonts.roboto(fontSize: 18.sp),
                ),
              ),
              Space(height: 10.h, width: 0.w),
              SelectPhoto(
                onTap: () {
                  final owner = ProviderScope.containerOf(
                    context,
                    listen: false,
                  ).read(tripsoProvider.notifier);
                  Navigator.pop(context);
                  owner.getProfileImage(ImageSource.camera);
                },
                icon: Icons.camera_alt_outlined,
                textLabel: context.tr('photo_camera'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
