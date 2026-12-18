import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/buttons.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/scrollable_form.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';

class UpdatePassword extends StatelessWidget {
  static const String routeName = 'update_password_screen';

  const UpdatePassword({super.key});

  @override
  Widget build(BuildContext context) {
    // This screen deliberately used its own screen-scoped TripsoCubit
    // (fresh password-visibility fields, disposed on exit) instead of the
    // app-scoped one. Shadowing tripsoProvider with a fresh notifier in a
    // nested ProviderScope preserves exactly that: everything below reads
    // the isolated instance, and it is disposed when the screen leaves.
    return ProviderScope(
      overrides: [tripsoProvider.overrideWith(TripsoNotifier.new)],
      child: Consumer(
        builder: (context, ref, child) {
          ref.listen<TripsoStates>(tripsoProvider, (previous, state) {
            if (state is ChangeUserPasswordLoadingState) {
              MyDialog.showLoadingDialog(context, context.tr('loading_label'));
            }

            if (state is ChangeUserPasswordSuccessState) {
              MyDialog.showLoadingDialog(
                context,
                context.tr('change_password_success'),
              );
              MyDialog.hideDialog(context);
              navigateAndFinish(context, routeName: SignInScreen.routeName);
            } else if (state is ChangeUserPasswordErrorState) {
              MyDialog.showLoadingDialog(
                context,
                context.tr('change_password_error'),
              );
              MyDialog.hideDialog(context);
              MyDialog.showMessage(
                context,
                context.tr('change_password_error'),
                negActionTitle: context.tr('cancel'),
                negAction: () {
                  Navigator.pop(context);
                },
              );
            }
          });
          ref.watch(tripsoProvider);
          var newPasswordController = TextEditingController();
          var confirmationPasswordController = TextEditingController();
          var updatePasswordKey = GlobalKey<FormState>();
          var tripso = ref.watch(tripsoProvider.notifier);
          return Scaffold(
            appBar: primaryAppBar(
              title: '',
              function: () {
                newPasswordController.clear();
                confirmationPasswordController.clear();
                pop(context);
              },
              iconData: Icon(Icons.arrow_back, size: 25.sp),
            ),
            body: Form(
              key: updatePasswordKey,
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
                      title(context),
                      assetImage(),
                      Column(
                        children: [
                          PasswordFormField(
                            newPasswordController: newPasswordController,
                            confirmationPasswordController:
                                confirmationPasswordController,
                            tripso: tripso,
                          ),
                          Space(width: 0.w, height: 30.h),
                          buildDefaultButton(
                            context,
                            updatePasswordKey,
                            tripso,
                            newPasswordController,
                            confirmationPasswordController,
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

  Widget buildDefaultButton(
    BuildContext context,
    GlobalKey<FormState> updatePasswordKey,
    TripsoNotifier tripso,
    TextEditingController newPasswordController,
    TextEditingController confirmationPasswordController,
  ) => defaultButton(
    color: Theme.of(context).colorScheme.primary,
    widget: Text(
      context.tr('change_password_title'),
      textAlign: TextAlign.center,
      style: GoogleFonts.outfit(
        fontSize: 16.sp,
        color: Theme.of(context).colorScheme.onPrimary,
        fontWeight: FontWeight.w500,
      ),
    ),
    function: () {
      if (updatePasswordKey.currentState!.validate()) {
        tripso.changeUserPassword(password: newPasswordController.text);
      }
    },
  );

  Widget title(BuildContext context) => FittedBox(
    child: Column(
      children: [
        Text(
          context.tr('create_new_password'),
          style: GoogleFonts.dmSerifDisplay(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 25.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        Space(width: 0.w, height: 10.h),
        Text(
          context.tr('new_password_different'),
          style: GoogleFonts.outfit(
            fontSize: 20.sp,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget assetImage() => Padding(
    padding: EdgeInsets.symmetric(vertical: 24.h),
    child: const CompassMark(size: 72),
  );
}

class PasswordFormField extends StatelessWidget {
  const PasswordFormField({
    super.key,
    required this.newPasswordController,
    required this.confirmationPasswordController,
    required this.tripso,
  });

  final TextEditingController newPasswordController;
  final TextEditingController confirmationPasswordController;
  final TripsoNotifier tripso;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0).r,
      child: Column(
        children: [
          TextFormField(
            textAlignVertical: TextAlignVertical.center,
            maxLines: 1,
            minLines: 1,
            autofocus: false,
            style: GoogleFonts.outfit(
              fontSize: 16.sp,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            controller: newPasswordController,
            keyboardType: TextInputType.visiblePassword,
            validator: (String? value) {
              if (value!.isEmpty) {
                return context.tr('password_required');
              }
              if (value != confirmationPasswordController.text) {
                return context.tr('password_mismatch');
              }
              return null;
            },
            obscureText: tripso.isPassword,
            obscuringCharacter: '*',
            enabled: true,
            decoration: _journalDecoration(
              context,
              hint: context.tr('password'),
              prefix: Icon(
                Icons.lock_outline_sharp,
                size: 22.sp,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              suffix: IconButton(
                onPressed: () {
                  tripso.showPassword();
                },
                icon: Icon(
                  tripso.suffix,
                  size: 22.sp,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Space(width: 0.w, height: 20.h),
          TextFormField(
            textAlignVertical: TextAlignVertical.center,
            maxLines: 1,
            minLines: 1,
            autofocus: false,
            style: GoogleFonts.outfit(
              fontSize: 16.sp,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            controller: confirmationPasswordController,
            keyboardType: TextInputType.visiblePassword,
            validator: (value) {
              if (value!.isEmpty) {
                return context.tr('password_required');
              }
              if (value != newPasswordController.text) {
                return context.tr('password_mismatch');
              }
              return null;
            },
            obscureText: tripso.isPassword,
            obscuringCharacter: '*',
            enabled: true,
            decoration: _journalDecoration(
              context,
              hint: context.tr('confirm_password'),
              prefix: Icon(
                Icons.lock_outline_sharp,
                size: 22.sp,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              suffix: IconButton(
                onPressed: () {
                  tripso.showPassword();
                },
                icon: Icon(
                  tripso.suffix,
                  size: 22.sp,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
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
