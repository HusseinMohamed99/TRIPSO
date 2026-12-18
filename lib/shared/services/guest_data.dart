import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Guest plans + wishlist, stored on device (Stage 1 trust work).
///
/// Before this, a guest who tapped save/add-to-plan either got bounced
/// to sign-in (pick_plan) or hit `userModel!` (sight details) — the
/// classic trust-loss moment. Now guests plan and save locally, see
/// their data in My Plans / Wishlist, and on sign-up/sign-in it merges
/// into the account without loss or duplicates ([GuestMerge]).
class GuestPlanEntry {
  const GuestPlanEntry({required this.day, required this.plan, this.startDate});

  /// Day subcollection index (1..7), same meaning as Firestore DayN.
  final int day;
  final PlanModel plan;
  final DateTime? startDate;

  String get key => '$day/${plan.planId}';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'day': day,
    'plan': plan.toFireStore(),
    if (startDate != null) 'startDate': startDate!.millisecondsSinceEpoch,
  };

  static GuestPlanEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final day = raw['day'];
    final planRaw = raw['plan'];
    if (day is! int || day < 1 || day > 7 || planRaw is! Map) return null;
    try {
      final plan = PlanModel.fromFireStore(Map<String, dynamic>.from(planRaw));
      if (plan.planId.isEmpty) return null;
      final start = raw['startDate'];
      return GuestPlanEntry(
        day: day,
        plan: plan,
        startDate: start is int
            ? DateTime.fromMillisecondsSinceEpoch(start)
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

class GuestDataStore {
  GuestDataStore._();

  static const String wishlistKey = 'tripso_guest_wishlist_v1';
  static const String plansKey = 'tripso_guest_plans_v1';
  static const String guestUid = 'guest';

  static List<WishListModel> get wishlist {
    try {
      final raw = CacheHelper.getData(key: wishlistKey) as String?;
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => WishListModel.fromFireStore(Map.from(e)))
          .where((e) => e.wishListId.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static List<GuestPlanEntry> get plans {
    try {
      final raw = CacheHelper.getData(key: plansKey) as String?;
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map(GuestPlanEntry.fromJson)
          .whereType<GuestPlanEntry>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  static bool get isEmpty => wishlist.isEmpty && plans.isEmpty;

  static Future<void> _saveWishlist(List<WishListModel> items) =>
      CacheHelper.saveData(
        key: wishlistKey,
        value: jsonEncode(items.map((e) => e.toFireStore()).toList()),
      );

  static Future<void> _savePlans(List<GuestPlanEntry> items) =>
      CacheHelper.saveData(
        key: plansKey,
        value: jsonEncode(items.map((e) => e.toJson()).toList()),
      );

  /// Adds or replaces by place id — never duplicates.
  static Future<void> addWishlist(WishListModel item) async {
    final items = wishlist
      ..removeWhere((e) => e.wishListId == item.wishListId)
      ..add(item);
    await _saveWishlist(items);
  }

  static Future<void> removeWishlist(String wishListId) async {
    await _saveWishlist(
      wishlist.where((e) => e.wishListId != wishListId).toList(),
    );
  }

  /// Adds or replaces by (day, place id) — never duplicates.
  static Future<void> addPlan(GuestPlanEntry entry) async {
    final items = plans
      ..removeWhere((e) => e.key == entry.key)
      ..add(entry);
    await _savePlans(items);
  }

  static Future<void> removePlan(String planId, int day) async {
    await _savePlans(plans.where((e) => e.key != '$day/$planId').toList());
  }

  static Future<void> setStartDate(DateTime date) async {
    final items = plans;
    final index = items.indexWhere((e) => e.day == 1);
    if (index < 0) return;
    final old = items[index];
    items[index] = GuestPlanEntry(
      day: old.day,
      plan: old.plan,
      startDate: date,
    );
    await _savePlans(items);
  }

  static Future<void> clear() async {
    await CacheHelper.removeData(key: wishlistKey);
    await CacheHelper.removeData(key: plansKey);
  }
}

/// Where merged guest data goes. Abstracted so merge rules are tested
/// without Firestore; production implementation below.
abstract class GuestAccountWriter {
  Future<Set<String>> existingWishlistIds(String uid);
  Future<Set<String>> existingPlanKeys(String uid);
  Future<void> writeWishlist(String uid, WishListModel item);
  Future<void> writePlan(String uid, GuestPlanEntry entry);
}

class GuestMergeResult {
  const GuestMergeResult({
    required this.wishlistMerged,
    required this.plansMerged,
    required this.skippedDuplicates,
  });

  final int wishlistMerged;
  final int plansMerged;
  final int skippedDuplicates;

  int get total => wishlistMerged + plansMerged;
}

class GuestMerge {
  GuestMerge._();

  /// Merges guest wishlist/plans into [uid]'s account.
  ///
  /// - Existing account entries win: a place already saved/planned in
  ///   the account is skipped, never overwritten or duplicated.
  /// - Local guest data is cleared only after every write succeeds;
  ///   on failure it stays on device for the next sign-in to retry.
  static Future<GuestMergeResult> mergeIntoAccount(
    String uid, {
    required GuestAccountWriter writer,
  }) async {
    final guestWishlist = GuestDataStore.wishlist;
    final guestPlans = GuestDataStore.plans;
    if (guestWishlist.isEmpty && guestPlans.isEmpty) {
      return const GuestMergeResult(
        wishlistMerged: 0,
        plansMerged: 0,
        skippedDuplicates: 0,
      );
    }
    final existingWishlist = await writer.existingWishlistIds(uid);
    final existingPlans = await writer.existingPlanKeys(uid);
    var wishlistMerged = 0;
    var plansMerged = 0;
    var skipped = 0;
    for (final item in guestWishlist) {
      if (existingWishlist.contains(item.wishListId)) {
        skipped++;
        continue;
      }
      await writer.writeWishlist(uid, item);
      wishlistMerged++;
    }
    for (final entry in guestPlans) {
      if (existingPlans.contains(entry.key)) {
        skipped++;
        continue;
      }
      await writer.writePlan(uid, entry);
      plansMerged++;
    }
    await GuestDataStore.clear();
    return GuestMergeResult(
      wishlistMerged: wishlistMerged,
      plansMerged: plansMerged,
      skippedDuplicates: skipped,
    );
  }
}

/// Firestore writer using the exact collections/document ids the app
/// already uses (`wishList/{uid}/yourWishList/{placeId}`,
/// `customizePlan/{uid}/DayN/{placeId}`), so merged data is
/// indistinguishable from data created while signed in.
class FirestoreGuestWriter implements GuestAccountWriter {
  FirestoreGuestWriter([FirebaseFirestore? store])
    : _store = store ?? FirebaseFirestore.instance;

  final FirebaseFirestore _store;

  @override
  Future<Set<String>> existingWishlistIds(String uid) async {
    final snap = await _store
        .collection('wishList')
        .doc(uid)
        .collection('yourWishList')
        .get();
    return snap.docs.map((d) => d.id).toSet();
  }

  @override
  Future<Set<String>> existingPlanKeys(String uid) async {
    final keys = <String>{};
    for (var day = 1; day <= 7; day++) {
      final snap = await _store
          .collection('customizePlan')
          .doc(uid)
          .collection('Day$day')
          .get();
      keys.addAll(snap.docs.map((d) => '$day/${d.id}'));
    }
    return keys;
  }

  @override
  Future<void> writeWishlist(String uid, WishListModel item) {
    final model = WishListModel(
      uId: uid,
      wishListCityID: item.wishListCityID,
      wishListName: item.wishListName,
      wishListHistory: item.wishListHistory,
      wishListTimeOfDay: item.wishListTimeOfDay,
      wishListImage: item.wishListImage,
      wishListLocation: item.wishListLocation,
      wishListTickets: item.wishListTickets,
      wishListId: item.wishListId,
      wishListIsPopular: item.wishListIsPopular,
      wishListAddress: item.wishListAddress,
      wishListRate: item.wishListRate,
      isWishList: item.isWishList,
    );
    return _store
        .collection('wishList')
        .doc(uid)
        .collection('yourWishList')
        .doc(item.wishListId)
        .set(model.toFireStore());
  }

  @override
  Future<void> writePlan(String uid, GuestPlanEntry entry) {
    final plan = entry.plan;
    final model = PlanModel(
      uId: uid,
      planCityID: plan.planCityID,
      planName: plan.planName,
      planHistory: plan.planHistory,
      planTimeOfDay: plan.planTimeOfDay,
      planImage: plan.planImage,
      planLocation: plan.planLocation,
      planTickets: plan.planTickets,
      planId: plan.planId,
      planIsPopular: plan.planIsPopular,
      planAddress: plan.planAddress,
      planRate: plan.planRate,
      planAdded: plan.planAdded,
      indexOfDays: plan.indexOfDays,
      dateTime: plan.dateTime,
    );
    final data = model.toFireStore();
    if (entry.startDate != null && entry.day == 1) {
      data['startDate'] = Timestamp.fromDate(entry.startDate!);
    }
    return _store
        .collection('customizePlan')
        .doc(uid)
        .collection('Day${entry.day}')
        .doc(plan.planId)
        .set(data);
  }
}
