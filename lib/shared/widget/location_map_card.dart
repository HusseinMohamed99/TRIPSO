import 'package:flutter/material.dart';
import 'package:tripso/mobile/screens/near_me/near_me_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Location start card (preview round-2): opens Near Me, where the
/// in-context permission (with skip) and denied fallback live.
/// Location stays on-device; nothing is stored or sent.
class LocationMapCard extends StatelessWidget {
  const LocationMapCard({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => navigateTo(context, routeName: NearMeScreen.routeName),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              const TripsoIcon(TripsoIconName.pin, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('near_me'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      context.tr('near_me_hint'),
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left
                    : Icons.chevron_right,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
