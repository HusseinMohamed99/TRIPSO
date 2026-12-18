# TRIPSO — DESIGN.md (binding design identity, revamp 2026-12)

> This file is the single binding source for TRIPSO's visual identity. Every
> human or coding agent building TRIPSO UI must follow it exactly. If a screen
> disagrees with this file, the screen is wrong. Changes to this file need
> Hussein's approval. Preview: `~/workspace/your_files/tripso-revamp-preview.html`
> (design preview with real city/place photos, not the running app). Status: awaiting Hussein's verdict.

## 1. Identity concept — «المسار» (The Route)

TRIPSO is a living route, not a paper journal. The whole app is one journey
line: a dashed route with station dots runs through onboarding, home, planner
days and trip mode. Cities and places are **stations** on that line; the user
is always moving along it. Bold deep-navy + cobalt with coral pin drops and
sunny amber signals — the colors of transit maps, departure boards and map
pins, redrawn chunky and friendly. Big heavy Arabic display type, oversized
rounded shapes, original pin/compass/route icons. Creative and catchy, never
plain or formal.

This replaces the rejected Atlas paper/ink look (cream paper, serif display,
stamps/tickets). The change is structural, not a recolor: new navigation
(standard docked bottom bar, familiar app pattern), new card division (station
cards on a route spine), new typography (heavy geometric Arabic display, no
serif), new icon style (original colorful duotone travel icons, round-3).

## 2. Who the user is, and the job of the app (ctrl-ux)

- **User:** Arabic-first traveler (Egyptian dialect friendly copy), plans trips
  on the phone, often as a guest, may change phones, may be on slow network.
- **App job:** pick a destination → know its places/weather → arrange days in
  one plan → travel with it. Every screen has ONE primary action; everything
  else is visually quieter.
- **Per-screen job** is listed in PLAN.md's checklist; a screen that tries two
  jobs gets split or demoted to a sheet.

## 3. Color tokens

### Light
| Token | Hex | Use |
|---|---|---|
| `mist` | #EEF3FF | app background (cool mist, never cream) |
| `surface` | #FFFFFF | cards, sheets |
| `ink` | #0B1E3A | primary text, navy blocks |
| `inkSoft` | #43597A | secondary text |
| `cobalt` | #2456E6 | primary action, route line, links |
| `cobaltDeep` | #173A9E | pressed / gradient end |
| `coral` | #FF5A3C | pin drops, destructive, live signals |
| `sunny` | #FFB020 | ratings, weather sun, highlights |
| `teal` | #00A896 | success, free/open, done states |
| `line` | #D8E2F5 | borders, dividers |
| `chipBg` | #E3EBFF | unselected chips |

### Dark
| Token | Hex | Use |
|---|---|---|
| `night` | #071426 | app background |
| `nightSurface` | #0E2242 | cards, sheets |
| `nightLine` | #1E3A66 | borders |
| `paperText` | #EDF3FF | primary text on dark |
| `paperSoft` | #9FB4D8 | secondary text on dark |
| cobalt/coral/sunny/teal | same hues, +8% lightness where needed for contrast | accents |

Rules: text on cobalt/coral/ink is white. Coral is a signal, not a background
for long text. No gradients except the hero route block (cobalt→cobaltDeep)
and the share card. Contrast floor: 4.5:1 body text, 3:1 large text/icons.

## 4. Typography

- **Display/headings:** heavy geometric Arabic sans (800 weight), tight leading
  (1.15), sizes 28/24/20. Latin display matches weight. No serif anywhere.
- **Body:** 15–16, weight 400/500, leading 1.6 Arabic / 1.5 English.
- **Labels/chips:** 12–13, weight 700. No ALL-CAPS eyebrow labels, no
  letter-spaced kickers.
- **Numbers:** tabular figures for prices, budgets, countdowns, weather.
- Flutter phase: bundle the chosen Arabic+Latin family as assets (offline,
  no runtime font fetch); family name confirmed with Hussein before bundling —
  no new package needed for bundled fonts.

## 5. Shape, spacing, elevation

- Radius scale: station cards 24, hero blocks 28, sheets 28 top, chips/buttons
  pill (999), icon tiles 16, inputs 18. One radius per hierarchy level — not
  the same radius on everything.
- Spacing: 4-pt grid; screen padding 20; card padding 16–18; section gap 24.
- Elevation: flat with 1.5px `line` borders; one soft navy shadow only under sheets. No grey SaaS shadows on every card.
- The route spine: 3px dashed cobalt line with 12px station dots (white core,
  cobalt ring; current station coral-filled). It is structural (sequence),
  never decoration on non-sequential content.

## 6. Navigation & layout rules

