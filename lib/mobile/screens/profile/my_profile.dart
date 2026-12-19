import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/on_boarding/on_boarding_screen.dart';
import 'package:tripso/mobile/screens/password/update_password_screen.dart';
import 'package:tripso/mobile/screens/profile/backup_screen.dart';
import 'package:tripso/mobile/screens/profile/edit_profile.dart';
import 'package:tripso/mobile/screens/profile/settings_screens.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/log_out.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/passkey_service.dart';
import 'package:url_launcher/url_launcher.dart';

class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});
  static const String routeName = 'MyProfile';

  /// Trips planned = number of distinct cities the user has plans for.
  ///
  /// Uses `tripso.allDaysPlans` (`Map<int, List<PlanModel>>`, keys 1..7
  /// always present) and falls back to `tripso.allPlan` (Day 1 only) when
  /// no days have loaded yet.
  ///
  /// NOTE: `loadAllPlanDays()` only loads plans for the currently selected
  /// city (same planCityID filter as the old `getMyAllPlan`), so this
  /// count covers trips for the selected city, not every city the user
  /// has ever planned for. That is a notifier-level behaviour — do not work
  /// around it here.
  int _tripsPlanned(TripsoNotifier tripso) {
    final Set<String> cityIds = <String>{};
    for (final dayPlans in tripso.allDaysPlans.values) {
      for (final plan in dayPlans) {
        cityIds.add(plan.planCityID);
      }
    }
    if (cityIds.isNotEmpty) return cityIds.length;
    for (final plan in tripso.allPlan) {
      cityIds.add(plan.planCityID);
    }
    return cityIds.length;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        var tripso = ref.watch(tripsoProvider.notifier);
        var userModel = tripso.userModel;
        final String displayName = userModel == null
            ? context.tr('traveler')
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
                        context.tr('passport_heading'),
                        style: GoogleFonts.outfit(fontSize: 22.sp),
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
                                ? AtlasNetworkImage(
                                    imageUrl: avatarUrl,
                                    fit: BoxFit.cover,
                                  )
                                : Icon(
                                    Icons.person_outline,
                                    size: 40.sp,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondary,
                                  ),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: GoogleFonts.outfit(fontSize: 26.sp),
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
                      value: '${_tripsPlanned(tripso)}',
                      label: context.tr('trips_planned'),
                    ),
                    Space(width: 16.w, height: 0),
                    _statCard(
                      context,
                      value: '${tripso.wishList.length}',
                      label: context.tr('places_saved'),
                    ),
                    Space(width: 16.w, height: 0),
                    _statCard(
                      context,
                      value: '${tripso.city.length}',
                      label: context.tr('cities_explored'),
                    ),
                  ],
                ),
                Space(height: 24.h, width: 0),
                // Standalone screens (preview 61/62/66): the toggles
                // that used to live here moved into Settings /
                // Notifications; fingerprint is its own screen.
                _menuCard(
                  context,
                  icon: TripsoIconName.gear,
                  label: context.tr('settings_title'),
                  subtitle: context.tr('settings_row_desc'),
                  onTap: () {
                    navigateTo(context, routeName: SettingsScreen.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: TripsoIconName.bell,
                  label: context.tr('notifications_title'),
                  subtitle: context.tr('notifications_row_desc'),
                  onTap: () {
                    navigateTo(
                      context,
                      routeName: NotificationsScreen.routeName,
                    );
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: TripsoIconName.edit,
                  label: context.tr('edit_profile'),
                  onTap: () {
                    navigateTo(context, routeName: EditProfile.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: TripsoIconName.key,
                  label: context.tr('change_password'),
                  onTap: () {
                    navigateTo(context, routeName: UpdatePassword.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: TripsoIconName.cloud,
                  label: context.tr('backup_title'),
                  onTap: () {
                    navigateTo(context, routeName: BackupScreen.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                if (PasskeyService().isConfigured) ...[
                  _menuCard(
                    context,
                    icon: TripsoIconName.shield,
                    label: context.tr('fingerprint_sign_in'),
                    subtitle: context.tr('fingerprint_row_desc'),
                    onTap: () {
                      navigateTo(
                        context,
                        routeName: FingerprintScreen.routeName,
                      );
                    },
                  ),
                  Space(height: 16.h, width: 0),
                ],
                _menuCard(
                  context,
                  icon: TripsoIconName.lock,
                  label: context.tr('privacy_policy'),
                  onTap: () async {
                    await launchUrl(
                      Uri.parse(
                        'https://husseinmohamed99.github.io/privacy/tripso/',
                      ),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: TripsoIconName.trash,
                  label: context.tr('delete_account'),
                  onTap: () async {
                    final passwordController = TextEditingController();
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text(context.tr('delete_account')),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(context.tr('confirm_delete')),
                            const SizedBox(height: 12),
                            TextField(
                              controller: passwordController,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: context.tr('password'),
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: Text(context.tr('cancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: Text(context.tr('yes')),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
                    final error = await tripso.deleteAccount(
                      password: passwordController.text,
                    );
                    if (!context.mounted) return;
                    if (error != null) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(error)));
                      return;
                    }
                    tripso.currentIndex = 0;
                    navigateAndFinish(context, routeName: OnBoard.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: TripsoIconName.route,
                  label: context.tr('log_out'),
                  labelColor: Theme.of(context).colorScheme.error,
                  onTap: () {
                    MyDialog.showMessage(
                      context,
                      context.tr('confirm_logout'),
                      posActionTitle: context.tr('yes'),
                      posAction: () {
                        MyDialog.showLoadingDialog(
                          context,
                          context.tr('loading'),
                        );
                        logOut(context);
                        tripso.currentIndex = 0;
                        MyDialog.showLoadingDialog(
                          context,
                          context.tr('loading'),
                        );
                        MyDialog.hideDialog(context);
                        tripso.currentIndex = 0;
                        MyDialog.hideDialog(context);
                      },
                      negActionTitle: context.tr('cancel'),
                    );
                  },
                ),
                Space(height: 24.h, width: 0),
                Text(
                  context.tr('created_by'),
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w400,
                    fontSize: 14.sp,
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.5),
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
                style: GoogleFonts.outfit(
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
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuCard(
    BuildContext context, {
    required TripsoIconName icon,
    required String label,
    String? subtitle,
    Color? labelColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: theme.dividerColor, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF071426)
                        : const Color(0xFFE3EBFF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(child: TripsoIcon(icon, size: 25)),
                ),
                Space(width: 16.w, height: 0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w700,
                          fontSize: 16.sp,
                          color: labelColor ?? theme.colorScheme.onSurface,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: GoogleFonts.outfit(
                            fontSize: 13.sp,
                            height: 1.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Forward chevron: left in Arabic, right in English.
                TripsoIcon(
                  rtl ? TripsoIconName.chevL : TripsoIconName.chevR,
                  size: 24,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
