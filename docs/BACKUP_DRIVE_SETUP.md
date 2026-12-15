# Tripso backup and Google Drive setup

Tripso 2.6.0 can export/import a versioned JSON backup file containing only
allowlisted local data: passport, journal, trip tools/check-ins, story trails,
packing lists, recent searches, plan snapshot, and language/theme/notification/
data-saver preferences. Passwords, Firebase tokens, signing data, API keys,
offline image files, and the stored Firebase UID preference are never exported.
The Firebase UID is recorded as backup metadata only so restore can warn when a
backup belongs to a different Tripso account.

## Drive behavior

- Scope: `https://www.googleapis.com/auth/drive.appdata`
- Space: `appDataFolder`
- File: `tripso-backup-v1.json`
- The newest matching file is restored; duplicates are removed after a
  successful foreground/background update.
- Workmanager registers a daily network-constrained retry and a five-minute
  replacement retry after local backup data changes. This is best-effort OS
  scheduling, not a guaranteed upload time. OAuth consent/account selection
  can never be shown from the background; if silent authorization fails, the
  user reconnects from Profile → Backup & restore.

## Required Google configuration before a release build

The current `android/app/google-services.json` has no OAuth client entries and
the iOS plist has no Google client ID, so Drive is intentionally reported as
not configured until all of the following are completed in the same
Firebase/Google Cloud project (`tripso-ac883`):

1. Enable the Google Drive API.
2. Configure the OAuth consent screen and add only the `drive.appdata` scope.
3. Register SHA-1 fingerprints for every Android signing certificate used for
   `com.hsmsoftware.tripso` (release and any store re-signing certificate).
4. Create/confirm a Web OAuth client and pass its ID at build time:
   `--dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>`.
5. Refresh `google-services.json` so it contains the Web client
   (`client_type: 3`) and Android OAuth client.
6. For iOS, add the real `GIDClientID`, `GIDServerClientID`, and reversed
   client ID URL scheme from the Firebase iOS configuration. Do not invent
   these values.
7. Verify with a real Google account: connect, back up, inspect that only the
   app-data scope was granted, restore on a second device/emulator, and test
   reconnect after revoking access.
8. Keep the privacy policy disclosure for `drive.appdata` live before release.

No client secret belongs in the app or repository.
