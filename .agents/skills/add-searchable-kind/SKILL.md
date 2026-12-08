---
name: add-searchable-kind
description: >-
  Registers a Provenencia catalog entity as an omnibar SearchCatalog hit kind
  (core/search registry, location mapper, field roles, FTS projector hooks,
  FakeStore, tests). Use when adding or changing searchable kinds,
  SearchHit.kind strings, WorkspaceLocation mapping for hits, Searcher
  implementations, FTS document projection for a kind, or omnibar-search.md
  registry work — not for omnibar UI chrome alone.
---

# Add a searchable kind

Catalog search is **Go-owned**: declarative kind registry + FTS5 projection +
`Searcher` behind stable `SearchCatalog` FFI. Do **not** put ad hoc `LIKE` SQL
in FFI handlers or build a permanent Swift search engine.

Authoritative behavior: [`docs/deployment-plan/archive/spike-3/omnibar-search.md`](../../../docs/deployment-plan/archive/spike-3/omnibar-search.md).

## Checklist

```
- [ ] Kind id string stable (`source`, `source_type`, `metadata_field`, …)
- [ ] Registry entry: fields + roles (title for title/ref/label, other name, descriptor for description/key, body for rolled-up child text)
- [ ] Location mapper → WorkspaceLocation (section + deep id)
- [ ] DefaultInEverything / ContextSections (the kind a section sorts first)
- [ ] Priority orders kinds matched equally well (persons 4, events 3, places 2, organizations 2, sources 1, other 0: types, fields, Evidence graphs)
- [ ] Kind words: a handle kind's `handle(kind, priority, words…)` names the words that sort its hits first when a query holds one beside another word; each is also searched as text, held only where a word starts (`readKindWords`). They are query words, never document text
- [ ] FTS projector in core/database/searchindex (Upsert/Delete/Rebuild; unicode61 **and** trigram indexes)
- [ ] Each `MatchField` of the kind names the `searchindex.Column` it reads (`Column`), the part of the document `Upsert` stores a key for in `field_keys`; `TestRegistryFieldsNameAColumn` fails until every field names one. Ranking reads those keys, never the text.
- [ ] A `Search` doc on the table's `effects` entry: `writes.Run` reprojects the document in the write's transaction (this skill's §3 item 2); a mutator never reprojects itself
- [ ] A column the document copies from another table: an `onField` `Search` path on that table's `effects` entry and, for a vocabulary table, a row in `TestCopiedVocabularyColumnsHavePaths`
- [ ] A handle kind's match text is a `matcherByKind` entry (`core/database/searchindex/handles.go`); its location comes from `workspacelocation.sectionByKind`, which `locationFor` reads. `TestMatcherByKindIsBuilt` and `TestHandleKindsArePrimaryKinds` hold the matcher and the `handle(…)` entry to `vocabkeytest.Built(vocabkeytest.LayerSearch)`; `TestSectionByKindIsBuilt` holds `sectionByKind` to `Built(LayerLocation)`.
- [ ] A handle kind's composer records its inputs through `graphcache.InputScope` ([design](../../../docs/deployment-plan/archive/spike-14/summary-inputs.md)).
- [ ] Tagged Source body rollup when contributing child text (`note:` / `metadata:` / `filename:`)
- [ ] Swift `CatalogSearchKind` case (`TestSwiftVocabularyMatchesGo` fails without it); the compiler then asks for its `kindLabel` and `leadThumbnail` arm; a primary kind joins the shared arm that reads its `PrimaryKindDescriptor`
- [ ] FakeStore returns seeded hits for the kind in seeded order, filtered only by the requested kinds; markCatalogSessionHeld. It ranks and scores nothing: ranking is Go's and is tested in `core/search` (`.cursor/rules/swift-tests.mdc`). The compiler does not ask for the fake hits
- [ ] Package + FFI + Swift FakeStore tests
```

## Steps

### 1. Registry (`core/search/registry.go`)

