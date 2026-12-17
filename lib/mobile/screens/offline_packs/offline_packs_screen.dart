import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/offline_pack.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

String offlinePackStateLabel(BuildContext context, OfflinePack pack) {
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  switch (pack.state) {
    case OfflinePackState.complete:
      return ar ? 'مكتملة' : 'Complete';
    case OfflinePackState.partial:
      return ar
          ? 'جزئية — بعض الصور لم تُنزَّل'
          : 'Partial — some images missing';
    case OfflinePackState.dataOnly:
      return ar ? 'بيانات فقط (توفير البيانات)' : 'Data only (data saver)';
  }
}

String offlinePackSummary(BuildContext context, OfflinePack pack) {
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final date =
      '${pack.downloadedAt.year}-${pack.downloadedAt.month.toString().padLeft(2, '0')}-${pack.downloadedAt.day.toString().padLeft(2, '0')}';
  final size = OfflinePackPlanner.formatBytes(pack.totalBytes);
  if (ar) {
    return '${pack.placeCount} مكان · الصور ${pack.imagesDownloaded}/${pack.imagesTotal} · $size · نُزّلت $date';
  }
  return '${pack.placeCount} places · images ${pack.imagesDownloaded}/${pack.imagesTotal} · $size · downloaded $date';
}

/// Download / update / delete card for one city, shown on city details.
/// Sizes and counts are the real stored values from the pack registry.
class OfflinePackCard extends StatefulWidget {
  const OfflinePackCard({super.key, required this.city, required this.places});

  final CityModel city;

  /// Places currently loaded for this city (empty = not loaded yet).
  final List<PlaceModel> places;

  @override
  State<OfflinePackCard> createState() => _OfflinePackCardState();
}

class _OfflinePackCardState extends State<OfflinePackCard> {
  bool _busy = false;
  String? _error;

  OfflinePack? get _pack => OfflinePackStore.packFor(widget.city.cId);

  Future<void> _download() async {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await OfflinePackDownloader().download(
        widget.city,
        widget.places,
        dataSaver: OfflinePackStore.dataSaver,
      );
    } catch (_) {
      _error = ar
          ? 'تعذّر التنزيل. حاول مرة أخرى وأنت متصل.'
          : 'Download failed. Try again while connected.';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    setState(() => _busy = true);
    await OfflinePackDownloader().deletePack(widget.city.cId);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    final pack = _pack;
    final imageCount = OfflinePackPlanner.imageUrls(
      widget.city,
      widget.places,
    ).length;
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.download_for_offline_outlined,
                color: theme.colorScheme.primary,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  context.tr('offline_pack'),
                  style: GoogleFonts.dmSerifDisplay(fontSize: 20.sp),
                ),
              ),
              if (pack != null) MonoData(offlinePackStateLabel(context, pack)),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            pack != null
                ? offlinePackSummary(context, pack)
                : widget.places.isEmpty
                ? (ar
                      ? 'افتح أماكن المدينة أولًا، ثم نزّل الحزمة للقراءة دون اتصال.'
                      : 'Load this city\'s places first, then download the pack to read offline.')
                : (ar
                      ? '${widget.places.length} مكان · $imageCount صورة ستُحفظ على الجهاز.'
                      : '${widget.places.length} places · $imageCount images will be stored on this device.'),
            style: GoogleFonts.outfit(
              fontSize: 14.sp,
              height: 1.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_error != null) ...[
            SizedBox(height: 8.h),
            Text(
              _error!,
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                color: theme.colorScheme.error,
              ),
            ),
          ],
          SizedBox(height: 8.h),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('data_saver'),
                        style: GoogleFonts.outfit(fontSize: 15.sp),
                      ),
                      Text(
                        ar
                            ? 'تنزيل البيانات فقط دون الصور'
                            : 'Download data only, skip images',
                        style: GoogleFonts.outfit(fontSize: 13.sp),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: OfflinePackStore.dataSaver,
                  onChanged: _busy
                      ? null
                      : (value) async {
                          await OfflinePackStore.setDataSaver(value);
                          if (mounted) setState(() {});
                        },
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: _busy || widget.places.isEmpty ? null : _download,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined),
                  label: Text(
                    pack == null
                        ? context.tr('download_pack')
                        : context.tr('update_pack'),
                  ),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                ),
                if (pack != null) ...[
                  SizedBox(width: 10.w),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(context.tr('delete_pack')),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// All downloaded packs with real total size and per-pack delete.
class OfflinePacksScreen extends StatefulWidget {
  const OfflinePacksScreen({super.key});
  static const routeName = 'OfflinePacksScreen';

  @override
  State<OfflinePacksScreen> createState() => _OfflinePacksScreenState();
}

class _OfflinePacksScreenState extends State<OfflinePacksScreen> {
  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final packs = OfflinePackStore.packs;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('offline_packs'))),
      body: packs.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(24.r),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CompassMark(size: 72),
                    SizedBox(height: 16.h),
                    Text(
                      ar
                          ? 'لا توجد حزم منزّلة بعد. افتح أي مدينة ونزّل حزمتها للقراءة دون اتصال.'
                          : 'No packs downloaded yet. Open any city and download its pack to read offline.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(fontSize: 15.sp, height: 1.5),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: EdgeInsets.all(20.r),
              children: [
                Text(
                  ar
                      ? 'الحجم الكلي على الجهاز: ${OfflinePackPlanner.formatBytes(OfflinePackStore.totalBytes)}'
                      : 'Total on this device: ${OfflinePackPlanner.formatBytes(OfflinePackStore.totalBytes)}',
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 16.h),
                for (final pack in packs) ...[
                  TicketCard(
                    route: MonoData(offlinePackStateLabel(context, pack)),
                    title: Text(pack.cityName),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(offlinePackSummary(context, pack)),
                        SizedBox(height: 8.h),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await OfflinePackDownloader().deletePack(
                              pack.cityId,
                            );
                            if (mounted) setState(() {});
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: Text(context.tr('delete_pack')),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
              ],
            ),
    );
  }
}
