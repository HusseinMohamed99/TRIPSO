import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Standard docked bottom bar (DESIGN.md §6, round-2: familiar
/// Airbnb/Instagram/YouTube pattern — no floating pill, no route-line
/// decoration). Identity lives in the duotone icons: active full
/// color + cobalt bold label, inactive desaturated same icon.
class HomeLayout extends StatelessWidget {
  static const String routeName = 'home_layout';

  const HomeLayout({super.key});

  static const List<(TripsoIconName, String)> _tabs = [
    (TripsoIconName.compass, 'explore'),
    (TripsoIconName.route, 'plan'),
    (TripsoIconName.search, 'search'),
    (TripsoIconName.heart, 'wishlist'),
    (TripsoIconName.user, 'profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is ScreenArgs) {
      return CityDetailsScreen(arguments: arguments);
    }
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        final tripso = ref.watch(tripsoProvider.notifier);
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: tripso.screens[tripso.currentIndex],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF0E2242) : Colors.white,
              border: Border(
                top: BorderSide(
                  color: dark
                      ? const Color(0xFF1E3A66)
                      : const Color(0xFFD8E2F5),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: _tabs[i].$1,
                        label: context.tr(_tabs[i].$2),
                        active: tripso.currentIndex == i,
                        onTap: () => tripso.changeIndex(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final TripsoIconName icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TripsoIcon(icon, size: 26, desaturated: !active),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  color: active
                      ? const Color(0xFF2456E6)
                      : (dark
                            ? const Color(0xFF9FB4D8)
                            : const Color(0xFF43597A)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
