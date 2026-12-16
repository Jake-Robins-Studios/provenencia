# S20-25 — A facet's delete records its row through the writer's row map

**Status:** Draft
**Spike / slice:** Spike 20 · Batch 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the engine records the same audit rows; nothing on screen moves)
**Board:** —
**Depends on:** S20-24Q (landed [#1283](https://github.com/Jake-Robins-Studios/provenencia/pull/1283))
**Blocks:** —
**Branch:** `s20-25-facet-delete-row-map`
**Version bump:** patch — a behavior-preserving rework of shipped deletes, plus one create that now records an empty argument ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/catalog-deletes.mdc`, `.cursor/rules/catalog-audit.mdc`
**Context:** the map's [S20-25 scope entry](../deployment-plan.md#s20-25--a-facets-delete-records-its-row-through-the-writers-row-map); working rules "(Batch 2) A delete's change and its create's change come from one function for each table", "(Batch 2) A layout create is recorded from the stored row", "No migration carries stored data"; [`catalog-deletes.md`](../../../catalog-deletes.md) "Facet release"; S20-04's completed entry (`ownedRowMaps`)
**Planned:** 2026-12-16 against `main` @ `5f5e797`
**Review:** — (not reviewed yet)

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

When a delete takes rows with it (a Source's notes, a Citation's metadata, a graph's links), `deleteimpact` records each removed row from a `col{}` list of its own, while the writer that made the row records its create from a second list. The two lists agree today only because nobody has changed one. After this PR each such table has one row map, in the writer's package or a leaf package beside it, and both the create and the delete change are built with it; the facet's `col{}` lists are gone. A test makes a row of every such table through its writer, deletes it through the facet, and holds the two changes' keys and values to each other and to the table's columns.

**Why now.** Working rule (Batch 2), from the deleted `audit-row-maps` idea and S20-04's Out line; S20-24Q made `layoutCreated` the one layout create.

**What stays.** Every delete removes the same rows in the same order and records the same keys. History reads as today. `optionalPointer` keeps its `col{}` side-effect columns (working rule). One create changes: an assessment saved with no argument now records `argument: null` (D-6).

## 2. User stories

**US-1.** As a contributor, when I add a column to an audited facet table, I change one row map and both the create and the delete record it, so a removed row's history never misses a column the create had.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A row of each table in `facetRowMaps` is made through its writer, then removed by deleting its parent | The create change's keys = the delete change's keys = `pragma_table_info(table)` names; each key's create `new` equals its delete `old`; one delete change of that entity with the create's entity id |
| AC-1.2 | A key is taken out of one row map's `AuditFields` (throwaway edit) | T-1 fails for that table |
| AC-1.3 | A Source is deleted holding a note, an assessment, metadata and a layout row (`TestFacetReleaseAuditsSourceSide`) | The revision holds the same change rows as at the base, in plain and verify mode |
| AC-1.4 | `sourcecredibility.Upsert` creates an assessment with argument `""` | The create change holds `argument` with `new: null` |

## 3. Scope

| In | Covered by |
| --- | --- |
| One row map per table that `rowFacet` or `releaseRow` removes, shared by its create and the facet's delete | STEP-1 to STEP-7, AC-1.1 |
| `rowFacet` and `releaseRow` read the row map from `facetRowMaps` and the entity from `effects`, with no `col{}` list | STEP-7 |
| The create (and the in-package delete) of each such table builds its change from the row map | STEP-1 to STEP-6 |
| The guard test over every table in `facetRowMaps` | STEP-8, AC-1.1, AC-1.2 |
| `add-catalog-delete`, `add-audit-scope`, `catalog-deletes.md` teach the row map | STEP-9 |

| Out | Home |
| --- | --- |
| `optionalPointer`'s side-effect columns | not planned (working rule: an update re-read, not a copy of a create) |
| Audit rows recorded before this PR (an assessment create without `argument`) | not planned (rule "No migration carries stored data") |
| The value tables (`date_values`, `name_values`, `depiction_values`) | not planned (`ownedRowMaps` already covers them) |
| `identity_claims` (`releaseClaimRow`'s inline map) and `releaseObservation` | not planned (not a `rowFacet` or `releaseRow` table; the rule names those two) |
| Update changes of these tables building their diffs from the row map | not planned (the rule covers a create and a delete; updates record only changed columns) |
| The readers' own column lists in `evidencegraphs`, `sources` notes, `observations` notes, `sourcemetadata` | not planned (reads, not audit; D-3) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Facet builder | `core/database/deleteimpact/facets.go` `rowFacet` (:496) | Takes `entityType`, `entityIDCol` and a `col{}` list; scans `rowid` + the list, builds fields with `colJSON`. The list is a second copy of the writer's map |
| Row release | `facets.go` `releaseRow` (:381), `releaseCitation` (:340), `releaseGraph` (:368) | Each caller passes a `col{}` list for `citations` / `evidence_graphs` |
| Facet table | `facets.go` `buildFacetReleases` (:150), `metadataLevelFacets` (:457), `metadataValueFacet` (:474) | Eight `rowFacet` calls with lists for notes, links, credibility, bindings; one per level for values and two for layouts |
| Column kinds | `facets.go` `colKind` (:480), `col` (:489), `colScanDest` (:650), `colJSON` (:659) | `colInt` and `colBool` are used only by facet lists; `optionalPointer` uses `colUUID`, `colText` |
| Owned rows precedent | `core/database/deleteimpact/register.go` `ownedRowMaps` (:43), `productionPlan` (:86) | One declaration per table; entity from `effects.EntityOf` |
| Leaf precedent | `core/database/observationrow/observationrow.go` `Columns`, `Scan`, `Row.AuditFields`; `observations.Observation = observationrow.Row` | Shape to copy |
| Metadata | `core/database/sourcemetadata/sourcemetadata.go` `auditFields` (:202), `layoutChange` (:261), `layoutCreated` (:291) | Value and layout maps live here; `sourcemetadata` imports `deleteimpact` through `citations`, `sources`, `evidencegraphs` |
| Citation | `core/database/citations/citations.go` `Citation` (:112), `columns` (:105), `scanRow` (:616), create map (:252), note create map (:276) | `citations` imports `deleteimpact` |
| Graph | `core/database/evidencegraphs/evidencegraphs.go` `graphFields` (:447, create :439), `linkFields` (:623; `Link` :646, `Unlink` :673) | Imports `deleteimpact` |
| Source note | `core/database/sources/notes.go` `AddNote` (:62), `DeleteNote` (:113) | Two inline maps; `sources` imports `deleteimpact` |
| Observation note | `core/database/observations/observations.go` (:355); `write.go` `replaceNotes` (:153 delete, :171 create) | Three inline maps |
| Credibility | `core/database/sourcecredibility/assessments.go` `Upsert` create branch (:104), `scanAssessment` (:165), `sqlGetBySource` | Create builds `FieldDiff`s and omits `argument` when empty; the facet always records it. The package does not import `deleteimpact` |
| Binding | `core/database/subjectvocab/subjectvocab.go` `bindingFields` (:196; used :126, :192, :354) | `subjectvocab` imports `deleteimpact` through `properties` |
| Tests | `core/database/deleteimpact/facets_test.go` `TestFacetReleaseAuditsSourceSide`, `TestReleaseCitationChangeNamesEveryColumn` (:351), `TestMetadataValueAuditParity` (:550); `facet_order_test.go` `TestMetadataFacetOrder`; `pragma_test.go` `TestFacetReleaseHonesty` | Pin today's facet rows; the citation test is the only column check |

Every row map today names every column of its table (checked at the base with `pragma_table_info` over the 16 tables) and the create and delete key sets agree, except the assessment create with an empty argument.

**Precedent.** S20-04 ([#1217](https://github.com/Jake-Robins-Studios/provenencia/pull/1217)) declared `ownedRowMaps` beside `ownedPlan`, one entry per table, entity read from `effects`: copy that for `facetRowMaps`. `observationrow` (in [#1236](https://github.com/Jake-Robins-Studios/provenencia/pull/1236)'s history): a leaf with `Columns`, `Scan`, `AuditFields`, and an alias in the owner: copy it for each leaf.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A row map is a row type with `AuditFields() map[string]any`, plus the `Columns` and `Scan` a facet selects with, as `observationrow` has. A table keyed by an owner column takes it as a parameter (`AuditFields(ownerColumn)`, `Columns(ownerColumn)`) | One function builds both changes; the facet still reads all rows in one query | A function from inputs to a map alone — the facet would still need its own column list |
| D-2 | Homes: `sourcecredibility` holds its own (`deleteimpact` may import it); five leaves hold the rest: `metadatarow`, `citationrow`, `graphrow`, `noterow`, `bindingrow` (Codebase fit) | Working rule: the owner unless it imports `deleteimpact`, then a leaf; checked with `go list -deps` | One leaf for all tables — a grab bag with no owner; four leaves — no package owns both bindings and anything else |
| D-3 | Where the owner's type is exactly the row (`citations.Citation`), it becomes an alias of the leaf row and the owner's `columns`/`scanRow` move into the leaf, as `observations.Observation` did. Elsewhere the owner builds the leaf row at the create site and keeps its own read types and column lists | A second copy of the citation column list would survive otherwise | Moving `Graph`, `Note`, `sourcemetadata.Row` — they carry fields that are not columns |
| D-4 | `facetRowMaps` *(new)* in `register.go` declares each table's row map once, beside `ownedRowMaps`; the eight metadata entries are built from `catalogmodel.MetadataTables`. `rowFacet(parent, table, fkCol)` and `releaseRow(tx, kind, id)` look it up; `rowFacet` panics on a missing entry, as it does today on a missing id column | One declaration, as S20-04 | The row map as a `rowFacet` argument — the two facets of one table would each name it |
| D-5 | The entity comes from `effects.EntityOf(table)`, as `productionPlan` does; `rowFacet` panics when it has none | The string is declared once already | Keeping the `entityType` argument — a third copy |
| D-6 | The assessment create records `argument` always, `null` when empty, through `Assessment.AuditFields` | The rule: create and delete keys come from one function; `effects` reads only `source_id` | Dropping `argument` from the delete when empty — loses a column on a delete |
| D-7 | Nullable text reads as `nil` when empty in every row map (`database.NullString`), ids through `database.UUIDJSON` | Every writer binds `""` as NULL, so no stored row holds `""` | Recording `""` as stored — the create never did |
| D-8 | `rowFacet` keeps `rowid` for its select and delete: `rowidScanner` *(new)* prepends `&rowid` to the row map's `Scan` | Layout and binding rows have composite keys | Deleting by entity id — not unique for layouts and links |
| D-9 | T-1 reads both changes back from the audit log (`dbtest.LatestRevision`) after a real create and a real parent delete | It tests what is stored, through the paths a researcher uses | Calling `AuditFields` directly — it cannot fail on a writer that stops using it |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/metadatarow` *(new)*: `Value{ID, OwnerID, FieldID []byte; ValueText string; Mark valuemark.Mark}`, `Layout{OwnerID, FieldID []byte; SortOrder int; Dismissed bool}`, `ValueColumns(ownerColumn)`, `LayoutColumns(ownerColumn)`, `ScanValue`, `ScanLayout`, `(Value) AuditFields(ownerColumn)`, `(Layout) AuditFields(ownerColumn)` | package | `sourcemetadata` `auditFields`, `layoutCreated` | `sourcemetadata` imports `deleteimpact` |
| `core/database/citationrow` *(new)*: `Row` (fields of today's `citations.Citation`), `Columns(alias)`, `Scan(s, extra ...any)`, `(Row) AuditFields()` | package | `citations` `Citation`, `columns`, `scanRow` (moved) | `citations` imports `deleteimpact` |
| `core/database/graphrow` *(new)*: `Row{ID []byte; Ref string; SourceID []byte; Name, Description string}`, `Link{GraphID, ArtifactID []byte}`, `Columns`, `LinkColumns`, `Scan`, `ScanLink`, `AuditFields` on each | package | `evidencegraphs` `graphFields`, `linkFields` | `evidencegraphs` imports `deleteimpact` |
| `core/database/noterow` *(new)*: `Row{ID, OwnerID []byte; Body string}`, `Columns(ownerColumn)`, `Scan`, `(Row) AuditFields(ownerColumn)` | package | three inline note maps | the three owners import `deleteimpact`; the tables share one shape |
| `core/database/bindingrow` *(new)*: `Row{SubjectTypeID, PropertyID []byte; SortOrder int}`, `Columns`, `Scan`, `(Row) AuditFields()` | package | `subjectvocab` `bindingFields` | `subjectvocab` imports `deleteimpact` |
| `sourcecredibility.Columns`, `Scan` (renamed `scanAssessment`), `(Assessment) AuditFields()` *(new)* | const / func | `scanAssessment`, `sqlGetBySource` | Extends the owner |
| `deleteimpact` `rowMap` *(new)* `{columns string; scan func(database.Scanner) (entityID []byte, fields map[string]any, err error)}`, `facetRowMaps` *(new)*, `rowidScanner` *(new)* | type / var | `ownedRowMaps`, `ownedRow` | `ownedRow` reads one row by id; a facet reads many in one query |
| `export_test.go` `FacetRowTables() []string` *(new)* in `deleteimpact` | helper | `evidencegraphs/export_test.go` | The external test cannot see `facetRowMaps` |

**Builds on.** `ownedRowMaps` and `productionPlan` (S20-04), `observationrow`, `effects.EntityOf`, `catalogmodel.MetadataTables`, `database.Columns`.

**Deletes.** `col{}` lists in `rowFacet`, `releaseRow`, `releaseCitation`, `releaseGraph`, `metadataLevelFacets`, `buildFacetReleases`; `metadataValueFacet`; `colInt`, `colBool` and their `colJSON` cases; `rowFacet`'s `entityType`/`entityIDCol` and `releaseRow`'s `entityType`/`cols` parameters; `sourcemetadata` `auditFields` and `layoutChange`'s create branch and `action` parameter (it only builds updates); `citations` `columns`, `scanRow` and the create map; `evidencegraphs` `graphFields`, `linkFields`; `subjectvocab` `bindingFields`; the inline note maps; `sourcecredibility` `scanAssessment` (renamed) and the create's `FieldDiff`s; `TestReleaseCitationChangeNamesEveryColumn` (T-1's `citations` case covers it).

**Next adds.** A new audited facet table is one row map in its owner or leaf and one `facetRowMaps` entry; T-1 fails until it has a case.

### Reach

None — no new path into existing code; deletes reach the same rows.

### Scale

At the map's Scale (a graph delete releasing up to a Source's 500 Artifact links): each facet still runs one `SELECT` and one `DELETE` per row; the row map builds fields from the scanned row with no read per row. No write, cache or list changes.

### Edges

- **Assumptions.** `effects` scopes a removed row by its owner column in the delete change (`add-audit-scope`); every row map keeps it (T-1 compares with the table's columns). Verify mode counts rows, not keys: unchanged.
- **Neighbors.** A nullable text column holding NULL records `nil` on both sides, as today. An empty assessment argument: `nil` on create now (D-6). `sort_order` was `int64` from the facet and `int` from the create: both are JSON numbers; T-1 compares after the log's JSON round trip.
- **Removed inputs.** None — what a delete removes is unchanged.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — no input the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| leaves | As Codebase fit. `AuditFields` keys are exactly the table's columns, `Columns` lists them in `Scan` order; a nullable text column selects `COALESCE(col, '')` as `citations` does today |
| `sourcemetadata` | `insertValueTx`, `updateValueTx`, `deleteValueTx` use `metadatarow.Value.AuditFields(st.ownerColumn)`; `layoutCreated` returns `rowchange.Created(st.layout, l.FieldID, metadatarow.Layout{…}.AuditFields(st.ownerColumn))` |
| `citations` | `type Citation = citationrow.Row`; create change `rowchange.Created("citation", id, row.AuditFields())`; note create via `noterow` |
| `evidencegraphs` | Create, `Link`, `Unlink` build through `graphrow` |
| `sources`, `observations` | Note create and delete via `noterow.Row{ID, OwnerID, Body}.AuditFields("source_id")` (`"observation_id"`, `"citation_id"`) |
| `sourcecredibility` | `Columns = "id, source_id, credibility_grade_id, COALESCE(argument, '')"`; `sqlGetBySource` built from it; create `rowchange.Created("source_credibility_assessment", id, a.AuditFields())` |
| `subjectvocab` | `bindingrow.Row{SubjectTypeID, PropertyID, SortOrder}.AuditFields()` at the three sites |
| `deleteimpact` | `func rowFacet(parent catalogmodel.Kind, table, fkCol string) facetRelease`; `func releaseRow(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (released, error)` |

Errors: none new.

### FFI

None — no proto or handler change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Credibility row map**
Files: `core/database/sourcecredibility/assessments.go`.
Do: export `Columns`, `Scan`, `Assessment.AuditFields`; the create branch returns `rowchange.Created` over `AuditFields` (D-6); the update branch is unchanged.
Check: `scripts/test.sh go ./core/database/sourcecredibility ./core/database/effects ./core/database/deleteimpact` passes.

**STEP-2 — `metadatarow`**
Files: `core/database/metadatarow/metadatarow.go` *(new)*, `sourcemetadata/sourcemetadata.go`.
Do: add the leaf; `sourcemetadata` builds value and layout changes through it; `layoutChange` keeps only its update form.
Check: `scripts/test.sh go ./core/database/sourcemetadata ./core/database/deleteimpact` passes.

**STEP-3 — `citationrow`**
Files: `core/database/citationrow/citationrow.go` *(new)*, `citations/citations.go`.
Do: move `Citation`, `columns`, `scanRow` into the leaf (D-3); alias `Citation`; the create uses `AuditFields`.
Check: `scripts/test.sh go ./core/database/citations ./core/database/deleteimpact` passes.

**STEP-4 — `graphrow`**
Files: `core/database/graphrow/graphrow.go` *(new)*, `evidencegraphs/evidencegraphs.go`.
Do: add the leaf; create, `Link`, `Unlink` use it; delete `graphFields`, `linkFields`.
Check: `scripts/test.sh go ./core/database/evidencegraphs ./core/database/deleteimpact` passes.

**STEP-5 — `noterow`**
Files: `core/database/noterow/noterow.go` *(new)*, `sources/notes.go`, `observations/observations.go`, `observations/write.go`, `citations/citations.go`.
Do: the six inline note maps build through `noterow`.
Check: `scripts/test.sh go ./core/database/sources ./core/database/observations ./core/database/citations` passes.

**STEP-6 — `bindingrow`**
Files: `core/database/bindingrow/bindingrow.go` *(new)*, `subjectvocab/subjectvocab.go`.
Do: the three sites use the leaf; delete `bindingFields`.
Check: `scripts/test.sh go ./core/database/subjectvocab ./core/database/properties` passes.

**STEP-7 — Facets read the row maps**
Files: `core/database/deleteimpact/register.go`, `core/database/deleteimpact/facets.go`. Skill: `add-catalog-delete`.
Do: add `rowMap`, `facetRowMaps` (16 entries), `rowidScanner`; change `rowFacet`, `releaseRow`, `releaseCitation`, `releaseGraph`, `metadataLevelFacets`, `buildFacetReleases` (D-4, D-5, D-8); delete what **Deletes** names in `deleteimpact`.
Check: `scripts/test.sh go ./core/database/deleteimpact` passes with no edit to an existing test; `rg -n 'col\{' core/database/deleteimpact` hits only `optionalPointer` and its one call.

**STEP-8 — Guard test**
Files: `deleteimpact/export_test.go` *(new)*, `deleteimpact/row_maps_test.go` *(new)*, `deleteimpact/facets_test.go`.
Do: write T-1; delete `TestReleaseCitationChangeNamesEveryColumn`. Prove AC-1.2 once by removing `body` from `noterow`'s `AuditFields` and running T-1 (expect a fail on the three note tables), then revert.
Check: `scripts/test.sh go ./core/database/deleteimpact -run TestFacetDeleteMatchesCreate` passes; the throwaway run failed.

**STEP-9 — Docs**
Files: `.agents/skills/add-catalog-delete/SKILL.md` (line 36), `.agents/skills/add-audit-scope/SKILL.md` (lines 34, 76), `docs/catalog-deletes.md` (lines 34, 99), `completed.md`, `deployment-plan.md` (map row), this plan.
Do: a new audited facet table gets a row map (owner or leaf, D-2) and a `facetRowMaps` entry; the owner column is in the row map because T-1 holds it to the table's columns. Then per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period, like "Record an assessment's create through its row map."

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `deleteimpact/row_maps_test.go` `TestFacetDeleteMatchesCreate` *(new)* | One subtest per `FacetRowTables()` entry; a table with no case fails. Each case makes one row through its writer under `writes.Run`, reads the create change from `dbtest.LatestRevision`, deletes the parent (table below), reads the revision's one delete change of that entity → same entity id; key sets equal each other and `pragma_table_info`; create `new` = delete `old` per key | AC-1.1, AC-1.2, AC-1.4, D-6, D-9 |
| T-2 | Go | existing `deleteimpact`, `sourcemetadata`, `citations`, `evidencegraphs`, `sources`, `observations`, `subjectvocab`, `sourcecredibility` suites, unedited | pass as at the base, in `go-verify` too | AC-1.3 |

T-1 cases (writer → parent delete): `source_notes` `sources.AddNote` → `sources.Delete`; `source_credibility_assessments` `sourcecredibility.Upsert` with argument `""` → `sources.Delete`; `source_metadata`, `source_metadata_layout` `sourcemetadata.Set` → `sources.Delete`; `artifact_metadata(_layout)` `Set` on an Artifact → `artifacts.Delete`; `evidence_graph_metadata(_layout)` `Set` on a second graph → `evidencegraphs.Delete`; `citation_metadata(_layout)` `Set` on a Citation → `citations.Delete`; `citations` `citations.Create` → `citations.Delete`; `citation_notes` `citations.Create` with one note → `citations.Delete`; `evidence_graphs` `evidencegraphs.Create` (a second graph) → `evidencegraphs.Delete`; `evidence_graph_artifacts` `evidencegraphs.Link` → `evidencegraphs.Delete`; `observation_notes` an Observation create with one note → `observations.Delete`; `subject_type_properties` `subjectvocab.AppendBinding` (user type, user Property) → `properties.Delete`. Fixtures: `ownerFixture`, `citationOwner`, `runOwnerSet` (`facets_test.go`), `testCatalog` (`impact_test.go`). A Source in a case holds no Artifact.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `TestFacetReleaseAuditsSourceSide`, `TestMetadataValueAuditParity`, `TestMetadataFacetOrder`, `TestFacetReleaseHonesty`, `effects`' `released_metadata_scope_test.go`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`cols`, `col{`, `graphFields`, `linkFields`, `bindingFields`, `auditFields`, `metadataValueFacet`, `scanAssessment`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory — no UI
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved — no brief
- [ ] Domain doc: catalog-deletes.md "Facet release" and checklist step 5 name the row map
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

None in the app — nothing on screen changes. The reviewer reads T-1's output (`go test -v -run TestFacetDeleteMatchesCreate`): 16 subtests, each named by its table, all passing, and STEP-8's throwaway failure in the PR description.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A row map's `Scan` order drifts from its `Columns` | T-1 scans through every facet |
| An existing test pins a create's exact keys for an assessment | STEP-1's check runs `effects` and `deleteimpact` |

**Stop and report if:**

- A leaf package needs to import any package that imports `deleteimpact` (`go list -deps ./core/database/<leaf> | grep deleteimpact` prints a line).
- An existing test outside T-1 needs an edit to pass (other than deleting `TestReleaseCitationChangeNamesEveryColumn`).
- `effects.EntityOf` has no entity for a table in `facetRowMaps`.
- A table's `pragma_table_info` names a column no writer sets, so T-1 cannot match it without changing a writer's SQL.
- A T-1 case cannot delete its parent through the listed command (a gate refuses it) with the named fixtures.

## 12. Open questions

None.

## 13. PR

**Title:** S20-25 — A facet's delete records its row through the writer's row map
**Body:** objective in one sentence; what shipped against US-1; AC evidence (T-1 output, the throwaway failure); deviations from the plan; `Plan: docs/deployment-plan/spike-20/prs/S20-25-facet-delete-row-map.md`.
