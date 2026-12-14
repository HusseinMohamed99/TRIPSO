import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/city_map.dart';
import 'package:tripso/shared/services/near_me.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// Interactive city map — a schematic Atlas canvas, deliberately
/// tile-free (no third-party tile policy/attribution risk, works
/// offline, no new package). Markers come only from verified
/// coordinates (same rule as Near Me); pan/zoom via InteractiveViewer,
/// tap a marker or its chip to select it. North is up and the scale
/// bar is computed from the real projected span, labelled approximate.
class CityMapScreen extends StatefulWidget {
  const CityMapScreen({super.key});
  static const String routeName = 'CityMapScreen';

  @override
  State<CityMapScreen> createState() => _CityMapScreenState();
}

class _CityMapScreenState extends State<CityMapScreen> {
  /// Selected area group; null = all verified points. Seeded from the
  /// route argument (a city name) when opened from City Details.
  String? _group;
  bool _groupSeeded = false;
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final theme = Theme.of(context);
    if (!_groupSeeded) {
      _groupSeeded = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is String && args.isNotEmpty) _group = args;
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('city_map'))),
      body: BlocBuilder<TripsoCubit, TripsoStates>(
        builder: (context, state) {
          final cubit = TripsoCubit.get(context);
          final all = NearMe.verifiedPoints(
            places: [...cubit.place, ...cubit.popularPlace],
            areaName: cubit.cityModel?.name ?? '',
          );
          final groups = <String>{
            for (final p in all)
              if (p.areaEn.isNotEmpty) p.areaEn,
            if (_group != null) _group!,
          }.toList()..sort();
          final points = _group == null
              ? all
              : all.where((p) => p.areaEn == _group).toList();
          final selected = points.isEmpty
              ? null
              : points[_selected.clamp(0, points.length - 1)];
          return ListView(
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
                          _group ??
                              (ar
                                  ? 'أماكن موثقة على الخريطة'
                                  : 'Verified places, mapped'),
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 28.sp,
                            height: 1.12,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          ar
                              ? 'خريطة أطلس تخطيطية من إحداثيات موثقة بس — من غير بلاطات خرائط خارجية. الشمال لفوق، ومقياس الرسم تقريبي.'
                              : 'A schematic Atlas map from verified coordinates only — no external map tiles. North is up; the scale is approximate.',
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
              // One elegant scrollable row of area chips — never wraps.
              FilterChipRow(
                labels: [ar ? 'الكل' : 'All', ...groups],
                selectedIndex: _group == null ? 0 : groups.indexOf(_group!) + 1,
                onSelected: (index) => setState(() {
                  _group = index == 0 ? null : groups[index - 1];
                  _selected = 0;
                }),
              ),
              SizedBox(height: 18.h),
              if (points.isEmpty) ...[
                SectionHeader(
                  title: ar
                      ? 'مفيش إحداثيات موثقة هنا لسه'
                      : 'No verified coordinates here yet',
                ),
                SizedBox(height: 10.h),
                Text(
                  ar
                      ? 'أماكن ${_group ?? ''} لسه معندهاش إحداثيات موثقة في الكتالوج، فمش هنرسم علامات مخمّنة. أول ما تتسجل إحداثيات موثقة هتظهر هنا.'
                      : 'Places in ${_group ?? 'this area'} do not carry verified coordinates in the catalog yet, so no guessed markers are drawn. They will appear here once verified coordinates are recorded.',
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 16.h),
                FilledButton.icon(
                  onPressed: () => setState(() {
                    _group = null;
                    _selected = 0;
                  }),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(
                    ar ? 'شوف كل الأماكن الموثقة' : 'See all verified places',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ] else ...[
                _MapCanvas(
                  points: points,
                  selectedIndex: _selected.clamp(0, points.length - 1),
                  onSelect: (index) => setState(() => _selected = index),
                ),
                SizedBox(height: 14.h),
                // One elegant scrollable row of place chips — never wraps.
                FilterChipRow(
                  labels: [for (final p in points) p.name(ar)],
                  selectedIndex: _selected.clamp(0, points.length - 1),
                  onSelected: (index) => setState(() => _selected = index),
                ),
                if (selected != null) ...[
                  SizedBox(height: 18.h),
                  SectionHeader(
                    title: selected.name(ar),
                    subtitle: selected.area(ar).isEmpty
                        ? null
                        : selected.area(ar),
                  ),
                  SizedBox(height: 8.h),
                  MonoData(
                    '${selected.lat.toStringAsFixed(5)}, '
                    '${selected.lng.toStringAsFixed(5)}',
                  ),
                  if (selected.history(ar).isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    Text(
                      selected.history(ar),
                      style: GoogleFonts.outfit(
                        fontSize: 14.sp,
                        height: 1.55,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  SizedBox(height: 16.h),
                  FilledButton.icon(
                    onPressed: () => MapUtils.urlLauncher(
                      Uri.parse(
                        'https://www.google.com/maps/search/?api=1'
                        '&query=${selected.lat},${selected.lng}',
                      ),
                    ),
                    icon: const Icon(Icons.directions_outlined),
                    label: Text(ar ? 'افتح في الخرائط' : 'Open in maps'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MapCanvas extends StatelessWidget {
  const _MapCanvas({
    required this.points,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<VerifiedPoint> points;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projection = MapProjection(points);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor, width: 1),
        borderRadius: BorderRadius.circular(20.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 380.h,
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, 380.h);
              return GestureDetector(
                onTapDown: (details) {
                  final index = projection.nearestMarker(
                    details.localPosition.dx / size.width,
                    details.localPosition.dy / size.height,
                  );
                  if (index != null) onSelect(index);
                },
                child: CustomPaint(
                  size: size,
                  painter: _AtlasMapPainter(
                    projection: projection,
                    selectedIndex: selectedIndex,
                    paper: theme.cardColor,
                    ink: theme.colorScheme.onSurface,
                    muted: theme.colorScheme.onSurfaceVariant,
                    accent: theme.colorScheme.primary,
                    divider: theme.dividerColor,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AtlasMapPainter extends CustomPainter {
  _AtlasMapPainter({
    required this.projection,
    required this.selectedIndex,
    required this.paper,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.divider,
  });

  final MapProjection projection;
  final int selectedIndex;
  final Color paper, ink, muted, accent, divider;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    // Atlas graticule.
    final grid = Paint()
      ..color = divider
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final x = size.width * i / 6;
      final y = size.height * i / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final offsets = [
      for (final point in projection.points)
        Offset(
          projection.project(point).x * size.width,
          projection.project(point).y * size.height,
        ),
    ];
    // Dashed route through the markers, in list order.
    if (offsets.length > 1) {
      final route = Paint()
        ..color = TripColors.brass
        ..strokeWidth = 1.5;
      for (var i = 0; i < offsets.length - 1; i++) {
        _dashedLine(canvas, offsets[i], offsets[i + 1], route);
      }
    }
    // Markers: numbered Atlas pins, selected one larger and red.
    for (var i = 0; i < offsets.length; i++) {
      final selected = i == selectedIndex;
      final radius = selected ? 17.0 : 13.0;
      canvas.drawCircle(
        offsets[i],
        radius,
        Paint()..color = selected ? accent : ink,
      );
      canvas.drawCircle(
        offsets[i],
        radius,
        Paint()
          ..color = paper
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: GoogleFonts.ibmPlexMono(
            fontSize: selected ? 14 : 12,
            fontWeight: FontWeight.w600,
            color: TripColors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        offsets[i] - Offset(label.width / 2, label.height / 2),
      );
    }
    _northArrow(canvas, size);
    _scaleBar(canvas, size);
  }

  void _dashedLine(Canvas canvas, Offset from, Offset to, Paint paint) {
    final total = (to - from).distance;
    if (total == 0) return;
    const dash = 7.0;
    const gap = 5.0;
    final direction = (to - from) / total;
    var travelled = 0.0;
    while (travelled < total) {
      final end = math.min(travelled + dash, total);
      canvas.drawLine(
        from + direction * travelled,
        from + direction * end,
        paint,
      );
      travelled = end + gap;
    }
  }

  void _northArrow(Canvas canvas, Size size) {
    final centre = Offset(size.width - 34, 38);
    canvas.drawCircle(
      centre,
      20,
      Paint()
        ..color = divider
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final needle = Path()
      ..moveTo(centre.dx, centre.dy - 15)
      ..lineTo(centre.dx + 5, centre.dy + 8)
      ..lineTo(centre.dx - 5, centre.dy + 8)
      ..close();
    canvas.drawPath(needle, Paint()..color = accent);
    final label = TextPainter(
      text: TextSpan(
        text: 'N',
        style: GoogleFonts.ibmPlexMono(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(centre.dx - label.width / 2, centre.dy + 22));
  }

  void _scaleBar(Canvas canvas, Size size) {
    final bar = projection.scaleBar;
    final width = bar.fraction * size.width;
    final y = size.height - 22;
    final paint = Paint()
      ..color = ink
      ..strokeWidth = 2;
    canvas.drawLine(Offset(16, y), Offset(16 + width, y), paint);
    canvas.drawLine(Offset(16, y - 5), Offset(16, y + 5), paint);
    canvas.drawLine(
      Offset(16 + width, y - 5),
      Offset(16 + width, y + 5),
      paint,
    );
    final text = bar.meters >= 1000
        ? '≈ ${bar.meters ~/ 1000} km'
        : '≈ ${bar.meters} m';
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: GoogleFonts.ibmPlexMono(fontSize: 11, color: muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(16, y - 22));
  }

  @override
  bool shouldRepaint(_AtlasMapPainter old) =>
      old.projection.points != projection.points ||
      old.selectedIndex != selectedIndex ||
      old.paper != paper ||
      old.ink != ink ||
      old.accent != accent;
}
