import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/notification_service.dart';
import 'package:tripso/shared/services/passkey_service.dart';
import 'package:tripso/shared/services/trip_extras.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/theme_mode.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Standalone Settings / Notifications / Fingerprint screens
/// (preview steps 61, 62, 66) in the «المسار» Route identity.
///
/// These reuse the exact state that used to live as toggles inside the
/// profile screen — theme mode, app locale, data saver, the
/// [NotificationService] master switch and the fingerprint register
/// action — moved, not duplicated. Fingerprint copy is plain language
/// only («الدخول بالبصمة», DESIGN.md §14); nothing here talks about
/// passkeys, and auth flows stay free of it entirely.

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  static const String routeName = 'settings_screen';

  @override
  Widget build(BuildContext context) {
    return _SettingsScaffold(
      title: context.tr('settings_title'),
      subtitle: context.tr('settings_subtitle'),
      children: [
        _SettingsCard(
          children: [
            ValueListenableBuilder<Locale>(
              valueListenable: appLocale,
              builder: (context, locale, _) {
                final arabic = locale.languageCode == 'ar';
                return _SettingsRow(
                  icon: TripsoIconName.globe,
                  title: context.tr('language'),
                  subtitle: context.tr(
                    arabic ? 'language_value_ar' : 'language_value_en',
                  ),
                  trailingBelow: true,
                  trailing: _ChoicePills<Locale>(
                    value: Locale(arabic ? 'ar' : 'en'),
                    options: const [Locale('ar'), Locale('en')],
                    labelOf: (l) => l.languageCode == 'ar' ? 'العربية' : 'EN',
                    onChanged: saveAppLocale,
                  ),
                );
              },
            ),
            const _RowDivider(),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: appThemeMode,
              builder: (context, mode, _) => _SettingsRow(
                icon: TripsoIconName.moon,
                title: context.tr('appearance'),
                subtitle: context.tr('appearance_desc'),
                trailingBelow: true,
                trailing: _ChoicePills<ThemeMode>(
                  value: mode,
                  options: const [
                    ThemeMode.light,
                    ThemeMode.dark,
                    ThemeMode.system,
                  ],
                  labelOf: (m) => context.tr(switch (m) {
                    ThemeMode.light => 'theme_light',
                    ThemeMode.dark => 'theme_dark',
                    ThemeMode.system => 'theme_system',
                  }),
                  onChanged: saveThemeMode,
                ),
              ),
            ),
            const _RowDivider(),
            StatefulBuilder(
              builder: (context, setLocal) => _SettingsRow(
                icon: TripsoIconName.download,
                title: context.tr('data_saver'),
                subtitle: context.tr('data_saver_desc'),
                trailing: Switch(
                  value: TripExtras.dataSaver,
                  onChanged: (value) async {
                    await TripExtras.setDataSaver(value);
                    setLocal(() {});
                  },
                ),
              ),
            ),
            const _RowDivider(),
            _SettingsRow(
              icon: TripsoIconName.wifiOff,
              title: context.tr('offline_title'),
              subtitle: context.tr('offline_desc'),
              trailing: const TripsoIcon(TripsoIconName.check, size: 24),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SettingsCard(
          children: [
            _SettingsRow(
              icon: TripsoIconName.bell,
              title: context.tr('notifications_title'),
              subtitle: context.tr('notifications_row_desc'),
              onTap: () =>
                  navigateTo(context, routeName: NotificationsScreen.routeName),
              trailing: const _ForwardChevron(),
            ),
          ],
        ),
      ],
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.onToggleMaster});

  static const String routeName = 'notifications_screen';

  /// Test seam; defaults to [NotificationService.setEnabled].
  final Future<bool> Function(bool value)? onToggleMaster;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _categoryIcons = {
    'trip': TripsoIconName.route,
    'backup': TripsoIconName.cloud,
    'invites': TripsoIconName.users,
    'weekend': TripsoIconName.sun,
  };

  @override
  Widget build(BuildContext context) {
    final service = NotificationService.instance;
    final masterOn = service.enabled;
    return _SettingsScaffold(
      title: context.tr('notifications_title'),
      subtitle: context.tr('notifications_subtitle'),
      children: [
        _SettingsCard(
          children: [
            _SettingsRow(
              icon: TripsoIconName.bell,
              title: context.tr('notif_master'),
              subtitle: context.tr('notif_master_desc'),
              trailing: Switch(
                key: const ValueKey('notif-master-switch'),
                value: masterOn,
                onChanged: (value) async {
                  final toggle = widget.onToggleMaster ?? service.setEnabled;
                  final ok = await toggle(value);
                  if (!ok && context.mounted) {
                    showToast(
                      text: context.tr('notifications_soon'),
                      state: ToastStates.warning,
                    );
                  }
                  if (mounted) setState(() {});
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SettingsCard(
          children: [
            for (final (index, category)
                in NotificationService.categories.indexed) ...[
              if (index > 0) const _RowDivider(),
              _SettingsRow(
                icon: _categoryIcons[category]!,
                title: context.tr('notif_$category'),
                subtitle: context.tr('notif_${category}_desc'),
                trailing: Switch(
                  key: ValueKey('notif-$category-switch'),
                  value: service.categoryEnabled(category),
                  onChanged: masterOn
                      ? (value) async {
                          await service.setCategoryEnabled(category, value);
                          if (mounted) setState(() {});
                        }
                      : null,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Text(
          context.tr('notif_note'),
          style: GoogleFonts.outfit(
            fontSize: 13,
            height: 1.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class FingerprintScreen extends StatefulWidget {
  const FingerprintScreen({
    super.key,
    this.onEnable,
    this.onDisable,
    this.initialEnabled,
  });

  static const String routeName = 'fingerprint_screen';

  /// Local flag recording that fingerprint sign-in was turned on here.
  static const String enabledKey = 'tripso_fingerprint_enabled';

  /// Test seams; default to the existing register/revoke actions.
  final Future<void> Function()? onEnable;
  final Future<void> Function()? onDisable;
  final bool? initialEnabled;

  @override
  State<FingerprintScreen> createState() => _FingerprintScreenState();
}

class _FingerprintScreenState extends State<FingerprintScreen> {
  late bool _enabled =
      widget.initialEnabled ??
      (CacheHelper.getData(key: FingerprintScreen.enabledKey) as bool? ??
          false);
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    try {
      await (widget.onEnable ??
          () => PasskeyService().register(purpose: PasskeyPurpose.passkey))();
      await CacheHelper.saveData(
        key: FingerprintScreen.enabledKey,
        value: true,
      );
      if (!mounted) return;
      setState(() => _enabled = true);
      showToast(
        text: context.tr('fingerprint_saved'),
        state: ToastStates.success,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          text: context.tr('fingerprint_failed'),
          state: ToastStates.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disable() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('fingerprint_disable')),
        content: Text(context.tr('fingerprint_disable_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('yes')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await (widget.onDisable ?? () => PasskeyService().revokeAll())();
      await CacheHelper.saveData(
        key: FingerprintScreen.enabledKey,
        value: false,
      );
      if (!mounted) return;
      setState(() => _enabled = false);
      showToast(
        text: context.tr('fingerprint_disabled'),
        state: ToastStates.success,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          text: context.tr('fingerprint_failed'),
          state: ToastStates.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SettingsScaffold(
      title: context.tr('fingerprint_sign_in'),
      subtitle: context.tr('fingerprint_desc_long'),
      children: [
        _SettingsCard(
          children: [
            _SettingsRow(
              icon: TripsoIconName.shield,
              title: context.tr('fingerprint_on_this_phone'),
              subtitle: context.tr(
                _enabled
                    ? 'fingerprint_enabled_desc'
                    : 'fingerprint_not_enabled_desc',
              ),
              trailing: _enabled
                  ? Chip(
                      avatar: const TripsoIcon(TripsoIconName.check, size: 18),
                      label: Text(context.tr('fingerprint_enabled_badge')),
                      visualDensity: VisualDensity.compact,
                    )
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SettingsCard(
          children: [
            _SettingsRow(
              icon: TripsoIconName.route,
              title: context.tr('fingerprint_new_phone'),
              subtitle: context.tr('fingerprint_new_phone_desc'),
            ),
            const _RowDivider(),
            _SettingsRow(
              icon: TripsoIconName.lock,
              title: context.tr('fingerprint_signout_note'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        // One primary action: turn it on. Turning it off stays quiet.
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _busy || _enabled ? null : _enable,
            style: ElevatedButton.styleFrom(
              backgroundColor: TripColors.cobalt,
              foregroundColor: TripColors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(context.tr('fingerprint_enable')),
          ),
        ),
        if (_enabled) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: _busy ? null : _disable,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                textStyle: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(context.tr('fingerprint_disable')),
            ),
          ),
        ],
      ],
    );
  }
}

/// Header: back button in a white circle (§6), big title, one subtitle.
/// Back points right in Arabic, left in English (§8) — drawn explicitly,
/// never flipped.
class _SettingsScaffold extends StatelessWidget {
  const _SettingsScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Material(
                    color: theme.cardColor,
                    shape: CircleBorder(
                      side: BorderSide(color: theme.dividerColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.maybePop(context),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: TripsoIcon(
                            rtl ? TripsoIconName.chevR : TripsoIconName.chevL,
                            size: 24,
                            color: theme.colorScheme.onSurface,
                            semanticLabel: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  height: 1.6,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.dividerColor, width: 1.5),
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, indent: 76, color: Theme.of(context).dividerColor);
}

/// Forward chevron: left in Arabic, right in English (§8).
class _ForwardChevron extends StatelessWidget {
  const _ForwardChevron();

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return TripsoIcon(
      rtl ? TripsoIconName.chevL : TripsoIconName.chevR,
      size: 24,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingBelow = false,
    this.onTap,
  });

  final TripsoIconName icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// Wide controls (choice pills) sit under the title, full width,
  /// so the row never overflows at 320-402px.
  final bool trailingBelow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: dark ? TripColors.night : TripColors.chipBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(child: TripsoIcon(icon, size: 25)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      height: 1.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null && !trailingBelow) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
    final body = trailingBelow && trailing != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              content,
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(72, 0, 16, 12),
                child: trailing!,
              ),
            ],
          )
        : content;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

/// One-row pill choices (language / appearance), ≥48 tall targets.
class _ChoicePills<T> extends StatelessWidget {
  const _ChoicePills({
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
  });

  final T value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Row(
      children: [
        for (final option in options) ...[
          if (option != options.first) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: option == value,
              child: Material(
                color: option == value
                    ? TripColors.cobalt
                    : (dark ? TripColors.night : TripColors.chipBg),
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(option),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 48,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    child: Text(
                      labelOf(option),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: option == value
                            ? TripColors.white
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
