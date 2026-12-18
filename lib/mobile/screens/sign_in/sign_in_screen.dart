import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/guest_data.dart';
import 'package:tripso/shared/services/passkey_service.dart';

class SignInScreen extends ConsumerWidget {
  static const String routeName = 'sign_in_screen';

  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var formKey = GlobalKey<FormState>();
    var emailController = TextEditingController();
    var passwordController = TextEditingController();
    ref.listen<SignInStates>(signInProvider, (previous, state) async {
      if (state is SignInLoadingState) {
        MyDialog.showLoadingDialog(context, context.tr('loading_label'));
      }

      if (state is SignInSuccessState) {
        showToast(
          text: context.tr('login_success'),
          state: ToastStates.success,
        );

        // حذف هذا لأنه مش مناسب هنا:
        // MyDialog.showLoadingDialog(context, 'Login is successfully');

        final saved = await CacheHelper.saveData(key: 'uId', value: state.uid);
        if (!context.mounted) return;

        if (saved) {
          uId = state.uid;
          await _mergeGuestData(context, state.uid);
          if (!context.mounted) return;
          MyDialog.hideDialog(context);
          ref.read(tripsoProvider.notifier).getUserData();
          navigateAndFinish(context, routeName: CitiesScreen.routeName);
        }
      }

      if (state is SignInErrorState) {
        MyDialog.hideDialog(context); // لازم تخفي الأول لو في loading مفتوح
        if (!context.mounted) return;

        MyDialog.showMessage(
          context,
          state.error,
          negActionTitle: context.tr('try_again_label'),
          negAction: () {
            Navigator.pop(context);
          },
        );
      }
    });
    ref.watch(signInProvider);
    final signIn = ref.watch(signInProvider.notifier);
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
                          context.tr('sign_in'),
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 34.sp,
                            color: Theme.of(context).colorScheme.onSurface,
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
                          padding: const EdgeInsets.symmetric(horizontal: 20).r,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('email_address'),
                                style: GoogleFonts.outfit(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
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
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                                controller: emailController,
                                keyboardType: TextInputType.emailAddress,
                                validator: (String? value) {
                                  if (value!.trim().isEmpty) {
                                    return context.tr('email_address_required');
                                  }
                                  return null;
                                },
                                obscureText: false,
                                obscuringCharacter: '*',
                                enabled: true,
                                decoration: _journalDecoration(
                                  context,
                                  hint: context.tr('email_address'),
                                  prefix: Icon(
                                    Icons.alternate_email,
                                    size: 22.sp,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Space(width: 0.w, height: 26.h),
                              Text(
                                context.tr('password'),
                                style: GoogleFonts.outfit(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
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
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                                controller: passwordController,
                                keyboardType: TextInputType.visiblePassword,
                                validator: (String? value) {
                                  if (value!.trim().isEmpty) {
                                    return context.tr('password_required');
                                  }
                                  return null;
                                },
                                obscureText: signIn.isPassword,
                                obscuringCharacter: '*',
                                enabled: true,
                                decoration: _journalDecoration(
                                  context,
                                  hint: context.tr('enter_password'),
                                  prefix: Icon(
                                    Icons.lock_outline_sharp,
                                    size: 22.sp,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                  suffix: IconButton(
                                    onPressed: () {
                                      signIn.showPassword();
                                    },
                                    icon: Icon(
                                      signIn.suffix,
                                      size: 22.sp,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20).r,
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: () {
                                navigateTo(
                                  context,
                                  routeName: ForgotPassword.routeName,
                                );
                              },
                              child: Text(
                                context.tr('forgot_password'),
                                style: GoogleFonts.outfit(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 15.sp,
                                ),
                              ),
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
                                signIn.userSignIn(
                                  email: emailController.text,
                                  password: passwordController.text,
                                );
                              }
                            },
                            text: context.tr('sign_in'),
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      if (PasskeyService().isConfigured)
                        for (final purpose in PasskeyPurpose.values) ...[
                          Space(width: 0.w, height: 10.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  final credential = await PasskeyService()
                                      .signIn(purpose: purpose);
                                  final uid = credential.user?.uid;
                                  if (uid == null) return;
                                  await CacheHelper.saveData(
                                    key: 'uId',
                                    value: uid,
                                  );
                                  if (!context.mounted) return;
                                  uId = uid;
                                  await _mergeGuestData(context, uid);
                                  if (!context.mounted) return;
                                  ref
                                      .read(tripsoProvider.notifier)
                                      .getUserData();
                                  navigateAndFinish(
                                    context,
                                    routeName: CitiesScreen.routeName,
                                  );
                                } catch (_) {
                                  if (context.mounted) {
                                    showToast(
                                      text: context.tr('passkey_failed'),
                                      state: ToastStates.error,
                                    );
                                  }
                                }
                              },
                              icon: Icon(
                                purpose == PasskeyPurpose.passkey
                                    ? Icons.fingerprint
                                    : Icons.restore,
                              ),
                              label: Text(
                                context.tr(
                                  purpose == PasskeyPurpose.passkey
                                      ? 'passkey_sign_in'
                                      : 'passkey_restore_sign_in',
                                ),
                              ),
                            ),
                          ),
                        ],
                      Space(width: 0.w, height: 10.h),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0).r,
                        child: Wrap(
                          alignment: WrapAlignment.start,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4.w,
                          children: [
                            Text(
                              context.tr('no_account_yet'),
                              style: GoogleFonts.outfit(
                                color: Theme.of(context).colorScheme.onSurface,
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
                                context.tr('signup_now'),
                                style: GoogleFonts.outfit(
                                  color: Theme.of(context).colorScheme.primary,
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

/// Guest plans/wishlist merge into the account after any sign-in route.
/// Failure keeps guest data on device for the next sign-in; it never
/// blocks entering the app.
Future<void> _mergeGuestData(BuildContext context, String uid) async {
  try {
    final result = await GuestMerge.mergeIntoAccount(
      uid,
      writer: FirestoreGuestWriter(),
    );
    if (result.total > 0 && context.mounted) {
      showToast(text: context.tr('guest_merged'), state: ToastStates.success);
    }
  } catch (_) {
    // Retried on next sign-in; guest data is still on the device.
  }
}
