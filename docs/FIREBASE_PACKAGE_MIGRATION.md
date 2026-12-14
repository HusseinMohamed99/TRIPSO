# Firebase package migration — status

Package ID changed `com.example.tripso` -> `com.hsmsoftware.tripso` (app name: Tripso).

Done 2026-12-14:
- New Android and iOS apps registered in Firebase project tripso-ac883 for `com.hsmsoftware.tripso`.
- `android/app/google-services.json` replaced with the downloaded config (verified: project tripso-ac883, contains a `com.hsmsoftware.tripso` client; it also still lists the old `com.example.tripso` client until that app is deleted in the console).
- `ios/Runner/GoogleService-Info.plist` replaced (verified: bundle id `com.hsmsoftware.tripso`, project tripso-ac883).

Remaining:
1. Delete the OLD Android/iOS Firebase apps in the console (standing rule), then re-download `google-services.json` if it still lists the old client.
2. Confirm release SHA-1/SHA-256 fingerprints are on the new Android app.
3. Rebuild signed release, verify Auth/Firestore on emulator/device, then Huawei AppGallery first.
Note: new package installs as a different app; users reinstall (Firestore account data survives).
