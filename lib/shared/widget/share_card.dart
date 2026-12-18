import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vector_graphics/vector_graphics.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';

/// Content for one identity-led share image. Every field is real app
/// content supplied by the caller; the card never invents a rating,
/// price, or destination fact to fill space.
class ShareCardData {
  const ShareCardData({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.deepLink,
    this.imageUrl = '',
    this.meta = '',
    this.fileStem = 'tripso-share',
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Uri deepLink;
  final String imageUrl;
  final String meta;
  final String fileStem;

  String get shareText {
    final lines = <String>[
      title.trim(),
      if (subtitle.trim().isNotEmpty) subtitle.trim(),
      if (meta.trim().isNotEmpty) meta.trim(),
      deepLink.toString(),
    ];
    return lines.join('\n');
  }
}

/// «المسار» (The Route) share card, 4:5: navy/cobalt + coral pin,
/// appmark icon, heavy sans (no serif, no mono eyebrow).
class TripsoShareCard extends StatelessWidget {
  const TripsoShareCard({super.key, required this.data});

  final ShareCardData data;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: ColoredBox(
          color: const Color(0xFF0B1E3A),
          // Type and spacing scale with the card's real height so the
          // card never overflows at small capture/phone sizes (it used
          // to overflow 79px at the fidelity-capture size); at full
          // share size the scale caps at the preview sizes.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = (constraints.maxHeight / 437).clamp(0.45, 1.0);
              double scaled(double value) => value * scale;
              final compact = constraints.maxHeight < 300;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AtlasNetworkImage(
                          imageUrl: data.imageUrl,
                          fit: BoxFit.cover,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xFF0B1E3A)],
                              stops: [0.45, 1],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: scaled(20),
                          top: scaled(20),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SvgPicture(
                                const AssetBytesLoader(
                                  'assets/icons/appmark.svg',
                                ),
                                width: scaled(42),
                                height: scaled(42),
                              ),
                              SizedBox(width: scaled(10)),
                              Text(
                                'TRIPSO',
                                style: GoogleFonts.outfit(
                                  color: const Color(0xFFEDF3FF),
                                  fontSize: scaled(15),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 10,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        scaled(24),
                        scaled(2),
                        scaled(24),
                        scaled(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              data.eyebrow,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFFFFB020),
                                fontSize: scaled(11),
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                          SizedBox(height: scaled(8)),
                          Flexible(
                            child: Text(
                              data.title,
                              maxLines: compact ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFEDF3FF),
                                fontSize: scaled(30),
                                height: 1.05,
                              ),
                            ),
                          ),
                          SizedBox(height: scaled(10)),
                          Flexible(
                            child: Text(
                              data.subtitle,
                              maxLines: compact ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFF9FB4D8),
                                fontSize: scaled(14),
                                height: 1.35,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (data.meta.trim().isNotEmpty) ...[
                            Flexible(
                              child: Text(
                                data.meta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: const Color(0xFFEDF3FF),
                                  fontSize: scaled(12),
                                ),
                              ),
                            ),
                            SizedBox(height: scaled(10)),
                          ],
                          Row(
                            children: [
                              Icon(
                                Icons.link_rounded,
                                color: const Color(0xFFFF5A3C),
                                size: scaled(18),
                              ),
                              SizedBox(width: scaled(8)),
                              Expanded(
                                child: Text(
                                  ar ? 'افتحها في TRIPSO' : 'Open it in TRIPSO',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    color: const Color(0xFFEDF3FF),
                                    fontSize: scaled(14),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                'TRIPSO',
                                style: GoogleFonts.outfit(
                                  color: const Color(0xFF9FB4D8),
                                  fontSize: scaled(11),
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Shows the exact card first, then shares its rendered PNG plus the
/// deep link. A rendering failure falls back to the link text only.
Future<void> showTripsoShareCard(
  BuildContext context,
  ShareCardData data,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _ShareCardSheet(data: data),
  );
}

class _ShareCardSheet extends StatefulWidget {
  const _ShareCardSheet({required this.data});

  final ShareCardData data;

  @override
  State<_ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends State<_ShareCardSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final origin = shareOriginFor(context);
    try {
      // Let network imagery and fonts settle into the preview frame.
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('share card is not rendered');
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('share card encoding failed');
      final directory = await getTemporaryDirectory();
      final safeStem = widget.data.fileStem.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]+'),
        '-',
      );
      final file = File('${directory.path}/$safeStem.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      // iOS: single attachment + link inside text (shareText always
      // carries the deep link). iPad needs sharePositionOrigin.
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: widget.data.shareText,
          subject: widget.data.title,
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      await SharePlus.instance.share(
        ShareParams(
          text: widget.data.shareText,
          subject: widget.data.title,
          sharePositionOrigin: origin,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('share_card_title'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            RepaintBoundary(
              key: _boundaryKey,
              child: TripsoShareCard(data: widget.data),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _sharing ? null : _share,
              icon: _sharing
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.ios_share_rounded),
              label: Text(context.tr('share_card_action')),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anchor rect for the iPad share popover; harmless elsewhere.
Rect? shareOriginFor(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}
