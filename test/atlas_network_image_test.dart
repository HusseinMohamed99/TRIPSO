import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('image loading/error builders keep the frame, dark=$dark', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      // Exercise the exact builders supplied to CachedNetworkImage without
      // relying on a real host or a platform disk-cache plugin in a widget test.
      const image = AtlasNetworkImage(
        imageUrl: 'https://photos.example/image.jpg',
        width: 160,
        height: 90,
      );
      final cached = image.build(context) as CachedNetworkImage;
      expect(cached.imageUrl, image.imageUrl);
      expect(cached.width, 160);
      expect(cached.height, 90);
      expect(cached.fit, BoxFit.cover);
      expect(cached.fadeInDuration, Duration.zero);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
          home: SizedBox(
            width: 160,
            height: 90,
            child: cached.placeholder!(context, image.imageUrl),
          ),
        ),
      );
      expect(find.byType(Shimmer), findsOneWidget);
      final shimmer = tester.widget<Shimmer>(find.byType(Shimmer));
      final gradient = shimmer.gradient as LinearGradient;
      expect(
        gradient.colors,
        contains(dark ? TripColors.deepInk : TripColors.paperCream),
      );
      expect(
        gradient.colors,
        contains(dark ? TripColors.inkCard : TripColors.paperWhite),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
            cardColor: dark ? TripColors.inkCard : TripColors.paperWhite,
          ),
          home: SizedBox(
            width: 160,
            height: 90,
            child: cached.errorWidget!(
              context,
              image.imageUrl,
              StateError('404'),
            ),
          ),
        ),
      );
      expect(find.byType(CompassMark), findsOneWidget);
      expect(find.byType(Shimmer), findsNothing);
      expect(find.byIcon(Icons.broken_image), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'empty image has an honest compass fallback at small avatar sizes',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: AtlasNetworkImage(imageUrl: ' ', width: 16, height: 16),
          ),
        ),
      );
      expect(find.byType(AtlasImageFallback), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  for (final dark in [false, true]) {
    for (final small in [false, true]) {
      testWidgets(
        'all image states render without ScreenUtil, dark=$dark small=$small',
        (tester) async {
          final size = small ? 16.0 : 160.0;
          final provider = MemoryImage(
            File('assets/images/app_icon.png').readAsBytesSync(),
          );
          final theme = ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          late BuildContext context;
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Builder(
                builder: (value) {
                  context = value;
                  return const SizedBox();
                },
              ),
            ),
          );
          final cached =
              AtlasNetworkImage(
                    imageUrl: 'https://photos.example/image.jpg',
                    width: size,
                    height: size,
                  ).build(context)
                  as CachedNetworkImage;
          for (final state in ['loading', 'error', 'loaded']) {
            final child = switch (state) {
              'loading' => cached.placeholder!(context, cached.imageUrl),
              'error' => cached.errorWidget!(
                context,
                cached.imageUrl,
                StateError('404'),
              ),
              _ => cached.imageBuilder!(context, provider),
            };
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Center(
                  child: SizedBox(width: size, height: size, child: child),
                ),
              ),
            );
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 50));
            });
            await tester.pump();
            expect(tester.takeException(), isNull, reason: state);
            if (state == 'loaded') {
              expect(find.byType(Image), findsOneWidget);
              expect(tester.widget<Image>(find.byType(Image)).image, provider);
              expect(find.byType(Shimmer), findsNothing);
            }
          }
        },
      );
    }
  }
}
