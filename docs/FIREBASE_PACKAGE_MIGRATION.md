# Firebase package migration — ACTION REQUIRED before store release

Package ID changed `com.example.tripso` -> `com.hsmsoftware.tripso` (app name: Tripso).
`android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` still belong to the OLD Firebase apps and were intentionally NOT edited/faked.

Console steps (Hussein/parent, standing rule):
1. In Firebase project tripso-ac883 register a NEW Android app with package `com.hsmsoftware.tripso`; add release SHA-1/SHA-256 fingerprints.
2. Download the new `google-services.json`, replace `android/app/google-services.json`.
3. Register new iOS app with bundle id `com.hsmsoftware.tripso`, replace `ios/Runner/GoogleService-Info.plist`.
4. Delete the OLD Android/iOS Firebase apps.
5. Rebuild signed release, verify Auth/Firestore on emulator/device, then Huawei AppGallery first.
Note: new package installs as a different app; users reinstall (Firestore account data survives).
