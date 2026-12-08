import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/buttons.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/select_photo_options.dart';

class EditProfile extends StatefulWidget {
  const EditProfile({super.key});
  static const String routeName = 'EditProfile';

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final firstnameController = TextEditingController();
  final lastnameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final addressController = TextEditingController();

  final formKey = GlobalKey<FormState>();
  bool _initialized = false;

  // Updating attached controllers during build can notify FormFieldState and
  // schedule a frame while layout is still in progress. Populate before the
  // fields mount, or from the cubit listener when profile data arrives.
  void _initializeControllers() {
    if (_initialized) return;
    final user = TripsoCubit.get(context).userModel;
    if (user == null) return;
    firstnameController.text = user.firstName;
    lastnameController.text = user.lastName;
    phoneController.text = user.phone;
    emailController.text = user.email;
    addressController.text = user.address;
    _initialized = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeControllers();
  }

  @override
  void dispose() {
    firstnameController.dispose();
    lastnameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {
        _initializeControllers();
        if (state is UpdateUserSuccessState) {
          showToast(
            text: 'Update Data Successfully',
            state: ToastStates.success,
          );
        }
      },
      builder: (context, state) {
        if (!_initialized) {
          return Scaffold(
            body: Center(child: AdaptiveIndicator(os: getOs())),
          );
        }
        var cubit = TripsoCubit.get(context);
        File? profileImage = TripsoCubit.get(context).profileImage;
        return Scaffold(
          appBar: primaryAppBar(
            title: 'Edit profile',
            function: () {
              pop(context);
            },
            iconData: Icon(Icons.arrow_back, size: 25.sp),
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 0,
              ).r,
              child: Form(
                key: formKey,
                child: Container(
                  padding: EdgeInsets.all(16.r),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Traveller’s passport',
                        style: GoogleFonts.dmSerifDisplay(fontSize: 28.sp),
                      ),
                      SizedBox(height: 20.h),
                      const RouteDivider(),
                      SizedBox(height: 24.h),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 67.r,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                child: CircleAvatar(
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  radius: 65.r,
                                  child: CircleAvatar(
                                    radius: 65.r,
                                    child: profileImage == null
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              65,
                                            ).r,
                                            child: CachedNetworkImage(
                                              imageUrl: cubit.userModel!.image!,
                                              fit: BoxFit.fill,
                                              height: 200.h,
                                              width: double.infinity,
                                              progressIndicatorBuilder:
                                                  (
                                                    context,
                                                    url,
                                                    downloadProgress,
                                                  ) => Center(
                                                    child: AdaptiveIndicator(
                                                      os: getOs(),
                                                    ),
                                                  ),
                                              errorWidget:
                                                  (context, url, error) =>
                                                      Center(
                                                        child:
                                                            AdaptiveIndicator(
                                                              os: getOs(),
                                                            ),
                                                      ),
                                            ),
                                          )
                                        : ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              65,
                                            ).r,
                                            child: Image(
                                              image: FileImage(profileImage),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 75.h,
                                left: 90.w,
                                child: CircleAvatar(
                                  radius: 22.r,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primary,
                                  child: IconButton(
                                    splashRadius: 1,
                                    onPressed: () {
                                      showSelectPhotoOptions(context);
                                    },
                                    icon: Icon(
                                      Icons.image_outlined,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      size: 30.sp,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Space(height: 40.h, width: 0.w),
                          TextFormField(
                            textAlignVertical: TextAlignVertical.center,
                            maxLines: 1,
                            minLines: 1,
                            autofocus: false,
                            style: GoogleFonts.outfit(
                              fontSize: 16.sp,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            controller: firstnameController,
                            keyboardType: TextInputType.name,
                            validator: (String? value) {
                              if (value!.trim().isEmpty || value.length < 3) {
                                return 'First name must not be empty !';
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: 'First name',
                              prefix: Icon(
                                Icons.account_circle_outlined,
                                size: 22.sp,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Space(height: 26.h, width: 0),
                          TextFormField(
                            textAlignVertical: TextAlignVertical.center,
                            maxLines: 1,
                            minLines: 1,
                            autofocus: false,
                            style: GoogleFonts.outfit(
                              fontSize: 16.sp,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            controller: lastnameController,
                            keyboardType: TextInputType.name,
                            validator: (String? value) {
                              if (value!.trim().isEmpty || value.length < 3) {
                                return 'Last name must not be empty !';
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: 'Last name',
                              prefix: Icon(
                                Icons.account_circle_outlined,
                                size: 22.sp,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Space(height: 26.h, width: 0),
                          TextFormField(
                            textAlignVertical: TextAlignVertical.center,
                            maxLines: 1,
                            minLines: 1,
                            autofocus: false,
                            style: GoogleFonts.outfit(
                              fontSize: 16.sp,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            controller: addressController,
                            keyboardType: TextInputType.streetAddress,
                            validator: (String? value) {
                              if (value!.trim().isEmpty || value.length < 3) {
                                return 'Street Address must not be empty !';
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: 'Address',
                              prefix: Icon(
                                Icons.location_city,
                                size: 22.sp,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Space(height: 26.h, width: 0),
                          TextFormField(
                            textAlignVertical: TextAlignVertical.center,
                            maxLines: 1,
                            minLines: 1,
                            autofocus: false,
                            style: GoogleFonts.outfit(
                              fontSize: 16.sp,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            validator: (String? value) {
                              if (value!.trim().isEmpty ||
                                  value.length < 11 ||
                                  value.length > 11) {
                                return 'An Egyptian phone number consisting of 11 digits';
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: 'phone number',
                              prefix: Icon(
                                Icons.phone,
                                size: 22.sp,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Space(height: 26.h, width: 0),
                          TextFormField(
                            textAlignVertical: TextAlignVertical.center,
                            maxLines: 1,
                            minLines: 1,
                            autofocus: false,
                            style: GoogleFonts.outfit(
                              fontSize: 16.sp,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            validator: (String? value) {
                              if (value!.trim().isEmpty || value.length < 16) {
                                return 'Sorry, your mail must be\n between 16 and 30 characters long.';
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: 'Email Address',
                              prefix: Icon(
                                Icons.alternate_email,
                                size: 22.sp,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Space(height: 30.h, width: 0.w),
                          defaultButton(
                            color: Theme.of(context).colorScheme.primary,
                            function: () {
                              if (formKey.currentState!.validate()) {
                                if (cubit.profileImage != null) {
                                  cubit.uploadProfileImage(
                                    firstName: firstnameController.text,
                                    phone: phoneController.text,
                                    lastName: lastnameController.text,
                                    email: emailController.text,
                                    // address: addressController.text,
                                  );
                                } else {
                                  cubit.updateUserData(
                                    firstName: firstnameController.text,
                                    lastName: lastnameController.text,
                                    email: emailController.text,
                                    phone: phoneController.text,
                                    address: addressController.text,
                                  );
                                }
                              }
                            },
                            widget: Text(
                              'Confirm',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                fontSize: 16.sp,
                                color: Theme.of(context).colorScheme.onPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Space(height: 10.h, width: 0.w),
                          if (state is UpdateUserLoadingState)
                            LinearProgressIndicator(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void showSelectPhotoOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25.0)).r,
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.28,
        maxChildSize: 0.3.spMax,
        minChildSize: 0.28.spMin,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            child: const SelectPhotoOptions(),
          );
        },
      ),
    );
  }
}

InputDecoration _journalDecoration(
  BuildContext context, {
  String? hint,
  String? label,
  Widget? prefix,
  Widget? suffix,
}) {
  final theme = Theme.of(context);
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(6.r),
    borderSide: BorderSide(color: color, width: 1),
  );
  return InputDecoration(
    filled: true,
    fillColor: theme.cardColor,
    contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
    hintText: hint,
    labelText: label,
    prefixIcon: prefix,
    suffixIcon: suffix,
    hintStyle: GoogleFonts.outfit(
      fontSize: 14.sp,
      color: theme.colorScheme.onSurfaceVariant,
    ),
    labelStyle: GoogleFonts.outfit(
      fontSize: 14.sp,
      color: theme.colorScheme.onSurfaceVariant,
    ),
    errorStyle: GoogleFonts.outfit(
      fontSize: 12.sp,
      color: theme.colorScheme.error,
    ),
    enabledBorder: border(theme.dividerColor),
    focusedBorder: border(theme.colorScheme.primary),
    errorBorder: border(theme.colorScheme.error),
    focusedErrorBorder: border(theme.colorScheme.error),
  );
}
