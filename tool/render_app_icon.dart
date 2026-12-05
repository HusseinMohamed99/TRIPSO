// Reproduce the icon and native launch marks using Flutter's Canvas renderer:
//   flutter test tool/render_app_icon.dart
// flutter_test is supplied by the Flutter SDK; no third-party renderer is used.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/styles/colors.dart';

/// Canvas geometry of CompassMark, with heavier icon rings for small sizes.
/// Native splash marks keep the shared widget's one-pixel rings.
void paintCompassMark(Canvas canvas, double size, {bool icon = false}) {
  final center = Offset(size / 2, size / 2);
  final unit = size / 100;
  final ink = icon ? TripColors.mapInk : TripColors.paperText;
  final ring = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = icon ? 2.2 * unit : 1;
  if (icon) {
    // Paper face makes the ink ring and eight needles legible at launcher size.
    canvas.drawCircle(center, 47 * unit, Paint()..color = TripColors.paperText);
  }
  canvas.drawCircle(center, 46 * unit, ring);
  canvas.drawCircle(center, 34 * unit, ring);
  for (var i = 0; i < 8; i++) {
    final angle = -math.pi / 2 + i * math.pi / 4;
    final radius = (i.isEven ? 42 : 34) * unit;
    final direction = Offset(math.cos(angle), math.sin(angle));
    final perpendicular = Offset(-direction.dy, direction.dx);
    final halfWidth = (icon ? 7 : 6) * unit;
    final tip = center + direction * radius;
    final left = center + perpendicular * halfWidth;
    final right = center - perpendicular * halfWidth;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close(),
      Paint()..color = i < 2 ? TripColors.darkAirmailRed : ink,
    );
  }
  canvas.drawCircle(
    center,
    6 * unit,
    Paint()..color = icon ? TripColors.paperText : TripColors.deepInk,
  );
  canvas.drawCircle(center, 6 * unit, ring);
}

Future<void> writePng(
  String path,
  int pixels,
  void Function(Canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(pixels, pixels);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(
    bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
  image.dispose();
  picture.dispose();
  // Paths and dimensions only; no credentials or network calls.
  stdout.writeln('$path: ${pixels}x$pixels');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('render Atlas Journal app icon and native launch marks', () async {
    await writePng('assets/images/app_icon.png', 1024, (canvas) {
      // Opaque bleed: iOS and Android apply their native rounded launcher mask.
      canvas.drawColor(TripColors.deepInk, BlendMode.src);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(32, 32, 960, 960),
          const Radius.circular(210),
        ),
        Paint()..color = TripColors.deepInk,
      );
      canvas.save();
      canvas.translate(152, 152);
      paintCompassMark(canvas, 720, icon: true);
      canvas.restore();
    });
    for (var scale = 1; scale <= 3; scale++) {
      final suffix = scale == 1 ? '' : '@${scale}x';
      await writePng(
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage$suffix.png',
        132 * scale,
        (canvas) {
          canvas.drawColor(TripColors.deepInk, BlendMode.src);
          canvas.scale(scale.toDouble());
          paintCompassMark(canvas, 132);
        },
      );
    }
    for (final entry in <String, double>{
      'ldpi': 0.75,
      'mdpi': 1,
      'hdpi': 1.5,
      'xhdpi': 2,
      'xxhdpi': 3,
      'xxxhdpi': 4,
    }.entries) {
      await writePng(
        'android/app/src/main/res/drawable-${entry.key}/splash.png',
        (132 * entry.value).round(),
        (canvas) {
          canvas.scale(entry.value);
          paintCompassMark(canvas, 132);
        },
      );
    }
  });
}
