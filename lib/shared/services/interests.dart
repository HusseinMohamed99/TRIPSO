import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Onboarding interests (preview step 4, merged into onboarding page 2).
///
/// There is no interests backend; the choice persists locally through
/// the existing [CacheHelper] mechanism under `tripso_interests`
/// (comma-separated ids), which also rides the existing backup of
/// `tripso_`-prefixed keys. Optional: an empty selection is valid.
class TripInterest {
  const TripInterest(this.id, this.labelKey, this.icon);

  final String id;
  final String labelKey;
  final TripsoIconName icon;
}

abstract final class TripInterests {
  static const String storageKey = 'tripso_interests';

  static const List<TripInterest> all = [
    TripInterest('history', 'interest_history', TripsoIconName.landmark),
    TripInterest('sea', 'interest_sea', TripsoIconName.wave),
    TripInterest('food', 'interest_food', TripsoIconName.food),
    TripInterest('nature', 'interest_nature', TripsoIconName.near),
    TripInterest('museums', 'interest_museums', TripsoIconName.lens),
    TripInterest('relax', 'interest_relax', TripsoIconName.sun),
  ];

  static Set<String> load() {
    final stored = CacheHelper.getData(key: storageKey) as String?;
    if (stored == null || stored.isEmpty) return <String>{};
    final known = all.map((i) => i.id).toSet();
    return stored.split(',').where(known.contains).toSet();
  }

  static Future<bool> save(Set<String> ids) {
    final ordered = all.map((i) => i.id).where(ids.contains).join(',');
    return CacheHelper.saveData(key: storageKey, value: ordered);
  }
}
