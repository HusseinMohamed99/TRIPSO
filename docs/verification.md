# Landing page and release APK evidence

Prepared on 8 December 2026 from master `f38d29e`, version `2.1.0+3`.
The landing page is an unpublished candidate. Its download button is disabled
and has no URL. No GitHub Release or Pages deployment was created.

## Release artifact

| Property | Verified result |
| --- | --- |
| Local artifact | `build/app/outputs/flutter-apk/app-release.apk` (not committed) |
| Bytes | 118,099,808 |
| Decimal MB | 118.099808 (page rounds to 118.10 MB) |
| Binary MiB | 112.62875366210938 |
| SHA-256 | `a436a6409d9bcf50254893ae540203ff33dfda10e0275428f22bdba429f8b94f` |
| Package | `com.example.tripso` |
| Manifest versionName / versionCode | `2.1.0` / `3` |
| APK minSdk / targetSdk | `24` / `36` |
| Minimum installable Android | Android 7.0 (API 24) |
| ABIs | arm64-v8a, armeabi-v7a, x86_64 |
| Signature | APK Signature Scheme v2, one signer, RSA 2048 |
| Certificate subject | `C=US, O=Android, CN=Android Debug` |
| Certificate SHA-256 | `fb1da62013f9150e93da77ba6b3d84469be486362bebfe109ec1fcecbdf9b034` |

Built with `flutter build apk --release` and the existing local weather
dart-define, without displaying the key. Build succeeded in 504.6 seconds.
Although the command set JAVA_HOME to JDK 17, Flutter selected its configured
JDK 21. No JDK configuration was changed.

`android/app/build.gradle.kts` explicitly signs release builds with
`signingConfigs.getByName("debug")`; `apksigner verify --verbose --print-certs`
confirmed the debug certificate above. This is disclosed on the page. The
embedded weather key is extractable and revocable, also disclosed without its
value. No claim of store signing or a dedicated release keystore is made.

Flutter's build migrator temporarily replaced the source `minSdk = 23` with
`flutter.minSdkVersion` and added two Gradle compatibility flags. Those two
files were restored exactly after the successful build. The **artifact** is
API 24; the page uses its actual minimum, not the lower source literal.
Existing Gradle/AGP/Kotlin support and NDK mismatch warnings were not fixed in
this docs-only task. No app code, dependency, workflow or backend was changed.

## Android release walkthrough

Installed this exact APK successfully using adb on the existing Pixel 10 Pro
AVD, `emulator-5554`, Android 17 / API 37, arm64. No real Android device was
connected. All taps and typing used native Android input; no Dart debugger
evaluation or temporary app-code navigation was used.

- Cold launch displayed the native compass splash and the three-page intro.
- Skip reached Home; real city content loaded, including New York.
- Search first displayed honest current-city guidance. After opening New York,
  native query `Central` returned the real Central Park result, and the query
  appeared in recent searches.
- New York details loaded its photo, description, real places and live weather.
  At capture time it showed Clear, 3.4 degrees, and 3.1 / 8.4 degrees. These are
  captured service values, not fixed marketing claims.
- Central Park opened dedicated sight details with its actual image, rating,
  hours, field notes, Listen and Map controls.
- Plan displayed the correct signed-out “No trips yet” state, in light/dark.
  A populated Planner was **not** created or modified in this APK session.
- Keepsakes displayed its real signed-out empty state. Profile displayed the
  guest passport; its theme switch changed the appearance.
- Home -> welcome -> Sign in displayed the full journal form. No form was
  submitted and no account/backend data was changed.
- App process remained alive. Session logcat contained zero `FATAL EXCEPTION`,
  `Fatal signal`, `Unhandled Exception`, `permission-denied`,
  `Build scheduled during frame`, or `RenderFlex overflowed` matches.

Local build/log evidence, not committed:
`/private/tmp/tripso-landing-release-build.log`,
`/private/tmp/tripso-landing-android-logcat.txt`.

## Real screenshot provenance

All WebP assets are resized encodings of real captures, without drawn or
generated app UI. Phone frames are CSS shells around those images.

| Asset under `assets/screenshots/` | Source / state |
| --- | --- |
| `onboarding-dark.webp` | This release APK, Android intro page 1 |
| `home-light.webp`, `home-dark.webp` | This release APK, Home |
| `search-dark.webp` | This release APK, Central Park search result |
| `city-dark.webp` | This release APK, New York and live weather |
| `sight-dark.webp` | This release APK, Central Park |
| `keepsakes-light.webp` | This release APK, real empty Keepsakes |
| `profile-light.webp` | This release APK, guest Profile |
| `signin-light.webp` | This release APK, Sign in verification capture |
| `plan-empty-dark.webp` | This release APK, signed-out Plan verification capture |
| `planner-ios-light.webp` | Earlier release verification on iPhone 18 Pro / iOS 27, UDID ending 3D31; real retained-user Luxor trip, from `tripso-release-auth-light-planner.png` |

