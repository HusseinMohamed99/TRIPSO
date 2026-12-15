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

## Google configuration

The Drive API is enabled for `tripso-ac883`. The external OAuth audience was
already in production. The only configured Drive scope is
`https://www.googleapis.com/auth/drive.appdata`.

The Android SDK file includes the release Android client for
`com.hsmsoftware.tripso` and the Web client. iOS uses the matching bundle
client, Web server client and reversed URL scheme in Runner/Info.plist.
The existing `tripso` scheme remains registered.

### Build with Drive enabled

Add `--dart-define-from-file=tripso-drive.local.json` to Flutter run and build
commands. The ignored file contains only `GOOGLE_WEB_CLIENT_ID`. To recreate
it from Firebase configuration on a new checkout, run this in the project root.

```sh
python3 - <<'PY'
import json
from pathlib import Path
config = json.loads(Path('android/app/google-services.json').read_text())
app = next(c for c in config['client']
           if c['client_info']['android_client_info']['package_name'] == 'com.hsmsoftware.tripso')
web = next(c['client_id'] for c in app['oauth_client'] if c['client_type'] == 3)
with open('tripso-drive.local.json', 'x') as out:
    json.dump({'GOOGLE_WEB_CLIENT_ID': web}, out)
PY
```

Never add a client secret to the app or repository. Use the free standard tier only.

### Before releasing

- Confirm the public OAuth app name, support email and privacy URL in Google
  Auth Platform. Complete branding verification if required.
- If a store signs the app again, register its actual signing SHA-1, confirm
  the matching Android OAuth client and refresh the Firebase config.
- Connect a real Google account, back up, verify the Drive grant is limited to
  app data, restore on another device and test reconnect after revocation.
- Confirm the live privacy policy covers Drive app data.
