<img src="docs/assets/cover.svg" width="100%" alt="TRIPSO — Your trip, your way. 72 cities, 549 places, 59 plans" />

<div align="center">

# TRIPSO

**Your travel companion — explore cities, follow ready-made plans, and build your own multi-day trip.**

A paper-and-ink travel journal for your pocket: 72 cities, 549 places and 59 ready-made itineraries, in Arabic and English, light and dark.

[![Download Android APK](https://img.shields.io/badge/Download-Android%20APK%20v2.6.0-1B7F5A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/HusseinMohamed99/TRIPSO/releases/download/v2.6.0/tripso-2.6.0-arm64-v8a.apk)
[![Landing page](https://img.shields.io/badge/Landing%20page-Visit-0F2A43?style=for-the-badge&logo=googlechrome&logoColor=white)](https://husseinmohamed99.github.io/TRIPSO/)
[![Privacy policy](https://img.shields.io/badge/Privacy-Policy-5B4A2F?style=for-the-badge&logo=shield&logoColor=white)](https://husseinmohamed99.github.io/privacy/tripso/)

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/State-Riverpod-6E56CF)
![Firebase](https://img.shields.io/badge/Backend-Firebase-FFCA28?logo=firebase&logoColor=black)
![Tests](https://img.shields.io/badge/Tests-290%20passing-2EA44F)
![Release](https://img.shields.io/badge/Release-v2.6.0%2B11-blue)

*Huawei AppGallery submission is currently in review; until it is approved, the signed Android APK above is the official download.*

</div>

## Screenshots

| Home | City | Sight | Planner |
| --- | --- | --- | --- |
| <img src="docs/assets/screenshots/home-light.webp" width="200" alt="TRIPSO home screen, light theme" /> | <img src="docs/assets/screenshots/city-dark.webp" width="200" alt="TRIPSO city screen, dark theme" /> | <img src="docs/assets/screenshots/sight-dark.webp" width="200" alt="TRIPSO sight details, dark theme" /> | <img src="docs/assets/screenshots/planner-ios-light.webp" width="200" alt="TRIPSO trip planner" /> |

| Onboarding | Search | Keepsakes | Profile |
| --- | --- | --- | --- |
| <img src="docs/assets/screenshots/onboarding-dark.webp" width="200" alt="TRIPSO onboarding" /> | <img src="docs/assets/screenshots/search-dark.webp" width="200" alt="TRIPSO search" /> | <img src="docs/assets/screenshots/keepsakes-light.webp" width="200" alt="TRIPSO keepsakes" /> | <img src="docs/assets/screenshots/profile-light.webp" width="200" alt="TRIPSO passport-style profile" /> |

## What TRIPSO does

- **Explore** — browse 72 cities and 549 places with photos, history, opening hours, ticket prices and ratings; hear a sight's story read aloud with text-to-speech.
- **Ready-made plans** — 59 curated itineraries with day-by-day stops, a departure countdown, a packing checklist and a budget ledger.
- **Build your own trip** — pick a date, add sights to Day 1, Day 2, … and see each day as a timeline with total time and ticket cost.
- **Live weather** — current conditions for the city you are exploring, including when you open a shared city link.
- **Wishlist & keepsakes** — save the places you love and keep trip memories in one place.
- **Share beautifully** — identity-styled share cards with deep links that open the exact city, sight or plan in the app, cold start included.
- **Your data, backed up** — export/import a real backup file, or back up to your own Google Drive (app-data folder only).
- **Modern sign-in** — email, Google, guest mode, and passkey sign-in backed by a Cloudflare Worker.
- **Arabic & English** — full RTL support with Arabic search, in light and dark paper-and-ink themes.

## Engineering highlights

- **State management** — Riverpod notifiers for catalog, plans, wishlist, auth and weather; no `setState` spaghetti.
- **Backend** — Firebase Auth, Cloud Firestore and Storage, with security rules for shared plans.
- **Passkeys** — WebAuthn registration/sign-in served by a Cloudflare Worker + D1 database on a custom relying-party domain.
- **Deep linking** — custom-scheme and HTTPS app links with verified association files, handled on cold and warm starts.
- **Content quality** — live catalog filtering drops places with dead images or missing essential data; images are cached with shimmer placeholders and a compass fallback.
- **Quality gates** — `flutter analyze` at zero issues, 290 automated tests (including Arabic user-journey goal tests), and CI on every pull request; releases are signed, split-per-ABI APKs verified before publishing.

## Tech stack

| Area | Choice |
| --- | --- |
| UI | Flutter, Material 3, `flutter_screenutil`, DM Serif Display + Outfit |
| State | `flutter_riverpod` |
| Backend | Firebase Auth, Cloud Firestore, Firebase Storage |
| Passkeys | Cloudflare Workers + D1 (WebAuthn) |
| Backup | Google Drive `drive.appdata`, file export/import |
| Weather | WeatherAPI via `http`, key injected at build time |
| Media | `cached_network_image`, `carousel_slider`, `flutter_tts` |
| Language | Dart `^3.13.0`, Flutter stable |

## Run it locally

Prerequisites: Flutter stable, and a free [WeatherAPI](https://www.weatherapi.com/) key for live weather.

```bash
git clone https://github.com/HusseinMohamed99/TRIPSO.git
cd TRIPSO
flutter pub get
flutter run --dart-define=WEATHER_API_KEY=YOUR_WEATHERAPI_KEY
```

The weather key is never committed to this repository — it is injected at build time with `--dart-define`. Without it, weather loading fails gracefully and the rest of the app keeps working.

Firebase is already configured for the `tripso-ac883` project (`lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`). To point the app at your own Firebase project, run `flutterfire configure`.

## Project structure

```
lib/
  main.dart                  — Firebase init, Riverpod container, routes
  firebase_options.dart      — generated FlutterFire options
  layout/                    — bottom-nav shell (Explore / Wishlist / My Plans / Profile)
  mobile/screens/            — splash, onboarding, auth, cities, sights,
                               plans, search, wishlist, profile
  shared/
    cubit/                   — Riverpod notifiers (catalog, plans, auth, weather)
    components/              — reusable buttons, fields, dialogs
  model/                     — City, Place, Plan, User models + pure-Dart
                               budget and day-timeline logic
docs/                        — landing page, privacy page, release notes,
                               architecture and security documents
```

## About this project

TRIPSO began as my graduation project (2022–2023) and has since been revived and rebuilt into a production-quality product: a full redesign, Arabic localization, passkey sign-in, Drive backup, deep-link sharing, and a signed public release — each stage shipped through reviewed pull requests with green CI.

Built by **Hussein Mohamed**, Mobile Developer (Flutter) — [Portfolio](https://HusseinMohamed99.github.io) · [LinkedIn](https://www.linkedin.com/in/husseinmohamed99/) · [GitHub](https://github.com/HusseinMohamed99)
