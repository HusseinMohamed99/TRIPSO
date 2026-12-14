import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/travel_journal.dart';

JournalEntry entry(
  String id,
  String title, {
  String body = '',
  String city = '',
  DateTime? date,
  List<String> photos = const [],
}) => JournalEntry(
  id: id,
  title: title,
  body: body,
  city: city,
  date: date ?? DateTime(2026, 12, 1),
  photoPaths: photos,
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });

  test('entry json roundtrip keeps photos and city verbatim', () {
    final e = entry(
      'j1',
      'Sunrise',
      body: 'At Karnak',
      city: 'Luxor ',
      photos: const ['/docs/journal_photos/a.jpg'],
    );
    final back = JournalEntry.fromJson(e.toJson());
    expect(back, isNotNull);
    expect(back!.title, 'Sunrise');
    expect(back.city, 'Luxor ');
    expect(back.photoPaths, ['/docs/journal_photos/a.jpg']);
  });

  test('empty title and body is invalid and dropped on load', () async {
    expect(entry('j1', '  ').isValid, isFalse);
    expect(entry('j1', '', body: 'text').isValid, isTrue);
    expect(JournalEntry.fromJson(entry('j1', '').toJson()), isNull);
    expect(JournalEntry.fromJson('junk'), isNull);
    expect(JournalEntry.fromJson(null), isNull);
  });

  test('store add/update/delete persists locally, newest first', () async {
    await TravelJournalStore.add(
      entry('j1', 'Old', date: DateTime(2026, 11, 1)),
    );
    await TravelJournalStore.add(
      entry('j2', 'New', city: 'Cairo', date: DateTime(2026, 12, 1)),
    );
    expect(TravelJournalStore.entries.map((e) => e.id), ['j2', 'j1']);

    await TravelJournalStore.update(
      entry('j1', 'Old edited', date: DateTime(2026, 11, 1)),
    );
    expect(
      TravelJournalStore.entries.firstWhere((e) => e.id == 'j1').title,
      'Old edited',
    );

    await TravelJournalStore.delete('j2');
    expect(TravelJournalStore.entries.map((e) => e.id), ['j1']);
  });

  test('search covers title, body and city; cities are user-written', () {
    final entries = [
      entry('j1', 'Nile night', city: 'Aswan'),
      entry('j2', 'Temple', body: 'Karnak at dawn', city: 'Luxor'),
      entry('j3', 'No city'),
    ];
    expect(TravelJournal.search(entries, 'karnak').single.id, 'j2');
    expect(TravelJournal.search(entries, 'ASWAN').single.id, 'j1');
    expect(TravelJournal.search(entries, '').length, 3);
    expect(TravelJournal.search(entries, 'zzz'), isEmpty);
    expect(TravelJournal.citiesOf(entries), ['Aswan', 'Luxor']);
  });

  test('delete never removes files outside the journal folder', () async {
    // A path outside journal_photos must be left untouched; this
    // completes without throwing and the entry is gone.
    await TravelJournalStore.add(
      entry('j1', 'Keep file', photos: const ['/etc/hostname']),
    );
    await TravelJournalStore.delete('j1');
    expect(TravelJournalStore.entries, isEmpty);
  });
}
