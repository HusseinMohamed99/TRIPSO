import 'package:tripso/shared/services/guided_tour.dart';

/// Landmark Lens — honest, context-assisted photo identification.
///
/// This is NOT a landmark recogniser. On-device ML Kit returns
/// *generic* labels ("pyramid", "statue", ...); Lens matches those
/// against a small verified catalog and, for a fresh camera photo,
/// cross-checks the device GPS against the catalog site's verified
/// coordinates. Gallery photos carry no trusted location here
/// (EXIF is not read), so GPS context applies to camera captures
/// only. Below threshold — or when location contradicts the label —
/// Lens says it is not sure instead of guessing.
class LensCatalogEntry {
  const LensCatalogEntry({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.keywords,
    required this.historyEn,
    required this.historyAr,
    this.siteLat,
    this.siteLng,
    this.siteNameEn = '',
    this.siteNameAr = '',
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final List<String> keywords;
  final String historyEn;
  final String historyAr;

  /// Verified site coordinates, when the entry is tied to one real
  /// site. Generic entries (temple/statue) have none: location can
  /// never confirm a specific temple or statue from a generic label.
  final double? siteLat;
  final double? siteLng;
  final String siteNameEn;
  final String siteNameAr;

  bool get hasSite => siteLat != null && siteLng != null;
  String name(bool ar) => ar ? nameAr : nameEn;
  String history(bool ar) => ar ? historyAr : historyEn;
  String siteName(bool ar) => ar ? siteNameAr : siteNameEn;
}

/// Giza plateau anchor: the verified Great Pyramid point from the
/// guided tour catalog (see guided_tour.dart).
final TourPoint _gizaAnchor = gizaTourPoints.first;

final List<LensCatalogEntry> landmarkCatalog = [
  LensCatalogEntry(
    id: 'pyramid',
    nameEn: 'A Giza pyramid',
    nameAr: 'هرم من أهرامات الجيزة',
    keywords: const ['pyramid'],
    historyEn:
        'One of the Giza pyramids, built in the Old Kingdom c. 2580–2504 BC. A photo alone cannot reliably tell which of the three — use the guided tour location to know exactly.',
    historyAr:
        'أحد أهرامات الجيزة، بُني في عصر الدولة القديمة حوالي 2580–2504 ق.م. الصورة لوحدها ما تقدرش تحدد أنهي هرم بثقة — استخدم موقع الجولة الإرشادية عشان تعرف بالظبط.',
    siteLat: _gizaAnchor.lat,
    siteLng: _gizaAnchor.lng,
    siteNameEn: 'Giza Plateau',
    siteNameAr: 'هضبة الجيزة',
  ),
  LensCatalogEntry(
    id: 'sphinx',
    nameEn: 'Great Sphinx of Giza',
    nameAr: 'أبو الهول',
    keywords: const ['sphinx'],
    historyEn:
        'The Great Sphinx, carved c. 2500 BC, guardian of the Giza plateau.',
    historyAr: 'أبو الهول، نُحت حوالي 2500 ق.م، حارس هضبة الجيزة.',
    siteLat: _gizaAnchor.lat,
    siteLng: _gizaAnchor.lng,
    siteNameEn: 'Giza Plateau',
    siteNameAr: 'هضبة الجيزة',
  ),
  const LensCatalogEntry(
    id: 'temple',
    nameEn: 'Ancient Egyptian temple',
    nameAr: 'معبد مصري قديم',
    keywords: ['temple', 'column', 'pillar'],
    historyEn:
        'An ancient Egyptian temple structure. Exact identification needs location or a clearer view.',
    historyAr: 'بناء معبد مصري قديم. التحديد الدقيق محتاج الموقع أو صورة أوضح.',
  ),
  const LensCatalogEntry(
    id: 'statue',
    nameEn: 'Ancient statue',
    nameAr: 'تمثال أثري',
    keywords: ['statue', 'sculpture'],
    historyEn: 'An ancient statue. Exact identification needs more context.',
    historyAr: 'تمثال أثري. التحديد الدقيق محتاج سياق أكتر.',
  ),
];

enum CaptureSource { camera, gallery }

/// Context for one Lens capture. GPS fields are only meaningful for
/// [CaptureSource.camera] taken now; for gallery photos they must
/// stay null because the photo may have been taken anywhere.
class CaptureContext {
  const CaptureContext({
    required this.source,
    this.lat,
    this.lng,
    this.accuracyMeters,
  });

  final CaptureSource source;
  final double? lat;
  final double? lng;
  final double? accuracyMeters;

  bool get hasGps =>
      source == CaptureSource.camera && lat != null && lng != null;
}

enum LensVerdict {
  /// Label confident and location (when known) does not contradict.
  sure,

  /// Label present but weak, or location contradicts the catalog
  /// site: shown as a possibility, never as an identification.
  possible,

  /// No catalog label strong enough to name anything.
  notSure,
}

class LensMatch {
  const LensMatch({
    required this.entry,
    required this.confidence,
    required this.verdict,
    required this.topLabels,
    this.siteDistanceMeters,
    this.locationAgrees,
  });

  /// The matched catalog entry; null only for [LensVerdict.notSure]
  /// with no candidate at all.
  final LensCatalogEntry? entry;

  /// ML Kit generic-label confidence 0..1 (not a landmark score).
  final double confidence;
  final LensVerdict verdict;

  /// Top generic labels ML Kit actually returned, strongest first —
  /// shown to the user so the basis is transparent.
  final List<(String, double)> topLabels;

  /// Distance from GPS to the entry's verified site, when both are
  /// known.
  final double? siteDistanceMeters;

  /// True: GPS is at the catalog site. False: GPS is far from it.
  /// Null: no GPS context or the entry has no single site.
  final bool? locationAgrees;

  bool get isSure => verdict == LensVerdict.sure && entry != null;
}

/// Within this distance of the verified site, GPS counts as agreeing.
const double lensSiteAgreeMeters = 5000;

/// Beyond this distance, GPS contradicts a site-specific label
/// (a "pyramid" label 500 km from Giza is a lookalike, a model, or
/// a picture of a picture — not an identification).
const double lensSiteContradictMeters = 50000;

const double lensSureThreshold = 0.6;
const double lensPossibleThreshold = 0.4;

/// Matches generic ML Kit [labels] (lower-case text → confidence)
/// against the catalog, cross-checked with [context].
LensMatch matchLandmark(
  Map<String, double> labels, {
  CaptureContext context = const CaptureContext(source: CaptureSource.gallery),
}) {
  final topLabels = labels.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => b.$2.compareTo(a.$2));

  LensCatalogEntry? best;
  var bestScore = 0.0;
  for (final entry in landmarkCatalog) {
    for (final keyword in entry.keywords) {
      final score = labels[keyword] ?? 0;
      if (score > bestScore) {
        bestScore = score;
        best = entry;
      }
    }
  }

  if (best == null || bestScore < lensPossibleThreshold) {
    return LensMatch(
      entry: null,
      confidence: bestScore,
      verdict: LensVerdict.notSure,
      topLabels: topLabels.take(5).toList(),
    );
  }

  double? siteDistance;
  bool? locationAgrees;
  if (context.hasGps && best.hasSite) {
    siteDistance = distanceMeters(
      context.lat!,
      context.lng!,
      best.siteLat!,
      best.siteLng!,
    );
    if (siteDistance <= lensSiteAgreeMeters) {
      locationAgrees = true;
    } else if (siteDistance > lensSiteContradictMeters) {
      locationAgrees = false;
    }
  }

  final verdict = bestScore >= lensSureThreshold && locationAgrees != false
      ? LensVerdict.sure
      : LensVerdict.possible;

  return LensMatch(
    entry: best,
    confidence: bestScore,
    verdict: verdict,
    topLabels: topLabels.take(5).toList(),
    siteDistanceMeters: siteDistance,
    locationAgrees: locationAgrees,
  );
}
