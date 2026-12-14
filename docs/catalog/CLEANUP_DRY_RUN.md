# Catalog cleanup — dry-run mapping (no production changes)

Status: display-layer only. No Firestore records deleted, no IDs changed.
Owner approval required before any publish/migration step.

## Deterministic duplicates (7 groups, hidden in lists, best record kept)

| Stored variants | Canonical display name | Scope |
|---|---|---|
| Khan El Khalili / Khan el-Khalili | Khan el-Khalili | Egypt / Cairo |
| ` Luxor temple` / Luxor Temple | Luxor Temple | Egypt / Luxor |
| Valley of the Kings / valley of the kings | Valley of the Kings | Egypt / Luxor |
| ` EIFFEL TOWER` / Eiffel Tower | Eiffel Tower | France / Paris |
| ` Pantheon` / Pantheon | Pantheon | Italy / Rome |
| ` Rialto Bridge` / Rialto Bridge | Rialto Bridge | Italy / Venice |
| ` BURJ KHALIFA` / Burj Khalifa | Burj Khalifa | UAE / Dubai |

Old -> canonical ID mapping is intentionally NOT applied yet: saved plans,
wishlist, passport and memories may reference either record. Migration
requires a dependency inventory + owner-approved publish step (see
docs/CATALOG_DESIGN.md).

## Naming cleanup (display only)

- Leading/trailing whitespace trimmed, inner spaces collapsed (47 records).
- Typo fixes: MUSUEM -> Museum, Sahl Hashish -> Sahl Hasheesh.

## Geography labels (display only)

- Monaco destination: country label France -> Monaco.
- Vatican Museums / Sistine Chapel / St. Peter's Basilica: country label
  Italy -> Vatican City (helper ready; stored under Rome, still discoverable
  from Rome).

## Semantic duplicates (verified 2026-12-15, stage 13)

Checked every same-city name pair in the live catalogue (591 places) for
token similarity; 37 candidate pairs reviewed individually. 13 groups are
the same site under two names and now share one canonical display name
(hidden in lists only, best record kept, IDs untouched): Egyptian Museum /
The Egyptian Museum, Uffizi Gallery variants, Temple of Hatshepsut /
Mortuary Temple of Hatshepsut, Ponte Vecchio / Ponte Vecchio Bridge,
Philae Temple / Philae temple complex, Saint Mark's / St Mark's Basilica,
Temple of Umm Ubayd / Umm Ubayda Temple, Santa Maria Maggiore variants,
Karnak / Karnak Temple, Saqqara / Saqqara Necropolis, Pyramids / Pyramids
of Giza, Rouen Botanical Garden / botanical garden, Gallo-Roman Museum of
Lyon-Fourvière / roman museum.

Reviewed and deliberately NOT merged (distinct places): Petra / Little
Petra / Petra Museum, Machu Picchu / Machu Picchu Mountain, Acropolis /
Acropolis Museum, Delphi site / museum, St Mark's Campanile vs Basilica,
Sharjah's three museums, Gallerie vs Ponte dell'Accademia, Cours Saleya
vs its flower market, Egyptian Museum vs National Museum of Egyptian
Civilization, Abu Dhabi malls/museums, Ferrari vs Warner Bros World.

## Not yet done (needs verification / owner approval)
- Abu Simbel / Edfu / Kom Ombo / Versailles / Neuschwanstein etc. as
  separate destinations with nearby/day-trip relations.
- Static catalog JSON migration (manifest step 1 in docs/catalog/).
- Egypt-first expansion and image-rights replacement inventory.