Add a `KindSpec`:

| Field | Purpose |
| --- | --- |
| `Kind` | Stable wire id on `SearchHit.kind` |
| `Fields` | Match targets, each with a role (`RoleTitle`, `RoleOtherName`, `RoleDescriptor`, `RoleBody`); set `Typo` on the fields a misspelled word should still find |
| `ContextSections` | Sections that sort this kind first among hits matched as well (`sources`, `source-types`, …) |
| `Priority` | Orders kinds matched equally well, after the kind word and the section. Persons 4, events 3, places 2, organizations 2, sources 1, other 0 (types, fields, Evidence graphs). |
| `Words` | Query words that name the kind ("person", "org"; a start of one at least four letters long counts). Beside another word, they sort the kind's hits first and are also searched as text, held only where a word starts; alone, they are only text. Never written into a document. |
| `Handle` | True for Conclusion handle kinds (the primary kinds). Set only by the `handle` helper in `init`; drives member counts and the handle field map. `TestHandleKindsArePrimaryKinds` ties it to `vocabkey.PrimaryKinds()`. |
| `DefaultInEverything` | Include when no facet filter (Spike 3: true for Sources/types/fields) |

Kind constants live in `core/search/search.go`. Section strings must match
macOS `WorkspaceSection` raw values.

FTS documents map fields into columns `title` / `ref` / `secondary` / `body`
(`core/database/searchindex`). Keep roles in this registry — do not fork
role tables in SQL migrations. Ranking reads roles, never numbers: hits sort by
the share of the query's words matched, the field role, a kind word, the
section, kind priority, then cover (`rankKey`); BM25 and word rarity do not
rank.

`FuzzyShortlist` is the one global knob left in the same file (trigram
shortlist cap + Jaro–Winkler gate). Ref-shaped queries use the
docs `ref` column fast path in `FTSSearcher` (hyphens break FTS MATCH).

### 2. Location mapping

Every hit must carry a navigable `WorkspaceLocation` so S3-10 can
`go(to: hit.location)`:

| Kind | Section | Deep id |
| --- | --- | --- |
| `source` | `sources` | `source_id` |
| `source_type` | `source-types` | `type_id` |
| `metadata_field` | `metadata` | `field_id` |
| `evidence_graph` | `sources` | `graph_id`, with `source_surface` `graph` and `source_id` from `display_parent_id` |

A kind that opens inside a parent record projects the parent's id and ref into `display_parent_id` / `display_parent_ref` (and its title into `display_subtitle`); `locationFor` reads them. `locationFor` returns a `core/workspacelocation.Location`, the one Go location type search and delete impact share; a graph hit is built by `workspacelocation.Graph`.

Child text (notes, metadata values, artifact filenames) should **roll into** a
navigable root hit — do not invent note/metadata hit kinds without a
destination UI.

### 3. Projection + retrieval

1. Extend `core/database/searchindex` to build/upsert the kind’s document
   (and delete on remove). Keep **both** `catalog_search_fts` (unicode61) and
   `catalog_search_fts_trigram` in sync on Upsert/Delete/ClearAll. Bump
   `ProjectionVersion` when the document shape or index set changes so
   `searchindex.EnsureCatalog` rebuilds on Open. `Upsert` writes `folded`
   (spellings unicode61 indexes differently, from `searchindex.FoldedSpelling`)
   for every kind, and `core/search` OR-expands a query word the same way; a
   projector never writes FTS rows itself, and the trigram table keeps four
   columns.
