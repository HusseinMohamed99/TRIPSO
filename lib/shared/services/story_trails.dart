import 'dart:convert';

import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/guided_tour.dart';

/// Story trails — Egypt pilot.
///
/// Every stop is sourced: Giza stops come from the verified
/// guided-tour points (coordinates + history checked against
/// published references), the rest from the Egypt expansion catalog
/// (Wikidata source + license recorded per place) with Arabic
/// summaries from Arabic Wikipedia (CC BY-SA, attributed).
/// A stop without a source does not exist here.
///
/// Trail order is a story order, not a routed itinerary. Leg
/// distances are shown only where both stops carry verified
/// coordinates (Giza); elsewhere distance is unavailable, never
/// estimated from city names.
class StoryStop {
  const StoryStop({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.storyEn,
    required this.storyAr,
    required this.sourceUrl,
    required this.attributionEn,
    required this.attributionAr,
    this.lat,
    this.lng,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final String storyEn;

  /// Null when no sourced Arabic summary exists — the UI then shows
  /// the English story with a plain note, never a machine invention.
  final String? storyAr;
  final String sourceUrl;
  final String attributionEn;
  final String attributionAr;

  /// Verified coordinates only; null = not verified on-device.
  final double? lat;
  final double? lng;

  bool get hasVerifiedCoords => lat != null && lng != null;
  String name(bool ar) => ar && nameAr.isNotEmpty ? nameAr : nameEn;
  String attribution(bool ar) => ar ? attributionAr : attributionEn;
}

class StoryTrail {
  const StoryTrail({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.introEn,
    required this.introAr,
    required this.stops,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String introEn;
  final String introAr;
  final List<StoryStop> stops;

  String title(bool ar) => ar ? titleAr : titleEn;
  String intro(bool ar) => ar ? introAr : introEn;

  /// Distance from stop [index] to the next, in metres — only when
  /// both stops have verified coordinates, else null.
  double? legMeters(int index) {
    if (index < 0 || index + 1 >= stops.length) return null;
    final a = stops[index];
    final b = stops[index + 1];
    if (!a.hasVerifiedCoords || !b.hasVerifiedCoords) return null;
    return distanceMeters(a.lat!, a.lng!, b.lat!, b.lng!);
  }

  double progress(Set<String> doneStopIds) => stops.isEmpty
      ? 0
      : (stops.where((s) => doneStopIds.contains(s.id)).length / stops.length)
            .clamp(0, 1)
            .toDouble();
}

class StoryTrails {
  StoryTrails._();

  static StoryStop _gizaStop(TourPoint point) => StoryStop(
    id: 'giza:${point.id}',
    nameEn: point.nameEn,
    nameAr: point.nameAr,
    storyEn: point.historyEn,
    storyAr: point.historyAr,
    sourceUrl: 'https://en.wikipedia.org/wiki/Giza_pyramid_complex',
    attributionEn:
        'History & coordinates: published references (Wikipedia / UNESCO-listed Giza complex), verified 2026-12-10',
    attributionAr:
        'التاريخ والإحداثيات: مراجع منشورة (ويكيبيديا / مجمع الجيزة المدرج لدى اليونسكو)، تم التحقق 2026-12-10',
    lat: point.lat,
    lng: point.lng,
  );

  static StoryStop? _catalogStop(String city, String placeName) {
    final places = EgyptExpansionCatalog.placesByCity()[city] ?? const [];
    PlaceModel? place;
    for (final p in places) {
      if (p.name == placeName) place = p;
    }
    // Sourced stops only: no source or no verification date, no stop.
    if (place == null ||
        (place.source ?? '').isEmpty ||
        place.verifiedAt == null ||
        place.history.trim().isEmpty) {
      return null;
    }
    final arabic = ArabicContent.entryFor(place.name);
    final license = (place.license ?? '').trim();
    return StoryStop(
      id: 'egypt:${place.pId}',
      nameEn: place.name,
      nameAr: arabic?.nameAr ?? '',
      storyEn: place.history.trim(),
      storyAr: arabic?.summaryAr,
      sourceUrl: place.source!,
      attributionEn:
          'Story: Wikipedia excerpt via Wikidata${license.isEmpty ? '' : ' ($license)'}, verified 2026-12-14',
      attributionAr: arabic != null
          ? '${arabic.attribution} · تم التحقق 2026-12-14'
          : 'القصة: مقتطف ويكيبيديا عبر ويكي بيانات، تم التحقق 2026-12-14',
    );
  }

  static List<StoryStop> _catalogStops(List<(String, String)> cityPlaces) => [
    for (final (city, name) in cityPlaces)
      if (_catalogStop(city, name) != null) _catalogStop(city, name)!,
  ];

  /// The Egypt pilot trails. Built from the sourced catalogs above;
  /// a stop that loses its source drops out instead of going stale.
  static List<StoryTrail> egyptPilot() => [
    StoryTrail(
      id: 'giza-plateau',
      titleEn: 'Giza plateau story',
      titleAr: 'حكاية هضبة الجيزة',
      introEn:
          'Three pyramids, one plateau: father, son and grandson in story order, with real distances between verified points.',
      introAr:
          'ثلاثة أهرامات على هضبة واحدة: الأب والابن والحفيد بترتيب الحكاية، وبمسافات حقيقية بين نقاط موثقة.',
      stops: [for (final point in gizaTourPoints) _gizaStop(point)],
    ),
    StoryTrail(
      id: 'south-sinai-coast',
      titleEn: 'South Sinai protected coast',
      titleAr: 'ساحل جنوب سيناء المحمي',
      introEn:
          'Protected areas along the Sinai coast, from Ras Muhammad towards Dahab. Story order only — distances are not verified on-device yet.',
      introAr:
          'محميات على ساحل سيناء، من رأس محمد في اتجاه دهب. ده ترتيب حكاية بس — المسافات لسه مش موثقة على الجهاز.',
      stops: _catalogStops(const [
        ('Sharm El Sheikh', 'Ras Muhammad National Park'),
        ('Sharm El Sheikh', 'Nabq Reserve'),
        ('Dahab', 'Abu Gallum'),
      ]),
    ),
    StoryTrail(
      id: 'fayoum-deep-time',
      titleEn: 'Fayoum deep time',
      titleAr: 'الفيوم عبر الزمن',
      introEn:
          'From an ancient lake and Greco-Roman towns to 40-million-year-old whale fossils. Story order only — distances are not verified on-device yet.',
      introAr:
          'من بحيرة قديمة ومدن يونانية رومانية لحفريات حيتان عمرها 40 مليون سنة. ده ترتيب حكاية بس — المسافات لسه مش موثقة على الجهاز.',
      stops: _catalogStops(const [
        ('Fayoum', 'Lake Qarun Protected Area'),
        ('Fayoum', 'Karanis'),
        ('Fayoum', 'Qasr Qarun'),
        ('Fayoum', 'Wadi Elrayan'),
        ('Fayoum', 'Wadi Al-Hitan'),
      ]),
    ),
  ];
}

/// Which stops the user marked done — local only, real marks only.
class StoryTrailStore {
  StoryTrailStore._();

  static const _key = 'tripso_story_trails_v1';

  static Set<String> get doneStopIds {
    try {
      final raw = CacheHelper.getData(key: _key) as String?;
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! List) return {};
      return decoded.map((e) => '$e').toSet();
    } catch (_) {
      return {};
    }
  }

  static Future<Set<String>> toggleDone(String stopId) async {
    final done = doneStopIds;
    done.contains(stopId) ? done.remove(stopId) : done.add(stopId);
    await CacheHelper.saveData(key: _key, value: jsonEncode(done.toList()));
    return done;
  }
}
