# Seasonal app icons — «المسار» (owner-controlled)

The seasonal icon is controlled by Hussein through Firebase Remote
Config (`seasonal_icon_variant`: `''` = original, `ramadan`,
`eid_fitr`, `eid_adha`); the user never chooses it, and no religious
dates are hardcoded. See `docs/REMOTE_CONFIG.md` for the keys and
`lib/shared/services/seasonal_icon.dart` + the `tripso/seasonal_icon`
method channel in `MainActivity.kt` for the switch logic.

Original variant artwork, drawn from primitives in the «المسار»
identity: navy `#0B1E3A` + cobalt `#2456E6` sweep, sunny `#FFB020`
ring, white dotted route with stations, coral `#FF5A3C` pin.
No clip-art, no emoji, no copied art.

| Variant | Remote Config id | Android alias | Motif |
|---|---|---|---|
| Ramadan | `ramadan` | `.MainActivityRamadan` | Geometric fanous (lantern) station + crescent & star inside the coral pin |
| Eid al-Fitr | `eid_fitr` | `.MainActivityEidFitr` | Sunny crescent & star + gift-box station + star inside the pin |
| Eid al-Adha | `eid_adha` | `.MainActivityEidAdha` | Abstract geometric cube with one sunny band (respectfully abstract, no calligraphy), dotted orbit route, coral pin above |

Vector sources live in `design/seasonal-icons/` (full icon + each
layer as SVG, plus `generate_icons.py`, the generator that produced
the Android vectors and the iOS PNG masters).

## Android (wired)

- `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_<variant>.xml`
  — adaptive icon (background + foreground vector drawables, 108dp
  canvas, art inside the safe zone).
- `android/app/src/main/res/drawable/ic_launcher_<variant>_{background,foreground}.xml`
  — vector layers (flat duotone; no gradient, so no API-level
  surprises).
- `android/app/src/main/res/mipmap/ic_launcher_<variant>.xml` — legacy
  pre-API-26 fallback: the same two layers as a layer-list.
- `android/app/src/main/AndroidManifest.xml` — the three
  activity-aliases point `android:icon` / `android:roundIcon` at
  their own variant instead of reusing `@mipmap/ic_launcher`. The
  default icon is untouched, and exactly one launcher entry stays
  enabled at a time (the channel handler disables the others).
- Transition honesty: Android finishes the running activity if the
  alias it was launched through is disabled, so during a variant
  switch the old icon cannot be removed while the app is in the
  foreground. The handler queues it and disables it in `onStop` —
  the moment the user leaves the app — so two icons show only
  during that one foreground session, never after backgrounding.
  There is no Android API to remove the launched alias sooner
  without closing the app.

`test/seasonal_icons_test.dart` guards the wiring: every known
variant must have its alias, icon resources, and SVG sources.

## iOS alternate icons — Mac steps (not wired yet, honestly)

Alternate icons need PNGs inside the asset catalog plus build
settings; that cannot be completed or verified without Xcode, so
nothing half-wired was added to `ios/`. The generated PNG masters
(`AppIcon-<variant>-1024.png`, `-180.png`, `-120.png` for `ramadan`,
`eid_fitr`, `eid_adha`) were produced by
`design/seasonal-icons/generate_icons.py`; run it on the Mac (or copy
the masters over) before starting.

On the Mac, in the TRIPSO repo at the latest `master`:

1. In Xcode, open `ios/Runner/Assets.xcassets` and add three
   **iOS App Icon** sets named `AppIcon-ramadan`, `AppIcon-eid_fitr`,
   `AppIcon-eid_adha` (or create
   `Assets.xcassets/AppIcon-<variant>.appiconset/` folders, each with
   a `Contents.json` listing the 1024/180/120 PNGs, and copy the PNGs
   in). Icons must be opaque, no alpha, no rounded corners (iOS masks
   them).
2. Target **Runner → Build Settings**: set
   `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` to
   `AppIcon-ramadan AppIcon-eid_fitr AppIcon-eid_adha`
   (keep `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` as the
   primary).
3. In `ios/Runner/Info.plist`, under `CFBundleIcons` →
   `CFBundleAlternateIcons`, add one entry per variant: `ramadan` /
   `eid_fitr` / `eid_adha`, each a dict with `CFBundleIconFiles` =
   [`AppIcon-<variant>`] and `UIPrerenderedIcon` = false. (With the
   build setting in step 2 Xcode can generate this; verify it exists
   in the built app's Info.plist.)
4. Runtime switch (Swift): the `tripso/seasonal_icon` method channel
   exists on Android only (`MainActivity.kt`); register the same
   channel name + `setVariant` method in
   `ios/Runner/AppDelegate.swift`. In the handler, if
   `UIApplication.shared.supportsAlternateIcons`, call
   `setAlternateIconName("ramadan")` (etc.), or `nil` for the
   original. Note iOS shows a system confirmation alert on every
   switch — that is an Apple requirement, it cannot be suppressed.
   Also lift the Android-only guard in
   `lib/shared/services/seasonal_icon.dart` (`applySeasonalIcon`) so
   iOS reaches the channel.
5. Verify on a real device (the iOS Simulator cannot run TRIPSO —
   ML Kit excludes the arm64 simulator): switch each variant from
   Remote Config, confirm the home-screen icon changes and the app
   still launches; archive once to confirm the alternate icons are
   embedded (App Store Connect rejects missing 1024 marketing icons
   for alternates).
