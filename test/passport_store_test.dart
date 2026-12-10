import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/passport_store.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });
  test('visited toggle, rating, note, memory persist', () async {
    await PassportStore.toggleVisitedCity('Luxor');
    expect(PassportStore.visitedCities, ['Luxor']);
    await PassportStore.setRating('karnak', 5);
    expect(PassportStore.ratingFor('karnak'), 5);
    await PassportStore.setNote('karnak', 'go early');
    expect(PassportStore.noteFor('karnak'), 'go early');
    await PassportStore.addMemory('Sunrise at Karnak');
    expect(PassportStore.memories.length, 1);
    expect(PassportStore.challengeProgress(3, 12), 0.25);
  });
}
