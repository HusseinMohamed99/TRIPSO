# TRIPSO

**TRIPSO** is a Flutter travel companion app: explore cities and sights,
follow ready-made "best plans", build your own multi-day trip plan, and
keep the places you love in a wishlist.

This README describes the **Sunset Explorer revamp (v2.0.0)** — a staged
rebuild of the original 2022–2025 codebase in the same expert, multi-commit
style as the BodyLab revamp: fix the foundation first, then the design,
then new features, then docs and tests.

> **Status note:** the code in this repo was prepared and reviewed without
> a Flutter/Dart SDK in the working environment, so it is **not compiled
> or tested here**. The first `flutter run` on your machine is the real
> test — please send back any build error and it will be fixed.

## 2.1.0 Atlas Journal (2.1.0+3)

- Paper-and-ink light/dark themes use DM Serif Display, Outfit, and mono data text.
- A compass splash and app icon accompany the three-page onboarding.
- Unified Home, recent searches, and city/sight details retain live weather.
- Ticket-style plans include the departure countdown, packing checklist, and budget ledger.
- Keepsakes, passport-style profiles, and journal auth forms share the new tokens.
- Regression tests cover plan loading, incomplete hours, narrow layouts, and profile edits.

## Features

- **Explore cities** — browse cities by country (Egypt, Italy, France,
  UAE) and by popularity, with a hero carousel and city cards.
- **Sights** — sights per city with photos, history, opening hours,
  ticket prices and ratings; tap to hear the description read aloud
  (text-to-speech).
