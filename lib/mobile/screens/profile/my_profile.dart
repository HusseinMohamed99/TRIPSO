import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/password/update_password_screen.dart';
import 'package:tripso/mobile/screens/profile/edit_profile.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/log_out.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/theme_mode.dart';

class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});
  static const String routeName = 'MyProfile';

  /// Trips planned = number of distinct cities the user has plans for.
  ///
  /// Uses `cubit.allDaysPlans` (`Map<int, List<PlanModel>>`, keys 1..7
  /// always present) and falls back to `cubit.allPlan` (Day 1 only) when
  /// no days have loaded yet.
  ///
  /// NOTE: `loadAllPlanDays()` only loads plans for the currently selected
  /// city (same planCityID filter as the old `getMyAllPlan`), so this
  /// count covers trips for the selected city, not every city the user
  /// has ever planned for. That is a cubit-level behaviour — do not work
  /// around it here.
  int _tripsPlanned(TripsoCubit cubit) {
    final Set<String> cityIds = <String>{};
    for (final dayPlans in cubit.allDaysPlans.values) {
      for (final plan in dayPlans) {
        cityIds.add(plan.planCityID);
      }
    }
    if (cityIds.isNotEmpty) return cityIds.length;
    for (final plan in cubit.allPlan) {
      cityIds.add(plan.planCityID);
    }
    return cityIds.length;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        var userModel = TripsoCubit.get(context).userModel;
        var cubit = TripsoCubit.get(context);
        final String displayName = userModel == null
            ? 'Traveler'
            : '${userModel.firstName} ${userModel.lastName}'.trim();
        final String? avatarUrl = userModel?.image;
        final bool hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20).r,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Space(height: 20.h, width: 0),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20.r),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Traveller’s passport',
                        style: GoogleFonts.dmSerifDisplay(fontSize: 22.sp),
                      ),
                      SizedBox(height: 16.h),
                      const RouteDivider(),
                      SizedBox(height: 20.h),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 72.r,
                            height: 88.r,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Theme.of(context).dividerColor,
                              ),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: hasAvatar
                                ? CachedNetworkImage(
                                    imageUrl: avatarUrl,
                                    fit: BoxFit.cover,
                                    progressIndicatorBuilder:
                                        (context, url, progress) => Center(
                                          child: AdaptiveIndicator(os: getOs()),
                                        ),
                                    errorWidget: (context, url, error) => Icon(
                                      Icons.person_outline,
                                      size: 40.sp,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.secondary,
                                    ),
                                  )
                                : Icon(
                                    Icons.person_outline,
                                    size: 40.sp,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondary,
                                  ),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: GoogleFonts.dmSerifDisplay(
                                    fontSize: 26.sp,
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                if (userModel?.email != null &&
                                    userModel!.email.isNotEmpty)
                                  MonoData(userModel.email),
                                if (userModel != null &&
                                    userModel.phone.isNotEmpty) ...[
                                  SizedBox(height: 6.h),
                                  MonoData(userModel.phone),
                                ],
                                if (userModel != null &&
                                    userModel.address.isNotEmpty) ...[
                                  SizedBox(height: 6.h),
                                  Text(
                                    userModel.address,
                                    style: GoogleFonts.outfit(fontSize: 14.sp),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Space(height: 24.h, width: 0),
                Row(
                  children: [
                    _statCard(
                      context,
                      value: '${_tripsPlanned(cubit)}',
                      label: 'Trips planned',
                    ),
                    Space(width: 16.w, height: 0),
                    _statCard(
                      context,
                      value: '${cubit.wishList.length}',
                      label: 'Places saved',
                    ),
                    Space(width: 16.w, height: 0),
                    _statCard(
                      context,
                      value: '${cubit.city.length}',
                      label: 'Cities explored',
                    ),
                  ],
                ),
                Space(height: 24.h, width: 0),
                _settingsCard(
                  context,
                  children: [
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: appThemeMode,
                      builder: (context, mode, _) {
                        return _settingRow(
                          context,
                          icon: Icons.dark_mode_outlined,
                          iconColor: Theme.of(context).colorScheme.secondary,
                          label: 'Dark mode',
                          trailing: Switch(
                            value: mode == ThemeMode.dark,
                            activeThumbColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            onChanged: (value) {
                              saveThemeMode(
                                value ? ThemeMode.dark : ThemeMode.light,
                              );
                            },
                          ),
                        );
                      },
                    ),
                    Divider(height: 1.h, color: Theme.of(context).dividerColor),
                    _settingRow(
                      context,
                      icon: Icons.notifications_outlined,
                      iconColor: Theme.of(context).colorScheme.tertiary,
                      label: 'Notifications',
                      trailing: Switch(
                        value: false,
                        activeThumbColor: Theme.of(context).colorScheme.primary,
                        onChanged: (_) {
                          showToast(
                            text: 'Notifications coming soon',
                            state: ToastStates.warning,
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.edit_outlined,
                  iconColor: Theme.of(context).colorScheme.secondary,
                  label: 'Edit profile',
                  onTap: () {
                    navigateTo(context, routeName: EditProfile.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.vpn_key_outlined,
                  iconColor: Theme.of(context).colorScheme.tertiary,
                  label: 'Change password',
                  onTap: () {
                    navigateTo(context, routeName: UpdatePassword.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.delete_forever,
                  iconColor: Theme.of(context).colorScheme.onSurface,
                  label: 'Delete account',
                  onTap: () {
                    MyDialog.showMessage(
                      context,
                      'Are you sure Delete account?',
                      posActionTitle: 'Yes',
                      posAction: () {
                        MyDialog.showLoadingDialog(context, 'Loading');
                        cubit.deleteAccount(context);
                        MyDialog.showLoadingDialog(context, 'Loading');
                        MyDialog.hideDialog(context);
                        cubit.currentIndex = 0;
                        MyDialog.hideDialog(context);
                      },
                      negActionTitle: 'Cancel',
                    );
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.logout,
                  iconColor: Theme.of(context).colorScheme.error,
                  label: 'Log out',
                  labelColor: Theme.of(context).colorScheme.error,
                  onTap: () {
                    MyDialog.showMessage(
                      context,
                      'Are you sure logOut?',
                      posActionTitle: 'Yes',
                      posAction: () {
                        MyDialog.showLoadingDialog(context, 'Loading');
                        logOut(context);
                        cubit.currentIndex = 0;
                        MyDialog.showLoadingDialog(context, 'Loading');
                        MyDialog.hideDialog(context);
                        cubit.currentIndex = 0;
                        MyDialog.hideDialog(context);
                      },
                      negActionTitle: 'Cancel',
                    );
                  },
                ),
                Space(height: 24.h, width: 0),
                Text(
                  'Created by TEAM ①',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w400,
                    fontSize: 14.sp,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                Space(height: 20.h, width: 0),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(
    BuildContext context, {
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6).r,
          side: BorderSide(color: Theme.of(context).dividerColor),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16).r,
          child: Column(
            children: [
              Text(
                value,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 24.sp,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Space(height: 4.h, width: 0),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingsCard(BuildContext context, {required List<Widget> children}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6).r,
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16).r,
        child: Column(children: children),
      ),
    );
  }

  Widget _settingRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8).r,
      child: Row(
        children: [
          CircleAvatar(
            radius: 20.r,
            backgroundColor: Theme.of(context).cardColor,
            child: Icon(icon, size: 22.sp, color: iconColor),
          ),
          Space(width: 16.w, height: 0),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w500,
                fontSize: 16.sp,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _menuCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    Color? labelColor,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6).r,
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12).r,
          child: Row(
            children: [
              CircleAvatar(
                radius: 20.r,
                backgroundColor: Theme.of(context).cardColor,
                child: Icon(icon, size: 22.sp, color: iconColor),
              ),
              Space(width: 16.w, height: 0),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w500,
                    fontSize: 16.sp,
                    color:
                        labelColor ?? Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 22.sp,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
