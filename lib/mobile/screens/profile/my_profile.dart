import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/on_boarding/on_boarding_screen.dart';
import 'package:tripso/mobile/screens/password/update_password_screen.dart';
import 'package:tripso/mobile/screens/profile/backup_screen.dart';
import 'package:tripso/mobile/screens/profile/edit_profile.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/components/log_out.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/theme_mode.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/notification_service.dart';
import 'package:tripso/shared/services/passkey_service.dart';
import 'package:tripso/shared/services/trip_extras.dart';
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
                                ? AtlasNetworkImage(
                                    imageUrl: avatarUrl,
                                    fit: BoxFit.cover,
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
                          label: context.tr('dark_mode'),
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
                      label: context.tr('notifications'),
                      trailing: StatefulBuilder(
                        builder: (context, setLocal) => Switch(
                          value: NotificationService.instance.enabled,
                          activeThumbColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          onChanged: (value) async {
                            final ok = await NotificationService.instance
                                .setEnabled(value);
                            if (!ok && context.mounted) {
                              showToast(
                                text: context.tr('notifications_soon'),
                                state: ToastStates.warning,
                              );
                            }
                            setLocal(() {});
                          },
                        ),
                      ),
                    ),
                    Divider(height: 1.h, color: Theme.of(context).dividerColor),
                    ValueListenableBuilder<Locale>(
                      valueListenable: appLocale,
                      builder: (context, locale, _) {
                        return _settingRow(
                          context,
                          icon: Icons.language_outlined,
                          iconColor: Theme.of(context).colorScheme.primary,
                          label: context.tr('language'),
                          trailing: Switch(
                            value: locale.languageCode == 'ar',
                            activeThumbColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            onChanged: (value) {
                              saveAppLocale(Locale(value ? 'ar' : 'en'));
                            },
                          ),
                        );
                      },
                    ),
                    Divider(height: 1.h, color: Theme.of(context).dividerColor),
                    _settingRow(
                      context,
                      icon: Icons.data_saver_on_outlined,
                      iconColor: Theme.of(context).colorScheme.secondary,
                      label: context.tr('data_saver'),
                      trailing: StatefulBuilder(
                        builder: (context, setLocal) => Switch(
                          value: TripExtras.dataSaver,
                          activeThumbColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          onChanged: (value) async {
                            await TripExtras.setDataSaver(value);
                            setLocal(() {});
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.edit_outlined,
                  iconColor: Theme.of(context).colorScheme.secondary,
                  label: context.tr('edit_profile'),
                  onTap: () {
                    navigateTo(context, routeName: EditProfile.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.vpn_key_outlined,
                  iconColor: Theme.of(context).colorScheme.tertiary,
                  label: context.tr('change_password'),
                  onTap: () {
                    navigateTo(context, routeName: UpdatePassword.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.backup_outlined,
                  iconColor: Theme.of(context).colorScheme.primary,
                  label: context.tr('backup_title'),
                  onTap: () {
                    navigateTo(context, routeName: BackupScreen.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                for (final action in [
                  'passkey_add',
                  if (PasskeyService().isConfigured) ...[
                    'passkey_restore_add',
                    'passkey_revoke',
                  ],
                ]) ...[
                  _menuCard(
                    context,
                    icon: switch (action) {
                      'passkey_add' => Icons.fingerprint,
                      'passkey_restore_add' => Icons.restore,
                      _ => Icons.key_off,
                    },
                    iconColor: Theme.of(context).colorScheme.secondary,
                    label: context.tr(
                      PasskeyService().isConfigured ? action : 'passkey_title',
                    ),
                    onTap: () async {
                      final service = PasskeyService();
                      if (!service.isConfigured) {
                        showToast(
                          text: context.tr('passkey_not_configured'),
                          state: ToastStates.warning,
                        );
                        return;
                      }
                      try {
                        if (action == 'passkey_revoke') {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              title: Text(dialog.tr('passkey_revoke')),
                              content: Text(
                                dialog.tr('passkey_revoke_confirm'),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog, false),
                                  child: Text(dialog.tr('cancel')),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog, true),
                                  child: Text(dialog.tr(action)),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          await service.revokeAll();
                        } else {
                          await service.register(
                            purpose: action == 'passkey_add'
                                ? PasskeyPurpose.passkey
                                : PasskeyPurpose.restore,
                          );
                        }
                        if (context.mounted) {
                          showToast(
                            text: context.tr(switch (action) {
                              'passkey_revoke' => 'passkey_revoked',
                              'passkey_restore_add' => 'passkey_restore_done',
                              _ => 'passkey_done',
                            }),
                            state: ToastStates.success,
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          showToast(
                            text: context.tr('passkey_failed'),
                            state: ToastStates.error,
                          );
                        }
                      }
                    },
                  ),
                  Space(height: 16.h, width: 0),
                ],
                _menuCard(
                  context,
                  icon: Icons.privacy_tip_outlined,
                  iconColor: Theme.of(context).colorScheme.secondary,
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
                  icon: Icons.delete_forever,
                  iconColor: Theme.of(context).colorScheme.onSurface,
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
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(error)));
                      return;
                    }
                    tripso.currentIndex = 0;
                    navigateAndFinish(context, routeName: OnBoard.routeName);
                  },
                ),
                Space(height: 16.h, width: 0),
                _menuCard(
                  context,
                  icon: Icons.logout,
                  iconColor: Theme.of(context).colorScheme.error,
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