- **Bottom nav (round-2, 2026-12-18: Hussein rejected BOTH the floating pill
  AND the route-line station bar — "وحش جدًا", wants it like the famous apps):**
  standard docked full-width bar, Airbnb/Instagram/YouTube pattern. White in
  light, nightSurface in dark, hairline top border, five equal items
  (اكتشف، خطتي، بحث، المحفوظة، حسابي) with TRIPSO identity icons above
  always-visible labels (اكتشف=compass, خطتي=route, بحث=magnifier,
  المحفوظة=heart, حسابي=user). Active item: full-color duotone icon +
  cobalt bold label; inactive: same icon desaturated/softer + quiet label —
  still pretty, never a plain grey glyph. NO floating button, NO route-line
  decoration, NO station dots, NO visual tricks. Layout/behavior must feel
  instantly familiar; identity lives in the icons and color only.
- **Many choices = ONE horizontally scrollable row** (categories, filters,
  countries, days). Never wrap, never orphan item, never stacked rows. A
  filter summary row + bottom sheet holds grouped filters.
- **Station cards:** place/city rows hang off the route spine with a station
  dot; primary info first (name, city, category), meta second (rating, ticket
  state), one trailing action (save pin / chevron).
- Headers: back button in a white circle, big title, one subtitle line max.
  No app-bar chrome duplication.
- Sheets for secondary jobs (filters, share, date pick, place actions);
  dialogs only for destructive/irreversible confirms.

## 7. Icons — original colorful duotone, identity-led, build-time vector

- Round-3 (2026-12-18, Hussein: «استخدام ايقونز احلي من دي»): the plain
  single-weight line set is replaced by an original **colorful duotone**
  system — soft filled rounded shapes, two tones + one small highlight for
  subtle depth, never childish, never 3D clip-art, never emoji/stock.
  45 icons: appmark, pin, compass, route, search, heart, user, near, map,
  landmark, wave, food, lens, ticket, suitcase, passport, journal, station,
  sun, moon, bell, share, download, cloud, mail, lock, key, shield, users,
  wallet, globe, cal, clock, gear, edit, refresh, listen, trash, alert,
  wifiOff, check, x, plus, chevL, chevR. Full sheet with Arabic names is in
  the preview («لوحة الأيقونات الجديدة») before the screen tabs.
- Construction: 24px grid, ~2px safe padding, corner radius 3–4 on bodies,
  one visual weight across the set; silhouette must read instantly at
  19–26px (chips 19, cards/tiles 25, bottom nav 26, quick tools 31,
  empty states 54). Directional chevrons stay clean bold strokes and follow
  §8 exactly; check/x/plus are clean utility strokes in identity colors.
- Category color identity (harmonious with «المسار»): cobalt = explore/
  structure, coral = place/save/signal, sunny = weather/ticket/time,
  teal = near/nature/success, sky = cloud/globe. Each icon carries its own
  main/accent/tint/deep palette; on cobalt/coral/navy buttons and selected
  chips the palette inverts to white + sunny so contrast never drops.
  Bottom nav: active = full color, inactive = desaturated/softer same icon.
  Light and dark both verified; tiles stay pale so color pops.
- App icon: `appmark` — dotted route rising from a teal start station through
  a sunny station to a coral pin, on a cobalt gradient rounded square with a
  sunny ring. Judged small among other apps (preview step 1) first.
- Pipeline (link 2): export each icon as its own SVG asset with literal
  colors (preview uses CSS variables + one symbol sprite for size only),
  compile at build time via the already-present `vector_graphics_compiler`
  transformer (as `compass_mark.svg` already is); runtime renders compiled
  vectors. No runtime tinting of duotone icons except the nav inactive
  desaturation state. Every icon is test-rendered at 19/24/32px before
  shipping; unsupported SVG features fail the build check, not silently
  blank on screen. No new package.

## 8. RTL / LTR rules

- Arabic is first-class RTL; English mirrors fully. Use logical directions
  (start/end) everywhere.
- Directional arrows (round-2 audit 2026-12-18, Hussein flagged them twice —
  binding): UI navigation mirrors with reading direction — Arabic RTL: back
  RIGHT, forward/next LEFT at the END side of its button, list-row chevron
  LEFT, section "more" chevron LEFT, calendar previous-month RIGHT /
  next-month LEFT, planner next-day LEFT, onboarding skip/next LEFT, carousel
  peek on the LEFT, progress fills right→left, first tab at the RIGHT.
  English LTR mirrors exactly. MAPS AND GEOGRAPHY NEVER MIRROR: the location
  map, hero route overlay, splash/share route, route/compass/near icons keep
  the same physical direction in both languages (pin top-right, navigation
  arrow up-right, Alexandria NW of Cairo on the map). No CSS scaleX flipping
  anywhere — each arrow is drawn pointing its final direction.
- Numbers, prices, times keep Latin digits with Arabic labels; phone/date
  fields stay LTR inside RTL screens.
- Mixed-direction strings (city names, links) are isolated so punctuation
  never jumps.

## 9. States are designed, not improvised

