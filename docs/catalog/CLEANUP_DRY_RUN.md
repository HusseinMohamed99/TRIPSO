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

## Not yet done (needs verification / owner approval)

- ~33 semantic duplicate candidates (Egyptian Museum variants, Karnak
  variants, Notre-Dame variants, ...) — verify individually with IDs,
  location and sources before merging.
- Abu Simbel / Edfu / Kom Ombo / Versailles / Neuschwanstein etc. as
  separate destinations with nearby/day-trip relations.
- Static catalog JSON migration (manifest step 1 in docs/catalog/).
- Egypt-first expansion and image-rights replacement inventory.
