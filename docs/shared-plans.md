# Shared plans with companions (stage 1)

Owner can share a trip plan with companions. Roles:

| Role | Read | Edit stops/title | Invite / change roles / remove | Delete plan |
| --- | --- | --- | --- | --- |
| owner | yes | yes | yes | yes |
| editor | yes | yes | no | no |
| viewer | yes | no (read-only UI) | no | no |

Entry point: **My plans → Shared plans** chip (one scrollable row), or the
`SharedPlans` route. UI strings are Arabic + English (`shared_*` keys in
`lib/shared/localization/app_locale.dart`), Atlas Journal identity
(compass mark, ticket cards, role icons).

## Data model — `sharedPlans/{planId}`

```text
title: String                 cityId: String ('' if not a catalog city)
ownerUid: String              ownerEmail: String (lower-cased, display)
members: { uid: 'owner' | 'editor' | 'viewer' }
memberEmails: { uid: email }              (display only, best effort)
memberUids: [uid, ...]                    (mirrors members.keys)
invites: { email: 'editor' | 'viewer' }   (pending email invites)
invitedEmailList: [email, ...]            (mirrors invites.keys)
stops: [ {id, title, dayIndex (1..7), note, placeId}, ... ]
createdAt / updatedAt: int (ms since epoch)
```

- "Shared with me" query: `memberUids arrayContains <uid>`.
- "My invites" query: `invitedEmailList arrayContains <lower-cased email>`.
- Single-field `arrayContains` queries need no composite index.
- Invite by **uid** adds a member immediately. Invite by **email** stores a
  pending invite; the invitee signs in with that email, sees the invite, and
  accepts (becomes a member with exactly the invited role) or declines.
  There is no email sending in this stage — the owner tells the companion.
- Stops live inline in the document, so one snapshot listener keeps every
  companion in sync. Rules cap a plan at 50 members/invites and 200 stops.

Client code: `lib/model/shared_plan_model.dart`,
`lib/shared/services/shared_plan_service.dart`,
`lib/mobile/screens/plans/shared_plans_screen.dart`.
Tests: `test/shared_plan_test.dart` (model, invite classification, viewer
read-only vs editor widget behaviour, and a static guard that the rules file
keeps its key clauses — it is **not** an emulator rules test).

## Firestore rules — NOT deployed yet

`firestore.rules` in this repo now contains the `sharedPlans` rules
(member-only read, owner/editor content write, owner-only membership changes
and delete, invitee accept/decline of exactly their own invite, non-owner
leave). **Merging the PR does not deploy them.** Until they are deployed,
the live project keeps its previous rules, under which `sharedPlans` is not
matched and therefore denied — the feature will show its honest load-error
state instead of working. Do not ship a build advertising shared plans
before deploying.

### Deploy (project owner, one of these)

Option A — Firebase CLI, from the repo root, signed in as a project owner:

```bash
firebase login
firebase deploy --only firestore:rules --project tripso-ac883
```

`firebase.json` already points at `firestore.rules`, so no other files are
touched. Expected output ends with `Deploy complete!` and a rules release
for `cloud.firestore`.

Option B — Firebase console: Firestore Database → Rules → paste the whole
contents of `firestore.rules` → Publish. Keep the existing
cities/users/wishList/customizePlan blocks — the repo file already contains
them unchanged.

### Verify after deploy (two test accounts)

1. Account A creates a shared plan, invites B by email as editor.
2. Account B (same email) sees the invite, accepts, adds a stop; A sees it.
3. A changes B to viewer; B's add/edit controls disappear, and a direct
   write attempt is denied by rules.
4. Account C (not invited) cannot read the plan document.
5. B leaves; A deletes the plan. Console → Firestore → Rules playground can
   simulate the same cases against a sample `sharedPlans` document.

### Rollback

Redeploy the previous rules version from Firebase console → Firestore →
Rules → version history, or `git revert` the rules change and deploy again.
Removing the `sharedPlans` block denies all access to the collection
(fail-closed) without touching existing user data.
