import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Travel journal: the user's own entries, stored only on this
/// device. Photos picked with image_picker are copied into the app
/// documents folder so they survive the picker's cache being
/// cleared; nothing is uploaded anywhere.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.city,
    required this.date,
    required this.photoPaths,
  });

  final String id;
  final String title;
  final String body;

  /// Free text as the user wrote it (may be empty) — never matched
  /// against or corrected to a catalog city.
  final String city;
  final DateTime date;

  /// Local file paths inside the app documents journal folder.
  final List<String> photoPaths;

  bool get isValid => title.trim().isNotEmpty || body.trim().isNotEmpty;

  JournalEntry copyWith({
    String? title,
    String? body,
    String? city,
    DateTime? date,
    List<String>? photoPaths,
  }) => JournalEntry(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    city: city ?? this.city,
    date: date ?? this.date,
    photoPaths: photoPaths ?? this.photoPaths,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'city': city,
    'date': date.toIso8601String(),
    'photoPaths': photoPaths,
  };

  static JournalEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final entry = JournalEntry(
      id: '${raw['id'] ?? ''}',
      title: '${raw['title'] ?? ''}',
      body: '${raw['body'] ?? ''}',
      city: '${raw['city'] ?? ''}',
      date: DateTime.tryParse('${raw['date'] ?? ''}') ?? DateTime(2000),
      photoPaths: raw['photoPaths'] is List
          ? (raw['photoPaths'] as List).map((e) => '$e').toList()
          : const [],
    );
    if (entry.id.isEmpty || !entry.isValid) return null;
    return entry;
  }
}

class TravelJournal {
  TravelJournal._();

  /// Newest first; same-day entries keep insertion order reversed by
  /// id so the latest added shows first.
  static List<JournalEntry> sorted(List<JournalEntry> entries) {
    final list = [...entries]
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    return list;
  }

  /// Case-insensitive search over title, body and city. Empty query
  /// returns everything (sorted).
  static List<JournalEntry> search(List<JournalEntry> entries, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return sorted(entries);
    return sorted(
      entries
          .where(
            (e) =>
                e.title.toLowerCase().contains(q) ||
                e.body.toLowerCase().contains(q) ||
                e.city.toLowerCase().contains(q),
          )
          .toList(),
    );
  }

  /// Distinct cities the user actually wrote, for the filter row.
  static List<String> citiesOf(List<JournalEntry> entries) {
    final cities = <String>{
      for (final e in entries)
        if (e.city.trim().isNotEmpty) e.city.trim(),
    }.toList()..sort();
    return cities;
  }

  static String newId(DateTime now) =>
      'j${now.microsecondsSinceEpoch.toRadixString(36)}';
}

/// Local persistence + photo copying for the journal.
class TravelJournalStore {
  TravelJournalStore._();

  static const _key = 'tripso_travel_journal_v1';
  static const _photosDirName = 'journal_photos';

  static List<JournalEntry> get entries {
    try {
      final raw = CacheHelper.getData(key: _key) as String?;
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return TravelJournal.sorted(
        decoded.map(JournalEntry.fromJson).whereType<JournalEntry>().toList(),
      );
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveAll(List<JournalEntry> entries) =>
      CacheHelper.saveData(
        key: _key,
        value: jsonEncode(entries.map((e) => e.toJson()).toList()),
      );

  static Future<List<JournalEntry>> add(JournalEntry entry) async {
    final list = entries..insert(0, entry);
    await saveAll(list);
    return TravelJournal.sorted(list);
  }

  static Future<List<JournalEntry>> update(JournalEntry entry) async {
    final list = [
      for (final e in entries)
        if (e.id == entry.id) entry else e,
    ];
    await saveAll(list);
    return TravelJournal.sorted(list);
  }

  /// Deletes the entry and its copied photos. Only files inside the
  /// journal photos folder are removed — a path pointing anywhere
  /// else is left untouched.
  static Future<List<JournalEntry>> delete(String id) async {
    final current = entries;
    final removed = current.where((e) => e.id == id).toList();
    final list = current.where((e) => e.id != id).toList();
    await saveAll(list);
    for (final entry in removed) {
      for (final path in entry.photoPaths) {
        await deleteJournalPhoto(path);
      }
    }
    return TravelJournal.sorted(list);
  }

  static Future<Directory> _photosDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_photosDirName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Copies a picked photo into app documents and returns the new
  /// durable path. Returns null when the source cannot be read —
  /// the entry then simply has no photo, never a broken reference.
  static Future<String?> importPhoto(String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) return null;
      final dir = await _photosDir();
      final ext = sourcePath.contains('.')
          ? sourcePath.split('.').last.toLowerCase()
          : 'jpg';
      final safeExt = RegExp(r'^[a-z0-9]{2,5}$').hasMatch(ext) ? ext : 'jpg';
      final name =
          '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}.$safeExt';
      final copied = await source.copy('${dir.path}/$name');
      return copied.path;
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteJournalPhoto(String path) async {
    try {
      if (!path.contains('/$_photosDirName/')) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A photo that cannot be deleted stays on disk; the entry is
      // already gone, so nothing references it.
    }
  }
}
