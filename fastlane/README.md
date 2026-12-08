# Fastlane — TRIPSO

Release automation for the Flutter app. See `Fastfile` for the lanes and the
setup block at its top (env vars, `firebase login:ci`, testers list).

## Lanes

| Lane | What it does |
| --- | --- |
| `fastlane android build` | Release APK + AAB (`flutter build apk/appbundle --release`) |
| `fastlane android beta` | Build + distribute the APK to Firebase App Distribution testers |
| `fastlane ios build` | Release IPA (`flutter build ipa --release`) |
| `fastlane ios beta` | Build + distribute the IPA to Firebase App Distribution testers |

## Required environment

- `WEATHER_API_KEY` — WeatherAPI key (same one used with `--dart-define`).
- `FIREBASE_ANDROID_APP_ID` / `FIREBASE_IOS_APP_ID` — from Firebase console →
  Project settings → Your apps (tripso-ac883).
- `FIREBASE_TESTERS` — comma-separated tester emails.
- `FIREBASE_TOKEN` — from `firebase login:ci` (only needed for the `beta` lanes).

## iOS code signing

`flutter build ipa` needs valid signing. For local builds, open
`ios/Runner.xcworkspace` in Xcode and enable automatic signing with your team.
For CI, use `match` instead of committing certificates or profiles.

## Android signing

Release builds need a signing config (`android/key.properties` + keystore).
Until that exists, `flutter build apk/appbundle --release` signs with the debug
key — fine for internal testing, not for the Play Store. Create the release
keystore and `key.properties` (never commit either), then the same lanes
produce a properly signed release.
