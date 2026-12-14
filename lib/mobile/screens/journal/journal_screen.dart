import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/travel_journal.dart';

/// Travel journal: local entries with photos (image_picker).
/// Everything stays on this device; the screen says so plainly.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  static const String routeName = 'JournalScreen';

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  List<JournalEntry> _entries = [];
  String _query = '';
  String? _cityFilter;

  bool get _ar => Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _entries = TravelJournalStore.entries;
  }

  List<JournalEntry> get _visible {
    var list = TravelJournal.search(_entries, _query);
    if (_cityFilter != null) {
      list = list.where((e) => e.city.trim() == _cityFilter).toList();
    }
    return list;
  }

  Future<void> _openEditor({JournalEntry? existing}) async {
    final result = await Navigator.of(context)
        .push<(JournalEntry, List<String>)>(
          MaterialPageRoute(builder: (_) => _JournalEditor(existing: existing)),
        );
    if (result == null || !mounted) return;
    final (saved, removedPhotos) = result;
    final list = existing == null
        ? await TravelJournalStore.add(saved)
        : await TravelJournalStore.update(saved);
    // Photos removed in the editor are deleted only now that the
    // saved entry no longer references them; cancelling the editor
    // keeps every file.
    for (final path in removedPhotos) {
      if (!saved.photoPaths.contains(path)) {
        await TravelJournalStore.deleteJournalPhoto(path);
      }
    }
    if (mounted) setState(() => _entries = list);
  }

  Future<void> _confirmDelete(JournalEntry entry) async {
    final ar = _ar;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ar ? 'حذف المذكرة؟' : 'Delete this entry?'),
        content: Text(
          ar
              ? 'المذكرة وصورها هيتمسحوا من الجهاز نهائيًا.'
              : 'The entry and its photos will be permanently deleted from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(ar ? 'احذف' : 'Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final list = await TravelJournalStore.delete(entry.id);
    if (mounted) setState(() => _entries = list);
  }

  @override
  Widget build(BuildContext context) {
    final ar = _ar;
    final theme = Theme.of(context);
    final cities = TravelJournal.citiesOf(_entries);
    final visible = _visible;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('travel_journal'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.edit_outlined),
        label: Text(ar ? 'مذكرة جديدة' : 'New entry'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Text(
            ar
                ? 'مذكراتك وصورها محفوظة على الجهاز ده بس — ما بتترفعش لأي مكان.'
                : 'Your entries and photos are stored only on this device — nothing is uploaded.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: ar ? 'ابحث في مذكراتك...' : 'Search your journal...',
              border: const OutlineInputBorder(),
            ),
          ),
          if (cities.isNotEmpty) ...[
            const SizedBox(height: 12),
            // One scrollable filter row, never wraps.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(ar ? 'الكل' : 'All'),
                    selected: _cityFilter == null,
                    onSelected: (_) => setState(() => _cityFilter = null),
                    visualDensity: const VisualDensity(vertical: 2),
                  ),
                  for (final city in cities) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(city),
                      selected: _cityFilter == city,
                      onSelected: (_) => setState(() => _cityFilter = city),
                      visualDensity: const VisualDensity(vertical: 2),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(
                    Icons.auto_stories_outlined,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ar
                        ? 'لسه ما كتبتش مذكرات. اكتب أول ذكرى من رحلتك.'
                        : 'No entries yet. Write the first memory from your trip.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                ar
                    ? 'ما فيش مذكرات مطابقة لبحثك.'
                    : 'No entries match your search.',
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final entry in visible) ...[
              Card(
                child: InkWell(
                  onTap: () => _openEditor(existing: entry),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.title.trim().isEmpty
                                    ? (ar ? 'من غير عنوان' : 'Untitled')
                                    : entry.title,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              tooltip: ar ? 'حذف' : 'Delete',
                              onPressed: () => _confirmDelete(entry),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          [
                            DateFormat(
                              'd MMM yyyy',
                              ar ? 'ar' : 'en',
                            ).format(entry.date),
                            if (entry.city.trim().isNotEmpty) entry.city,
                          ].join(' · '),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (entry.body.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            entry.body,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (entry.photoPaths.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final path in entry.photoPaths)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 8,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.file(
                                        File(path),
                                        width: 96,
                                        height: 96,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          width: 96,
                                          height: 96,
                                          color: theme
                                              .colorScheme
                                              .surfaceContainerHighest,
                                          child: const Icon(
                                            Icons.broken_image_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _JournalEditor extends StatefulWidget {
  const _JournalEditor({this.existing});
  final JournalEntry? existing;

  @override
  State<_JournalEditor> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<_JournalEditor> {
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _body = TextEditingController(text: widget.existing?.body ?? '');
  late final _city = TextEditingController(text: widget.existing?.city ?? '');
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late List<String> _photos = [...?widget.existing?.photoPaths];
  final List<String> _removedPhotos = [];
  bool _busy = false;

  bool get _ar => Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _addPhoto(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await ImagePicker().pickImage(source: source);
      if (picked == null) return;
      final imported = await TravelJournalStore.importPhoto(picked.path);
      if (!mounted) return;
      if (imported == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _ar
                  ? 'ما قدرناش نقرا الصورة دي.'
                  : 'That photo could not be read.',
            ),
          ),
        );
        return;
      }
      setState(() => _photos = [..._photos, imported]);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _save() {
    final entry = JournalEntry(
      id: widget.existing?.id ?? TravelJournal.newId(DateTime.now()),
      title: _title.text.trim(),
      body: _body.text.trim(),
      city: _city.text.trim(),
      date: _date,
      photoPaths: _photos,
    );
    if (!entry.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _ar
                ? 'اكتب عنوان أو نص للمذكرة الأول.'
                : 'Write a title or some text first.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pop((entry, _removedPhotos));
  }

  @override
  Widget build(BuildContext context) {
    final ar = _ar;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? (ar ? 'مذكرة جديدة' : 'New entry')
              : (ar ? 'تعديل المذكرة' : 'Edit entry'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(
              labelText: ar ? 'العنوان' : 'Title',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _city,
            decoration: InputDecoration(
              labelText: ar ? 'المدينة (اختياري)' : 'City (optional)',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              DateFormat('d MMM yyyy', ar ? 'ar' : 'en').format(_date),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              alignment: AlignmentDirectional.centerStart,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            minLines: 5,
            maxLines: 12,
            decoration: InputDecoration(
              labelText: ar ? 'حصل إيه؟' : 'What happened?',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : () => _addPhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(ar ? 'صوّر' : 'Take photo'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _addPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(ar ? 'من المعرض' : 'From gallery'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ],
            ),
          ),
          if (_photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final path in _photos)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(path),
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                width: 96,
                                height: 96,
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            top: 0,
                            end: 0,
                            child: IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: ar ? 'شيل الصورة' : 'Remove photo',
                              onPressed: () => setState(() {
                                _photos = _photos
                                    .where((p) => p != path)
                                    .toList();
                                _removedPhotos.add(path);
                              }),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(ar ? 'احفظ المذكرة' : 'Save entry'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}