2. Add a `Search` doc on the table's `effects` registry entry (with the parent
   fan-out, as `source_types` and `sources` do), a case in
   `searchindex.Reproject`, and a loop in `RebuildAll`. A `SearchDoc.Kind` is
   a `catalogmodel.Kind` and its path ends at `catalogmodel.TableOf` that kind.
   A column the document copies from another table gets an `onField` path on
   that table's entry (a Source document's metadata field label, a handle
   document's term label), and a vocabulary table a row in
   `TestCopiedVocabularyColumnsHavePaths`; prove a document with
   `searchindextest.AssertDocsMatchRebuild`. A new display column
   goes through `searchindex.Document`/`Upsert` and `core/search`
   `docColumns`/`scanDoc`. A kind whose document fills `secondary` or `body`
   with a declared field names that field's `searchindex.Column` in its
   `KindSpec` (`TestRegistryFieldsNameAColumn`); `Upsert` stores each part's key
   in `field_keys`, which ranking reads, so a new document needs no code in
   `core/search` to be ranked.
3. `FTSSearcher` (`DefaultEngine`) reads unicode61 FTS + docs; when the
   candidate map is still under the hit limit, expands via trigram OR shortlist
   + Jaro–Winkler gate (never full-catalog fuzzy). Empty / whitespace query →
   **no hits**; cap at `DefaultHitLimit` (50).

### 4. FFI + Mac store

- Handler already maps core hits ↔ proto (`SearchCatalog`). New kinds need no
  new Method if they fit `SearchHit`.
- Swift: `CatalogSearchHit` + `GenealogyStore.searchCatalog`; FakeStore returns
  seeded hits in seeded order for the requested kinds, with no scoring of its
  own; call `markCatalogSessionHeld`.
- Swift spells kinds once, in `macos/App/Platform/CatalogSearchKind.swift`
  (`hit.searchKind`; nil for a kind this build doesn't know). Switches on it
  are exhaustive, so a new case names each view spot. Never compare
  `hit.kind` to a string literal.
- Swift callers search through `CatalogSearchModel` (`macos/App/Features/Catalog/Search/`): kinds at init, an optional location per search (nil: no section nudge). The omnibar and Promote's find-another-record picker both use it; draw hits with `CatalogSearchHitRow`; each option passes `spokenLabel: CatalogSearchHitPresentation.accessibilityLabel(for:orders:)` (the omnibar passes the same value to `PVPopupListRow`), so VoiceOver reads the session's name order. The omnibar draws its hits on the kit popup list (`OmnibarResultsHost`) and holds its highlight in `OmnibarResultsModel`; both surfaces read `CatalogSearchModel.line` for what to show (rows, searching, no match, failure). A picker is `PVComboBox(onQueryChange:isLoading:emptyText:)` over `CatalogSearchModel(kinds:)`, as `PromoteRecordSearch` does.

Catalog RPCs use `withProjectCatalog` — see
[`use-catalog-session`](../use-catalog-session/SKILL.md). New Method →
[`add-ffi-handler`](../add-ffi-handler/SKILL.md).

### 5. Tests

| Layer | Cover |
| --- | --- |
| `core/search` | Ranking (title role > description role, share first), note rollup, section order, location, empty query, EnsureCatalog heal, typo shortlist |
| `core/database/searchindex` | Migration / FTS + trigram smoke |
| `api/ffi/handlers` | `runRPC` hit on new kind; location populated |
| `ProvenenciaTests` | FakeStore title/ref hit + location ([`add-swift-test`](../add-swift-test/SKILL.md)) |

```sh
CGO_ENABLED=1 go test -tags fts5 ./core/search/... ./core/database/searchindex/... ./api/ffi/...
```

## Do not

- Add searchable kinds only in Swift / FakeStore without Go registry
- Return hits without a `WorkspaceLocation` the Mac can `go(to:)`
- Open the catalog outside `withProjectCatalog` / `catalogsession`
- Ship Files / Artifact / Interpretation kinds before destinations exist
- Reintroduce a live-table naïve scan as the product Searcher

## Related

- Hit navigation: [`add-workspace-location`](../add-workspace-location/SKILL.md)
- Migrations: [`add-catalog-migration`](../add-catalog-migration/SKILL.md)
- Omnibar UI: Spike 3 S3-10; the shared search model and hit row: `macos/App/Features/Catalog/Search/` (S11-37)