Every list/screen ships: loading skeleton (station-shaped shimmer), empty
(one clear next action), error (plain words + retry), offline (what still
works + retry), success toast. Background work (backup/Drive) shows progress
in-app and in a notification; leaving the screen never cancels it silently.

## 10. Motion

- One orchestrated moment: the route line draws itself on splash/onboarding
  and when a plan is created. Elsewhere motion answers the user's action
  (sheet rise, pin drop on save, station fill on day complete). Respect
  reduced-motion. No fade-up on every card.

## 11. Do / Don't

**Do:** route spine for sequences, coral only as signal, one primary action
per screen, real content only (real cities/places; unverified data shown as
unavailable, never invented), honest states, big touch targets ≥48.

**Don't (rejected by Hussein — never re-propose):** Photography-First,
Warm Concierge, Price-Signal, Press look, مصر/العرب/العالم tabs, the drawn
27-screen preview, warm-cream + serif + terracotta, SaaS card kit, Atlas
paper/ink/stamps, emoji icons, wrapping chip rows, plain/formal layouts,
invented ratings/prices/counts.

## 12. Enforcement (links 7+8+9)

- This file + the approved preview are the contract. Implementation is a
  screen-by-screen checklist (PLAN.md); tokens on the old structure ≠ done.
- Before any "done": open the real app/preview, walk every screen visually,
  compare against the preview, list differences, fix them.
- Design scoring loop: clarity, identity, hierarchy, RTL correctness,
  one-primary-action, consistency — bounded rounds (max 3), scores reported
  honestly.

## 13. App icon & journey order

- **App icon:** `appmark` (round-3) — cobalt gradient rounded square, white
  dotted route from a teal start station through a sunny station to a coral
  pin, sunny ring. Judged on the phone home screen (preview step 1) among
  other apps, small size first.
- **Journey order is part of the design:** main first-run path is FIVE
  screens only — phone home + icon → splash → onboarding 1 → onboarding 2
  (interests merged in) → Home as guest. Sign-in/sign-up/reset/welcome-back/
  maintenance/location-permission/location-denied are ALTERNATIVE branches,
  grouped and labeled «بديل — مش في الطريق الأساسي», never sequential steps
  before the app. Then each flow to its end with states inside their flow.
  Preview screens are numbered with flow names; implementation and the
  product document follow the same order.

## 14. Account restore is invisible (2026-12-18, Hussein's edit)

- NO passkey talk to the user in sign-in, sign-up or reset-password flows:
  no passkey buttons, sheets, cards or copy there. Explaining it in auth is
  illogical to the user and is banned.
- Changing phones is silent: on the new phone the user opens the app already
  signed in — a warm «مرحبًا بعودتك» at most, with their plans/saved as left.
  No explanation of how, no setup step.
- Mechanism (infrastructure only): a restore credential created while signed
  in, transferred with the device backup, verified server-side by the
  existing passkey Worker; cleared on sign-out/account deletion. We do NOT
  use the MAC address: Android apps cannot read the real MAC since Android 10
  and it is randomized per network — unreliable and not permitted. Detection
  is the transferred restore credential itself.
- Biometric unlock, if shown at all, lives only deep in account settings in
  plain language («الدخول بالبصمة»), never in auth flows.

## 15. Real photos (2026-12-18, Hussein's edit)

- City/place cards, heroes, onboarding, share card and memory screens show
  REAL photographs of the actual city/place, never drawn scenes. Preview
  photos are Wikimedia Commons (app seed catalogue first), embedded optimized
  so the file opens offline; attribution/licenses recorded in PLAN.md.
- Implementation: only images with known rights (image-rights gate),
  compressed/bounded decode, lazy below the fold. No invented ratings/prices.

## 16. Location-first home (round-2, 2026-12-18, Hussein's edit)

- The place the user travels FROM is shown in front of him: Home/explore map
  card with his photo/avatar as the pin at his location, destination pins
  carrying real place photos, and the route line from him to the suggested
  destination. «قريب منك» suggestions ordered by real distance from him.
- Permission is asked in context (on the map card / Near Me), plain Arabic,
  why + skip option, never blocking: «مش دلوقتي» continues fully. Denied or
  location-off has a designed fallback (choose a city manually).
- Privacy in plain words on the ask itself: location is used on the device
  to order what's near, not saved, not sent anywhere, revocable in settings.
- Map geography never mirrors with language (see §8). Preview example is
  labeled Cairo; distances are computed from real coordinates or labeled
  approximate example — never invented.
- Graphic/UX lenses (expert product + UX/UI + graphic, Hussein's order):
  product = short journey, one primary action, no technical explanations;
  UX/UI = familiar patterns, standard nav, correct arrows, complete states,
  ≥48 touch targets, contrast floor; graphic = one identity system (icon,
  heavy Arabic type scale, balanced color, 4-pt spacing, real photos with
  readable gradient crops, original colorful duotone icons, one construction system).
