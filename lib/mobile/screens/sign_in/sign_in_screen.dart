import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/password/forget_password_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/buttons.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/signInCubit/sign_in_state.dart';
import 'package:tripso/shared/cubit/signInCubit/sign_in_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';

class SignInScreen extends StatelessWidget {
  static const String routeName = 'sign_in_screen';

  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var formKey = GlobalKey<FormState>();
    var emailController = TextEditingController();
    var passwordController = TextEditingController();
    return BlocProvider(
      create: (BuildContext context) => SignInCubit(),
      child: BlocConsumer<SignInCubit, SignInStates>(
        listener: (context, state) async {
          if (state is SignInLoadingState) {
            MyDialog.showLoadingDialog(context, 'Loading...');
          }

          if (state is SignInSuccessState) {
            showToast(
              text: 'Login is Successfully',
              state: ToastStates.success,
            );

            // حذف هذا لأنه مش مناسب هنا:
            // MyDialog.showLoadingDialog(context, 'Login is successfully');

            final saved = await CacheHelper.saveData(
              key: 'uId',
              value: state.uid,
            );
            if (!context.mounted) return;

            if (saved) {
              uId = state.uid;
              MyDialog.hideDialog(context);
              TripsoCubit.get(context).getUserData();
              navigateAndFinish(context, routeName: CitiesScreen.routeName);
            }
          }

          if (state is SignInErrorState) {
            MyDialog.hideDialog(context); // لازم تخفي الأول لو في loading مفتوح
            if (!context.mounted) return;

            MyDialog.showMessage(
              context,
              state.error,
              negActionTitle: 'Try Again',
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
            body: Center(
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Container(
                    margin: EdgeInsets.all(20.r),
                    padding: EdgeInsets.symmetric(vertical: 24.h),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(color: Theme.of(context).dividerColor),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const CompassMark(size: 64),
                              SizedBox(height: 16.h),
                              Text(
                                'Sign in',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 34.sp,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                ),
                              ),
                              SizedBox(height: 16.h),
                              const RouteDivider(),
                              SizedBox(height: 24.h),
                            ],
                          ),
                        ),
                        SingleChildScrollView(
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ).r,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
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
                                      textAlignVertical:
                                          TextAlignVertical.center,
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
                                        if (value!.trim().isEmpty) {
                                          return 'Email Address is Required';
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
                                    Space(width: 0.w, height: 26.h),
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
                                      textAlignVertical:
                                          TextAlignVertical.center,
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
                                      keyboardType:
                                          TextInputType.visiblePassword,
                                      validator: (String? value) {
                                        if (value!.trim().isEmpty) {
                                          return 'Password is Required';
                                        }
                                        return null;
                                      },
                                      obscureText: SignInCubit.get(
                                        context,
                                      ).isPassword,
                                      obscuringCharacter: '*',
                                      enabled: true,
                                      decoration: _journalDecoration(
                                        context,
                                        hint: 'Enter Password',
                                        prefix: Icon(
                                          Icons.lock_outline_sharp,
                                          size: 22.sp,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                        suffix: IconButton(
                                          onPressed: () {
                                            SignInCubit.get(
                                              context,
                                            ).showPassword();
                                          },
                                          icon: Icon(
                                            SignInCubit.get(context).suffix,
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
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ).r,
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () {
                                          navigateTo(
                                            context,
                                            routeName: ForgotPassword.routeName,
                                          );
                                        },
                                        child: Text(
                                          'Forgot Password ?',
                                          style: GoogleFonts.outfit(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                            fontSize: 15.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Space(width: 0.w, height: 20.h),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20.w),
                                child: defaultMaterialButton(
                                  function: () {
                                    if (formKey.currentState!.validate()) {
                                      SignInCubit.get(context).userSignIn(
                                        email: emailController.text,
                                        password: passwordController.text,
                                      );
                                    }
                                  },
                                  text: 'Sign in',
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            Space(width: 0.w, height: 10.h),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20.0,
                              ).r,
                              child: Wrap(
                                alignment: WrapAlignment.start,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4.w,
                                children: [
                                  Text(
                                    'Don\'t have an account?',
                                    style: GoogleFonts.outfit(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      fontSize: 15.sp,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      navigateTo(
                                        context,
                                        routeName: SignUpScreen.routeName,
                                      );
                                    },
                                    child: Text(
                                      'SignUp Now!',
                                      style: GoogleFonts.outfit(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        fontSize: 15.sp,
                                      ),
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
