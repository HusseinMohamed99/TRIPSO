import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/guest_data.dart';

WishListModel _wish(String id) => WishListModel(
  uId: GuestDataStore.guestUid,
  wishListCityID: 'Cairo',
  wishListName: 'Place $id',
  wishListHistory: 'History',
  wishListTimeOfDay: const [],
  wishListImage: '',
  wishListLocation: 'Cairo',
  wishListTickets: '',
  wishListId: id,
  wishListIsPopular: false,
  wishListAddress: '',
  wishListRate: '',
);

PlanModel _plan(String id) => PlanModel(
  uId: GuestDataStore.guestUid,
  planCityID: 'Cairo',
  planName: 'Place $id',
  planHistory: 'History',
  planTimeOfDay: const [],
  planImage: '',
  planLocation: 'Cairo',
  planTickets: '',
  planId: id,
  planIsPopular: false,
  planAddress: '',
  planRate: '',
  indexOfDays: 1,
  dateTime: DateTime(2026, 12, 18),
);

class FakeWriter implements GuestAccountWriter {
  FakeWriter({Set<String>? wishlist, Set<String>? plans, this.fail = false})
    : wishlistIds = wishlist ?? <String>{},
      planKeys = plans ?? <String>{};

  final Set<String> wishlistIds;
  final Set<String> planKeys;
  final bool fail;
  final List<String> written = [];

  @override
  Future<Set<String>> existingWishlistIds(String uid) async => wishlistIds;

  @override
  Future<Set<String>> existingPlanKeys(String uid) async => planKeys;

  @override
  Future<void> writeWishlist(String uid, WishListModel item) async {
    if (fail) throw StateError('offline');
    written.add('wish/${item.wishListId}');
    wishlistIds.add(item.wishListId);
  }

  @override
  Future<void> writePlan(String uid, GuestPlanEntry entry) async {
    if (fail) throw StateError('offline');
    written.add('plan/${entry.key}');
    planKeys.add(entry.key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await CacheHelper.init();
  });

  test('خططت كضيف وعملت حساب لقيت خطتي ومحفوظاتي', () async {
    await GuestDataStore.addWishlist(_wish('p1'));
    await GuestDataStore.addPlan(
      GuestPlanEntry(
        day: 1,
        plan: _plan('p1'),
        startDate: DateTime(2026, 12, 25),
      ),
    );
    await GuestDataStore.addPlan(GuestPlanEntry(day: 2, plan: _plan('p2')));

    final writer = FakeWriter();
    final result = await GuestMerge.mergeIntoAccount('uid-1', writer: writer);

    expect(result.wishlistMerged, 1);
    expect(result.plansMerged, 2);
    expect(writer.written, containsAll(['wish/p1', 'plan/1/p1', 'plan/2/p2']));
    expect(GuestDataStore.isEmpty, isTrue);
  });

  test('no duplicates: account entries win, guest copies skipped', () async {
    await GuestDataStore.addWishlist(_wish('p1'));
    await GuestDataStore.addWishlist(_wish('p2'));
    await GuestDataStore.addPlan(GuestPlanEntry(day: 1, plan: _plan('p1')));

    final writer = FakeWriter(wishlist: {'p1'}, plans: {'1/p1'});
    final result = await GuestMerge.mergeIntoAccount('uid-1', writer: writer);

    expect(result.wishlistMerged, 1); // only p2
    expect(result.plansMerged, 0);
    expect(result.skippedDuplicates, 2);
    expect(writer.written, ['wish/p2']);
  });

  test('guest store itself never duplicates', () async {
    await GuestDataStore.addWishlist(_wish('p1'));
    await GuestDataStore.addWishlist(_wish('p1'));
    await GuestDataStore.addPlan(GuestPlanEntry(day: 1, plan: _plan('p1')));
    await GuestDataStore.addPlan(GuestPlanEntry(day: 1, plan: _plan('p1')));
    expect(GuestDataStore.wishlist.length, 1);
    expect(GuestDataStore.plans.length, 1);
  });

  test('merge failure keeps guest data for next sign-in', () async {
    await GuestDataStore.addWishlist(_wish('p1'));
    await expectLater(
      GuestMerge.mergeIntoAccount('uid-1', writer: FakeWriter(fail: true)),
      throwsStateError,
    );
    expect(GuestDataStore.wishlist.length, 1);
  });

  test('empty guest data merges as a no-op', () async {
    final result = await GuestMerge.mergeIntoAccount(
      'uid-1',
      writer: FakeWriter(),
    );
    expect(result.total, 0);
  });

  test('guest plan start date round-trips through storage', () async {
    await GuestDataStore.addPlan(
      GuestPlanEntry(
        day: 1,
        plan: _plan('p1'),
        startDate: DateTime(2026, 12, 25),
      ),
    );
    expect(GuestDataStore.plans.single.startDate, DateTime(2026, 12, 25));
    await GuestDataStore.setStartDate(DateTime(2027, 1, 2));
    expect(GuestDataStore.plans.single.startDate, DateTime(2027, 1, 2));
  });
}
