# Firebase package migration — complete

Package ID changed `com.example.tripso` -> `com.hsmsoftware.tripso` (app name: Tripso).

Completed 2026-12-14:
- New Android and iOS apps registered in Firebase project tripso-ac883 for `com.hsmsoftware.tripso`.
- Old Android/iOS Firebase apps deleted in the console (standing rule).
- `android/app/google-services.json` replaced with the fresh post-deletion download (verified: project tripso-ac883, exactly one client, package `com.hsmsoftware.tripso`).
- `ios/Runner/GoogleService-Info.plist` replaced (verified: bundle id `com.hsmsoftware.tripso`, project tripso-ac883).

Next (separate from migration): rebuild signed release, verify Auth/Firestore on emulator/device, then Huawei AppGallery first.
Note: new package installs as a different app; users reinstall (Firestore account data survives).
