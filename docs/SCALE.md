# TRIPSO scale hardening (Stage 2)

Honest ceiling: a million concurrent users is impossible on the free
tier and is not promised. Goal = scale-ready architecture + cost/abuse
protection + graceful degradation. No paid upgrade without Hussein's
word.

## Reads per screen (before → after Stage 1+2)

| Screen | Before | After |
|---|---|---|
| Cold open / Explore | cities ~77 docs every tab tap | cities once, 10-min TTL + dedupe (Stage 1); bundled snapshot seed = 0 reads for seed cities; Firestore cache capped 100 MB |
| City open | places of that city | same, paginated rendering 20/page |
| Search exact city | all cities' places (pre-2.6.2) | that city's places only, debounced 350ms, stale requests dropped, results paginated |
| Search global | — | parallel batches of 8 cities, catalogue cached in memory per session |
| Plans/wishlist | owner docs | same (owner-only rules) |

## Static catalogue distribution

Implemented in repo: versioned JSON snapshot asset
(`assets/catalogue/cities_snapshot.json`, seed subset v1) +
cache-first loader with version pick (`catalogue_snapshot.dart`) +
Firestore fallback. Owner step to finish: export the full cities
collection to the same JSON shape, publish it as a static file
(GitHub Pages), bump `version`; the app then needs one static fetch
instead of ~77 document reads per cold open.

## Local load simulation (mock/static, honest)

`python3 tool/load_simulation.py` on the VM (localhost, 1 KB snapshot):
concurrency 10 → 100 requests, 64 rps, 0 errors; concurrency 25 →
250 requests, 202 rps, 0 errors. Limits: localhost static file only;
no Firestore, no real network, no device. It proves the static path
is cheap, not that production scales. Firestore Spark quotas
(~50k reads/day) remain the real ceiling until static distribution
is published.

## Indexes

`firestore.indexes.json` (sharedPlans member/invite queries).
Deploy is Hussein's console/CLI step:
`firebase deploy --only firestore:indexes`.

## Security rules

Untouched in Stage 2. The 3 legacy always-false comparison warnings
(lines ~52/57/117) stay until rules tests run on the Firestore
emulator (not available in VM) proving private access is unchanged.
Do not weaken: public read = catalogue only; user data owner-only;
shared plans role/shape checked.

## Abuse / degradation

Debounced + deduped search, bounded cache, pagination, retry with
backoff + jitter, fail-open Remote Config, offline cache states.
`firebase_app_check` proposed to Hussein by name, NOT added.
