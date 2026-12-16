# S20-25 — A facet's delete records its row through the writer's row map

**Status:** Planned
**Spike / slice:** Spike 20 · Batch 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the engine records the same audit rows; nothing on screen moves)
**Board:** —
**Depends on:** S20-24Q (landed [#1283](https://github.com/Jake-Robins-Studios/provenencia/pull/1283))
**Blocks:** —
**Branch:** `s20-25-facet-delete-row-map`
**Version bump:** patch — a behavior-preserving rework of shipped writes and deletes, plus one create that now records an empty argument ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/catalog-deletes.mdc`, `.cursor/rules/catalog-audit.mdc`
**Context:** the map's [S20-25 scope entry](../deployment-plan.md#s20-25--a-facets-delete-records-its-row-through-the-writers-row-map); working rules "(Batch 2) A delete's change and its create's change come from one function for each table", "(Batch 2) A layout create is recorded from the stored row", "No migration carries stored data"; [`catalog-deletes.md`](../../../catalog-deletes.md) "Facet release"; S20-04's completed entry (`ownedRowMaps`)
**Planned:** 2026-12-16 against `main` @ `5f5e797`
**Review:** [`S20-25-facet-delete-row-map.review.md`](S20-25-facet-delete-row-map.review.md) — Fits with changes / Ready with changes, every finding answered; 2 rounds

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

When a delete takes rows with it (a Source's notes, a Citation's metadata, a graph's links), `deleteimpact` records each removed row from a `col{}` list of its own, beside the writer's create map, its read's column list and its update map. After this PR each such table has one row type (columns, scan, entity id, audit map) in the writer's package or a leaf beside it, and every one of those paths goes through it. A test makes a row of every such table through its writer, deletes it through the facet, and holds the two changes to each other and to the table's columns.

**Why now.** Working rule (Batch 2), from the deleted `audit-row-maps` idea and S20-04's Out line; S20-24Q made `layoutCreated` the one layout create.

**What stays.** Every delete removes the same rows in the same order and records the same keys; every update records the same keys. History reads as today. `optionalPointer` keeps its `col{}` side-effect columns (working rule). One create changes: an assessment saved with no argument now records `argument: null` (D-6).

## 2. User stories

**US-1.** As a contributor, when I add a column to an audited facet table, I change one row type and every write, read and delete carries it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A row of each table in `facetRows` is made through its writer, then removed by deleting its parent | The create change's keys = the delete change's keys = `pragma_table_info(table)` names; each key's create `new` equals its delete `old`; the delete has the create's entity id |
| AC-1.2 | A key is taken out of one row type's `AuditFields` (throwaway edit) | T-1 fails for that table |
| AC-1.3 | Every existing delete, facet, update and writer test | Passes unedited, in plain and verify mode (except the one test T-1 replaces) |
| AC-1.4 | `sourcecredibility.Upsert` creates an assessment with argument `""` | The create change holds `argument` with `new: null` |

## 3. Scope

| In | Covered by |
| --- | --- |
| One row type per table that `rowFacet` or `releaseRow` removes: columns, scan, entity id, audit map | STEP-1 to STEP-6, AC-1.1 |
| The writer's create, update and in-package delete, and the owner's whole-row reads, go through it | STEP-1 to STEP-6, AC-1.3 |
| `rowchange.UpdatedKeeping` for the layout and binding updates, which carry their owner ids | STEP-2, STEP-6, T-3 |
| `releaseObservation` releases through `releaseRow`, with `observationrow` in the D-1 shape | STEP-7 |
| `rowFacet` and `releaseRow` read the row from `facetRows` and the entity from `effects`, with no `col{}` list | STEP-7 |
| The guard test over every table in `facetRows` | STEP-8, AC-1.1, AC-1.2 |
| `add-catalog-delete`, `add-audit-scope`, `catalog-deletes.md`, `catalog-audit.mdc` teach the row type | STEP-9 |

| Out | Home |
| --- | --- |
| `optionalPointer`'s side-effect columns | not planned (working rule: an update re-read, not a copy of a create) |
| Audit rows recorded before this PR (an assessment create without `argument`) | not planned (rule "No migration carries stored data") |
| The value tables (`date_values`, `name_values`, `depiction_values`) | not planned (`ownedRowMaps` already covers them) |
| `identity_claims` (`releaseClaimRow`'s inline map) | not planned (not a facet or a `releaseRow` table) |
| An Observation update's field-by-field diff (`core/database/observations/update.go`) | not planned (the rule covers a facet table's create and delete) |
| Partial reads: `citations` `sqlListNotes` (body only), `searchindex` reading `source_notes.body` | not planned (not whole-row reads) |
| One shared note-insert loop for the three note writers | not planned (the loops differ: `replaceNotes` deletes first; a write does not belong in a row leaf, and `observationrow` holds none) |
| `graphcache` `VocabBinding`, a cache's own join read | not planned (not the owner's read of the row) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Facet builder | `core/database/deleteimpact/facets.go` `rowFacet` (:496) | Takes `entityType`, `entityIDCol` and a `col{}` list: a second copy of the writer's map |
| Row release | `facets.go` `releaseRow` (:381), `releaseCitation` (:340), `releaseGraph` (:368) | Each passes a `col{}` list |
| Facet table | `facets.go` `buildFacetReleases` (:150), `metadataLevelFacets` (:457), `metadataValueFacet` (:474) | Eight list calls; one value and two layout facets per level |
| Column kinds | `facets.go` `colKind` (:480), `col` (:489), `colScanDest` (:650), `colJSON` (:659) | `colInt`, `colBool` serve only facet lists; `optionalPointer` uses `colUUID`, `colText` |
| Owned rows | `core/database/deleteimpact/register.go` `ownedRow` (:34), `ownedRowMaps` (:43), `productionPlan` (:86) | One declaration per table; entity from `effects.EntityOf`; `ownedRow.rowMap` reads one row by id |
| Leaf precedent | `core/database/observationrow/observationrow.go` `Columns`, `Scan`, `Row.AuditFields`; `observations.Observation = observationrow.Row` | The shape to copy; `Scan` has no `extra`, `Row` no `EntityID` |
| Observation release | `facets.go` `releaseObservation` (:441) | A second by-id whole-row release beside `releaseRow`, with the entity hard-coded |
| Update builder | `core/database/rowchange/change.go` `Updated` (`fixed` keys never compared) | Cannot record an unchanged owner id as `{x → x}` |
| Metadata | `core/database/sourcemetadata/sourcemetadata.go` `auditFields` (:202), `layoutChange` (:261), `layoutCreated` (:291), `scanRow` (:1520), `scanLayoutRow` (:1537), `updateLayoutTx` (:330), the layout compare (:565), `DismissSuggestion` (:670), `Reorder` (:724), `listLayoutByOwners` scan (:866); `owner.go` `newStore` `getPair`, `listIn`, `layoutListIn`, `layoutGet` (:122–151) | Four column lists and two scans beside the maps; `sourcemetadata` imports `deleteimpact` |
| Citation | `core/database/citations/citations.go` `Citation` (:112), `columns` (:105), `scanRow` (:616), create (:252), note create (:276), `Update` (:319, maps :350) | Imports `deleteimpact` |
| Graph | `core/database/evidencegraphs/evidencegraphs.go` `sqlListSelect` (:41), `sqlGet` (:53), `scanGraph` (:176), create (:439), `graphFields` (:445), `list` link scan (:158), `Update` (:278), `linkFields` (:623; `Link` :646, `Unlink` :673) | Imports `deleteimpact` |
| Source note | `core/database/sources/notes.go` `sqlGetNote`, `sqlListNotes`, `AddNote` (:38, change :62), `UpdateNote` (:70, change :85), `DeleteNote` (:96, change :113), `getNote` (:193), `ListNotes` | Imports `deleteimpact` |
| Observation note | `core/database/observations/observations.go` `sqlListNotesByObservation` (:62), note create (:355); `write.go` `listNotesTx` (:127), `replaceNotes` (:153, :171); `update.go` `insertObservationNote` (:190) | `insertObservationNote` has no caller |
| Credibility | `core/database/sourcecredibility/assessments.go` `sqlGetBySource`, `Upsert` (create :104, update :125, shared return :152), `scanAssessment` (:165) | Create omits `argument` when empty; does not import `deleteimpact` |
| Binding | `core/database/subjectvocab/subjectvocab.go` `bindingFields` (:196; used :126, :192, :354), `bindingOrderChange` (:142; used :137, :259; `subjectvocab_test.go:564` compares with it) | Imports `deleteimpact` through `properties` |
| Tests | `core/database/deleteimpact/facets_test.go` `TestFacetReleaseAuditsSourceSide`, `TestReleaseCitationChangeNamesEveryColumn` (:351), `TestMetadataValueAuditParity` (:550); `facet_order_test.go` `TestMetadataFacetOrder`; `pragma_test.go` `TestFacetReleaseHonesty` | Pin today's facet rows |

At the base every facet list names every column of its table (`pragma_table_info`), and create and delete keys agree except the empty-argument assessment.

**Precedent.** S20-04 ([#1217](https://github.com/Jake-Robins-Studios/provenencia/pull/1217)) declared `ownedRowMaps` beside `ownedPlan`, entity from `effects`: copy it for `facetRows`. `observationrow`: the owner aliases the leaf row and reads through its `Columns` and `Scan`: copy it for every leaf.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Each table's row type has `Columns`, `Scan(s database.Scanner, extra ...any)`, `EntityID() []byte` and `AuditFields() map[string]any`. A row of a multi-table leaf carries its table (or owner column), so neither method takes a parameter | Fields and key come from one type; `extra` serves `ListedCitation` and the facet's `rowid` alike | A fields function alone — the facet would keep its own column list and id column |
| D-2 | Homes as Codebase fit: `sourcecredibility` holds its own; the rest live in five leaves; bindings get `bindingrow` | Working rule: owner, else a leaf; checked with `go list -deps` | `subjecttypes` for bindings — it owns `subject_types`, not the join |
| D-3 | The owner reads the whole row only through the leaf: an owner type equal to the row is an alias (`citations.Citation`); one with more fields is built from the leaf row (Conversions below) | One column list and one scan per table, as `observationrow` | Leaving owner reads alone — two lists T-1 cannot see |
| D-4 | `facetRows` *(new)* in `register.go`, `var facetRows = buildFacetRows()`, declares each table once, built by one generic `facetRowOf` over `Columns` and `Scan`; the eight metadata entries come from `catalogmodel.MetadataTables`. `rowFacet(parent, table, fkCol)` and `releaseRow(tx, kind, id)` look it up; `rowFacet` panics on a missing entry | One declaration, as S20-04 | A row argument per `rowFacet` call — two facets of one table each name it |
| D-5 | The entity is `effects.EntityOf(table)`; `rowFacet` panics when it has none | Declared once already | The `entityType` argument — a third copy |
| D-6 | The assessment create records `argument` always, `null` when empty | One map; `effects` reads only `source_id` | Dropping `argument` from the delete — loses a column |
| D-7 | Nullable text is `nil` when empty in every `AuditFields`, through `database.NullString`; ids through `database.UUIDJSON`. `Columns` selects a nullable text column as `COALESCE(col, '')`, as `citations` does | Writers bind `""` as NULL | Recording `""` — no create ever did |
| D-8 | Updates of citations, graphs, assessments and source notes are `rowchange.Updated(entity, id, prev.AuditFields(), next.AuditFields())` | Unchanged columns record nothing, so the keys stay as today | Keeping the hand-written subsets — an editable column could miss one |
| D-9 | `rowFacet` selects `<Columns>, rowid` and passes `&rowid` as `Scan`'s `extra`; it deletes by `rowid` | Layout and binding keys are composite | A wrapper scanner — a second way to add a destination |
| D-10 | T-1 reads both changes back from the audit log (`dbtest.LatestRevision`) after a real create and a real parent delete | Tests what is stored, through the researcher's paths | Calling `AuditFields` directly — cannot fail on a writer that stops using it |
| D-11 | Layout and binding updates are `rowchange.UpdatedKeeping(entity, id, prev.AuditFields(), next.AuditFields(), keep...)` *(new)*: `Updated`'s diff plus each `keep` key as `{old → new}`, nil when only `keep` keys are present. Layouts keep `ownerColumn`, `field_id`; bindings `subject_type_id`, `property_id` | `effects` scopes these updates by the owner ids; one map for create, update and delete | A `keep` flag on `Updated` — its variadic is taken by `fixed` |
| D-12 | `observationrow` takes the D-1 shape (`EntityID`, `Scan(s, extra ...any)`); `observations` joins `facetRows`; `releaseObservation` calls `releaseRow(tx, catalogmodel.KindObservation, id)` | One by-id release in `deleteimpact` | Leaving the precedent leaf unlike the rest |
| D-13 | Writers keep their entity string literal; T-1 finds the create by `effects.EntityOf(table)`, so a wrong literal fails it | No new dependency on `effects` in the owners | Each writer calling `effects.EntityOf` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/metadatarow` *(new)*: `ValueTable{OwnerColumn string}` and `LayoutTable{OwnerColumn string}` with `Columns()`, `Scan`; `Value{Table ValueTable; ID, OwnerID, FieldID []byte; ValueText string; Mark valuemark.Mark}` (entity id `ID`), `Layout{Table LayoutTable; OwnerID, FieldID []byte; SortOrder int; Dismissed bool}` (entity id `FieldID`) | package | `sourcemetadata` `auditFields`, `layoutCreated`, `scanRow`, `scanLayoutRow` | `sourcemetadata` imports `deleteimpact` |
| `core/database/citationrow` *(new)*: `Row` (today's `citations.Citation`, moved), `Columns(alias)`, `Scan` (today's `scanRow`, moved) | package | `citations` | same |
| `core/database/graphrow` *(new)*: `Row{ID []byte; Ref string; SourceID []byte; Name, Description string}`, `Link{GraphID, ArtifactID []byte}` (entity id `GraphID`), `Columns(alias)`, `LinkColumns(alias)`, `Scan`, `ScanLink` | package | `evidencegraphs` `scanGraph`, `graphFields`, `linkFields` | same |
| `core/database/noterow` *(new)*: `Table{Name, OwnerColumn string}`; `SourceNotes`, `CitationNotes`, `ObservationNotes`; `(Table) Columns()`, `(Table) Scan`; `Row{Table Table; ID, OwnerID []byte; Body string}` | package | three inline note maps, `getNote` | the three owners import `deleteimpact`; one shape |
| `core/database/bindingrow` *(new)*: `Row{SubjectTypeID, PropertyID []byte; SortOrder int}` (entity id `PropertyID`), `Columns`, `Scan` | package | `subjectvocab` `bindingFields` | `subjectvocab` imports `deleteimpact` |
| `sourcecredibility.Columns`, `Scan` (today's `scanAssessment`), `Assessment.EntityID`, `Assessment.AuditFields` *(new)* | const / func | `scanAssessment`, `sqlGetBySource` | extends the owner |
| `deleteimpact` `facetRow` *(new)* `{columns string; scan func(database.Scanner, ...any) (entityID []byte, fields map[string]any, err error)}`, `facetRows` *(new)*, `facetRowOf` *(new)* | type / var / func | `ownedRow`, `ownedRowMaps` | `ownedRow` reads one row by id; a facet scans many |
| `rowchange.UpdatedKeeping` *(new)* | func | `rowchange.Updated` | `fixed` drops keys; this keeps them |
| `observationrow` `Row.EntityID` *(new)*, `Scan`'s `extra` | method | `observationrow` | extends the precedent |
| `deleteimpact/export_test.go` *(new)* `FacetRowTables() []string` | helper | `evidencegraphs/export_test.go` | the external test cannot see `facetRows` |

Every `AuditFields` names exactly the table's columns; every `Columns` lists them in `Scan` order.

**Conversions.** Each row type's `Table`/owner is set by its `Scan` and by the writer that builds it. `sourcemetadata.Row` is built from `metadatarow.Value` in `scanRow` (adding `Owner.Level` from the store), and `func (st *store) value(r Row) metadatarow.Value` *(new)* goes the other way; `LayoutRow` likewise with `func (st *store) layoutOf(owner Owner, l LayoutRow) metadatarow.Layout` *(new)*. `store` keeps a `metadatarow.ValueTable` and `LayoutTable`, and `getPair`, `listIn`, `layoutListIn`, `layoutGet` select their `Columns()`; `listLayoutByOwners` scans with `Layout`'s `Scan` and groups by `Layout.OwnerID`. `layoutUpdated(st, owner, prev, next LayoutRow) *rowchange.Change` *(new)* replaces `layoutChange`; `updateLayoutTx`, `DismissSuggestion`, `Reorder` build `next` from `prev` and use it, and the compare at :565 becomes its nil check. `evidencegraphs.scanGraph` builds `Graph` from `graphrow.Row`, and `func (g Graph) row() graphrow.Row` *(new)* goes back for create and `Update`; `sqlListSelect` and `sqlGet` select `graphrow.Columns("")`, `sqlLinksSelect` selects `graphrow.LinkColumns("l")` and `list` scans with `ScanLink`. `sources.getNote` and `ListNotes` build `Note` from `noterow.Row`; `observations` `listNotesTx` returns `[]noterow.Row` read through `noterow.ObservationNotes`, and `observationNote` is deleted. `subjectvocab` `bindingOrderChange` keeps its signature and returns `*UpdatedKeeping(…)` over two `bindingrow.Row`s.

**Builds on.** `ownedRowMaps` and `productionPlan` (S20-04), `observationrow`, `effects.EntityOf`, `catalogmodel.MetadataTables`, `database.Columns`, `rowchange.Updated`.

**Deletes.** In `deleteimpact`: the `col{}` lists in `rowFacet`, `releaseRow`, `releaseCitation`, `releaseGraph`, `metadataLevelFacets`, `buildFacetReleases`; `metadataValueFacet`; `colInt`, `colBool` and their `colJSON` cases; the `entityType`/`entityIDCol`/`cols` parameters. Elsewhere: `sourcemetadata` `auditFields`, `scanLayoutRow`, `layoutChange` and the hand-built layout diffs; `citations` `columns`, `scanRow`, the create map and `Update`'s two maps; `evidencegraphs` `graphFields`, `linkFields`, `Update`'s two maps; `subjectvocab` `bindingFields`; the inline note maps, the whole-row note readers' own column lists, `observations` `observationNote`; `evidencegraphs` `list`'s inline link scan; `facets.go` `releaseObservation`'s own select; `observations` `insertObservationNote` (no caller); `sourcecredibility` `scanAssessment` (renamed) and the hand-built `FieldDiff`s in `Upsert`; `TestReleaseCitationChangeNamesEveryColumn` (T-1 covers it).

**Next adds.** A new audited facet table is one row type in its owner or a leaf and one `facetRows` line; T-1 fails until it has a case.

### Reach

None — no new path into existing code; deletes reach the same rows.

### Scale

At the map's Scale (a graph delete releasing up to a Source's 500 Artifact links): each facet still runs one `SELECT` and one `DELETE` per row, with no read per row. No cache or list changes.

### Edges

- **Assumptions.** `effects` scopes a removed row by its owner column in the delete change (`add-audit-scope`); every `AuditFields` keeps it (T-1 compares with the table's columns). Updates of the four D-8 tables never carried the owner column, and still do not; layout and binding updates still carry theirs (D-11). Verify mode counts rows only.
- **Neighbors.** NULL text records `nil` on both sides, as today. An empty assessment argument: `nil` on create now (D-6). `sort_order` was `int64` from the facet and `int` from the create: both JSON numbers; T-1 compares after the log's JSON round trip.
- **Removed inputs.** None — what a delete removes is unchanged.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — no input the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `rowchange` | `func UpdatedKeeping(entity string, id []byte, old, now map[string]any, keep ...string) *Change` (D-11) |
| `sourcemetadata` | `insertValueTx`, `updateValueTx`, `deleteValueTx` use `st.value(r).AuditFields()`; `layoutCreated` returns `rowchange.Created(st.layout, l.FieldID, st.layoutOf(owner, l).AuditFields())`; updates and reads per Conversions |
| `citations` | `type Citation = citationrow.Row`; create `rowchange.Created("citation", row.EntityID(), row.AuditFields())`; `Update` per D-8 |
| `evidencegraphs` | create, `Update` (D-8), `Link`, `Unlink` through `graphrow` |
| `sources`, `observations`, `citations` notes | a `noterow.Row` with its `Table` at every note create, update (D-8, sources only) and delete |
| `sourcecredibility` | `Columns = "id, source_id, credibility_grade_id, COALESCE(argument, '')"`; `sqlGetBySource` from it. The create branch returns early with `[]rowchange.Change{rowchange.Created("source_credibility_assessment", a.EntityID(), a.AuditFields())}`; the update branch returns `rowchange.Updated` over `prev` and the new row (nil → no change, as today's no-op) |
| `subjectvocab` | `bindingrow.Row{SubjectTypeID, PropertyID, SortOrder}.AuditFields()` at the three sites; `bindingOrderChange` per Conversions |
| `observationrow` | `EntityID`, `Scan(s, extra ...any)` (D-12) |
| `deleteimpact` | `func rowFacet(parent catalogmodel.Kind, table, fkCol string) facetRelease`; `func releaseRow(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (released, error)`; `func facetRowOf[R interface{ EntityID() []byte; AuditFields() map[string]any }](columns string, scan func(database.Scanner, ...any) (R, error)) facetRow` |

Comments: `ownedRowMaps` covers owned value rows read by id; `facetRows` covers facet rows scanned in bulk.

### FFI

None — no proto or handler change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Credibility**
Files: `core/database/sourcecredibility/assessments.go`.
Do: export `Columns`, `Scan`; add `EntityID`, `AuditFields`; `Upsert` per Go core.
Check: `scripts/test.sh go ./core/database/sourcecredibility ./core/database/effects ./core/database/deleteimpact` passes.

**STEP-2 — `metadatarow`**
Files: `core/database/metadatarow/metadatarow.go` *(new)*, `core/database/sourcemetadata/sourcemetadata.go`, `core/database/sourcemetadata/owner.go`.
Do: add `rowchange.UpdatedKeeping` and T-3 (`core/database/rowchange/change.go`, `change_test.go`); add the leaf; changes, updates and reads per Go core and Conversions.
Check: `scripts/test.sh go ./core/database/rowchange ./core/database/sourcemetadata ./core/database/effects ./core/database/deleteimpact` passes.

**STEP-3 — `citationrow`**
Files: `core/database/citationrow/citationrow.go` *(new)*, `core/database/citations/citations.go`.
Do: move `Citation`, `columns`, `scanRow`; alias `Citation`; create and `Update` per Go core.
Check: `scripts/test.sh go ./core/database/citations ./core/database/deleteimpact` passes.

**STEP-4 — `graphrow`**
Files: `core/database/graphrow/graphrow.go` *(new)*, `core/database/evidencegraphs/evidencegraphs.go`.
Do: add the leaf; reads (graphs and links), create, `Update`, `Link`, `Unlink` through it.
Check: `scripts/test.sh go ./core/database/evidencegraphs ./core/database/deleteimpact` passes.

**STEP-5 — `noterow`**
Files: `core/database/noterow/noterow.go` *(new)*, `core/database/sources/notes.go`, `core/database/observations/observations.go`, `core/database/observations/write.go`, `core/database/observations/update.go`, `core/database/citations/citations.go`.
Do: every note create, update, delete and whole-row read through `noterow`; delete `insertObservationNote`.
Check: `scripts/test.sh go ./core/database/sources ./core/database/observations ./core/database/citations` passes.

**STEP-6 — `bindingrow`**
Files: `core/database/bindingrow/bindingrow.go` *(new)*, `core/database/subjectvocab/subjectvocab.go`.
Do: the three sites and `bindingOrderChange` use the leaf; delete `bindingFields`.
Check: `scripts/test.sh go ./core/database/subjectvocab ./core/database/properties` passes.

**STEP-7 — Facets read the rows**
Files: `core/database/observationrow/observationrow.go`, `core/database/deleteimpact/register.go`, `core/database/deleteimpact/facets.go`. Skill: `add-catalog-delete`.
Do: `observationrow` per D-12; add `facetRow`, `facetRowOf`, `facetRows` (17 entries); change `rowFacet`, `releaseRow`, `releaseCitation`, `releaseGraph`, `releaseObservation`, `metadataLevelFacets`, `buildFacetReleases` (D-4, D-5, D-9); rewrite the two comments; delete what **Deletes** names in `deleteimpact`.
Check: `scripts/test.sh go ./core/database/deleteimpact` passes with no test edited; `rg -n 'col\{' core/database/deleteimpact/facets.go` hits only inside `optionalPointer` and the `cover_mode` call.

**STEP-8 — Guard test**
Files: `core/database/deleteimpact/export_test.go` *(new, `package deleteimpact`)*, `core/database/deleteimpact/row_maps_test.go` *(new)*, `core/database/deleteimpact/facets_test.go`.
Do: write T-1; delete `TestReleaseCitationChangeNamesEveryColumn`. Prove AC-1.2 once: remove `body` from `noterow`'s `AuditFields`, run T-1 (the three note tables fail), revert.
Check: `scripts/test.sh go ./core/database/deleteimpact -run TestFacetDeleteMatchesCreate` passes; the throwaway run failed.

**STEP-9 — Docs**
Files: `.agents/skills/add-catalog-delete/SKILL.md` (:36, and :90/:106 where they name `ownedRowMaps`), `.agents/skills/add-audit-scope/SKILL.md` (:34, :76), `.cursor/rules/catalog-audit.mdc` (:12), `docs/catalog-deletes.md` (:10, :34, :99), `completed.md`, `deployment-plan.md` (map row), this plan.
Do: a new audited facet table gets a row type (owner or leaf) and a `facetRows` line; its owner column is in `AuditFields`, held by T-1; `rowFacet` panics without an `effects` entity. Then per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Steps 1 to 7 add no test of their own: their evidence is the existing suites unedited, and T-1 in STEP-8 holds every row type. Commits: one per step. The subject is one full imperative sentence ending in a period, like "Record an assessment's create through its row type."

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/deleteimpact/row_maps_test.go` `TestFacetDeleteMatchesCreate` *(new)* | One subtest per `FacetRowTables()` entry; a table with no case fails. Each case makes the row under `writes.Run`, takes the create change of `effects.EntityOf(table)` from `dbtest.LatestRevision`, deletes the parent, and takes the revision's delete changes of that entity and entity id (for `evidence_graph_artifacts`, also the create's `artifact_id`) → exactly one; key sets equal each other and `pragma_table_info`; create `new` = delete `old` per key | AC-1.1, AC-1.2, AC-1.4, D-6, D-10 |
| T-3 | Go | `core/database/rowchange/change_test.go` `TestUpdatedKeeping` *(new)* | `{a:1,k:x}`→`{a:2,k:x}`, keep `k` → `{a:1→2, k:x→x}`; equal maps → nil; `k` changed → `{k:x→y}` | D-11 |
| T-2 | Go | existing suites of every package in §7, unedited | pass as at the base, in `go-verify` too | AC-1.3 |

T-1 cases. Helpers: `testCatalog` (`impact_test.go`), `ownerFixture`, `citationOwner`, `runOwnerSet` (`facets_test.go`), `sourcetypestest.Upsert` and `sources.Create` for the Source cases, `sourcecredibilitygradestest.Install` and `sourcecredibilitygrades.Lookup(c, "standard", …)`, `metadatafieldstest.Upsert` for a field, `artifactstest.Create`, `citationstest.Create`, `evidencegraphstest.Create`/`SoleGraph`, `subjectvocabtest.Install`, `subjecttypes.Lookup(c, "place", vocabkey.OriginProvenencia)`, `properties.Lookup(c, "toponym", vocabkey.OriginProvenencia)`, `subjectstest.OfType`, `observationstest.Cite`, `subjecttypestest.Upsert`, `propertiestest.Upsert`. Each write runs under `writes.Run` or `writes.RunChanges` with the action its parent's existing test uses (`create_source`, `delete_source`, `delete_artifact`, `delete_citation`, … as in `TestFacetReleaseAuditsSourceSide` and `TestMetadataValueAuditParity`).

| Table | Row made by | Parent deleted by |
| --- | --- | --- |
| `source_notes`, `source_credibility_assessments` (argument `""`), `source_metadata`, `source_metadata_layout` | `sources.AddNote`, `sourcecredibility.Upsert`, `runOwnerSet` on a Source made with `sources.Create` and no Artifact | `sources.Delete` |
| `artifact_metadata(_layout)` | `runOwnerSet` on `ownerFixture`'s Artifact | `artifacts.Delete` |
| `evidence_graph_metadata(_layout)`, `evidence_graphs` | `evidencegraphstest.Create(…, "Second", art.ID)` on `ownerFixture`'s Source; `runOwnerSet` on it | `evidencegraphs.Delete` of that graph |
| `evidence_graph_artifacts` | a second Artifact B on the same Source; `evidencegraphs.Link(second graph, B)` | `evidencegraphs.Delete` of the second graph |
| `citations`, `citation_notes` | `citationstest.Create` on the sole graph and `ownerFixture`'s Artifact, `LocatorJSON: depictionvaluetest.Locator`, `Notes: []string{"Faded ink"}` | `citations.Delete` |
| `citation_metadata(_layout)` | `runOwnerSet` on `citationOwner` | `citations.Delete` |
| `observation_notes` | `observationstest.Cite` with `observations.Input{SubjectID: <place from subjectstest.OfType>, PropertyID: <properties.Lookup "toponym">, Scalar: propertymeta.TextScalar("Leeds"), Notes: []string{"Faded"}}`, as `TestImpactCitationAndSubject` builds its place | `observations.Delete` |
| `observations` | `observationstest.Cite` as for `observation_notes` | `observations.Delete` |
| `subject_type_properties` | `subjectvocab.AppendBinding` on a user-origin type (`subjecttypestest.Upsert`) and Property (`propertiestest.Upsert`, text) | `properties.Delete` |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `TestFacetReleaseAuditsSourceSide`, `TestMetadataValueAuditParity`, `TestMetadataFacetOrder`, `TestFacetReleaseHonesty`, `effects`' `released_metadata_scope_test.go`, the `citations`, `evidencegraphs` and `sources` update tests.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: each deleted name `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` with no hit left (`graphFields`, `linkFields`, `bindingFields`, `layoutChange`, `metadataValueFacet`, `scanAssessment`, `insertObservationNote`, `observationNote`, "`cols`" in a `rowFacet` sentence, a `rowFacet` entity-type argument); `optionalPointer`'s `col{...}` example in add-catalog-delete stays; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory — no UI
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved — no brief
- [ ] Domain doc: catalog-deletes.md "Facet release" and checklist step 5 name the row type and facetRows
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

None in the app — nothing on screen changes. The reviewer reads T-1's verbose output (17 subtests, one per table) and STEP-8's throwaway failure in the PR description.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A row's `Scan` order drifts from its `Columns` | Owner reads and T-1 both scan through it |

**Stop and report if:**

- A leaf needs to import a package that imports `deleteimpact` (`go list -deps ./core/database/<leaf> | grep deleteimpact` prints a line).
- An existing test outside T-1 needs an edit to pass (other than deleting `TestReleaseCitationChangeNamesEveryColumn`), including an update test whose recorded keys change under D-8.
- `effects.EntityOf` has no entity for a table in `facetRows`.
- A table's `pragma_table_info` names a column no writer sets.
- A T-1 case's parent delete is refused with the named fixtures.

## 12. Open questions

None.

## 13. PR

**Title:** S20-25 — A facet's delete records its row through the writer's row map
**Body:** objective in one sentence; what shipped against US-1; AC evidence (T-1 output, the throwaway failure); deviations from the plan; `Plan: docs/deployment-plan/spike-20/prs/S20-25-facet-delete-row-map.md`.
