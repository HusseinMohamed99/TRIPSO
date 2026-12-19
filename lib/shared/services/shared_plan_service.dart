import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tripso/model/shared_plan_model.dart';

/// Firestore access for shared plans (`sharedPlans/{planId}`).
///
/// Permission checks here mirror `firestore.rules` so the UI fails fast with
/// a readable error instead of a raw permission-denied; the rules remain the
/// real gate. Every write stamps `updatedAt` and keeps the denormalized
/// `memberUids` / `invitedEmailList` arrays in sync with their maps, because
/// the "shared with me" and "my invites" queries run on those arrays.
class SharedPlanService {
  SharedPlanService({this._firestore, User? Function()? user})
    : _user =
          user ??
          (() =>
              Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser);

  final FirebaseFirestore? _firestore;
  final User? Function() _user;

  static const String collectionName = 'sharedPlans';

  FirebaseFirestore get _store => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _plans =>
      _store.collection(collectionName);

  String? get currentUid => _user()?.uid;

  String? get currentEmail {
    final email = _user()?.email;
    if (email == null || email.trim().isEmpty) return null;
    return normalizeEmail(email);
  }

  bool get isSignedIn => currentUid != null;

  int _nowMs() => DateTime.now().millisecondsSinceEpoch;

  String _requireUid() {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Sign in to use shared plans.');
    }
    return uid;
  }

  /// Plans the signed-in user is a member of (owned or shared with them).
  Stream<List<SharedPlan>> watchMyPlans() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);
    return _plans
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map(_sortedPlans);
  }

  /// Pending email invites addressed to the signed-in user's email.
  Stream<List<SharedPlan>> watchMyInvites() {
    final email = currentEmail;
    if (email == null) return Stream.value(const []);
    return _plans
        .where('invitedEmailList', arrayContains: email)
        .snapshots()
        .map(_sortedPlans);
  }

  Stream<SharedPlan?> watchPlan(String planId) {
    return _plans.doc(planId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return SharedPlan.fromFirestore(snapshot.id, data);
    });
  }

  List<SharedPlan> _sortedPlans(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final plans = snapshot.docs
        .map((doc) => SharedPlan.fromFirestore(doc.id, doc.data()))
        .toList();
    plans.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return plans;
  }

  /// Creates a shared plan owned by the signed-in user. Companions are
  /// invited afterwards from the plan page (or pass [initialStops]).
  Future<String> createPlan({
    required String title,
    String cityId = '',
    List<SharedPlanStop> initialStops = const [],
  }) async {
    final uid = _requireUid();
    final trimmed = title.trim();
    if (trimmed.isEmpty) throw ArgumentError('A plan title is required.');
    final now = _nowMs();
    final email = currentEmail ?? '';
    final plan = SharedPlan(
      id: '',
      title: trimmed,
      cityId: cityId,
      ownerUid: uid,
      ownerEmail: email,
      members: {uid: SharedPlanRole.owner},
      memberEmails: email.isEmpty ? const {} : {uid: email},
      stops: initialStops,
      createdAtMs: now,
      updatedAtMs: now,
    );
    final ref = await _plans.add(plan.toFirestore());
    return ref.id;
  }

  /// Owner-only: invite a companion by email (pending invite) or by uid
  /// (member immediately). [role] must be editor or viewer.
  Future<void> inviteCompanion(
    SharedPlan plan, {
    required String identifier,
    required SharedPlanRole role,
  }) async {
    final uid = _requireUid();
    if (!plan.isOwner(uid)) {
      throw StateError('Only the plan owner can invite companions.');
    }
    if (role == SharedPlanRole.owner) {
      throw ArgumentError('Companions join as editor or viewer, not owner.');
    }
    final classified = classifyInviteIdentifier(identifier);
    switch (classified.kind) {
      case InviteKind.invalid:
        throw ArgumentError('Enter a valid email or user id.');
      case InviteKind.email:
        final email = classified.value;
        if (email == plan.ownerEmail || email == currentEmail) {
          throw ArgumentError('You already own this plan.');
        }
        if (plan.memberEmails.values.contains(email)) {
          throw ArgumentError('That companion is already a member.');
        }
        final invites = {...plan.invites, email: role};
        await _update(plan.id, {
          'invites': {for (final e in invites.entries) e.key: e.value.wire},
          'invitedEmailList': invites.keys.toList(),
        });
      case InviteKind.uid:
        final memberUid = classified.value;
        if (memberUid == plan.ownerUid) {
          throw ArgumentError('You already own this plan.');
        }
        final members = {...plan.members, memberUid: role};
        await _update(plan.id, {
          'members': {for (final e in members.entries) e.key: e.value.wire},
          'memberUids': members.keys.toList(),
        });
    }
  }

  /// Invitee accepts a pending email invite and becomes a member with the
  /// invited role. Rules allow exactly this self-claim and nothing more.
  Future<void> acceptInvite(SharedPlan plan) async {
    final uid = _requireUid();
    final email = currentEmail;
    final role = plan.inviteRoleFor(email);
    if (email == null || role == null) {
      throw StateError('No pending invite for your email on this plan.');
    }
    final members = {...plan.members, uid: role};
    final invites = {...plan.invites}..remove(email);
    await _update(plan.id, {
      'members': {for (final e in members.entries) e.key: e.value.wire},
      'memberUids': members.keys.toList(),
      'memberEmails': {...plan.memberEmails, uid: email},
      'invites': {for (final e in invites.entries) e.key: e.value.wire},
      'invitedEmailList': invites.keys.toList(),
    });
  }

  /// Invitee declines: only their own pending invite is removed.
  Future<void> declineInvite(SharedPlan plan) async {
    _requireUid();
    final email = currentEmail;
    if (email == null || plan.inviteRoleFor(email) == null) {
      throw StateError('No pending invite for your email on this plan.');
    }
    final invites = {...plan.invites}..remove(email);
    await _update(plan.id, {
      'invites': {for (final e in invites.entries) e.key: e.value.wire},
      'invitedEmailList': invites.keys.toList(),
    });
  }

  /// Owner-only: cancel a pending email invite.
  Future<void> revokeInvite(SharedPlan plan, String email) async {
    _requireOwner(plan);
    final invites = {...plan.invites}..remove(normalizeEmail(email));
    await _update(plan.id, {
      'invites': {for (final e in invites.entries) e.key: e.value.wire},
      'invitedEmailList': invites.keys.toList(),
    });
  }

  /// Owner-only: change a companion between editor and viewer.
  Future<void> changeMemberRole(
    SharedPlan plan,
    String memberUid,
    SharedPlanRole role,
  ) async {
    _requireOwner(plan);
    if (memberUid == plan.ownerUid || role == SharedPlanRole.owner) {
      throw ArgumentError('The owner role cannot be changed or transferred.');
    }
    if (!plan.members.containsKey(memberUid)) {
      throw ArgumentError('That user is not a member of this plan.');
    }
    final members = {...plan.members, memberUid: role};
    await _update(plan.id, {
      'members': {for (final e in members.entries) e.key: e.value.wire},
      'memberUids': members.keys.toList(),
    });
  }

  /// Owner-only: remove a companion (never the owner).
  Future<void> removeMember(SharedPlan plan, String memberUid) async {
    _requireOwner(plan);
    if (memberUid == plan.ownerUid) {
      throw ArgumentError('The owner cannot be removed from their plan.');
    }
    final members = {...plan.members}..remove(memberUid);
    final memberEmails = {...plan.memberEmails}..remove(memberUid);
    await _update(plan.id, {
      'members': {for (final e in members.entries) e.key: e.value.wire},
      'memberUids': members.keys.toList(),
      'memberEmails': memberEmails,
    });
  }

  /// A non-owner member leaves the plan; only their own membership goes.
  Future<void> leavePlan(SharedPlan plan) async {
    final uid = _requireUid();
    if (plan.isOwner(uid)) {
      throw StateError('The owner deletes the plan instead of leaving it.');
    }
    if (!plan.members.containsKey(uid)) {
      throw StateError('You are not a member of this plan.');
    }
    final members = {...plan.members}..remove(uid);
    final memberEmails = {...plan.memberEmails}..remove(uid);
    await _update(plan.id, {
      'members': {for (final e in members.entries) e.key: e.value.wire},
      'memberUids': members.keys.toList(),
      'memberEmails': memberEmails,
    });
  }

  /// Owner/editor: replace the stops list (add, edit, delete, reorder all
  /// funnel through here). Viewers are rejected before any write.
  Future<void> updateStops(SharedPlan plan, List<SharedPlanStop> stops) async {
    final uid = _requireUid();
    if (!plan.canEdit(uid)) {
      throw StateError('Viewers cannot edit this plan.');
    }
    await _update(plan.id, {
      'stops': stops.map((stop) => stop.toMap()).toList(),
    });
  }

  /// Owner/editor: rename the plan.
  Future<void> renamePlan(SharedPlan plan, String title) async {
    final uid = _requireUid();
    if (!plan.canEdit(uid)) {
      throw StateError('Viewers cannot edit this plan.');
    }
    final trimmed = title.trim();
    if (trimmed.isEmpty) throw ArgumentError('A plan title is required.');
    await _update(plan.id, {'title': trimmed});
  }

  /// Owner-only delete.
  Future<void> deletePlan(SharedPlan plan) async {
    _requireOwner(plan);
    await _plans.doc(plan.id).delete();
  }

  void _requireOwner(SharedPlan plan) {
    if (!plan.isOwner(_requireUid())) {
      throw StateError('Only the plan owner can do that.');
    }
  }

  Future<void> _update(String planId, Map<String, dynamic> fields) {
    return _plans.doc(planId).update({...fields, 'updatedAt': _nowMs()});
  }
}
