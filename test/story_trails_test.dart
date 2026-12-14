import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/story_trails.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });

  test('egypt pilot has three trails with sourced stops only', () {
    final trails = StoryTrails.egyptPilot();
    expect(trails.map((t) => t.id), [
      'giza-plateau',
      'south-sinai-coast',
      'fayoum-deep-time',
    ]);
    for (final trail in trails) {
      expect(trail.stops.length, greaterThanOrEqualTo(3), reason: trail.id);
      for (final stop in trail.stops) {
        expect(stop.sourceUrl, startsWith('https://'), reason: stop.id);
        expect(stop.attributionEn, isNotEmpty, reason: stop.id);
        expect(stop.attributionAr, isNotEmpty, reason: stop.id);
        expect(stop.storyEn.trim(), isNotEmpty, reason: stop.id);
        expect(stop.nameAr, isNotEmpty, reason: stop.id);
      }
    }
  });

  test('giza legs use verified coordinates; others stay unavailable', () {
    final trails = StoryTrails.egyptPilot();
    final giza = trails.firstWhere((t) => t.id == 'giza-plateau');
    expect(giza.stops.every((s) => s.hasVerifiedCoords), isTrue);
    final leg = giza.legMeters(0);
    expect(leg, isNotNull);
    // Khufu to Khafre is a few hundred metres on the plateau.
    expect(leg!, greaterThan(200));
    expect(leg, lessThan(1000));
    expect(giza.legMeters(giza.stops.length - 1), isNull);

    for (final trail in trails.where((t) => t.id != 'giza-plateau')) {
      // Catalog stops have no verified on-device coordinates, so no
      // distance may be claimed between them.
      for (var i = 0; i + 1 < trail.stops.length; i++) {
        expect(trail.legMeters(i), isNull, reason: '${trail.id} leg $i');
      }
    }
  });

  test('arabic summaries exist for pilot stops with attribution', () {
    for (final trail in StoryTrails.egyptPilot()) {
      for (final stop in trail.stops) {
        expect(stop.storyAr, isNotNull, reason: stop.id);
        expect(stop.storyAr!.trim(), isNotEmpty, reason: stop.id);
      }
    }
    final fayoum = StoryTrails.egyptPilot().firstWhere(
      (t) => t.id == 'fayoum-deep-time',
    );
    expect(fayoum.stops.map((s) => s.nameEn), contains('Wadi Al-Hitan'));
    expect(fayoum.stops.first.attributionAr, contains('ويكيبيديا'));
  });

  test('progress counts only real done marks and persists', () async {
    final giza = StoryTrails.egyptPilot().first;
    expect(giza.progress({}), 0);
    expect(giza.progress({giza.stops.first.id}), closeTo(1 / 3, 0.001));
    expect(giza.progress({'not-a-stop'}), 0);

    await StoryTrailStore.toggleDone(giza.stops.first.id);
    expect(StoryTrailStore.doneStopIds, {giza.stops.first.id});
    await StoryTrailStore.toggleDone(giza.stops.first.id);
    expect(StoryTrailStore.doneStopIds, isEmpty);
  });
}
