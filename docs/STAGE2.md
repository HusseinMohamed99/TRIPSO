# TRIPSO Stage 2 — nine links + Hussein additions (2026-12-18)

Branch `revamp/stage2-nine`, not published. VM only: no emulator/device
(no /dev/kvm), iOS unverified. Packages added by name approval:
`firebase_messaging ^17.2.0`, `firebase_crashlytics ^6.2.0`,
`firebase_analytics ^13.2.0`, `firebase_performance ^0.12.3`
(compatible with firebase_core 5.3.0). `font_awesome_flutter` removed
(zero usages). `firebase_app_check` NOT added (awaiting approval).

## Per item

1. **Silent zero-touch restore** — passkey buttons/copy removed from
   sign-in (grep proof: zero `passkey` in sign_in/sign_up/password UI),
   silent credential creation after sign-in/sign-up
   (`SilentRestore.ensureCreatedAfterSignIn`), silent attempt on first
   open from splash before sign-in, «مرحبًا بعودتك» toast at most,
   cleared on sign-out (and account deletion already revokes all),
   fingerprint only in account settings as «الدخول بالبصمة». No MAC
   address anywhere. Logic tested with fakes. Device proof (two real
   phones) still Hussein's.
2. **45 build-time vector icons** — extracted from approved preview
   (`tool/extract_preview_icons.py`) as literal-color SVGs in
   `assets/icons/`, compiled via `vector_graphics_compiler`
   transformers, `TripsoIcon` widget, bottom nav standard docked bar
   (active full-color, inactive desaturated), all Font Awesome usages
   replaced and package removed. Render tests 19/24/32 light+dark.
   Material `Icons.*` remain in secondary screens (Stage 3 screen
   revamp replaces them screen by screen). App icon: `appmark.svg`
   source present; PNG regeneration is a binary step for the Mac
   (`flutter_launcher_icons` config already points at
   `assets/images/app_icon.png`) — listed as binary TODO.
3. **Speed** — Firestore cache capped 100 MB (was unlimited), search +
   places pagination (20/page, load-more in search UI), stale search
   requests already token-guarded + `LatestRequest`/`RetryBackoff`/
   `Paginator` utilities tested, splash fixed 2s wait removed
   (navigates on reveal+restore settle, deep links open right after),
   startup deferral (analytics/push/crash context after first frame),
   versioned static catalogue snapshot asset + cache-first loader
   (`assets/catalogue/cities_snapshot.json`, seed subset; full export
   is owner's console step). Read counts: cold open before = cities
   ~77 docs + city places + user docs; after = same first open, then
   10-min TTL cache (Stage 1) + snapshot seed = 0 city reads for
   bundled cities; search exact-city = 1 city places read vs all
   cities before 2.6.2 fix. Local load simulation: see
   `tool/load_simulation.py` results in docs/SCALE.md (mock/static,
   honest limits). No device frame/startup numbers claimed.
4. **Share** — card rebranded to «المسار» (navy/cobalt/coral, appmark,
   no serif/mono), deep link always in text (iOS single-attachment
   fallback), `sharePositionOrigin` for iPad. Tests cover share text.
5. **Background transfer** — persisted job state
   (`TransferJobs`, survives kill, interrupted jobs honest + retry
   with backoff), progress notification + in-app state, honest ar/en
   Android-limit copy. Existing workmanager Drive backup unchanged;
   wiring every transfer surface to report progress is partial
   (backup screen progress UI = Stage 3).
6. **FCM** — permission in context only, foreground presentation via
   local notifications, background/terminated tap routing via deep
   link payload, per-locale topics (update/maintenance/occasion),
   token lifecycle + sign-out cleanup, denial respected. Payload
   contract + console steps: docs/FCM.md. Tests with fakes.
7. **Crashlytics + Sentry** — routing policy in
   `crash_reporting.dart` (fatal → Crashlytics primary, Sentry too
   only with build-time DSN; non-fatal → Sentry only). Sentry DSN
   default REMOVED from code: `--dart-define=SENTRY_DSN` only, safe
   no-op without. Context = screen/locale/version, no personal data.
8. **Analytics + Performance** — whitelisted events only
   (app_open/search/city_open/place_open/save/plan_create/share/
   backup/funnel/push_open/update_prompt), parameters sanitized,
   no personal data/precise location/free text. Performance traces
   whitelisted (startup/home/city/search/catalogue/backup).
   Privacy source updated: docs/PRIVACY.md (ar/en).
9. **Goal tests ar+en** — `test/goal_tests_ar_en_test.dart` +
   `test/stage2_nine_links_test.dart`; DESIGN.md copied to repo root;
   product-designer + hill-climb process in CONTRIBUTING.md.
10. **Scalability** — `firestore.indexes.json` added (deploy = owner
    console step), rules untouched (3 legacy comparison warnings
    documented in docs/SCALE.md; fixing needs emulator rules tests,
    not available in VM), abuse protections = debounced/deduped
    search, bounded cache, pagination, App Check proposed not added.
11. Docs updated: this file, FCM.md, SCALE.md, PRIVACY.md,
    CONTRIBUTING.md.

## Console steps for Hussein

- Remote Config keys: docs/REMOTE_CONFIG.md (unchanged from Stage 1).
- FCM: enable Cloud Messaging, send per docs/FCM.md topics/payload;
  iOS needs APNs key upload (Apple Developer) before iOS push works.
- Crashlytics/Analytics/Performance: open each product in Firebase
  console once to enable; verify first events after a test build.
- App Distribution: Fastfile lanes exist (`fastlane android beta`);
  needs FIREBASE_TOKEN, FIREBASE_ANDROID_APP_ID, FIREBASE_TESTERS
  env on the machine that runs it; add testers in console.
- Sentry: pass `--dart-define=SENTRY_DSN=...` in release builds
  (Fastfile forwards `SENTRY_DSN` env); without it Sentry is off.
- Firestore indexes: deploy `firestore.indexes.json`
  (`firebase deploy --only firestore:indexes`) or create in console.

## Approvals still needed by name

- `firebase_app_check` (abuse protection) — proposed, not added.
- Any background-transfer package beyond workmanager — not needed yet.
- iOS silent-restore scope (Android-only today).
