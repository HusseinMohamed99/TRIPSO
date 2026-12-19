import 'package:tripso/shared/localization/app_locale.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import 'dart:async';
import 'dart:io';

import 'package:tripso/shared/services/offline_pack.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

/// One loading/error treatment without changing the caller's frame or clipping.
class AtlasNetworkImage extends StatelessWidget {
  const AtlasNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    // Downloaded offline-pack images render from disk, no connection needed.
    final localPath = OfflinePackStore.localImagePath(imageUrl);
    if (localPath != null) {
      return Image.file(
        File(localPath),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => const AtlasImageFallback(),
      );
    }
    final uri = Uri.tryParse(imageUrl.trim());
    if (imageUrl.trim().isEmpty || uri == null || uri.scheme != 'https') {
      return SizedBox(
        width: width,
        height: height,
        child: const AtlasImageFallback(),
      );
    }
    return CachedNetworkImage(
      imageUrl: imageUrl.trim(),
      width: width,
      height: height,
      fit: fit,
      imageBuilder: (_, provider) =>
          Image(image: provider, width: width, height: height, fit: fit),
      memCacheWidth: 1280,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (_, url) => const AtlasImagePlaceholder(),
      errorWidget: (_, url, error) => const AtlasImageFallback(),
    );
  }
}

/// Loading shimmer with a hard stop: a photo that never arrives
/// (dead host, stalled connection) must not shimmer forever — after
/// [timeout] it gives up to the honest compass fallback. If the image
/// does arrive, CachedNetworkImage replaces this placeholder anyway.
class AtlasImagePlaceholder extends StatefulWidget {
  const AtlasImagePlaceholder({
    super.key,
    this.timeout = const Duration(seconds: 15),
  });

  final Duration timeout;

  @override
  State<AtlasImagePlaceholder> createState() => _AtlasImagePlaceholderState();
}

class _AtlasImagePlaceholderState extends State<AtlasImagePlaceholder> {
  Timer? _timer;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.timeout, () {
      if (mounted) setState(() => _timedOut = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_timedOut) return const AtlasImageFallback();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: context.tr('img_loading'),
      child: Shimmer.fromColors(
        enabled: !MediaQuery.disableAnimationsOf(context),
        baseColor: dark ? TripColors.deepInk : TripColors.paperCream,
        highlightColor: dark ? TripColors.inkCard : TripColors.paperWhite,
        child: const ColoredBox(
          color: TripColors.paperWhite,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: CompassMark(size: 48, scaleWithScreen: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AtlasImageFallback extends StatelessWidget {
  const AtlasImageFallback({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('img_missing'),
    child: ColoredBox(
      color: Theme.of(context).cardColor,
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CompassMark(size: 48, scaleWithScreen: false),
          ),
        ),
      ),
    ),
  );
}
