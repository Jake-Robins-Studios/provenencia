# Audit row maps

**Status:** parked 2026-12-08 from S20-04's plan. Neither item changes what history records today.

## A layout create records both columns, whichever writer makes it

`sourcemetadata` writes a layout row in four places: `Set` (through `appendLayoutTx`, which records `sort_order` and `dismissed`), `insertLayoutTx` (`CreateAll`, `Apply`), `DismissSuggestion` and `Reorder`. The first two record both columns on the create. `DismissSuggestion` and `Reorder` create a row with their own SQL (`layoutDismiss`, `layoutOrder`) and record only the column they set, so the same create reads one way or another by which writer made it. One create change built from the stored row, read back after any of the four writes, would make the four read alike.

## Facets that copy an owning package's audit fields

`deleteimpact` records a facet's delete over a `col{}` list it keeps beside the facet: `rowFacet` (the metadata value and layout facets in `metadataLevelFacets`, `metadataValueFacet`), and `releaseRow` (a Citation, an Evidence graph). Each list repeats the fields the owning package's own writer puts in the create change (`sourcemetadata`'s `auditFields` and `layoutChange`, `citations`' and `evidencegraphs`' create fields). A column added to a table needs the owning package and the `col{}` list edited together, and nothing fails when the list is not.

The owned value rows have this solved: `ownedRowMaps` in `register.go` holds each table's `RowMapTx`, the same function its writer uses. The facets could do the same: each owning package exports a `RowMapTx` for its facet table, and the facet reads it, as `ownedRowMaps` does.

Touch it when a metadata, Citation or graph table gains a column, or when a facet's delete change is found to differ from its create.
