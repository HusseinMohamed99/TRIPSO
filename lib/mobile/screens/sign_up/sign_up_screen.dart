import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/buttons.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/scrollable_form.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/components/toast.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/signUpCubit/sign_up_state.dart';
import 'package:tripso/shared/cubit/signUpCubit/sign_up_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';

class SignUpScreen extends StatelessWidget {
  static const String routeName = 'sign_up_screen';

  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var formKey = GlobalKey<FormState>();
    var firstnameController = TextEditingController();
    var lastnameController = TextEditingController();
    var emailController = TextEditingController();
    var passwordController = TextEditingController();
    var phoneController = TextEditingController();
    return BlocProvider(
      create: (BuildContext context) => SignUpCubit(),
      child: BlocConsumer<SignUpCubit, SignUpStates>(
        listener: (context, state) async {
          if (state is SignUpSuccessState) {
            MyDialog.showLoadingDialog(context, 'SignUp is successfully');
          }

          if (state is UserCreateSuccessState) {
            showToast(
              text: 'Login Up Successfully',
              state: ToastStates.success,
            );

            MyDialog.showLoadingDialog(context, 'SignUp is successfully');

            final saved = await CacheHelper.saveData(
              value: state.uid,
              key: 'uId',
            );

            if (!context.mounted) return;

            if (saved) {
              uId = state.uid;
              TripsoCubit.get(context).getUserData();
              navigateAndFinish(context, routeName: CitiesScreen.routeName);
            }
          }

          if (state is SignUpErrorState) {
            MyDialog.hideDialog(
              context,
            ); // ⬅️ تأكد تخفي الـ loading قبل الرسالة

            if (!context.mounted) return;

            MyDialog.showMessage(
              context,
              state.error,
              negActionTitle: 'Cancel',
              negAction: () {
                Navigator.pop(context);
              },
            );
          }
        },
        builder: (context, state) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            appBar: secondaryAppBar(),
            body: CustomScrollableForm(
              child: Form(
                key: formKey,
                child: Container(
                  margin: EdgeInsets.all(20.r),
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: CompassMark(size: 64),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0).r,
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                pop(context);
                              },
                              icon: Icon(
                                Icons.arrow_back,
                                size: 25.sp,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            Space(width: 20.w, height: 0.h),
                            Expanded(
                              child: Text(
                                'Create account',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 28.sp,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Space(width: 0.w, height: 20.h),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                            ).r,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'First Name',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Space(width: 0.w, height: 8.h),
                                TextFormField(
                                  textAlignVertical: TextAlignVertical.center,
                                  maxLines: 1,
                                  minLines: 1,
                                  autofocus: false,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16.sp,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  controller: firstnameController,
                                  keyboardType: TextInputType.name,
                                  validator: (String? value) {
                                    if (value!.trim().isEmpty ||
                                        value.length < 3) {
                                      return 'First Name is Required';
                                    }
                                    return null;
                                  },
                                  obscureText: false,
                                  obscuringCharacter: '*',
                                  enabled: true,
                                  decoration: _journalDecoration(
                                    context,
                                    hint: 'First Name',
                                    prefix: Icon(
                                      Icons.edit_outlined,
                                      size: 22.sp,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Space(width: 0.w, height: 20.h),
                                Text(
                                  'Last Name',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Space(width: 0.w, height: 8.h),
                                TextFormField(
                                  textAlignVertical: TextAlignVertical.center,
                                  maxLines: 1,
                                  minLines: 1,
                                  autofocus: false,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16.sp,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  controller: lastnameController,
                                  keyboardType: TextInputType.name,
                                  validator: (String? value) {
                                    if (value!.trim().isEmpty ||
                                        value.length < 3) {
                                      return 'Last Name is Required';
                                    }
                                    return null;
                                  },
                                  obscureText: false,
                                  obscuringCharacter: '*',
                                  enabled: true,
                                  decoration: _journalDecoration(
                                    context,
                                    hint: 'Last Name',
                                    prefix: Icon(
                                      Icons.edit_outlined,
                                      size: 22.sp,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Space(width: 0.w, height: 20.h),
                                Text(
                                  'Email Address',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Space(width: 0.w, height: 8.h),
                                TextFormField(
                                  textAlignVertical: TextAlignVertical.center,
                                  maxLines: 1,
                                  minLines: 1,
                                  autofocus: false,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16.sp,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  controller: emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (String? value) {
                                    if (value!.trim().isEmpty ||
                                        value.length < 16) {
                                      return 'Sorry, your mail must be\n between 16 and 30 characters long.';
                                    }
                                    return null;
                                  },
                                  obscureText: false,
                                  obscuringCharacter: '*',
                                  enabled: true,
                                  decoration: _journalDecoration(
                                    context,
                                    hint: 'Email Address',
                                    prefix: Icon(
                                      Icons.alternate_email,
                                      size: 22.sp,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Space(width: 0.w, height: 20.h),
                                Text(
                                  'Mobile Number',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Space(width: 0.w, height: 8.h),
                                TextFormField(
                                  textAlignVertical: TextAlignVertical.center,
                                  maxLines: 1,
                                  minLines: 1,
                                  autofocus: false,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16.sp,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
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
                                    hint: 'Mobile Number',
                                    prefix: Icon(
                                      Icons.phone_android,
                                      size: 22.sp,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Space(width: 0.w, height: 20.h),
                                Text(
                                  'Password',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Space(width: 0.w, height: 8.h),
                                TextFormField(
                                  textAlignVertical: TextAlignVertical.center,
                                  maxLines: 1,
                                  minLines: 1,
                                  autofocus: false,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16.sp,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  controller: passwordController,
                                  keyboardType: TextInputType.visiblePassword,
                                  validator: (String? value) {
                                    RegExp regex = RegExp(
                                      r'^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9])(?=.*?[!@#+/%^=_$&*~]).{8,}$',
                                    );
                                    if (value!.trim().isEmpty ||
                                        value.trim().length < 8 ||
                                        !regex.hasMatch(value)) {
                                      return 'Uppercase and lowercase letters,\nnumbers and signs, and not less than 8 letters';
                                    }
                                    return null;
                                  },
                                  obscureText: SignUpCubit.get(
                                    context,
                                  ).isPassword,
                                  obscuringCharacter: '*',
                                  enabled: true,
                                  decoration: _journalDecoration(
                                    context,
                                    hint: 'Password',
                                    prefix: Icon(
                                      Icons.lock_outline_sharp,
                                      size: 22.sp,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                    suffix: IconButton(
                                      onPressed: () {
                                        SignUpCubit.get(context).showPassword();
                                      },
                                      icon: Icon(
                                        SignUpCubit.get(context).suffix,
                                        size: 22.sp,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Space(width: 0.w, height: 30.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            child: defaultMaterialButton(
                              function: () {
                                if (formKey.currentState!.validate()) {
                                  SignUpCubit.get(context).userSignUp(
                                    email: emailController.text,
                                    phone: phoneController.text,
                                    password: passwordController.text,
                                    firstName: firstnameController.text,
                                    lastName: lastnameController.text,
                                  );
                                }
                              },
                              text: 'Sign up',
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
