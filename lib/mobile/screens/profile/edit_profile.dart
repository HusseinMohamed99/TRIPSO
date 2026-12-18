import 'dart:io';

import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/buttons.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';

import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/select_photo_options.dart';

class EditProfile extends ConsumerStatefulWidget {
  const EditProfile({super.key});
  static const String routeName = 'EditProfile';

  @override
  ConsumerState<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends ConsumerState<EditProfile> {
  final firstnameController = TextEditingController();
  final lastnameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final addressController = TextEditingController();

  final formKey = GlobalKey<FormState>();
  bool _initialized = false;
  File? _preview;
  bool _picking = false;
  Future<void> _previewCrop() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final image = await ref
          .read(tripsoProvider.notifier)
          .pickAndCrop(ImageSource.gallery);
      if (mounted && image != null) setState(() => _preview = image);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('photo_error'))));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  // Updating attached controllers during build can notify FormFieldState and
  // schedule a frame while layout is still in progress. Populate before the
  // fields mount, or from the notifier listener when profile data arrives.
  void _initializeControllers() {
    if (_initialized) return;
    final user = ref.read(tripsoProvider.notifier).userModel;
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
    return Consumer(
      builder: (context, ref, child) {
        ref.listen<TripsoStates>(tripsoProvider, (previous, state) {
          _initializeControllers();
          if (state is GetProfileImagePickedErrorState) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(context.tr('photo_error'))));
          }
          if (state is UpdateUserSuccessState) {
            showToast(
              text: context.tr('update_data_success'),
              state: ToastStates.success,
            );
          }
        });
        final state = ref.watch(tripsoProvider);
        if (!_initialized) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('edit_profile'))),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 68,
                      backgroundImage: _preview == null
                          ? null
                          : FileImage(_preview!),
                      child: _preview == null
                          ? const Icon(Icons.person_outline, size: 48)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(context.tr('guest_photo'), textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: _picking ? null : _previewCrop,
                    icon: const Icon(Icons.crop),
                    label: Text(context.tr('photo_preview')),
                  ),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, SignInScreen.routeName),
                    child: Text(context.tr('sign_in')),
                  ),
                ],
              ),
            ),
          );
        }
        var tripso = ref.watch(tripsoProvider.notifier);
        File? profileImage = tripso.profileImage;
        return Scaffold(
          appBar: primaryAppBar(
            title: context.tr('edit_profile'),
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
                        context.tr('passport_heading'),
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
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary,
                                child: CircleAvatar(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  radius: 65.r,
                                  child: CircleAvatar(
                                    radius: 65.r,
                                    child: profileImage == null
                                        ? ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              65,
                                            ).r,
                                            child: AtlasNetworkImage(
                                              imageUrl:
                                                  tripso.userModel?.image ?? '',
                                              fit: BoxFit.fill,
                                              height: 200.h,
                                              width: double.infinity,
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
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .primary,
                                  child: IconButton(
                                    splashRadius: 1,
                                    onPressed: () {
                                      showSelectPhotoOptions(context);
                                    },
                                    icon: Icon(
                                      Icons.image_outlined,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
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
                                return context.tr('first_name_empty');
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: context.tr('first_name'),
                              prefix: Icon(
                                Icons.account_circle_outlined,
                                size: 22.sp,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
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
                                return context.tr('last_name_empty');
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: context.tr('last_name'),
                              prefix: Icon(
                                Icons.account_circle_outlined,
                                size: 22.sp,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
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
                                return context.tr('address_empty');
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: context.tr('address_label'),
                              prefix: Icon(
                                Icons.location_city,
                                size: 22.sp,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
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
                                return context.tr('egyptian_phone');
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: context.tr('phone_number_label'),
                              prefix: Icon(
                                Icons.phone,
                                size: 22.sp,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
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
                                return context.tr('email_length');
                              }
                              return null;
                            },
                            obscureText: false,
                            obscuringCharacter: '*',
                            enabled: true,
                            decoration: _journalDecoration(
                              context,
                              label: context.tr('email_address'),
                              prefix: Icon(
                                Icons.alternate_email,
                                size: 22.sp,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ),
                          Space(height: 30.h, width: 0.w),
                          defaultButton(
                            color: Theme.of(context).colorScheme.primary,
                            function: () {
                              if (formKey.currentState!.validate()) {
                                if (tripso.profileImage != null) {
                                  tripso.uploadProfileImage(
                                    firstName: firstnameController.text,
                                    phone: phoneController.text,
                                    lastName: lastnameController.text,
                                    email: emailController.text,
                                    // address: addressController.text,
                                  );
                                } else {
                                  tripso.updateUserData(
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
                              context.tr('confirm_label'),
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
