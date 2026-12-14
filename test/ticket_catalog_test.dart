import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/ticket_prices.dart';
import 'package:tripso/shared/services/ticket_catalog.dart';

PlaceModel _place(String name, {TicketPriceCategories? prices}) => PlaceModel(
  name: name,
  history: '',
  timeOfDay: const [],
  image: '',
  location: '',
  tickets: '',
  pId: name,
  isPopular: false,
  address: '',
  rate: '',
  ticketPrices: prices,
);

void main() {
  group('curated official categories', () {
    test('Giza plateau Egyptian/foreigner/student with provenance', () {
      final p = TicketCatalog.forPlaceName('Pyramids of Giza')!;
      expect(p.egyptian, 60);
      expect(p.egyptianStudent, 30);
      expect(p.foreigner, 700);
      expect(p.foreignerStudent, 350);
      expect(p.currency, 'EGP');
      expect(p.sourceName, contains('Ministry of Tourism and Antiquities'));
      expect(p.sourceUrl, contains('egymonuments.gov.eg'));
      expect(p.verifiedAt, DateTime(2026, 12, 14));
    });

    test('Egyptian Museum, Karnak, Valley of the Kings, Citadel', () {
      expect(TicketCatalog.forPlaceName('The Egyptian Museum')!.foreigner, 550);
      expect(TicketCatalog.forPlaceName('Karnak Temple')!.egyptian, 40);
      expect(
        TicketCatalog.forPlaceName('Valley of the Kings')!.foreignerStudent,
        375,
      );
      expect(
        TicketCatalog.forPlaceName('Citadel of Salah al-Din')!.egyptianStudent,
        30,
      );
    });

    test('partial data stays partial (Qaitbay Egyptian unverified)', () {
      final p = TicketCatalog.forPlaceName('Qaitbay Citadel')!;
      expect(p.foreigner, 200);
      expect(p.egyptian, isNull);
    });

    test('conflicting/unverified sites are unavailable, not guessed', () {
      // GEM is not on the Ministry list; it must not match Egyptian Museum.
      expect(TicketCatalog.forPlaceName('Grand Egyptian Museum'), isNull);
      expect(TicketCatalog.forPlaceName('Abu Simbel'), isNull);
      expect(TicketCatalog.forPlaceName('Saqqara'), isNull);
      expect(TicketCatalog.forPlaceName('Some Unknown Place'), isNull);
      expect(TicketCatalog.forPlaceName(''), isNull);
    });
  });

  group('Firestore ticketPrices provenance', () {
    test('unsourced prices are rejected', () {
      expect(
        TicketPriceCategories.fromMap({'egyptian': 10, 'foreigner': 100}),
        isNull,
      );
      expect(TicketPriceCategories.fromMap({'sourceName': 'x'}), isNull);
    });

    test('sourced map parses and round-trips through PlaceModel', () {
      final place = PlaceModel.fromFireStore({
        'name': 'Test',
        'ticketPrices': {
          'egyptian': 10,
          'foreigner': '100',
          'sourceName': 'Official list',
          'verifiedAt': '2026-12-14T00:00:00.000',
        },
      });
      expect(place.ticketPrices!.egyptian, 10);
      expect(place.ticketPrices!.foreigner, 100);
      expect(place.ticketPrices!.egyptianStudent, isNull);
      final stored = place.toFireStore()['ticketPrices'] as Map;
      expect(stored['sourceName'], 'Official list');
    });

    test('Firestore categories win over the curated catalog', () {
      const custom = TicketPriceCategories(
        egyptian: 1,
        sourceName: 'Custom official',
      );
      final p = TicketCatalog.forPlace(
        _place('Karnak Temple', prices: custom),
      )!;
      expect(p.egyptian, 1);
      expect(p.sourceName, 'Custom official');
    });

    test('negative prices are dropped', () {
      final p = TicketPriceCategories.fromMap({
        'egyptian': -5,
        'foreigner': 50,
        'sourceName': 'Official',
      })!;
      expect(p.egyptian, isNull);
      expect(p.foreigner, 50);
    });
  });
}