- **Historical cities** — a dedicated view for ancient/historical places.
- **Best plans** — ready-made itineraries per city ("Abu Dhabi Fast
  Visit", ...), with day-by-day stops.
- **Custom multi-day plans** — build your own plan: pick a date, then
  add sights to Day 1, Day 2, ... and manage them from My Plans.
- **Wishlist** — save sights you want to visit later.
- **Search** — find a city by name.
- **Weather** — 7-day forecast for the city you are exploring
  (WeatherAPI).
- **Profile** — edit your name, photo and details; change password;
  delete account.
- **NEW in v2.0.0 — Trip budget summary** — My Plans now shows a budget
  card above the day's stops: total ticket cost, a row per day, and a
  star on the most expensive day. Ticket prices are parsed from the
  free-form strings stored in Firestore (`"$20"`, `"20 EGP"`, `"Free"`).
- **NEW in v2.0.0 — Day timeline** — a day's stops can be shown as a
  vertical timeline (time, duration, ticket price), sorted earliest
  first, with the day's total time and total ticket cost in the footer.

## Tech stack

| Area | Choice |
| --- | --- |
| UI | Flutter, Material 3, `flutter_screenutil`, `google_fonts` (Roboto) |
| State | `flutter_bloc` (TripsoCubit) + `provider` (weather) |
| Backend | Firebase Auth, Cloud Firestore, Firebase Storage |
| Weather | WeatherAPI (`weatherapi.com`) via `http` |
| Media | `cached_network_image`, `carousel_slider`, `flutter_tts` |
| Language | Dart (`sdk: ^3.8.0`), Flutter stable |

No new packages were added in the v2.0.0 revamp — everything new is
built on packages already in `pubspec.yaml`.

## How to run

Prerequisites: Flutter stable (3.x), a Firebase project, and a free
WeatherAPI key from [weatherapi.com](https://www.weatherapi.com/).

```bash
git clone https://github.com/HusseinMohamed99/TRIPSO.git
cd TRIPSO
flutter pub get
flutter run --dart-define=WEATHER_API_KEY=YOUR_KEY
```

**About the weather key:** the old WeatherAPI key was hardcoded in
`lib/shared/service/weather_service.dart` and committed to this public
repo, so it was removed in this revamp for security. The app now reads
the key from `--dart-define=WEATHER_API_KEY=...` at build/run time.
If the key is missing, weather loading fails gracefully and the rest of
the app keeps working — but get a fresh key from weatherapi.com and
never commit it to the repo. (If you rotate the key in the WeatherAPI
dashboard, the old committed key stops working everywhere.)

Firebase setup is the standard FlutterFire flow: the project
(`tripso-ac883`) is already configured in `lib/firebase_options.dart`
and `android/app/google-services.json` / `ios/Runner/GoogleService-Info.plist`.
If you point the app at a different Firebase project, re-run
`flutterfire configure`.

## Firestore layout

```
users/{uid}                 — profile: firstName, lastName, email, phone, image, address
cities/{cityId}             — name, country, history, image, isPopular
  places/{placeId}          — name, history, image, location, timeOfDay[7],
                              tickets, address, rate, isPopular
  bestplan/{planId}         — name, city, country, pId, days[...]
wishList/{uid}/yourWishList/{placeId}
customizePlan/{uid}/Day{n}/{placeId}   — a PlanModel per stop, per day
```

Models live in `lib/model/` (`CityModel`, `PlaceModel`, `PlanModel`,
`BestPLanModel`, `WishListModel`, `UserModel`, plus the new pure-Dart
`TripBudget`/`TripBudgetSummary` in `trip_budget.dart` and `DayTimeline`/
`DayStop` in `day_timeline.dart`).

## Project structure

```
lib/
  main.dart                  — Firebase init, Bloc + Provider setup, routes
  firebase_options.dart      — generated FlutterFire options
  layout/layout.dart         — bottom nav shell (Explore / Wishlist / My Plans / Profile)
  mobile/screens/            — splash, onboarding, auth, cities, explore,
                               sights, plans, search, wishlist, profile
  shared/
    cubit/                   — TripsoCubit (cities/places/plans/wishlist),
                               sign-in / sign-up / reset-password cubits
    components/              — reusable buttons, fields, dialogs, maps utils
    styles/                  — ThemeApp (Sunset Explorer palette), asset paths
    widget/                  — grid items, plan items, BudgetCard, DayTimelineWidget
  model/                     — Firestore models + pure-Dart budget/timeline models
test/
  trip_budget_test.dart      — unit tests for budget parsing, summaries, timeline
```

## Revamp history (v2.0.0)

| Commit group | What it did |
| --- | --- |
| **C1 — Foundation** | Fixed the crash-prone spots (search with no results, forced `!` on nullable models), removed the hardcoded Abu Dhabi/Aswan defaults, took the WeatherAPI key out of source, stopped the always-on wakelock, and cleaned up dead/abandoned dependencies. |
| **C2 — Design** | Sunset Explorer identity: sunset `#FF6B35`, teal `#0F5257`, night `#101820`, sand `#F7EDE2`, gold `#FFB703`; real dark theme (the old one was a copy of light); redesigned Home/Cities hero and Explore screens. |
| **C3 — Features** | Trip budget summary (`TripBudget`, `TripBudgetSummary`, `BudgetCard` wired into My Plans) and day timeline (`DayTimeline`, `DayStop`, `DayTimelineWidget`), both dependency-free and unit-tested. |
| **C4 — Docs & tests** | This README, the `trip_budget_test.dart` unit tests, and the interactive HTML design preview (`tripso_ui_preview.html`). |

## Known limitations

- **Not compiled/tested here** — no Flutter/Dart SDK in the preparation
  environment. Run `flutter pub get` + `flutter run` and report the
  first error back.
- **Package id still `com.example.tripso`** — changing it needs a new
  Firebase Android/iOS app registration (new `google-services.json` /
  `GoogleService-Info.plist`), so it was deliberately **not** changed in
  this revamp.
- **Release signing** still points at the debug keystore in
  `android/app/build.gradle.kts`. A real release needs a real keystore
  and a `key.properties` file (never committed).
- **Currency**: the budget card adds ticket prices as-is and shows one
  currency symbol. If a trip mixes currencies (EGP + USD), the total
  is misleading — a future step is storing a currency per ticket.
- **Budget scope**: My Plans loads one day at a time (`getMyAllPlan`
  loads `Day$n` for the selected day), so the budget card normally
  shows that single day. A true whole-trip total needs loading all
  days — left for a follow-up, not faked here.
- **Images**: the repo carries large uncompressed photos (~95 MB).
  Compressing them to WebP is planned but not done in this revamp.
- **Maps**: "Go" opens the location in an external maps app
  (`url_launcher`). There is no in-app map yet.
