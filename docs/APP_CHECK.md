# Firebase App Check — TRIPSO

Approved by Hussein by name 2026-12-18 («حماية الطلبات المزيفة»).
Package: `firebase_app_check`. Code activates App Check right after
`Firebase.initializeApp`:

- Android release: Play Integrity. Android debug/emulator: debug provider.
- iOS release: App Attest with DeviceCheck fallback. iOS debug: debug provider.
- Web: not activated (needs a reCAPTCHA site key decision).

## Monitor mode first — enforcement OFF

Do NOT enforce in the console until verified on Hussein's real phone.
Enforcing early can lock out real users (old versions, Huawei builds
without Play services).

## Console steps for Hussein (Firebase console, project tripso-ac883)

1. Build & Security → App Check → Apps tab.
2. Android app `com.hsmsoftware.tripso`: Register → Play Integrity.
   Add the release signing SHA-256 fingerprint if asked (same keystore
   as the published APK; also add the Play App Signing SHA-256 if the
   app is ever distributed via Google Play).
3. iOS app: Register → App Attest (DeviceCheck fallback is automatic).
4. Debug tokens: run a debug build once, copy the debug token printed
   in the log, add it under App Check → Apps → Manage debug tokens.
   Never commit a debug token.
5. Watch App Check → APIs metrics for a few days: verified requests
   should dominate. Only then enforce per API (Firestore, Storage,
   Auth) one at a time, checking metrics after each.
6. Huawei/AppGallery builds have no Play Integrity: before enforcing,
   decide how those users are handled (they would be blocked).

## Rollback

Console → App Check → APIs → set enforcement back to Unenforced.
No app update needed.
