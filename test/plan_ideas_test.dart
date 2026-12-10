import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/plan_ideas.dart';

PlaceModel p(
  String name,
  String rate,
  String tickets, [
  List<String> hours = const [],
]) => PlaceModel(
  name: name,
  history: 'h',
  timeOfDay: hours,
  image: 'i',
  location: 'Luxor',
  tickets: tickets,
  pId: name,
  isPopular: false,
  address: 'a',
  rate: rate,
);

void main() {
  final places = [
    p('A', '4.9', '600 EGP'),
    p('B', '4.8', 'Free'),
    p('C', '4.7', '100 EGP'),
    p('D', '4.6', '50 EGP'),
  ];
  test('one day respects hours and budget', () {
    final r = PlanIdeas.oneDay(places, hours: 4, budget: 700);
    expect(r.length, 2);
    expect(r.first.name, 'A');
  });
  test('free places and top three', () {
    expect(PlanIdeas.freePlaces(places).map((e) => e.name), ['B']);
    expect(PlanIdeas.topThree(places).length, 3);
  });
  test('open now from real hours only', () {
    final open = p('X', '5', 'Free', ['9 AM - 5 PM']);
    expect(PlanIdeas.isOpenNow(open, DateTime(2027, 1, 1, 10)), isTrue);
    expect(PlanIdeas.isOpenNow(open, DateTime(2027, 1, 1, 20)), isFalse);
    expect(
      PlanIdeas.isOpenNow(
        p('Y', '5', 'Free', ['unknown']),
        DateTime(2027, 1, 1, 10),
      ),
      isFalse,
    );
  });
}
