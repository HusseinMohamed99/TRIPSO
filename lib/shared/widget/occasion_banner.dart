import 'package:flutter/material.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/remote_config_service.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Occasion banner on app open (Ramadan/Eid/...), fully controlled by
/// Hussein via Remote Config: text ar/en, period, max shows. Dismissible,
/// never nags. No dates are hardcoded.
class OccasionBanner extends StatefulWidget {
  const OccasionBanner({super.key});
  @override
  State<OccasionBanner> createState() => _OccasionBannerState();
}

class _OccasionBannerState extends State<OccasionBanner> {
  static const _shownKey = 'occasion_banner_shown_count';
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final seasonal = RemoteConfigService.instance.seasonal;
    final lang = Localizations.localeOf(context).languageCode;
    int shown;
    try {
      shown = (CacheHelper.getData(key: _shownKey) as int?) ?? 0;
    } catch (_) {
      return const SizedBox.shrink();
    }
    if (!seasonal.bannerShouldShow(
      now: DateTime.now(),
      shownCount: shown,
      languageCode: lang,
    )) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2456E6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const TripsoIcon(TripsoIconName.station, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              seasonal.bannerText(lang),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () async {
              await CacheHelper.saveData(key: _shownKey, value: shown + 1);
              if (mounted) setState(() => _dismissed = true);
            },
          ),
        ],
      ),
    );
  }
}
