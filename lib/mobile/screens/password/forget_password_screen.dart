import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/buttons.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/scrollable_form.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/restPasswordCubit/rest_password_cubit.dart';
import 'package:tripso/shared/cubit/restPasswordCubit/rest_password_state.dart';

enum AuthMode { forgot, verify }

class ForgotPassword extends StatefulWidget {
  static const String routeName = 'forget_password_screen';

  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  var emailController = TextEditingController();
  var forgetFormKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ResetPasswordCubit(),
      child: BlocConsumer<ResetPasswordCubit, ResetPasswordStates>(
        listener: (context, state) {},
        builder: (context, state) {
          return Scaffold(
            appBar: secondaryAppBar(),
            body: Form(
              key: forgetFormKey,
              child: CustomScrollableForm(
                child: Container(
                  margin: EdgeInsets.all(20.r),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 24.h,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5).r,
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                pop(context);
                              },
                              icon: Icon(Icons.arrow_back, size: 25.sp),
                            ),
                            Space(width: 10.w, height: 0.h),
                            Expanded(
                              child: Text(
                                'Forgot your password?',
                                style: GoogleFonts.dmSerifDisplay(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontSize: 25.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Space(width: 0.w, height: 15.h),
                      title(),
                      assetImage(),
                      formField(),
                      Space(width: 0, height: 20.h),
                      defaultMaterialButton(
                        function: () {
                          if (forgetFormKey.currentState!.validate()) {
                            ResetPasswordCubit.get(
                              context,
                            ).resetPassword(email: emailController.text);
                            MyDialog.showLoadingDialog(context, 'Loading...');
                            MyDialog.hideDialog(context);
                            MyDialog.showMessage(
                              context,
                              'Check your mail',
                              posActionTitle: 'OK',
                              posAction: () {
                                navigateAndFinish(
                                  context,
                                  routeName: SignInScreen.routeName,
                                );
                                emailController.clear();
                              },
                            );
                          }
                        },
                        color: Theme.of(context).colorScheme.primary,
                        text: 'Verify Email',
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

  Widget title() => FittedBox(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0).r,
      child: Column(
        children: [
          Text(
            'Enter the Email address associated with',
            style: GoogleFonts.outfit(
              fontSize: 20.sp,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text('your account', style: GoogleFonts.outfit(fontSize: 17.sp)),
        ],
      ),
    ),
  );

  Widget assetImage() => Padding(
    padding: EdgeInsets.symmetric(vertical: 24.h),
    child: const CompassMark(size: 72),
  );

  Widget formField() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20.0).r,
    child: TextFormField(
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
      validator: (value) {
        if (value!.isEmpty) {
          return 'Email is Required';
        }
        return null;
      },
      obscureText: false,
      obscuringCharacter: '*',
      enabled: true,
      decoration: _journalDecoration(
        context,
        hint: 'E-mail Address',
        prefix: Icon(
          Icons.alternate_email,
          size: 22.sp,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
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
