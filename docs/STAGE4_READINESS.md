# Stage 4 — retention & stores readiness (prepared, publish on Hussein's word)

## Retention (no new packages)
- Occasion banner + seasonal icon (Remote Config, owner-controlled).
- FCM trip reminders / update / maintenance (deep-link taps ar/en).
- Analytics events (no personal data) to see where users stop.
- Silent restore so a new phone keeps plans/saved.
- Share card image + deep link in «المسار» identity.

## Stores
- Store images: identity mockups + cover, never plain screenshots
  (standing rule). Capture from the implemented app on emulator/device
  after stage-3 fidelity pass; do not reuse stale captures.
- Privacy page: updated in stage 2 (FCM/Analytics/Performance/
  Crashlytics); re-verify live before publishing, linked from app
  and landing.
- Landing/README: update version + whats-new only when Hussein
  approves publishing that release; download link = official only.
- Huawei: submit only after his real-phone trial + explicit word.
  Note App Check Play Integrity does not cover Huawei builds —
  enforcement decision must account for that.
- Version: suggest 2.7.0+14 for the revamp release (app_gate
  appVersion default must move with pubspec, test-enforced).

## Owed by Hussein (console/account)
- Remote Config keys (docs/REMOTE_CONFIG.md): force/optional update,
  maintenance, seasonal icon variant, occasion banner.
- Firebase console: enable FCM; open Crashlytics/Analytics/
  Performance once; deploy Firestore indexes; App Check register
  Android (Play Integrity + release SHA-256) and iOS (App Attest),
  debug tokens from debug runs, enforcement OFF until device-verified.
- Sentry DSN rotation thought (was hardcoded in history, removed).
- Real-phone trial: Drive backup/restore, silent restore, share,
  location, FCM tap, seasonal icon switch.
