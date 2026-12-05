# S18-25 — Search follows a renamed field or event type

**Status:** Landed in #1154 (2026-12-04)
**Spike / slice:** Spike 18 · Batch 7 — Effects registry rows
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the omnibar draws the same hits; only which words find them changes)
**Board:** —
**Depends on:** S17-01 (landed [#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073))
**Blocks:** —
**Branch:** `s18-25-search-follows-renames`
**Version bump:** patch, 0.71.5 → 0.71.6 — a bugfix in the engine with no new RPC or schema ([`docs/versioning.md`](../../../versioning.md) PATCH)
**Skills to load:** [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`; [`add-catalog-migration`](../../../../.agents/skills/add-catalog-migration/SKILL.md) (a shipped migration is not edited)
**Context:** [audit M10](../app-audit.md#m10--renaming-a-metadata-field-or-an-event-type-leaves-search-stale); working rule (Batch 7) "A read, a search document and a handle path follow every write that changes what they show"; [`core/database/effects/README.md`](../../../../core/database/effects/README.md); [search index follow-ups](../../../ideas/search-index-followups.md)
**Planned:** 2026-12-04 against `main` @ `73ddd14`
**Review:** [`S18-25-search-follows-renames.review.md`](S18-25-search-follows-renames.review.md) — Fits with changes / Ready with changes, 1 round
**Landed:** the version bump is 0.71.6 → 0.71.7, because `main` was at 0.71.6 when the PR branched. `ProjectionVersion` stays 17, not 16: S17-19 raised it after the plan. The field-rename timing used one value per Source, not three: 0.43 s over 3,000 Sources. `TestCopiedVocabularyColumnsHavePaths` reuses the package's `sameIDs` helper, and `TestSearchValidate` adds a case that a kind's own table is accepted whatever its projector. `autoreconciler_test.go` logs the step name when the shared check fails, since the shared check does not take it. T-2 was written against `Kind` strings in STEP-1 as planned. Otherwise as planned.

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

After a researcher renames a metadata field or one of their own event or organization types, the omnibar finds the records by the new word and no longer by the old one. Today the Source documents keep the field's old label and the handle documents keep the term's old label until the index is rebuilt (audit M10, also the parked term-rename note). One test classifies every vocabulary table and proves each listed copied column reaches its documents; a new vocabulary table fails it until it is classified. A new projector that copies an existing column relies on the `add-searchable-kind` checklist until search kinds own their columns ([search index follow-ups](../../../ideas/search-index-followups.md)).

**Why now.** Batch 7 of Spike 18 adds the missing effects rows; bar 15's second sentence.

**What stays.** The document shapes (`ProjectionVersion` stays 16), the omnibar, the graph cache and every app read. A term rename already refreshes the cache and the app (`graphcache.Graph.OnCommit` drops labels on `property_vocabulary`; Swift's `followsPropertyLabels`); only search lags.

## 2. User stories

**US-1.** As a researcher, when I rename the metadata field "Parish" to "Township", searching "Township Kilmore" finds the Sources that hold "Kilmore" for it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source holds `Kilmore` for the user field "Parish"; the field is renamed "Township" | The Source document's body has `metadata:\tTownship: Kilmore` and no `Parish`; every document equals a rebuild's |
| AC-1.2 | The field's description or unknown text changes | No Source document is reprojected |

**US-2.** As a researcher, when I rename my event type "wedding" to "handfasting", searching "handfasting" finds the Events of that type, and an organization type rename does the same for Organizations.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A promoted Event with no participants has the user event type "wedding"; the term is renamed "handfasting" | Its document title is "Unspecified handfasting"; every document equals a rebuild's |
| AC-2.2 | A promoted Organization has the user organization type "lodge"; the term is renamed "guild" | Its document's secondary has `~\tguild` and no `lodge`; every document equals a rebuild's |
| AC-2.3 | The term's description changes | No handle document is reprojected |

**US-3.** As a contributor, I see which vocabulary columns search documents copy, and a new vocabulary table fails a test until I say whether a document copies it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Each copied-column row is written through its domain write | The write's `Effects.Search` names the row's kind with the holder, and every document equals a rebuild's |
| AC-3.2 | A `BucketVocab` table in `catalogmodel.Tables` has no row and is not in the not-copied list | The test fails naming it |
| AC-3.3 | A registry entry declares a search document whose path ends at another table than its kind's, or an unknown kind | `Effect.validate` returns an error |

## 3. Scope

| In | Covered by |
| --- | --- |
| A `KindSource` search path on `source_metadata_fields.label` to the Sources holding a value of the field | STEP-3, AC-1.1, AC-1.2 |
| A handle search document kind and a path on `property_terms.label` to the handles that observe the term | STEP-2, STEP-3, AC-2.1–AC-2.3 |
| Search document kinds are `catalogmodel.Kind` values; a path ends at its kind's table, through one catalog-model lookup that `graphcache` and `deleteimpact` also use | STEP-2, AC-3.3 |
| `Reproject` takes each kind's id list and reprojects a Source type's Sources once | STEP-2 |
| The copied-columns test, which absorbs `TestSourceTypeSearchGates` | STEP-1, AC-3.1, AC-3.2 |
| One shared "documents equal a rebuild" check, used by the new test and `autoreconciler_test.go` | STEP-1 |
| `add-searchable-kind` and the effects README teach the rule | STEP-4 |

| Out | Home |
| --- | --- |
| Drift detection in `NeedsRebuild` | not planned (map: dropped) |
| Search kinds owning their columns, which would derive the copied-column list | [search index follow-ups](../../../ideas/search-index-followups.md) |
| Healing documents left stale by renames made before this PR (a `ProjectionVersion` bump) | not planned: the shape is unchanged; the next write that reprojects a document heals it |
| Narrowing the term path to the Properties a document shows | not planned: D-4 |
| Skipping handle ids that `RecomputeReported` already reprojected in the same write | not planned: no user write changes a term's `neutral` and `label` together (`propertyterms.Update` writes only label and description) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Field entry | `core/database/effects/registry.go` `registry["source_metadata_fields"]` | `Search` is `DocMetadataField` on `self()` only: a label change reprojects no Source document |
| Term entry | `registry.go` `registry["property_terms"]` | No `Search`; `Handles` fires only on `neutral` (`sqlHandlesForTerm`) |
| Doc kinds | `registry.go` `DocSource`, `DocSourceType`, `DocMetadataField` (literals), `DocEvidenceGraph` (`string(catalogmodel.KindEvidenceGraph)`); `SearchDoc.Kind`, `SearchIDs.Kind` are `string`; 34 references in `registry.go`, `searchindex.go` and three effects tests | Second names for catalog Kinds, against `add-catalog-model` ("Do not … re-export `const KindSource = catalogmodel.KindSource`"); no kind for a handle document; `Effect.validateSearch` checks a path's edges, not where it ends; the comment above them is stale |
| Kind → table | `core/database/graphcache/graph.go` `mustTable`; `core/database/deleteimpact/register.go` `tableByKind` | Two private loops over `catalogmodel.Tables` by `Kind`; `catalogmodel` exports no lookup |
| Catalog model | `core/database/catalogmodel/model.go` `Tables` | Declares `Kind` per table: `sources` `KindSource`, `source_types` `KindSourceType`, `source_metadata_fields` `KindMetadataField`, `evidence_graphs` `KindEvidenceGraph`, `canonical_entities` `KindCanonicalEntity`; `BucketVocab` on nine tables |
| Reproject | `core/database/searchindex/searchindex.go` `Reproject` | Loops per id inside each case; the `DocSourceType` case also calls `ReprojectSourcesForType`, so a type label or icon change reprojects each Source twice, and a description-only change reprojects them once though no Source document reads the description |
| Source document | `searchindex.go` `ReprojectSource` | Copies `source_metadata_fields.label` (falling back to `key`) into `metadata:` lines, and `source_types.label`, `icon_key` |
| Handle document | `core/database/searchindex/handles.go` `ReprojectHandles`, `eventMatchTitle`, `termWords` | Copies a type term's `label` (falling back to `key`) into an Event's title and alias line and an Organization's alias line; one graph serves the whole call. Reads `subject_types.key` and Property keys, which are immutable |
| Write path | `core/writes/run.go` `RunChanges` | Calls `searchindex.Reproject(tx, set.Search)` in the write's transaction, after `RecomputeReported`; `Result.Effects` is the resolved `Set` |
| Immutable keys | `core/database/metadatafields/metadatafields.go` `Update`; `core/database/propertyterms/propertyterms.go` `Update` | Key, origin and data type are immutable; `propertyterms.Update` refuses non-user terms (`ErrLocked`) |
| Rebuild check | `core/database/autoreconciler/autoreconciler_test.go` `(*fixture).assertUpkeepEqualsRebuild`, `handleDocs`, `inputRows` | A private "upkeep equals `RebuildAll`" check; `handleDocs` filters `person`, `event`, `place`, so it misses Organizations; `autoreconcilertest.AssertCacheMatchesRebuild` is the cache's shared counterpart |
| Tests | `core/database/effects/source_type_search_test.go` `TestSourceTypeSearchGates`; `registry_completeness_test.go` `TestListsValidate` | Cover the type's gates and list validation; nothing covers a field or term rename's search |

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The field path is `{Kind: catalogmodel.KindSource, Path: onField("label", chain(inbound("source_metadata", "field_id"), field("source_id")))}` on `source_metadata_fields`. No path on `key` | `key` is immutable; Source documents read only Source-level values | A Source loop in `Reproject` — a second mechanism beside the registry |
| D-2 | A handle's document is its own search document kind, `catalogmodel.KindCanonicalEntity`; `Reproject` hands its ids to one `ReprojectHandles` call | A label moves no reconciled value; one call composes on one graph | A `Handles` path on `label` — recomputes every handle, drops their graph nodes and reloads their pages for a word |
| D-3 | The term path is `{Kind: catalogmodel.KindCanonicalEntity, Path: onField("label", sqlPath("canonical_entities", sqlHandlesForTerm))}` | Reuses the `neutral` path's query; `observations.value_term_id` is indexed | A query on `auto_reconciler_values` — a skip-bucket cache, unindexed on `value_term_id` |
| D-4 | The path takes every handle that observes the term, whatever its Property | Over-reach costs only time; a list of shown Properties would copy the projector | Filtering to `event_type` and `organization_type` |
| D-5 | `SearchDoc.Kind` and `SearchIDs.Kind` become `catalogmodel.Kind`; the five `Doc*` constants go and call sites write `catalogmodel.KindX`; `validateSearch` requires a path to end at `catalogmodel.TableOf(kind)` | One name per concept, as `add-catalog-model` requires; the model owns kind → table | A hand-kept `docTable` switch; `Doc*` strings copied from the Kinds |
| D-9 | `catalogmodel.TableOf` replaces the loops in `graphcache.mustTable` and `deleteimpact.tableByKind`, which keep their panic and deletable-kind check | Third copy of one lookup: extract it | A third private loop in `effects` |
| D-6 | `SearchDoc.Kind` names the catalog Kind of the ids a projector takes, not `catalog_search_docs.kind` | `KindCanonicalEntity` ids are handles of four document kinds | — |
| D-7 | The copied-columns test is behavioral, one table in `effects_test`: each row writes through `writes.RunChanges`, asserts `Result.Effects.Search`, then `searchindextest.AssertDocsMatchRebuild` | A path is a closure; only a run shows it fires and suffices | A structural walk of `Path`; three tests in two packages |
| D-8 | The reprojection runs in the rename's transaction, at the cost in Scale | As a Source type rename does; renames are rare | Deferring it after commit — a later failure leaves documents stale |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `catalogmodel.TableOf(kind Kind) (Table, bool)` *(new)* in `model.go`: the first `Tables` row whose `Kind` is `kind` | func | `graphcache` `mustTable`, `deleteimpact` `tableByKind` | Both become callers of it (D-9) |
| `core/database/searchindex/searchindextest` `AssertDocsMatchRebuild(t testing.TB, c *database.Catalog)` *(new package)* | test helper | `autoreconciler_test.go` `assertUpkeepEqualsRebuild` (private), `autoreconcilertest.AssertCacheMatchesRebuild` | Moves the private check into the shape of `AssertCacheMatchesRebuild`, over every kind |
| `core/database/effects/vocabulary_search_test.go` `TestCopiedVocabularyColumnsHavePaths` *(new)* | test | `source_type_search_test.go` `TestSourceTypeSearchGates` | Absorbs it as rows |
| `TestSearchValidate` *(new)* in `registry_completeness_test.go` | test | `TestListsValidate` | Same file and shape |

**Builds on.** The effects registry's `Search` paths, `onField`, `sqlPath`, `sqlHandlesForTerm`; `catalogmodel.Tables`; `searchindex.ReprojectHandles`; `evidencelayertest`.
**Deletes.** `effects.DocSource`, `DocSourceType`, `DocMetadataField`, `DocEvidenceGraph`; the loops in `graphcache.mustTable` and `deleteimpact.tableByKind`; `searchindex.ReprojectSourcesForType` (its one caller is `Reproject`); `source_type_search_test.go` (moved into rows); `autoreconciler_test.go` `inputRows` and the body of `assertUpkeepEqualsRebuild` after its cache call (now `searchindextest.AssertDocsMatchRebuild`; `handleDocs` stays for its other caller at line 1685); the stale comment above the `Doc*` constants and `Reproject`'s "A source-type id also refreshes every Source" sentence. `core/database/migrations/000022.sql`'s comment naming `ReprojectSourcesForType` stays (a shipped migration is not edited).
**Next adds.** A projector that copies a vocabulary column adds a row and a gated path; a new vocabulary table must be classified; when search kinds own their columns ([idea](../../../ideas/search-index-followups.md)), the rows are derived.

### Reach

None — no new path into existing code; `ReprojectHandles` already takes any handle id, merged or gone included.

### Scale

At the map's Scale (3,000 Sources, 16,000 persons), measured on the planning base inside one transaction, as a write runs it:

| Write | Reprojects | Measured |
| --- | --- | --- |
| Rename a field every Source holds | 3,000 Source documents | 1.0 s (each Source with three values) |
| Rename a user event type on 1,000 Events | 1,000 handle documents | 0.24 s (`promotealign` large fixture, 16,000 persons) |
| Rename a user event type on every Event | 10,067 handle documents | 2.7 s (same fixture) |
| Rename a Source type | its Sources once, not twice | half of today's cost |

A seeded term cannot be renamed (`ErrLocked`), so the last row is a researcher's own type used on every Event. The path's own query is one indexed lookup per rename. No cache or app read changes.

### Edges

- **Assumptions.** `ReprojectHandles` sorts ids by kind itself and dedupes; `Resolve` dedupes ids per kind (`appendIDs`).
- **Neighbors.** A field's `description`, `unknown_text` and a term's `description` reproject nothing new (AC-1.2, AC-2.3). A Source type's description reprojects its own document and no Source. A field label change still reprojects the field's own document. A term's `neutral` change still recomputes its handles. Artifact, graph and Citation values of a field are in no document, so `inbound("source_metadata", …)` is the whole set.
- **Removed inputs.** A merged or gone handle a claim still names: `ReprojectHandles` deletes its document. A field or term delete resolves no holder: the path reads live rows, and a value deleted in the same batch names its Source through its own entry.
- **Real data.** None — seeded terms are locked; the not-copied tables are listed in STEP-1.
- **Untrusted size.** None — ids come from the catalog's own rows; `ReprojectHandles` batches them (`sqlbatch.Each`).

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/catalogmodel` | `TableOf` *(new)* |
| `core/database/graphcache`, `core/database/deleteimpact` | `mustTable` is `TableOf` plus its panic; `tableByKind` keeps `deletableKinds` and its `Exists` text, and finds the row through `TableOf` |
| `core/database/effects` | `SearchDoc.Kind`, `SearchIDs.Kind` typed `catalogmodel.Kind`, with D-6's doc comment on `SearchDoc.Kind`; the `Doc*` block and its comment deleted; registry entries write `catalogmodel.KindX`. `validateSearch`: `TableOf(doc.Kind)` not ok → `errf("%s: search doc kind %q documents no table", …)`; else a path whose `check` end differs from its `Name` → `errf("%s: search doc %s ends at %s, want %s", …)`, after the existing incomplete check. The two entries gain the D-1 and D-3 paths, each with a comment naming the document that copies the label |
| `core/database/searchindex` | `Reproject`: one `switch doc.Kind` (a `catalogmodel.Kind`) per `SearchIDs`; `KindCanonicalEntity` → `ReprojectHandles(q, doc.IDs)`; every other case loops `doc.IDs` calling its single-row projector; `KindSourceType` calls only `ReprojectSourceType`. Doc comment: "Reproject refreshes the documents effects.Resolve named, one kind at a time." `ReprojectSourcesForType` deleted |
| `core/database/searchindex/searchindextest` *(new)* | `AssertDocsMatchRebuild`: dumps every `catalog_search_docs` row over every column `PRAGMA table_info(catalog_search_docs)` lists except `rowid`, ordered by `kind, entity_id`, so a column a later migration adds is compared too and every `catalog_search_inputs` row (as `inputRows` does), runs `searchindex.RebuildAll` on a `db.Begin()` transaction it rolls back, dumps again and fails with both dumps when they differ |

### FFI

None — `WriteEffects` does not carry search documents.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — The shared check and the copied-columns test (red)**
Files: `core/database/searchindex/searchindextest/searchindextest.go` *(new)*, `core/database/autoreconciler/autoreconciler_test.go`, `core/database/effects/vocabulary_search_test.go` *(new)*, `core/database/effects/source_type_search_test.go` (deleted).
Do: write `AssertDocsMatchRebuild`; `assertUpkeepEqualsRebuild` calls it after `AssertCacheMatchesRebuild`; delete `inputRows` and prune only the imports the compiler then reports unused. Write T-2 with `catalogmodel.KindSource`, `KindSourceType` and `KindCanonicalEntity` as its kinds, comparing them with `string(...)` against today's string `Search` kinds until STEP-2 types them; it takes every `TestSourceTypeSearchGates` case as rows, then delete that file.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/autoreconciler/` passes; T-2's `source_types` rows pass and its field and term rows fail (no path yet).

**STEP-2 — Kinds from the catalog model; Reproject by kind**
Files: `core/database/catalogmodel/model.go`, `core/database/graphcache/graph.go`, `core/database/deleteimpact/register.go`, `core/database/effects/registry.go`, `core/database/effects/registry_completeness_test.go`, `core/database/effects/derivative_search_test.go`, `core/database/effects/evidence_graphs_test.go`, `core/database/effects/vocabulary_search_test.go` *(new)*, `core/database/searchindex/searchindex.go`. Skill: `add-catalog-model`.
Do: D-5, D-6, D-9 and the Go core rows; T-2 drops its `string(...)` comparisons; add T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/catalogmodel/ ./core/database/graphcache/ ./core/database/deleteimpact/ ./core/database/effects/ ./core/database/searchindex/` passes (package init validates every entry); `rg ReprojectSourcesForType core api -g '!core/database/migrations/**'` finds nothing.

**STEP-3 — The two paths**
Files: `core/database/effects/registry.go`.
Do: add D-1 and D-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/ ./core/database/searchindex/ ./api/ffi/handlers/` passes, T-2 included.

**STEP-4 — Docs**
Files: `.agents/skills/add-searchable-kind/SKILL.md`, `core/database/effects/README.md`, `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md`, this plan.
Do: in `add-searchable-kind`, a checklist line and a sentence in "### 3. Projection + retrieval" item 2: a column the document copies from another table gets an `onField` `Search` path on that table's entry and, for a vocabulary table, a row in `TestCopiedVocabularyColumnsHavePaths`; a path ends at its kind's table (`catalogmodel.TableOf`); prove a document with `searchindextest.AssertDocsMatchRebuild`. In the effects README, after the paragraph on `Set.Lists`, one paragraph: a search document's kind is the catalog Kind of the ids a projector takes, `KindCanonicalEntity` reprojects handle documents without a recompute, and a path ends at `catalogmodel.TableOf` its kind; line 13's `DocEvidenceGraph` becomes `KindEvidenceGraph`. Then the DoD lines: map row `Landed #N`, plan status `Landed in #N (date)`.
Check: `python3 scripts/check-guidance-names.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Search finds a Source by its renamed field."). No WIP commits.

## 8. Tests

**T-2 fixture** (`evidencelayertest.New(t)` as `r`, built once, rows run in order):

```go
r := evidencelayertest.New(t)
src, art := r.NewSource("Kilmore census") // type "book" (provenencia): the field and term rows use it
// Source type rows: a user type and a Source of it, as TestSourceTypeSearchGates builds them today
typeID, _ := sourcetypestest.Upsert(r.C, sourcetypes.Type{Key: "census", Origin: vocabkey.OriginUser, Label: "Census"})
typed, _, _ := writes.Run(r.C, writes.Op{Action: "create_source", UserID: evidencelayertest.UserID},
	func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, evidencelayertest.UserID, sources.CreateInput{SourceTypeID: typeID, Title: "Census 1851"})
	})
// Field: metadatafields.Create(tx, "Parish", "text", "", "") then sourcemetadata.Set(tx, evidencelayertest.UserID,
//     sourcemetadata.Owner{Level: vocabkey.LevelSource, ID: src.ID}, sourcemetadata.Input{FieldID: field.ID, ValueText: "Kilmore"}), each through r.Run
// A user term: var wedding propertyterms.Term, captured in an r.Run closure from
//     propertyterms.Create(tx, evidencelayertest.UserID, r.Prop("event_type").ID, "wedding", "")
ev := r.Bare(src, "event")
r.Cite(art, ev, observations.Input{PropertyID: r.Prop("event_type").ID, ValueTermID: wedding.ID})
// Organization: r.Bare(src, "organization") cited with organization_name "Kilmore Lodge" (propertymeta.TextScalar)
//     and a user organization_type term "lodge" made as above
// Promote both: promotetest.Save(t, r.C, evidencelayertest.UserID, promote.Input{SubjectID: s.ID})
```

`Records.Term` and `Records.Organization` find only seeded terms, so user terms are made with `propertyterms.Create`. `metadatafields.Update` takes the field's existing data type, `"text"`. The rows share one fixture and run in order, so a gate row passes the label current at that point (the field's "Township", the term's "handfasting") with a new description or unknown text, and the Source type rows carry the type's label and icon forward.

Row shape: `struct { name string; write func(tx *database.Tx) ([]rowchange.Change, error); want map[string][]byte }`, where `want` maps each document kind to its holder id and is the whole expected `Result.Effects.Search` (kind → ids); a nil `want` means no search document. A write that returns a value drops it in the closure (`_, ch, err := sourcetypes.Update(…); return ch, err`). The Source type rows' holder is `typed.ID` (and the type id for `KindSourceType`); the field rows' holder is `src.ID`; the term rows' holders are the promoted Event's and Organization's handle ids.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/registry_completeness_test.go` `TestSearchValidate` *(new)* | `Effect{Search: {KindSource, self()}}.validate("artifacts")` → error; kind `catalogmodel.KindCitation` (no projector) is accepted only when the path ends at `citations`, so `{KindCitation, field("source_id")}` on `artifacts` → error; `{KindSource, field("source_id")}` on `artifacts` → nil | AC-3.3, D-5 |
| T-2 | Go | `core/database/effects/vocabulary_search_test.go` `TestCopiedVocabularyColumnsHavePaths` *(new)*, package `effects_test` | Rows (shape below the fixture), each run through `writes.RunChanges`, asserting `Result.Effects.Search` then `searchindextest.AssertDocsMatchRebuild`. Copied: `source_types.label` and `icon_key` (`sourcetypes.Update`, and `sourcetypes.UpsertTx` label-only) → `KindSource` has the Source and `KindSourceType` the type; `source_metadata_fields.label` "Parish" → "Township" (`metadatafields.Update`) → `KindSource` has the Source, body has `metadata:\tTownship: Kilmore`; `property_terms.label` "wedding" → "handfasting" → `KindCanonicalEntity` has the Event, title "Unspecified handfasting"; "lodge" → "guild" → `KindCanonicalEntity` has the Organization, secondary has `~\tguild` and no `lodge`. Gates: a Source type format (`sourcetypestest.SetFormatsTx`, `UpsertTx` formats only) → no search; type description → `KindSourceType` only; field description, field unknown text → no `KindSource`; term description → no `KindCanonicalEntity`. Classification: every `catalogmodel.Tables` row with `BucketVocab` is a copied table (`source_types`, `source_metadata_fields`, `property_terms`) or in `notCopied` (`source_credibility_grades`, `subject_types`, `properties`, `name_format_profiles`, `name_alias_tables`, `project_settings`; the comment says `subject_types` and `properties` are read only by immutable key); else `t.Errorf` names the table. The doc comment says: a projector that copies a column of a vocabulary table adds a row here | AC-1.1, AC-1.2, AC-2.1, AC-2.2, AC-2.3, AC-3.1, AC-3.2, D-1, D-3, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/database/autoreconciler` (its rebuild check now covers every kind and column), `api/ffi/handlers/vocabulary_write_effects_test.go`, `core/database/effects/lists_test.go`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: `ReprojectSourcesForType`, `TestSourceTypeSearchGates` and `rg 'Doc(Source|SourceType|MetadataField|EvidenceGraph|Handle)\b'` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/` (less `core/database/migrations/`) and `api/` with no hit left; `scripts/check-guidance-names.py` passes
- [ ] Version 0.71.5 → 0.71.6 in VERSION, core/version.go and every MARKETING_VERSION in macos/Provenencia.xcodeproj/project.pbxproj
- [ ] add-searchable-kind and core/database/effects/README.md updated (STEP-4)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row Landed #N; completed.md: one short paragraph of what shipped
- [ ] PR description: what shipped, AC evidence, deviations, the manual check, and one timing of a field rename over 3,000 Sources from a throwaway test in the session's scratch folder (not committed)
```

## 10. Manual check

1. Open the dogfood project. On the Metadata fields page, add a user field "Parish"; on a Source page, give it the value "Kilmore". Rename the field "Township". In the omnibar, "Township Kilmore" finds the Source with the match line "Township: Kilmore"; "Parish Kilmore" does not.
2. On the Properties page, add a user event type "wedding" to Event type. On an Evidence graph, file an Event of that type with no participants and promote it. Rename the term "handfasting". In the omnibar, "handfasting" finds "Unspecified handfasting"; "wedding" does not.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The widened rebuild check in `autoreconciler_test.go` exposes an older upkeep gap in a non-handle kind | Stop condition below; the gap is reported, not patched here |
| An existing entry's search path ends at another table, so D-5 panics at init | Every current entry was read at planning and ends at its kind's table |

**Stop and report if:**

- Package init panics after STEP-2 on an existing entry's search path.
- After STEP-1, before any path is added, an `autoreconciler` test fails because a document differs from a rebuild: that gap is older than this PR. (A T-2 row that differs after STEP-3 is this PR's to fix.)
- A T-2 row's documents differ from a rebuild in a column other than the renamed label.
- `propertyterms.Update` or `metadatafields.Update` no longer keep the key immutable.

## 12. Open questions

None.

## 13. PR

**Title:** S18-25 — Search follows a renamed field or event type
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the field-rename timing; `Plan: docs/deployment-plan/spike-18/prs/S18-25-search-follows-renames.md`.
