import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/weekend_explorer.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// Weekend Explorer — 1–2 day ideas from the real bundled catalog.
///
/// Ideas are built only from catalog cities/places (Egypt expansion
/// catalog, sourced and verified). A city appears only when it has
/// enough real stops to fill the chosen length; ticket prices and
/// hours are not shown because they are not verified for these
/// places — the card says so instead of inventing numbers.
class WeekendScreen extends StatefulWidget {
  const WeekendScreen({super.key});
  static const String routeName = 'WeekendScreen';

  @override
  State<WeekendScreen> createState() => _WeekendScreenState();
}

class _WeekendScreenState extends State<WeekendScreen> {
  int _dayCount = 2;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final theme = Theme.of(context);
    final weekend = WeekendExplorer.nextWeekend(DateTime.now());
    final dateFormat = DateFormat('EEE d MMM', ar ? 'ar' : 'en');
    final ideas = WeekendExplorer.ideas(
      cities: EgyptExpansionCatalog.cities(),
      placesByCity: EgyptExpansionCatalog.placesByCity(),
      dayCount: _dayCount,
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('weekend'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 32.h),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CompassMark(size: 64),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ar ? 'ويك إند على قدّك' : 'A weekend, sized to you',
                      style: GoogleFonts.outfit(
                        fontSize: 28.sp,
                        height: 1.12,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      ar
                          ? 'أفكار يوم أو يومين من أماكن حقيقية في الكتالوج، لويك إند ${dateFormat.format(weekend.friday)} – ${dateFormat.format(weekend.saturday)}.'
                          : 'One- or two-day ideas from real catalog places, for ${dateFormat.format(weekend.friday)} – ${dateFormat.format(weekend.saturday)}.',
                      style: GoogleFonts.outfit(
                        fontSize: 14.sp,
                        height: 1.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          // One elegant scrollable row — never wraps.
          FilterChipRow(
            labels: [ar ? 'يوم واحد' : '1 day', ar ? 'يومين' : '2 days'],
            selectedIndex: _dayCount - 1,
            onSelected: (index) => setState(() => _dayCount = index + 1),
          ),
          SizedBox(height: 20.h),
          if (ideas.isEmpty)
            Text(
              ar
                  ? 'لسه مفيش مدينة في الكتالوج عندها أماكن كفاية لفكرة $_dayCount ${_dayCount == 1 ? 'يوم' : 'يومين'} كاملة. مش هنملّي الفراغ بأماكن مخترعة.'
                  : 'No catalog city has enough real places yet for a full '
                        '$_dayCount-${_dayCount == 1 ? 'day' : 'day'} idea. '
                        'We will not pad it with invented stops.',
              style: GoogleFonts.outfit(
                fontSize: 15.sp,
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else ...[
            SectionHeader(
              title: ar ? 'أفكار الويك إند' : 'Weekend ideas',
              subtitle: ar
                  ? '${ideas.length} فكرة من الكتالوج'
                  : '${ideas.length} ${ideas.length == 1 ? 'idea' : 'ideas'} from the catalog',
            ),
            SizedBox(height: 14.h),
            for (final idea in ideas) ...[
              _IdeaCard(ar: ar, idea: idea, friday: weekend.friday),
              SizedBox(height: 16.h),
            ],
          ],
        ],
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({required this.ar, required this.idea, required this.friday});

  final bool ar;
  final WeekendIdea idea;
  final DateTime friday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final city = idea.city;
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.dividerColor, width: 1),
        borderRadius: BorderRadius.circular(20.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 140.h,
            child: AtlasNetworkImage(imageUrl: city.image, fit: BoxFit.cover),
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        city.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 24.sp,
                          height: 1.12,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    StampBadge(
                      text:
                          '${idea.dayCount} ${idea.dayCount == 1 ? (ar ? 'يوم' : 'DAY') : (ar ? 'يومين' : 'DAYS')}\n${idea.stopCount} ${ar ? 'محطات' : 'STOPS'}',
                      size: 72,
                    ),
                  ],
                ),
                Text(
                  city.country,
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 12.h),
                for (var i = 0; i < idea.days.length; i++) ...[
                  MonoData(
                    '${ar ? 'يوم' : 'DAY'} ${i + 1} · '
                    '${DateFormat('EEE d MMM', ar ? 'ar' : 'en').format(friday.add(Duration(days: i)))}',
                  ),
                  SizedBox(height: 6.h),
                  for (var j = 0; j < idea.days[i].length; j++)
                    Padding(
                      padding: EdgeInsets.only(bottom: 6.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 13.r,
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            child: Text(
                              '${j + 1}',
                              style: GoogleFonts.outfit(fontSize: 12.sp),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              idea.days[i][j].name,
                              style: GoogleFonts.outfit(
                                fontSize: 15.sp,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (i < idea.days.length - 1) ...[
                    const RouteDivider(),
                    SizedBox(height: 12.h),
                  ],
                ],
                SizedBox(height: 6.h),
                Text(
                  ar
                      ? 'أسعار التذاكر ومواعيد الفتح غير موثقة للأماكن دي لسه، فمش بنعرضها.'
                      : 'Ticket prices and opening hours are not verified for these places yet, so they are not shown.',
                  style: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 14.h),
                // Narrow widths stack the actions instead of squeezing
                // them into a RenderFlex overflow (3.3px at capture
                // size in Arabic).
                LayoutBuilder(
                  builder: (context, constraints) {
                    final explore = FilledButton.icon(
                      onPressed: () => openCityDetails(context, city),
                      icon: const Icon(Icons.explore_outlined),
                      label: Text(
                        ar ? 'استكشف المدينة' : 'Explore the city',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                    final share = OutlinedButton.icon(
                      onPressed: () => SharePlus.instance.share(
                        ShareParams(
                          text: WeekendExplorer.shareText(
                            idea,
                            friday: friday,
                            ar: ar,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.share_outlined),
                      label: Text(ar ? 'شارك' : 'Share'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                    if (constraints.maxWidth < 320) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [explore, const SizedBox(height: 10), share],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: explore),
                        SizedBox(width: 10.w),
                        share,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
