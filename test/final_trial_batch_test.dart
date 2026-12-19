import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/backup_service.dart';
import 'package:tripso/shared/services/guest_data.dart';
import 'package:tripso/shared/services/shared_plan_service.dart';

/// Final-trial batch regressions (2026-12-19): every defect from the
/// collect-all Mac report, fixed in one PR.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await CacheHelper.init();
  });

  test('restored guest wishlist shows on cold launch (all cities)', () async {
    await GuestDataStore.addWishlist(
      WishListModel(
        uId: 'guest',
        wishListCityID: 'Aswan',
        wishListCityName: 'Aswan',
        wishListCityNameAr: 'أسوان',
        wishListName: 'Abu Simbel Temples',
        wishListHistory: 'history',
        wishListTimeOfDay: const [],
        wishListImage: '',
        wishListLocation: 'https://maps.google.com/?q=Abu+Simbel',
        wishListTickets: '',
        wishListId: 'abu-simbel',
        wishListIsPopular: true,
        wishListAddress: 'Aswan',
        wishListRate: '',
      ),
    );
    final backup = await BackupService.instance.createBackup();
    await GuestDataStore.clear();
    expect(GuestDataStore.wishlist, isEmpty);

    await BackupService.instance.restore(TripsoBackup.decode(backup.encode()));

    // Cold launch: a fresh notifier, wishlist tab loads with no city
    // filter — the restored other-city save must be visible.
    final container = ProviderContainer(
      overrides: [
        tripsoProvider.overrideWith(
          () => TripsoNotifier(authenticatedUid: () => null),
        ),
      ],
    );
    addTearDown(container.dispose);
    final tripso = container.read(tripsoProvider.notifier);
    tripso.getWishListData(null, null);
    await Future<void>.delayed(Duration.zero);
    expect(tripso.wishList.map((e) => e.wishListId), ['abu-simbel']);

    // The tab switch itself must not re-filter by the loaded city.
    final cubit = File('lib/shared/cubit/tripsoCubit/tripso_cubit.dart')
        .readAsStringSync();
    expect(cubit, contains('getWishListData(null, userId)'));
    expect(cubit, isNot(contains('getWishListData(cId, userId)')));
  });

  test('seasonal switching never disables MainActivity or launched alias', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:name=".MainActivityDefault"'));
    // Launcher filter lives on aliases, not on MainActivity itself.
    final activity = manifest.substring(
      manifest.indexOf('android:name=".MainActivity"'),
      manifest.indexOf('android:name=".MainActivityDefault"'),
    );
    expect(activity, isNot(contains('android.intent.category.LAUNCHER')));

    final kotlin = File(
      'android/app/src/main/kotlin/com/hsmsoftware/tripso/MainActivity.kt',
    ).readAsStringSync();
    expect(kotlin, contains('".MainActivityDefault"'));
    expect(kotlin, contains('componentName.className'));
    expect(
      kotlin,
      isNot(contains('variant.isEmpty()')),
      reason: 'old logic disabled MainActivity for seasonal variants',
    );
  });

  test('opening hours are bidi-isolated and copy direction follows script', () {
    expect(
      bidiIsolateHours('6:00 AM - 5:00 PM'),
      '\u20666:00 AM - 5:00 PM\u2069',
    );
    expect(copyDirection('Built in 1279 BC.'), TextDirection.ltr);
    expect(copyDirection('بُني عام 1279 ق.م.'), TextDirection.rtl);
  });

  test('shared plans service is safe without a Firebase app', () {
    final service = SharedPlanService();
    expect(service.isSignedIn, isFalse);
    expect(service.currentUid, isNull);
  });

  test('cluster label scales down instead of truncating', () {
    final source = File('lib/shared/widget/location_map_card.dart')
        .readAsStringSync();
    final cluster = source.substring(source.indexOf('class _ClusterPin'));
    expect(cluster, contains('FittedBox'));
    expect(cluster, contains('softWrap: false'));
    expect(source, isNot(contains("pin.initial.isEmpty ? '؟'")));
  });
}
