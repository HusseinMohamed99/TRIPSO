/// Shared trip plans with companions (stage 1).
///
/// One document per shared plan in the top-level `sharedPlans` collection:
///
/// ```text
/// sharedPlans/{planId}
///   title: String
///   cityId: String            ('' when not tied to a catalog city)
///   ownerUid: String
///   ownerEmail: String        (lower-cased, display only)
///   members: { uid: 'owner' | 'editor' | 'viewer' }
///   memberEmails: { uid: email }   (display only, best effort)
///   memberUids: [uid, ...]    (mirrors members.keys; arrayContains queries)
///   invites: { email: 'editor' | 'viewer' }   (pending, by email)
///   invitedEmailList: [email, ...] (mirrors invites.keys; queries)
///   stops: [ {id, title, dayIndex, note, placeId}, ... ]
///   createdAt: int (ms since epoch)
///   updatedAt: int (ms since epoch)
/// ```
///
/// Inviting by uid adds a member immediately. Inviting by email records a
/// pending invite; the invitee sees it after signing in with that email and
/// accepts (becoming a member with the invited role) or declines. The
/// matching Firestore rules live in `firestore.rules`; see
/// `docs/shared-plans.md` for the (manual, not yet done) deploy steps.
enum SharedPlanRole {
  owner,
  editor,
  viewer;

  String get wire => name;

  static SharedPlanRole? fromWire(Object? value) {
    for (final role in values) {
      if (role.name == value) return role;
    }
    return null;
  }

  /// Owners and editors may change the stops/title; viewers are read-only.
  bool get canEdit => this == owner || this == editor;

  /// Only the owner manages membership, invites and deletion.
  bool get canManageMembers => this == owner;

  /// Localization key for the role label (see app_locale.dart).
  String get labelKey => 'shared_role_$name';
}

/// One stop inside a shared plan. Stops are stored inline in the plan
/// document so a single listener keeps every companion in sync.
class SharedPlanStop {
  const SharedPlanStop({
    required this.id,
    required this.title,
    this.dayIndex = 1,
    this.note = '',
    this.placeId = '',
  });

  final String id;
  final String title;

  /// 1-based day inside the trip (1..7 in the UI).
  final int dayIndex;
  final String note;

  /// Catalog place id when the stop came from a city page, '' otherwise.
  final String placeId;

  SharedPlanStop copyWith({String? title, int? dayIndex, String? note}) {
    return SharedPlanStop(
      id: id,
      title: title ?? this.title,
      dayIndex: dayIndex ?? this.dayIndex,
      note: note ?? this.note,
      placeId: placeId,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'dayIndex': dayIndex,
    'note': note,
    'placeId': placeId,
  };

  static SharedPlanStop? fromMap(Object? value) {
    if (value is! Map) return null;
    final title = (value['title'] as String?)?.trim() ?? '';
    if (title.isEmpty) return null;
    final day = value['dayIndex'];
    return SharedPlanStop(
      id: (value['id'] as String?) ?? '',
      title: title,
      dayIndex: day is int && day >= 1 ? day : 1,
      note: (value['note'] as String?) ?? '',
      placeId: (value['placeId'] as String?) ?? '',
    );
  }
}

class SharedPlan {
  const SharedPlan({
    required this.id,
    required this.title,
    required this.ownerUid,
    this.cityId = '',
    this.ownerEmail = '',
    this.members = const {},
    this.memberEmails = const {},
    this.invites = const {},
    this.stops = const [],
    this.createdAtMs = 0,
    this.updatedAtMs = 0,
  });

  final String id;
  final String title;
  final String cityId;
  final String ownerUid;
  final String ownerEmail;

  /// uid -> role. Always contains the owner with [SharedPlanRole.owner].
  final Map<String, SharedPlanRole> members;

  /// uid -> email, display only; may be missing for uid-invited members.
  final Map<String, String> memberEmails;

  /// Lower-cased email -> invited role, until accepted or declined.
  final Map<String, SharedPlanRole> invites;

  final List<SharedPlanStop> stops;
  final int createdAtMs;
  final int updatedAtMs;

  SharedPlanRole? roleFor(String? uid) =>
      uid == null || uid.isEmpty ? null : members[uid];

  bool isOwner(String? uid) => uid != null && uid.isNotEmpty && uid == ownerUid;

  bool canEdit(String? uid) => roleFor(uid)?.canEdit ?? false;

  bool canManageMembers(String? uid) => isOwner(uid);

