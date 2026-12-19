import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// The 45 original colorful duotone icons (DESIGN.md §7), exported from
/// the approved preview as literal-color SVGs and compiled at build
/// time by vector_graphics_compiler. No icon font, no runtime tinting
/// except the bottom-nav inactive desaturation.
enum TripsoIconName {
  appmark,
  pin,
  compass,
  route,
  search,
  heart,
  user,
  near,
  map,
  landmark,
  wave,
  food,
  lens,
  ticket,
  suitcase,
  passport,
  journal,
  station,
  sun,
  moon,
  bell,
  share,
  download,
  cloud,
  mail,
  lock,
  key,
  shield,
  users,
  wallet,
  globe,
  cal,
  clock,
  gear,
  edit,
  refresh,
  listen,
  trash,
  alert,
  wifiOff,
  check,
  x,
  plus,
  chevL,
  chevR,
}

extension TripsoIconNameAsset on TripsoIconName {
  String get assetPath {
    final file = switch (this) {
      TripsoIconName.wifiOff => 'wifi_off',
      TripsoIconName.chevL => 'chev_l',
      TripsoIconName.chevR => 'chev_r',
      _ => name,
    };
    return 'assets/icons/$file.svg';
  }
}

class TripsoIcon extends StatelessWidget {
  const TripsoIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.desaturated = false,
    this.semanticLabel,
    this.color,
  });

  final TripsoIconName icon;
  final double size;

  /// Bottom-nav inactive state: same icon, softer (never a grey glyph).
  final bool desaturated;
  final String? semanticLabel;

  /// Optional tint for monochrome glyphs (chevrons use currentColor,
  /// which renders black and vanishes on dark surfaces). Duotone
  /// icons keep their literal colors when this is null.
  final Color? color;

  // Saturation ~0.25 + slight opacity, identity colors still readable.
  static const List<double> _desaturateMatrix = <double>[
    0.45, 0.45, 0.10, 0, 0, //
    0.45, 0.45, 0.10, 0, 0, //
    0.45, 0.45, 0.10, 0, 0, //
    0, 0, 0, 0.72, 0, //
  ];

  @override
  Widget build(BuildContext context) {
    // Chevrons are currentColor glyphs: untinted they render black and
    // vanish on dark surfaces (profile rows, final trial). Default
    // them to a theme color; callers on colored surfaces pass their
    // own tint explicitly.
    final effectiveColor =
        color ??
        (icon == TripsoIconName.chevL || icon == TripsoIconName.chevR
            ? Theme.of(context).colorScheme.onSurfaceVariant
            : null);
    Widget child = SizedBox.square(
      dimension: size,
      child: VectorGraphic(
        loader: AssetBytesLoader(icon.assetPath),
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: effectiveColor == null
            ? null
            : ColorFilter.mode(effectiveColor, BlendMode.srcIn),
      ),
    );
    if (desaturated) {
      child = ColorFiltered(
        colorFilter: const ColorFilter.matrix(_desaturateMatrix),
        child: child,
      );
    }
    if (semanticLabel != null) {
      child = Semantics(label: semanticLabel, image: true, child: child);
    }
    return child;
  }
}
