# TRIPSO Remote Config — Hussein's control panel

Firebase Remote Config (project `tripso-ac883`) is how Hussein controls
update prompts, maintenance, the seasonal app icon and occasion banners
without shipping a new build. Code: `lib/shared/services/remote_config_service.dart`
(values + on-device cache) and `lib/shared/services/app_gate.dart`
(decisions, pure logic). UI: `lib/shared/widget/app_gate_screens.dart`.

## Safety rules (fail-open)

- Every key has a safe default below. If the network fails and nothing
  was ever fetched, the app opens normally: no forced update, no
  maintenance screen, original icon, no banner.
- After a successful fetch, last-known values are cached on the device
  (`tripso_rc_cache_*` preferences) and reused if a later fetch fails.
- Unparsable versions and non-https update URLs are ignored (treated as
  "no gate" / landing-page fallback) — a typo in the console can never
  lock users out or send them to a bad link.
- Fetch timeout 10s, minimum fetch interval 1h; startup never blocks on it.

## Key catalogue

| Key | Type | Default | Meaning |
|---|---|---|---|
| `featured_city_id` | string | `''` | City id for the "destination of the day" hero; empty = automatic pick. |
| `maintenance_mode` | bool | `false` | `true` shows the maintenance screen instead of the app. Wins over forced update. |
| `maintenance_message` | string | `''` | Message shown as-is on the maintenance screen; empty = localized default copy (ar/en). |
| `maintenance_until` | string | `''` | ISO date/time (e.g. `2026-12-19T09:30:00+02:00`); shown as "expected back by …" when valid, hidden when empty/invalid. |
| `min_supported_version` | string | `2.0.0` | Oldest allowed version (`x.y.z`). Below it: blocking forced-update screen with the official update button. Raise only when an old version is genuinely broken (e.g. 2.6.1 search). |
| `recommended_version` | string | `''` | Below it (but at/above minimum): dismissible optional-update prompt. "Later" snoozes 3 days for that version only. Empty = no prompt. |
| `update_url` | string | `''` | Official update link (store/landing). Must be `https://` with a real host; anything else falls back to `https://husseinmohamed99.github.io/tripso/`. |
| `seasonal_icon_variant` | string | `''` | Seasonal «المسار» icon variant Hussein selects for an occasion: `''` = original icon, `ramadan`, `eid_fitr`, `eid_adha` (extensible). Unknown ids fall back to the original. The user never changes the icon; no religious dates are hardcoded — Hussein sets this when he decides. Icon switching itself is Stage 3. |
| `occasion_banner_enabled` | bool | `false` | Master switch for the occasion banner on app open. |
| `occasion_banner_text_ar` | string | `''` | Short Arabic banner message. Empty = no banner in Arabic. |
| `occasion_banner_text_en` | string | `''` | Short English banner message. Empty = no banner in English. |
| `occasion_banner_start` | string | `''` | ISO date/time the banner starts (inclusive). Empty = no start bound. Set by Hussein per occasion. |
| `occasion_banner_end` | string | `''` | ISO date/time the banner ends (exclusive). Empty = no end bound. |
| `occasion_banner_max_shows` | int | `1` | Max times the banner shows per device (dismissible, never every launch). `<= 0` = never show. |

Banner rendering is Stage 3; Stage 1 defines/parses/tests this schema
(`SeasonalConfig` in `app_gate.dart`) so the console keys can be created
now with the defaults above.

## How to use (console)

1. Firebase console → project `tripso-ac883` → Remote Config.
2. Create each key above with its type and default, then Publish.
3. To force an update: set `min_supported_version` to the first good
   version and `update_url` to the official link. To suggest one: set
   `recommended_version`. For maintenance: `maintenance_mode=true` plus
   optionally message/until. Turn everything back to defaults to undo.
4. Changes reach devices within the 1h fetch interval (next cold start
   after that), and are cached from then on.

## Related (Stage 2, approved by name — not in this stage)

- `firebase_analytics`: product events only (app open, search,
  city/place open, save, plan create, share, backup, funnel drop-off),
  no personal data, no precise location.
- `firebase_performance`: startup/screen/network traces.
- `firebase_messaging` + `firebase_crashlytics`: also Stage 2.
- Privacy page must be updated honestly when analytics/performance/
  notifications land (Stage 2/4).
