# Egypt-first expansion candidates + image-rights inventory (draft)

Status: **published 2026-12-14, completed 2026-12-15 (stage 13).** 13 fully
sourced places in 5 destinations (Sharm El Sheikh 3, Dahab 1, Marsa Alam 2,
Fayoum 5, El Gouna 2) ship via local static catalog. El Gouna's Abu Tig
Marina and Zeytouna Beach are sourced from OpenStreetMap coordinates (ODbL,
way IDs recorded in code) with licensed Commons images; Downtown El Gouna,
Mangroovy Beach and Tamr Henna Square remain unpublished (no verified
source found 2026-12-15). 78/87 unknown-rights Egypt images replaced with
licensed Commons images at display layer; 9 remain flagged with the
replacement attempt recorded per record in the inventory. The 28 existing
Wikimedia Egypt images were license-verified per file 2026-12-15 (all
CC/CC0, author/license in inventory). Non-Egypt image inventory:
`image-rights-non-egypt-inventory.json` (542 records: 311 Wikimedia
check-license, 124 Google-collected, 107 third-party). No Firestore writes.

## Files

- `egypt-expansion-candidates.json` — 5 destinations (Sharm El Sheikh,
  El Gouna, Dahab, Marsa Alam, Fayoum), 31 candidate places. Coordinates and
  image candidates come only from Wikidata/Wikimedia Commons with source URLs,
  author and license recorded per image. Ticket prices and opening hours are
  marked `unavailable` everywhere: no official source was verified in this
  pass, so no values were invented.
- `image-rights-egypt-inventory.json` — all 115 Egypt place images currently
  in the catalogue, classified by source domain:
  - 42 Google-collected (`lh3.googleusercontent.com`/`t1.gstatic.com`) —
    rights unknown, replace.
  - 45 third-party sites (TripAdvisor, hotels, tour operators…) — rights
    unknown, replace.
  - 28 Wikimedia Commons — check license/author per file before keeping.

## Honest gaps in this pass

- SOHO Square: the Wikidata match was Soho Square, London — rejected and
  recorded as such; needs manual sourcing.
- No verified Wikidata entity found for: Abu Tig Marina, Downtown El Gouna,
  Mangroovy/Zeytouna beaches, Tamr Henna Square, Blue Hole, Lighthouse Reef,
  Dahab Lagoon, Eel Garden, Three Pools, Samadai Reef, Marsa Mubarak, Magic
  Lake, Sharm Old Market. These are listed with no coordinates/image rather
  than guessed data. El Gouna and Dahab therefore have thin verified coverage
  and need OSM/official-source research next.
- Some Commons image candidates have no license metadata returned
  (Naama Bay, Sharm El Sheikh Museum, Tunis Village destination image) —
  treat as unusable until the file page is checked manually.
- Safety/access notes still needed before publishing Dahab dive sites and
  protected areas (permits, operators).

## Next steps (owner-gated)

1. Review candidates; drop or keep per destination.
2. Source ticket/hours from official pages only, with `verifiedAt`.
3. Replace Egypt images per inventory: licensed Commons candidates with
   author/license, or remove image/place. Never mass-replace blindly.
4. Publish only through the versioned static catalog pipeline
   (see `docs/CATALOG_DESIGN.md`) with a dry-run mapping report.
