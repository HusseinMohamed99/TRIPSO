import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:tripso/mobile/screens/plans/best_plan_details.dart';
import 'package:tripso/mobile/screens/plans/pick_plan.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/mobile/screens/profile/edit_profile.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';

class _Fonts implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in ['Outfit', 'DMSerifDisplay', 'IBMPlexMono'])
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ])
        'test-fonts/$family-$weight.ttf',
  ];
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

class _FakeNotifier extends TripsoNotifier {
  final reads = <String>[];
  void change(TripsoStates state) => publish(state);
  @override
  void getDataPlaceForBestPlan(String cId, String pId) {
    reads.add('$cId/$pId');
    publish(GetPlaceDataLoadingState());
  }
}

final _city = CityModel(
  name: 'Luxor',
  cId: 'luxor',
  image: '',
  history: '',
  country: 'Egypt',
  isPopular: true,
);
final _place = PlaceModel(
  name: 'Karnak Temple',
  pId: 'karnak',
  image: '',
  history: 'Temple history',
  location: 'Luxor',
  timeOfDay: [],
  tickets: '600 EGP',
  address: 'Luxor',
  rate: '4.8',
  isPopular: true,
);
Best _best(String id) => Best(
  name: 'Karnak Temple',
  pId: id,
  image: '',
  history: 'Temple history',
  location: 'Luxor',
  timeOfDay: [],
  tickets: '600 EGP',
  address: 'Luxor',
  rate: '4.8',
  isPopular: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    fonts.assetManifest = _Fonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          return key.startsWith('test-fonts/') ? ByteData(0) : null;
        });
  });
  tearDown(() {
    fonts.clearCache();
    fonts.assetManifest = null;
    GoogleFonts.config.allowRuntimeFetching = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  Future<void> pump(
    WidgetTester tester,
    _FakeNotifier tripso,
    Widget child, {
    Map<String, WidgetBuilder> routes = const {},
    Object? arguments,
    Size viewport = const Size(360, 690),
    bool dark = false,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Attach the notifier to its container before pumping, so its
    // publish() calls land in the tree below.
    final container = ProviderContainer(
      overrides: [tripsoProvider.overrideWith(() => tripso)],
    );
    container.read(tripsoProvider.notifier);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, _) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
            routes: routes,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              settings: RouteSettings(arguments: arguments),
              builder: (_) => child,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('custom picker works without a selected curated plan', (
    tester,
  ) async {
    final tripso = _FakeNotifier()
      ..cityModel = _city
      ..place = [_place];
    ScreenArgs? opened;
    await pump(
      tester,
      tripso,
      const PickPlans(),
      arguments: NumOf(numOfDays: 2, index: 1),
      routes: {
        SightDetailsScreen.routeName: (context) {
          opened = ModalRoute.of(context)!.settings.arguments as ScreenArgs;
          return const Scaffold(body: Text('Selected place'));
        },
      },
    );
    expect(tripso.bestPLanModel, isNull);
    expect(find.byType(GridPlans), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(GridPlans));
    await tester.pumpAndSettle();
    expect(opened!.placeModel, same(_place));
    expect(opened!.cityModel, same(_city));
    expect(opened!.bestPLanModel.pId, isEmpty);
    expect(tripso.reads, isEmpty);
  });

  testWidgets(
    'picker waits for the city and places instead of asserting null',
    (tester) async {
      final tripso = _FakeNotifier()..place = [_place];
      await pump(
        tester,
        tripso,
        const PickPlans(),
        arguments: NumOf(numOfDays: 2, index: 1),
      );
      expect(find.byType(GridPlans), findsNothing);
      expect(tester.takeException(), isNull);
      tripso.cityModel = _city;
      tripso.change(GetPlacesSuccessState());
      await tester.pump();
      expect(find.byType(GridPlans), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cold best-plan details waits for the requested place and handles retry',
    (tester) async {
      final tripso = _FakeNotifier();
      await pump(
        tester,
        tripso,
        const BestPlanDetailsScreen(cId: 'luxor', pId: 'karnak'),
      );
      tripso.change(GetPlaceDataLoadingState());
      await tester.pump();
      expect(find.text('Karnak Temple'), findsNothing);
      expect(tester.takeException(), isNull);
      tripso.change(GetPlaceDataErrorState('offline'));
      await tester.pump();
      expect(find.text('offline'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(tripso.reads, ['luxor/karnak']);
      tripso.best = _best('another-place');
      tripso.change(GetPlaceDataSuccessState());
      await tester.pump();
      expect(find.text('Karnak Temple'), findsNothing);
      tripso.best = _best('karnak');
      tripso.change(GetPlaceDataSuccessState());
      await tester.pump();
      expect(find.text('Karnak Temple'), findsWidgets);
      expect(find.text('Temple history'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final count in [0, 2, 7, 8]) {
    testWidgets(
      'best-plan hours renders only available weekdays ($count entries)',
      (tester) async {
        final hours = List.generate(count, (i) => 'Hours $i');
        final tripso = _FakeNotifier()
          ..best = (_best('karnak')..timeOfDay = hours);
        await pump(
          tester,
          tripso,
          const BestPlanDetailsScreen(cId: 'luxor', pId: 'karnak'),
        );
        await tester.ensureVisible(find.byType(ExpansionTile));
        await tester.tap(find.text('Open'));
        await tester.pump(const Duration(milliseconds: 400));
        for (var i = 0; i < count && i < 7; i++) {
          expect(find.text('Hours $i'), findsOneWidget);
        }
        expect(find.text('Hours 7'), findsNothing);
        expect(
          find.text('Opening hours unavailable.'),
          count == 0 ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final viewport in [
    const Size(360, 690),
    const Size(390, 844),
    const Size(402, 874),
  ]) {
    for (final dark in [false, true]) {
      testWidgets(
        'picker short hours opens only the provided weekdays ($viewport, dark=$dark)',
        (tester) async {
          final place = PlaceModel.fromFireStore(_place.toFireStore())
            ..timeOfDay = ['Closed', '09:00–17:00'];
          final tripso = _FakeNotifier()
            ..cityModel = _city
            ..place = [place];
          await pump(
            tester,
            tripso,
            const PickPlans(),
            arguments: NumOf(numOfDays: 2, index: 1),
            viewport: viewport,
            dark: dark,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.byIcon(Icons.watch_later_outlined));
          await tester.tap(find.byIcon(Icons.watch_later_outlined));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Saturday:'), findsOneWidget);
          expect(find.text('Sunday:'), findsOneWidget);
          expect(find.text('Monday:'), findsNothing);
          expect(find.text('09:00–17:00'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'native-style sign-in editing notifies fields without scheduling during build',
    (tester) async {
      final tripso = _FakeNotifier();
      await pump(tester, tripso, const SignInScreen());
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(fields.at(i));
        await tester.enterText(
          fields.at(i),
          i == 0 ? 'test@example.com' : 'Test input only',
        );
        await tester.pump();
        final error = tester.takeException();
        expect(
          error?.toString().contains('Build scheduled during frame') ?? false,
          isFalse,
        );
        expect(error, isNull);
      }
    },
  );

  testWidgets(
    'guest edit profile shows local preview and sign in without waiting for a user',
    (tester) async {
      await pump(tester, _FakeNotifier(), EditProfile());
      expect(find.text('Preview photo'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'profile rebuild preserves attached field edits without build-time notifications',
    (tester) async {
      final tripso = _FakeNotifier()
        ..userModel = UserModel(
          firstName: 'Test',
          lastName: 'Traveller',
          email: 'test@example.com',
          phone: '',
          address: '',
          image: '',
          uId: 'test-user',
        );
      final rebuild = ValueNotifier<int>(0);
      addTearDown(rebuild.dispose);
      await pump(
        tester,
        tripso,
        ValueListenableBuilder<int>(
          valueListenable: rebuild,
          builder: (_, _, _) => EditProfile(),
        ),
      );
      final field = find.byType(TextFormField).first;
      await tester.enterText(field, 'Edited name');
      rebuild.value++;
      await tester.pump();
      expect(
        tester.widget<TextFormField>(field).controller!.text,
        'Edited name',
      );
      expect(tester.takeException(), isNull);
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(5));
      for (var i = 0; i < 5; i++) {
        await tester.ensureVisible(fields.at(i));
        await tester.enterText(fields.at(i), 'Edited field $i');
        await tester.pump();
        rebuild.value++;
        await tester.pump();
        expect(
          tester.widget<TextFormField>(fields.at(i)).controller!.text,
          'Edited field $i',
        );
        final error = tester.takeException();
        expect(
          error?.toString().contains('Build scheduled during frame') ?? false,
          isFalse,
        );
        expect(error, isNull);
      }
    },
  );
}