  SharedPlanRole? inviteRoleFor(String? email) {
    final normalized = normalizeEmail(email ?? '');
    return normalized.isEmpty ? null : invites[normalized];
  }

  /// Stops of one day, in stored order.
  List<SharedPlanStop> stopsForDay(int dayIndex) =>
      stops.where((stop) => stop.dayIndex == dayIndex).toList();

  /// Sorted distinct days that have stops (at least day 1 for display).
  List<int> get days {
    final set = stops.map((stop) => stop.dayIndex).toSet();
    if (set.isEmpty) return const [1];
    return set.toList()..sort();
  }

  Map<String, dynamic> toFirestore() => {
    'title': title,
    'cityId': cityId,
    'ownerUid': ownerUid,
    'ownerEmail': ownerEmail,
    'members': {for (final e in members.entries) e.key: e.value.wire},
    'memberEmails': memberEmails,
    'memberUids': members.keys.toList(),
    'invites': {for (final e in invites.entries) e.key: e.value.wire},
    'invitedEmailList': invites.keys.toList(),
    'stops': stops.map((stop) => stop.toMap()).toList(),
    'createdAt': createdAtMs,
    'updatedAt': updatedAtMs,
  };

  factory SharedPlan.fromFirestore(String id, Map<String, dynamic> data) {
    Map<String, SharedPlanRole> roles(Object? value) {
      if (value is! Map) return const {};
      final result = <String, SharedPlanRole>{};
      value.forEach((key, role) {
        final parsed = SharedPlanRole.fromWire(role);
        if (key is String && key.isNotEmpty && parsed != null) {
          result[key] = parsed;
        }
      });
      return result;
    }

    Map<String, String> strings(Object? value) {
      if (value is! Map) return const {};
      final result = <String, String>{};
      value.forEach((key, entry) {
        if (key is String && entry is String && entry.isNotEmpty) {
          result[key] = entry;
        }
      });
      return result;
    }

    final rawStops = data['stops'];
    return SharedPlan(
      id: id,
      title: (data['title'] as String?)?.trim() ?? '',
      cityId: (data['cityId'] as String?) ?? '',
      ownerUid: (data['ownerUid'] as String?) ?? '',
      ownerEmail: (data['ownerEmail'] as String?) ?? '',
      members: roles(data['members']),
      memberEmails: strings(data['memberEmails']),
      invites: roles(data['invites']),
      stops: rawStops is List
          ? rawStops
                .map(SharedPlanStop.fromMap)
                .whereType<SharedPlanStop>()
                .toList()
          : const [],
      createdAtMs: data['createdAt'] is int ? data['createdAt'] as int : 0,
      updatedAtMs: data['updatedAt'] is int ? data['updatedAt'] as int : 0,
    );
  }

  SharedPlan copyWith({
    String? title,
    Map<String, SharedPlanRole>? members,
    Map<String, String>? memberEmails,
    Map<String, SharedPlanRole>? invites,
    List<SharedPlanStop>? stops,
    int? updatedAtMs,
  }) {
    return SharedPlan(
      id: id,
      title: title ?? this.title,
      cityId: cityId,
      ownerUid: ownerUid,
      ownerEmail: ownerEmail,
      members: members ?? this.members,
      memberEmails: memberEmails ?? this.memberEmails,
      invites: invites ?? this.invites,
      stops: stops ?? this.stops,
      createdAtMs: createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }
}

/// What an invite identifier typed by the owner turned out to be.
enum InviteKind { email, uid, invalid }

String normalizeEmail(String value) => value.trim().toLowerCase();

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

bool isValidEmail(String value) =>
    _emailPattern.hasMatch(normalizeEmail(value));

/// Classifies an invite field: contains '@' -> email invite (pending until
/// accepted); otherwise a Firebase uid (added as a member immediately).
/// Returns the normalized identifier, or null when it cannot be used.
({InviteKind kind, String value}) classifyInviteIdentifier(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return (kind: InviteKind.invalid, value: '');
  if (value.contains('@')) {
    final email = normalizeEmail(value);
    return isValidEmail(email)
        ? (kind: InviteKind.email, value: email)
        : (kind: InviteKind.invalid, value: email);
  }
  // Firebase uids never contain whitespace or a slash.
  if (RegExp(r'[\s/]').hasMatch(value)) {
    return (kind: InviteKind.invalid, value: value);
  }
  return (kind: InviteKind.uid, value: value);
}
