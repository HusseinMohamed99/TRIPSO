import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/content_quality.dart';
import 'package:tripso/model/place_model.dart';

Map<String, dynamic> completePlace() => {
  'pId': 'Karnak Temple',
  'name': 'Karnak Temple',
  'history': 'Temple complex in Luxor.',
  'address': 'Luxor, Egypt',
  'location': 'Luxor',
  'tickets': '600 EGP',
  'rate': '4.8',
  'image': 'https://upload.wikimedia.org/wikipedia/commons/place.jpg',
  'category': 'History',
  'isPopular': true,
  'timeOfDay': List.filled(7, '06:00 - 17:30'),
};

void main() {
  final filter = ContentFilter(imageAvailable: (_) async => true);
  test('complete place is admitted', () async {
    expect(await filter.accepts(completePlace(), city: false), isTrue);
  });
  for (final field in ['image', 'name', 'history', 'location']) {
    for (final value in [null, '', '   ']) {
      test('place excludes $field = $value before an image request', () async {
        var calls = 0;
        final guard = ContentFilter(
          imageAvailable: (_) async {
            calls++;
            return true;
          },
        );
        final data = completePlace()..[field] = value;
        expect(await guard.accepts(data, city: false), isFalse);
        expect(calls, 0);
      });
    }
  }
  for (final hours in [
    <String>[],
    ['Closed'],
    List.filled(6, '09:00'),
    List.filled(8, '09:00'),
    [...List.filled(6, '09:00'), ' '],
  ]) {
    test('optional opening hours do not exclude content: $hours', () async {
      expect(
        await filter.accepts(
          completePlace()..['timeOfDay'] = hours,
          city: false,
        ),
        isTrue,
      );
    });
  }
  test('unavailable image never reaches a public list', () async {
    final guard = ContentFilter(imageAvailable: (_) async => false);
    expect(await guard.accepts(completePlace(), city: false), isFalse);
  });
  test('inconclusive image-probe failures retain content', () async {
    final guard = ContentFilter(
      imageAvailable: (_) async => throw StateError('offline'),
    );
    expect(await guard.accepts(completePlace(), city: false), isTrue);
  });
  test('city schema does not require place-only fields', () async {
    final city = {
      'cId': 'Luxor',
      'name': 'Luxor',
      'history': 'A city on the Nile.',
      'country': 'Egypt',
      'image': 'https://upload.wikimedia.org/wikipedia/commons/place.jpg',
      'isPopular': true,
    };
    expect(await filter.accepts(city, city: true), isTrue);
    for (final field in ['name', 'image']) {
      expect(await filter.accepts({...city, field: ''}, city: true), isFalse);
    }
  });
  test(
    'null and malformed documents are rejected before model parsing',
    () async {
      expect(await filter.accepts(null, city: false), isFalse);
      expect(
        await filter.accepts(completePlace()..['name'] = 42, city: false),
        isFalse,
      );
      expect(
        await filter.accepts(
          completePlace()..['image'] = 'not a URL',
          city: false,
        ),
        isFalse,
      );
    },
  );
  for (final field in [
    'category',
    'rate',
    'address',
    'tickets',
    'timeOfDay',
    'pId',
    'isPopular',
  ]) {
    test(
      'missing optional $field remains eligible and parses safely',
      () async {
        final data = completePlace()..remove(field);
        expect(await filter.accepts(data, city: false), isTrue);
        final model = PlaceModel.fromFireStore(
          data,
          documentId: 'Karnak Temple',
        );
        expect(model.name, 'Karnak Temple');
        expect(model.pId, 'Karnak Temple');
        if (field == 'rate') {
          expect(model.rate, isEmpty);
        }
        if (field == 'category') {
          expect(model.category, isEmpty);
        }
      },
    );
  }
  test(
    'real category round-trips while legacy absent category stays absent',
    () {
      final data = completePlace();
      expect(PlaceModel.fromFireStore(data).toFireStore(), data);
      data.remove('category');
      expect(PlaceModel.fromFireStore(data).toFireStore(), data);
    },
  );
}
