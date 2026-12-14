import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/weekend_explorer.dart';

CityModel _city(String name) => CityModel(
  name: name,
  cId: name,
  image: '',
  history: '',
  country: 'Egypt',
  isPopular: false,
);

PlaceModel _place(String name, {bool popular = false}) => PlaceModel(
  name: name,
  history: '',
  timeOfDay: const [],
  image: '',
  location: '',
  tickets: '',
  pId: name,
  isPopular: popular,
  address: '',
  rate: '',
);

void main() {
  group('nextWeekend (Fri-Sat)', () {
    test('midweek points at the coming Friday', () {
      // 2026-12-14 is a Monday.
      final w = WeekendExplorer.nextWeekend(DateTime(2026, 12, 14));
      expect(w.friday, DateTime(2026, 12, 18));
      expect(w.saturday, DateTime(2026, 12, 19));
    });

    test('on Friday and Saturday it is this weekend', () {
      expect(
        WeekendExplorer.nextWeekend(DateTime(2026, 12, 18)).friday,
        DateTime(2026, 12, 18),
      );
      expect(
        WeekendExplorer.nextWeekend(DateTime(2026, 12, 19)).friday,
        DateTime(2026, 12, 18),
      );
    });

    test('Sunday rolls to next Friday', () {
      expect(
        WeekendExplorer.nextWeekend(DateTime(2026, 12, 20)).friday,
        DateTime(2026, 12, 25),
      );
    });
  });

  group('ideas from real catalog data', () {
    test('cities with too few places are excluded, not padded', () {
      final ideas = WeekendExplorer.ideas(
        cities: [_city('Tiny'), _city('Full')],
        placesByCity: {
          'Tiny': [_place('Only one')],
          'Full': [_place('A'), _place('B'), _place('C'), _place('D')],
        },
        dayCount: 2,
      );
      expect(ideas.map((i) => i.city.name), ['Full']);
      expect(ideas.single.days.length, 2);
      expect(ideas.single.stopCount, 4);
    });

    test('one-day idea needs at least two stops, caps at three', () {
      final ideas = WeekendExplorer.ideas(
        cities: [_city('Full')],
        placesByCity: {
          'Full': [
            _place('E'),
            _place('D'),
            _place('C'),
            _place('B', popular: true),
            _place('A'),
          ],
        },
        dayCount: 1,
      );
      final stops = ideas.single.days.single.map((p) => p.name).toList();
      expect(stops.length, 3);
      expect(stops.first, 'B'); // popular first
    });

    test('bundled Egypt catalog yields honest ideas', () {
      final twoDay = WeekendExplorer.ideas(
        cities: EgyptExpansionCatalog.cities(),
        placesByCity: EgyptExpansionCatalog.placesByCity(),
        dayCount: 2,
      );
      // Only Fayoum has >=4 catalog places (5); Dahab has 1.
      expect(twoDay.map((i) => i.city.name), ['Fayoum']);
      final oneDay = WeekendExplorer.ideas(
        cities: EgyptExpansionCatalog.cities(),
        placesByCity: EgyptExpansionCatalog.placesByCity(),
        dayCount: 1,
      );
      expect(
        oneDay.map((i) => i.city.name),
        containsAll(['Sharm El Sheikh', 'Marsa Alam', 'Fayoum']),
      );
      expect(oneDay.map((i) => i.city.name), isNot(contains('Dahab')));
    });

    test('share text carries only real stop names and dates', () {
      final idea = WeekendExplorer.ideas(
        cities: [_city('Full')],
        placesByCity: {
          'Full': [_place('A'), _place('B')],
        },
        dayCount: 1,
      ).single;
      final text = WeekendExplorer.shareText(
        idea,
        friday: DateTime(2026, 12, 18),
        ar: false,
      );
      expect(text, contains('Weekend in Full'));
      expect(text, contains('A → B'));
      expect(text, contains('18/12'));
    });
  });
}
