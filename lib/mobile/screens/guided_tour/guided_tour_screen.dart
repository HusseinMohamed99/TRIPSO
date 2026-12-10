import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/guided_tour.dart';

/// Location-guided tour of verified Giza points: nearest point, its
/// history, distance/direction to the next point, spoken description.
/// Custom Atlas compass marker instead of a stock pin.
class GuidedTourScreen extends StatefulWidget {
  const GuidedTourScreen({super.key});
  static const String routeName = 'GuidedTourScreen';
  @override
  State<GuidedTourScreen> createState() => _GuidedTourScreenState();
}

class _GuidedTourScreenState extends State<GuidedTourScreen> {
  Position? _position;
  String? _error;
  final _tts = FlutterTts();

  Future<void> _locate() async {
    setState(() => _error = null);
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(
        () => _error = 'Location permission is needed for the guided tour.',
      );
      return;
    }
    try {
      final pos = await Geolocator.getCurrentPosition();
      setState(() => _position = pos);
    } catch (e) {
      setState(
        () => _error = 'Could not get your location. Try again outdoors.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final pos = _position;
    final nearest = pos == null
        ? null
        : nearestPoint(pos.latitude, pos.longitude, gizaTourPoints);
    final ordered = [...gizaTourPoints];
    if (pos != null) {
      ordered.sort(
        (a, b) => distanceMeters(
          pos.latitude,
          pos.longitude,
          a.lat,
          a.lng,
        ).compareTo(distanceMeters(pos.latitude, pos.longitude, b.lat, b.lng)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'جولة إرشادية' : 'Guided tour')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            ar
                ? 'الأهرامات: هنقولك انت عند أنهي هرم وتاريخه، واللي بعده على بعد قد إيه.'
                : 'The Pyramids: we tell you which pyramid you are at, its history, and how far the next one is.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _locate,
            icon: const Icon(Icons.explore_outlined),
            label: Text(ar ? 'حدد موقعي' : 'Find my location'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (nearest != null && pos != null) ...[
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.explore, size: 36),
                title: Text(
                  ar
                      ? 'انت عند: ${nearest.nameAr}'
                      : 'You are at: ${nearest.nameEn}',
                ),
                subtitle: Text(ar ? nearest.historyAr : nearest.historyEn),
                trailing: IconButton(
                  icon: const Icon(Icons.volume_up_outlined),
                  tooltip: ar ? 'اسمع' : 'Listen',
                  onPressed: () async {
                    await _tts.setLanguage(ar ? 'ar-EG' : 'en-US');
                    await _tts.speak(
                      ar ? nearest.historyAr : nearest.historyEn,
                    );
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          // Single elegant scrollable row of point chips — never wraps.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final p in ordered)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Chip(
                      avatar: const Icon(Icons.change_history, size: 18),
                      label: Text(ar ? p.nameAr : p.nameEn),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final p in ordered)
            ListTile(
              leading: const Icon(Icons.change_history_outlined),
              title: Text(ar ? p.nameAr : p.nameEn),
              subtitle: Text(
                pos == null
                    ? (ar ? p.historyAr : p.historyEn)
                    : '${distanceMeters(pos.latitude, pos.longitude, p.lat, p.lng).round()} m · ${bearingDegrees(pos.latitude, pos.longitude, p.lat, p.lng).round()}°',
              ),
            ),
        ],
      ),
    );
  }
}
