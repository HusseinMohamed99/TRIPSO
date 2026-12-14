import 'package:flutter/material.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/near_me.dart';
import 'package:tripso/shared/services/story_trails.dart';
import 'package:url_launcher/url_launcher.dart';

/// Story trails — Egypt pilot. Sourced stops only, attribution on
/// every stop, story order (not a routed itinerary), distances only
/// where verified coordinates exist.
class StoryTrailsScreen extends StatefulWidget {
  const StoryTrailsScreen({super.key});
  static const String routeName = 'StoryTrailsScreen';

  @override
  State<StoryTrailsScreen> createState() => _StoryTrailsScreenState();
}

class _StoryTrailsScreenState extends State<StoryTrailsScreen> {
  final List<StoryTrail> _trails = StoryTrails.egyptPilot();
  String? _selectedId;
  Set<String> _done = {};

  bool get _ar => Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _done = StoryTrailStore.doneStopIds;
    _selectedId = _trails.isEmpty ? null : _trails.first.id;
  }

  StoryTrail? get _trail {
    for (final trail in _trails) {
      if (trail.id == _selectedId) return trail;
    }
    return _trails.isEmpty ? null : _trails.first;
  }

  Future<void> _openSource(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final ar = _ar;
    final theme = Theme.of(context);
    final trail = _trail;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('story_trails'))),
      body: trail == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  ar
                      ? 'ما فيش مسارات موثقة متاحة دلوقتي.'
                      : 'No sourced trails are available right now.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  ar
                      ? 'مسارات حكاية تجريبية في مصر: كل محطة ليها مصدر مذكور، والترتيب ترتيب حكاية مش خط سير محسوب.'
                      : 'Egypt pilot story trails: every stop carries its source, and the order is a story order, not a calculated route.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                // One scrollable trail row, never wraps.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final t in _trails) ...[
                        ChoiceChip(
                          label: Text(t.title(ar)),
                          selected: t.id == trail.id,
                          onSelected: (_) => setState(() => _selectedId = t.id),
                          visualDensity: const VisualDensity(vertical: 2),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(trail.title(ar), style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(trail.intro(ar)),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: trail.progress(_done),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                ),
                const SizedBox(height: 6),
                Text(
                  ar
                      ? 'خلّصت ${trail.stops.where((s) => _done.contains(s.id)).length} من ${trail.stops.length} محطة'
                      : 'Done ${trail.stops.where((s) => _done.contains(s.id)).length} of ${trail.stops.length} stops',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < trail.stops.length; i++) ...[
                  _StopCard(
                    index: i,
                    stop: trail.stops[i],
                    ar: ar,
                    done: _done.contains(trail.stops[i].id),
                    onToggleDone: () async {
                      final done = await StoryTrailStore.toggleDone(
                        trail.stops[i].id,
                      );
                      if (mounted) setState(() => _done = done);
                    },
                    onOpenSource: () => _openSource(trail.stops[i].sourceUrl),
                  ),
                  if (i + 1 < trail.stops.length)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 24,
                        top: 6,
                        bottom: 6,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.south,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              trail.legMeters(i) != null
                                  ? (ar
                                        ? 'المحطة الجاية على بعد ${NearMe.formatDistance(trail.legMeters(i)!, ar: true)} (مسافة مستقيمة بين نقطتين موثقتين)'
                                        : 'Next stop ${NearMe.formatDistance(trail.legMeters(i)!, ar: false)} away (straight line between verified points)')
                                  : (ar
                                        ? 'المسافة للمحطة الجاية غير موثقة على الجهاز'
                                        : 'Distance to the next stop is not verified on-device'),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({
    required this.index,
    required this.stop,
    required this.ar,
    required this.done,
    required this.onToggleDone,
    required this.onOpenSource,
  });

  final int index;
  final StoryStop stop;
  final bool ar;
  final bool done;
  final VoidCallback onToggleDone;
  final VoidCallback onOpenSource;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final story = ar ? (stop.storyAr ?? stop.storyEn) : stop.storyEn;
    final arabicMissing = ar && stop.storyAr == null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 18, child: Text('${index + 1}')),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    stop.name(ar),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (done)
                  Icon(
                    Icons.verified_outlined,
                    color: theme.colorScheme.primary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(story),
            if (arabicMissing) ...[
              const SizedBox(height: 6),
              Text(
                'الملخص العربي الموثق غير متاح للمحطة دي، فبنعرض النص الإنجليزي زي ما هو.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 10),
            Text(
              stop.attribution(ar),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilledButton.icon(
                    onPressed: onToggleDone,
                    icon: Icon(
                      done ? Icons.check_circle_outlined : Icons.flag_outlined,
                    ),
                    label: Text(
                      done
                          ? (ar ? 'خلّصتها ✓' : 'Done ✓')
                          : (ar ? 'علّمها خلصت' : 'Mark done'),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: onOpenSource,
                    icon: const Icon(Icons.open_in_new_outlined),
                    label: Text(ar ? 'المصدر' : 'Source'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