The eight-item gallery shows intro, Home, Search, city, sight, populated iOS
Planner, Keepsakes and Profile, in that order. The iOS provenance is stated in
its caption and gallery note. The two banner phones use the same real Home and
city captures. Other captures are retained as supporting evidence, not all
displayed in the gallery. The iOS Planner's trip dates, countdown and amounts
are historical captured user data; no synthetic trip was created for the page.

## Every numeric page claim and its source

| Page value | Source / qualification |
| --- | --- |
| 2.1.0, build 3 | `pubspec.yaml` version line, independently confirmed by `aapt dump badging` on this APK |
| 118.10 MB; 118,099,808 bytes | Local artifact file size, decimal MB rounded to two places |
| SHA-256 fingerprint | SHA-256 of the exact installed artifact; rechecked before committing docs |
| 8 December 2026 / 08-12-2026 | Actual local build/preparation date, explicitly a candidate date rather than a published-release date |
| Android 7.0 / API 24 | APK manifest `sdkVersion:'24'`; Android API-level mapping |
| iOS 15.0 | Runner `IPHONEOS_DEPLOYMENT_TARGET = 15.0` in `ios/Runner.xcodeproj/project.pbxproj`; no downloadable iOS build offered |
| 20 countries / 59 cities / 236 places / 59 plans | Fresh aggregate recount of all 20 country JSON files in the ignored local `tripso_seed_v3_prep/assets/data/seed_v3/` source; 59 distinct city IDs. Page explicitly calls these base-catalogue counts, not live database totals |
| Pixel 10 Pro / iPhone 18 Pro | Actual emulator/simulator names used for the captures, not performance or compatibility claims |
| Numbers visible inside screenshots | Real data, screen state and device clock at capture time; not separately invented, edited or represented as store ratings/downloads. Includes live weather, seed place ratings/hours and the retained user's iOS trip |

There are no fabricated store stars, reviews or download totals. The page
plainly says the app has not been published to either store. No ads or purchase
integration was found in dependencies or app flows. Account profile, plan and
wishlist storage was checked in the Firebase calls; local preferences retain
theme, recent searches and packing choices. Analytics and crash/performance
reporting are disclosed: `firebase-analytics` is present in Android and Sentry
initialization is present in the app. The page does not claim zero collection.
GitHub Issues support was verified enabled on the repository.

## Layout verification

Root cause: a 90px circular postmark rotated -8 degrees and positioned at
`left: -29px` painted to x=-1.825px on mobile. The viewport therefore gained
two pixels of horizontal scroll. The mobile postmark now has `left: 0` and its
ticket/badge have maximum-width constraints; global border-box remains active.
No body overflow hiding was added.

The initial broad scrollWidth check also flagged the ticket's intentional
pseudo-element notches. The final check measures **content**, not decorative
pseudo-element scroll bounds: every rendered text-node line fragment and every
heading, paragraph, button, link, summary, code block and image is checked
against the viewport and any clipping ancestor. The SHA-256 disclosure is
opened during the check. Each of the eight gallery items is individually
scrolled fully into view and checked; adjacent peeking items are intentional
horizontal-gallery content, not document overflow. All images are decoded and
fonts loaded before measuring.

| Viewport px | Document scrollWidth px | Clipped content | Text nodes / elements | Gallery items checked |
| --- | --- | --- | --- | --- |
| 320 | 320 | None | 136 / 56 | 8 |
| 360 | 360 | None | 136 / 56 | 8 |
| 390 | 390 | None | 136 / 56 | 8 |
| 402 | 402 | None | 136 / 56 | 8 |
| 430 | 430 | None | 136 / 56 | 8 |
| 1440 | 1440 | None | 137 / 57 | 8 |

At 320px the rotated badge bounds are x=27.175 through 128.825px. No actual
content is cut. The gallery Next control changes its scroll position; no
browser runtime exceptions occurred. All images and all four self-hosted fonts
loaded. The disabled download button has no href. Desktop and 320px full-page
screenshots were visually inspected. Local measurements/captures:
`/private/tmp/tripso-landing-width-verification.json` and
`/private/tmp/tripso-landing-verified-{width}.png`.

Favicons were derived directly from `assets/images/app_icon.png`:
ICO with 16/32px entries, PNG 16x16 and 32x32, apple-touch-icon 180x180.
The landing app icon is the same source. Self-hosted fonts include their OFL
licenses; the page makes no external font or analytics requests.

## Publishing remains approval-gated

1. User approves and merges the landing PR into master.
2. Create GitHub Release `v2.1.0` from the approved app source and attach this
   exact verified APK; recheck bytes and SHA-256 before uploading.
3. Replace the disabled download button with the actual Release asset URL and
   update the candidate/download-availability copy through review.
4. Enable GitHub Pages from `master` / `docs` after approval.
5. Verify the live RTL page, mobile widths, gallery, icons and download URL;
   download the published asset and confirm its hash matches this evidence.

No Release publishing, Pages enablement or GitHub PR merge is performed as part
of this task. The APK, credentials, seed folder and local design references are
not part of the commit. Pre-existing SwiftPM lockfile changes are left unstaged.
