# Versioned static catalog — design (approved direction, not yet migrated)

Problem (Phase 00 audit): Firestore catalogue reads ~110–150 docs/cold start
(before stage 6) and ~591/search. Stage 6 cuts startup to one cities fetch
(~73) with client-derived subsets and caches search per session, but the
ceiling is still hundreds of DAU on the free quota.

Target: public catalogue (cities/places/best plans) as versioned static JSON
hosted on GitHub Pages (docs/catalog/v{N}.json + manifest with version,
generatedAt, counts, sha256). App: bundled fallback copy + conditional fetch
of manifest; download new version only when changed; cache locally; honest
"catalog updated <date>" in UI. Firestore remains only for user data
(users/wishList/customizePlan). Reads per cold start -> ~1 (user doc).

Pipeline (zero budget): source data in repo (catalog/ JSON, reviewed in PRs)
-> validation script (schema, duplicates, geography, image license/provenance
fields required) -> CI publishes versioned JSON -> app picks it up.
No direct production deletion: cleanup/expansion changes land as data PRs
with a dry-run mapping report (old id -> canonical id, removed/renamed,
affected saved-plan/wishlist references) and owner approval before the
publish step. Saved entries referencing removed ids render by stored name
with an honest unavailable note (existing behaviour).

Sequencing after foundation (owner-approved catalog plan):
1. Cleanup: 7 deterministic duplicates, semantic candidates verified
   individually, geography fixes (Monaco/Vatican/Abu Simbel etc.), naming.
2. Egypt-first expansion: Sharm El Sheikh, El Gouna, Dahab, Marsa Alam,
   Fayoum — verified licensed data only (Wikidata/Wikimedia/OSM/official,
   provenance per field).
3. Image rights replacement for Google-collected catalogue images:
   inventory per image (url, place, replacement candidate, license, author)
   -> replace with documented licensed images or remove the place/image.
   Never mass-replace blindly.
