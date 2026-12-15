# Tripso 2.6.0+10 release notes and gates

## Implemented and merged in staged PRs

- #99: Atlas identity share cards (PNG + text) and HTTPS/`tripso://` deep
  links for city, place, passport, and plans, with landing fallback.
- #101: versioned allowlisted backup export/import as a real file; Google
  Drive `appDataFolder` client using only `drive.appdata`; Workmanager daily
  and change-triggered best-effort retry; privacy disclosure.
- #102: passkey and Android Restore Credentials client with separate
  purposes, backend contract, RP-ID validation, custom-token sign-in, and
  restore-key clearing on sign-out.
- #103: build-time compiled compass vector, 350 ms search debounce with
  duplicate-signature suppression, and performance checklist.
- Final: version `2.6.0+10` and honest landing “what's new”.

## Not live until external configuration is completed

- Drive: current Firebase config has no OAuth clients. Enable Drive API,
  configure consent/`drive.appdata`, register signing SHA-1 values, refresh
  Firebase config, build with `GOOGLE_WEB_CLIENT_ID`, and verify a real
  account backup/restore. See `BACKUP_DRIVE_SETUP.md`.
- Passkeys/restore: deploy a WebAuthn relying-party backend, choose the
  permanent RP domain, publish root association files, configure Apple
  entitlement/account for iOS, and pass the two-device restore test. See
  `PASSKEYS_RESTORE_SETUP.md`. Firebase Cloud Functions/Blaze or another host
  is an owner decision because of the nothing-paid rule.
- HTTPS deep links are not Android verified App Links until root-domain
  `assetlinks.json` is published; the landing fallback and custom scheme work
  without claiming verification.

## Release gates still owed

1. Signed split APKs + AAB for 2.6.0+10 with required dart-defines and no
   secrets in source.
2. Permission dump proving `RECEIVE_SMS` and `MANAGE_EXTERNAL_STORAGE` absent.
3. Emulator walkthrough and, separately, physical-device verification.
4. GitHub Release v2.6.0, landing download/size/version update, live checks.
5. Huawei package replacement/submission only with the verified signed build
   and truthful permission scenarios.
