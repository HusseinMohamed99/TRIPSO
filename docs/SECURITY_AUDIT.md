# Security audit — 2026-12-15 (stage 5, 2.5.0)

Scope: `lib/`, `android/app/src/main/AndroidManifest.xml`, `firestore.rules`,
`pubspec.yaml`. No new packages added.

## Findings and fixes applied

1. **Catalogue-supplied map links launched unchecked** — `MapUtils.urlLauncher`
   handed any Firestore `location` string to the platform and threw with the
   URL in the exception. Now only `http(s)` URLs with a host launch (http is
   upgraded to https, external application); `javascript:`, `file:`,
   `intent:` and malformed values are refused. Covered by test.
2. **Offline-pack downloads fetched arbitrary URLs** — now https-only with a
   host check and a 15 MB per-image cap; anything else is skipped and counted
   as a partial failure, never hidden.
3. **Network images accepted cleartext** — `AtlasNetworkImage` (the single
   network-image path; audit below) now renders the compass fallback for any
   non-https URL instead of attempting a cleartext load. Android manifest has
   no `usesCleartextTraffic` opt-in.
4. **Unknown-rights catalogue images displayed** — see stage 3: display layer
   only shows Wikimedia-hosted (licensed/verified) images or licensed Commons
   replacements; everything else falls back to the compass placeholder.

## Checked, no change needed

- **Secrets in source**: no API keys/passwords/tokens hard-coded in `lib/`.
  WeatherAPI key comes from `--dart-define=WEATHER_API_KEY` only; weather
  errors never log the URL, body or key. `firebase_options.dart` contains the
  standard Firebase client identifiers (not secrets; access is governed by
  Firestore rules).
- **Firestore rules**: public catalogue read-only; `users`, `wishList`,
  `customizePlan` owner-only; `sharedPlans` membership/invite rules with shape
  validation (stage 1). Rules file is not deployed by merging — deployment is
  a separate owner step.
- **cached_network_image audit**: every network image in `lib/` goes through
  `AtlasNetworkImage` (19 call sites) → `CachedNetworkImage` with shimmer
  placeholder, compass error fallback, zero fade, and now
  `memCacheWidth: 1280` so full-size originals are not decoded into memory.
  No raw `Image.network` / `NetworkImage` outside that widget. Offline-pack
  images render from disk via `Image.file` with the same fallback.
- **Logging**: no `debugPrint` of keys, tokens, passwords or signed URLs.
- **Exported components**: only the launcher activity is `exported=true`.

## Remaining owner-side items (not code)

- Rotate the previously exposed WeatherAPI key if not already done (it was in
  git history before the dart-define move).
- Deploy `firestore.rules` (shared plans) from the Firebase console/CLI.
- Signed 2.5.0 release build on the Mac; download link stays 2.2.0 until then.
