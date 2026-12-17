import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/living_passport.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/services/passport_store.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

/// Living Passport: level + stamps from real visited marks only,
/// country/city completion against the loaded catalog, a shareable
/// recap card, want-to-go list and memories. Stored locally.
class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key});
  static const String routeName = 'PassportScreen';
  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  final _memory = TextEditingController();
  final _recapKey = GlobalKey();
  bool _sharing = false;

  @override
  void dispose() {
    _memory.dispose();
    super.dispose();
  }

  /// Shares the recap as a rendered card image, with the plain-text
  /// recap attached. If rendering fails, shares the text alone —
  /// never a blank or invented card.
  Future<void> _shareRecap(LivingPassportSummary summary, bool ar) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final text =
        '${LivingPassport.recapText(summary, languageCode: ar ? 'ar' : 'en')}\n'
        '${TripsoDeepLink.passport()}';
    try {
      final boundary =
          _recapKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('recap card not rendered');
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('recap image encoding failed');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/tripso_passport_recap.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: text),
      );
    } catch (_) {
      await SharePlus.instance.share(ShareParams(text: text));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('living_passport'))),
      body: Consumer(
        builder: (context, ref, child) {
          ref.watch(tripsoProvider);
          final tripso = ref.watch(tripsoProvider.notifier);
          final visited = PassportStore.visitedCities;
          final visitedPlaces = PassportStore.visitedPlaces;
          final placesByCity = EgyptExpansionCatalog.placesByCity();
          final summary = LivingPassport.summarize(
            catalogCities: tripso.city,
            visitedCities: visited,
            visitedPlaces: visitedPlaces,
            placeIdsByCity: {
              for (final entry in placesByCity.entries)
                entry.key: entry.value.map((p) => p.pId).toList(),
            },
          );
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _RecapCard(boundaryKey: _recapKey, summary: summary, ar: ar),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _sharing ? null : () => _shareRecap(summary, ar),
                icon: const Icon(Icons.share_outlined),
                label: Text(context.tr('share_recap')),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ar
                    ? 'زرت ${visited.length} من ${tripso.city.length} مدينة، و${summary.visitedCountries} من ${summary.totalCountries} دولة'
                    : 'Visited ${visited.length} of ${tripso.city.length} cities, ${summary.visitedCountries} of ${summary.totalCountries} countries',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                ar
                    ? 'المستوى والأختام بيتحسبوا بس من المدن والأماكن اللي علّمتها بنفسك إنك زرتها.'
                    : 'Level and stamps count only cities and places you marked visited yourself.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('city_stamps'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              // Stamps: one scrollable row, never wraps.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final city in tripso.city)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: InkWell(
                          onTap: () async {
                            await PassportStore.toggleVisitedCity(city.name);
                            setState(() {});
                          },
                          child: Container(
                            width: 110,
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                width: 2,
                                color: visited.contains(city.name)
                                    ? theme.colorScheme.primary
                                    : theme.dividerColor,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  visited.contains(city.name)
                                      ? Icons.verified_outlined
                                      : Icons.location_city_outlined,
                                ),
                                Text(
                                  ArabicContent.cityName(
                                    city,
                                    ar ? 'ar' : 'en',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                                Text(
                                  visited.contains(city.name)
                                      ? (ar ? 'زرتها ✓' : 'Visited ✓')
                                      : (ar ? 'علّمها' : 'Mark'),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                context.tr('place_stamps'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                ar
                    ? 'أختام الأماكن متاحة لمدن مصر الموثقة على الجهاز؛ باقي المدن هتظهر لما كتالوج أماكنها يبقى معروف.'
                    : 'Place stamps cover the sourced Egypt cities stored on-device; other cities appear when their place catalog is known.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in placesByCity.entries)
                      for (final place in entry.value)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: FilterChip(
                            avatar: Icon(
                              visitedPlaces.contains(place.pId)
                                  ? Icons.verified_outlined
                                  : Icons.place_outlined,
                              size: 18,
                            ),
                            label: Text(
                              ArabicContent.placeName(place, ar ? 'ar' : 'en'),
                            ),
                            selected: visitedPlaces.contains(place.pId),
                            onSelected: (_) async {
                              await PassportStore.toggleVisitedPlace(place.pId);
                              setState(() {});
                            },
                            visualDensity: const VisualDensity(vertical: 2),
                          ),
                        ),
                  ],
                ),
              ),
              if (summary.countries.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  context.tr('country_completion'),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final country in summary.countries)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: _CompletionCard(
                            title: country.country,
                            detail:
                                '${country.visitedCities}/${country.totalCities} · ${country.percent}%',
                            fraction: country.fraction,
                            complete: country.isComplete,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (summary.cities.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  context.tr('city_completion'),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final city in summary.cities)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: _CompletionCard(
                            title: ArabicContent.displayName(
                              name: city.city,
                              languageCode: ar ? 'ar' : 'en',
                            ),
                            detail:
                                '${city.visitedPlaces}/${city.totalPlaces} · ${city.percent}%',
                            fraction: city.fraction,
                            complete: city.isComplete,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                ar ? 'نفسي أروح' : 'Want to go',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final city in tripso.city.take(20))
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          avatar: const Icon(Icons.flag_outlined, size: 18),
                          label: Text(
                            ArabicContent.cityName(city, ar ? 'ar' : 'en'),
                          ),
                          selected: PassportStore.wantToGo.contains(city.name),
                          onSelected: (_) async {
                            await PassportStore.toggleWantToGo(city.name);
                            setState(() {});
                          },
                          visualDensity: const VisualDensity(vertical: 2),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ar ? 'ذكرياتي' : 'My memories',
                style: theme.textTheme.titleMedium,
              ),
              for (final m in PassportStore.memories)
                ListTile(
                  leading: const Icon(Icons.auto_stories_outlined),
                  title: Text(m),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _memory,
                      decoration: InputDecoration(
                        hintText: ar ? 'اكتب ذكرى...' : 'Write a memory...',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    tooltip: ar ? 'أضف ذكرى' : 'Add memory',
                    onPressed: () async {
                      if (_memory.text.trim().isEmpty) return;
                      await PassportStore.addMemory(_memory.text.trim());
                      _memory.clear();
                      setState(() {});
                    },
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Atlas recap card: level, stamps, visited counts and progress to
/// the next level. Rendered to PNG for sharing.
class _RecapCard extends StatelessWidget {
  const _RecapCard({
    required this.boundaryKey,
    required this.summary,
    required this.ar,
  });

  final GlobalKey boundaryKey;
  final LivingPassportSummary summary;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RepaintBoundary(
      key: boundaryKey,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: TripColors.inkCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: TripColors.brass, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CompassMark(size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ar ? 'جواز سفري الحي' : 'My Living Passport',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: TripColors.paperText,
                        ),
                      ),
                      Text(
                        'TRIPSO',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: TripColors.darkBrass,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
                StampBadge(
                  text: ar
                      ? '${summary.stamps} ختم'
                      : '${summary.stamps} stamps',
                  size: 76,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              ar
                  ? 'المستوى ${summary.level.index} · ${summary.level.nameAr}'
                  : 'Level ${summary.level.index} · ${summary.level.nameEn}',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: TripColors.paperText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              summary.hasStamps
                  ? (ar
                        ? '${summary.visitedCityNames.length} مدينة · ${summary.visitedCountries} دولة'
                        : '${summary.visitedCityNames.length} cities · ${summary.visitedCountries} countries')
                  : (ar
                        ? 'لسه من غير أختام — علّم أول مدينة زرتها'
                        : 'No stamps yet — mark the first city you visited'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: TripColors.mutedSand,
              ),
            ),
            if (summary.visitedCityNames.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                summary.visitedCityNames.take(6).join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: TripColors.paperText,
                ),
              ),
            ],
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: summary.levelProgress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: TripColors.deepInk,
              color: TripColors.darkBrass,
            ),
            const SizedBox(height: 6),
            Text(
              summary.nextLevel == null
                  ? (ar
                        ? 'وصلت لأعلى مستوى في الأطلس'
                        : 'Top of the Atlas ladder')
                  : (ar
                        ? 'فاضل ${summary.stampsToNextLevel} ختم على «${summary.nextLevel!.nameAr}»'
                        : '${summary.stampsToNextLevel} stamps to “${summary.nextLevel!.nameEn}”'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: TripColors.mutedSand,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({
    required this.title,
    required this.detail,
    required this.fraction,
    required this.complete,
  });

  final String title;
  final String detail;
  final double fraction;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 150,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (complete)
                Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(detail, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            borderRadius: BorderRadius.circular(99),
          ),
        ],
      ),
    );
  }
}
