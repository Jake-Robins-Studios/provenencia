# S20-25 — An audited row is recorded from the stored row

**Status:** Landed in #1294 (2026-12-16)
**Landed:** `observations.listNotesTx`, its `observationNote` type and `sqlListNotesByObservation` go: `replaceNotes` now reads the notes through `storedrow`, which left them with no caller. `subjectvocab`'s `bindingEntity` constant goes for the same reason. `Citation`, graph and source-note updates, and an assessment's, keep their typed no-op comparison before any write, so a call that changes nothing still writes nothing. `updateLayoutTx` drops its `prev` argument and returns `*rowchange.Change`, since the change now comes from the stored row. `.agents/skills/add-depiction-value/SKILL.md` and `add-date-value/SKILL.md` named the deleted `RowMap` and now name `storedrow`. Writers record through `storedrow.Create`, `Update` and `Delete`, which take the key and the write, not `One` and `Created`/`Updated`/`Deleted` at each site. D-9's missing-id-column error is reachable only by a wrong `IDColumn`, so no test names it. `optionalPointer` reads in rowid order, not id order.
**Spike / slice:** Spike 20 · Batch 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the engine records the same audit rows; nothing on screen moves)
**Board:** —
**Depends on:** S20-24Q (landed [#1283](https://github.com/Jake-Robins-Studios/provenencia/pull/1283))
**Blocks:** —
**Branch:** `s20-25-stored-row-audit`
**Version bump:** patch — a behavior-preserving rework of shipped writes and deletes (§1 What stays) ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-catalog-model`](../../../../.agents/skills/add-catalog-model/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/catalog-deletes.mdc`, `.cursor/rules/catalog-audit.mdc`
**Context:** the map's [S20-25 scope entry](../deployment-plan.md#s20-25--an-audited-row-is-recorded-from-the-stored-row); working rules "(Batch 2) A delete's change and its create's change come from one function", "(Batch 2) A layout create is recorded from the stored row", "No migration carries stored data"; [`catalog-deletes.md`](../../../catalog-deletes.md) "Facet release"; the [ship log](S20-25-facet-delete-row-map.ship.md) of the per-table design this replaces
**Planned:** 2026-12-16 against `main` @ `598275dda`
**Review:** [`S20-25-facet-delete-row-map.review.md`](S20-25-facet-delete-row-map.review.md) — re-plan: Fits with changes / Ready with changes, every finding answered; rounds 3–4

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

Today a facet delete in `deleteimpact` records each removed row from a `col{}` list of its own, and each writer builds its create, update and delete changes from a hand-written map. Those are copies of the schema that drift apart. After this PR one package, `storedrow` *(new)*, reads a row as SQLite stores it and turns every column into an audit field by its stored type. Every create, update and delete of the audited tables below, in the writers and in `deleteimpact`, records the row through it. `deleteimpact` needs nothing from a writer package, so no per-table row type, leaf package or import cycle exists.

**Why now.** Working rule (Batch 2), from S20-04's Out line. The per-table design stopped at round 0 on an import cycle (ship log); the user chose this design on 2026-12-16.

**What stays.** Every delete removes the same rows in the same order and records the same keys and values; every update records the same keys. History reads as today. Two recordings change to match what is stored: an assessment created with no argument records `argument: null` (today the key is missing), an Observation update that clears a value id records `null` (today `""`), and a canonical entity's create records `preferred_likeness_observation_id` (today only its delete does).

## 2. User stories

**US-1.** As a contributor, when I add a column to an audited table, every create, update and delete records it, with no list to edit.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A row of each audited table (§3) is made through its writer, then removed by deleting its parent | The create change's keys = the delete change's keys = `pragma_table_info(table)` names; each key's create `new` equals its delete `old`; both have the same entity id |
| AC-1.2 | A column is added to a table in a test catalog (`ALTER TABLE source_notes ADD COLUMN extra TEXT`) and a note is created and its Source deleted | Both changes hold `extra` |
| AC-1.3 | Every existing delete, facet, update and writer test | Passes, in plain and verify mode, unedited except the two tests §8 names |
| AC-1.4 | `transcription_uncertain` (declared bool) stored `1`; `sort_order` stored `3`; `argument` stored NULL | Recorded as `true`, `3` (Go `int`), `nil` |

## 3. Scope

Audited tables: the `From` table of every `catalogmodel.FKs` entry with `Audited: true` (`source_notes`, `citation_notes`, `observation_notes`, `source_credibility_assessments`, `evidence_graphs`, `evidence_graph_artifacts`, `citations`, `identity_claims`, `subject_type_properties`, and the value and layout tables of the four metadata levels), plus `observations` and `canonical_entities`, which `deleteimpact` removes whole, and the owned value tables `date_values` and `depiction_values` (user, 2026-12-16).

| In | Covered by |
| --- | --- |
| `storedrow` *(new)*: read rows, encode columns by stored type, build create, delete and update changes | STEP-3, T-2 |
| `catalogmodel.Table.Bools` *(new)*, held to the schema's `CHECK (col IN (0, 1))` | STEP-1, T-3 |
| `effects.Effect.IDColumn` *(new)* and one id-column resolver, `effects.IDColumnOf` *(new)*, replacing `pkOf` | STEP-2, T-2 |
| `catalogmodel.TableNamed` *(new)*, replacing the by-name loops in `effects` and `graphcache` | STEP-1 |
| `rowFacet`, `releaseRow`, `releaseCitation`, `releaseGraph`, `releaseObservation`, `releaseClaimRow`, the handle delete in `handle_gone.go` and `optionalPointer` record through `storedrow`; `col{}`, `colKind` and `colJSON` go | STEP-4 |
| Every create, update and in-package delete of an audited table records through `storedrow` | STEP-5 to STEP-8 |
| `ownedRowMaps` reads `date_values` and `depiction_values` through `storedrow`; their `RowMap` and `RowMapTx` go | STEP-8 |
| The guard test over every audited table | STEP-9, T-1 |
| `add-catalog-delete`, `add-audit-scope`, `catalog-deletes.md`, `catalog-audit.mdc` teach it | STEP-10 |

| Out | Home |
| --- | --- |
| `name_values` and `files.RowMap` | not planned (a name records its parts; a File leaves out empty fields) |
| Audited tables outside §3 (`sources`, `artifacts`, vocab tables) | not planned (`deleteimpact` holds no copy of their row; a later PR may move them onto `storedrow`) |
| `database.SetSource` (graph re-parent) and the graph ref backfill (`sqlSetRef`) | not planned (generic already; record one column) |
| Typed reads in the owners (`observationrow`, `scanGraph`, `getNote`, `sqlListNotes`) | not planned (they build app types, not audit rows) |
| Audit rows recorded before this PR | not planned (rule "No migration carries stored data") |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Facets | `core/database/deleteimpact/facets.go` `buildFacetReleases` (:150), `rowFacet` (:496), `releaseCitation` (:340), `releaseGraph` (:368), `releaseRow` (:381), `releaseObservation` (:441), `metadataLevelFacets` (:457), `metadataValueFacet` (:474), `colKind`/`col` (:480–:492), `optionalPointer` (:565; calls :175, :181), `colScanDest` (:650), `colJSON` (:659) | Each takes an entity string, an id column and a `col{}` list |
| Catalog model | `core/database/catalogmodel/model.go` `Table` (:54), `Tables`, `TableOf` (:139); `pragma_test.go` `TestPragmaHonesty` | No column facts |
| Effects | `core/database/effects/registry.go` `Effect` (:206), `EntityOf` (:636), `metadataEffects` (:646); `path.go` `pkOf` (:406; callers :195, :446) | `pkOf` answers `id` for composite-key tables that have no `id`; each change site picks its own id column |
| Graph cache | `core/database/graphcache/graph.go` `mustTableName` (:222) | A second by-name loop over `catalogmodel.Tables` |
| Rowchange | `core/database/rowchange/change.go` `Created`, `Updated`, `Deleted` | `Updated` omits unchanged keys |
| Value rows | `core/database/datevalues/datevalues.go` `PutTx` (create :159, update :168), `RowMap`, `RowMapTx` (:305); `core/database/depictionvalues/depictionvalues.go` `RowMap`, `RowMapTx` (:86); `core/database/observations/depiction.go` create (:76); `core/database/deleteimpact/register.go` `ownedRowMaps` (:43) | One column copy per table, shared by create and delete |
| Claims and handles | `core/database/deleteimpact/facets.go` `releaseClaimRow` (:296), `nullStringJSON`; `handle_gone.go` handle delete (:149–:168); `core/database/identityclaims/identityclaims.go` create (:132); `core/database/canonicalentities/canonicalentities.go` create (:118), updates (:294, :324) | Hand maps; the handle create omits `preferred_likeness_observation_id`, its delete records it |
| Metadata | `core/database/sourcemetadata/sourcemetadata.go` `auditFields` (:202), value create/update/delete (:231, :247, :255), `layoutChange` (:261), `layoutCreated` (:291; callers :287, :325), `updateLayoutTx` (:341), `DismissSuggestion` (:614), `Reorder` (:679) | Hand maps; layouts record owner and field ids as `{x → x}` on update |
| Citation | `core/database/citations/citations.go` create (:252), note create (:276), `Update` (:350) | Hand maps |
| Graph | `core/database/evidencegraphs/evidencegraphs.go` `Update` (:278), create (:439), `graphFields` (:445), `linkFields` (:623), `Link` (:646), `Unlink` (:673) | Hand maps |
| Source note | `core/database/sources/notes.go` `AddNote` (:62), `UpdateNote` (:85), `DeleteNote` (:113) | Hand maps |
| Observation | `core/database/observations/observations.go` create (:340), note create (:355); `write.go` `replaceNotes` (:153, :171); `update.go` `observationUpdateChange` (:119; callers `update.go:113`, `move.go:70`), `insertObservationNote` (:190, no caller); `core/database/observationrow` `Row.AuditFields` | Create and delete through `AuditFields`; update a field-by-field diff recording `""` for a cleared id |
| Credibility | `core/database/sourcecredibility/assessments.go` `Upsert` (:95–:163) | Hand-built `FieldDiff`s; create omits an empty `argument` |
| Binding | `core/database/subjectvocab/subjectvocab.go` `bindingFields` (:196; used :126, :192, :354), `bindingOrderChange` (:142; used :137, :259; `subjectvocab_test.go:564`) | Hand maps |
| Tests | `core/database/deleteimpact/facets_test.go` `TestFacetReleaseAuditsSourceSide`, `TestReleaseCitationChangeNamesEveryColumn` (:351), `TestMetadataValueAuditParity` (:550); `facet_order_test.go`; `pragma_test.go` `TestFacetReleaseHonesty` | Pin today's facet rows |

At the base every `col{}` list and hand map names every column of its table. With SQLite's STRICT tables and `mattn/go-sqlite3`, a stored value scans as `[]byte` (BLOB), `string` (TEXT), `int64` (INTEGER), `float64` (REAL) or `nil`. Every BLOB column of the §3 tables is an id. Every 0/1 column in the schema carries `CHECK (col IN (0, 1))`, alone or leading a compound check: `sources` (`is_public`, `date_unknown`, `date_supplied`); the four metadata value tables (`is_unknown`, `is_supplied`); the four layout tables (`dismissed`); `citations` (`transcription_uncertain`); `observations` and `auto_reconciler_values` (`value_boolean`); `property_terms` (`directed`, `neutral`); `catalog_search_inputs` (`dependent_is_association`). 21 columns over 14 tables, all in `catalogmodel.Tables`.

**Precedent.** `catalogmodel` declares schema facts and `TestPragmaHonesty` holds them to SQLite: copy that for `Bools`. `ownedRowMaps` takes each entity from `effects`: `storedrow` does too. The guard test's cases and fixtures exist at commit `4c9a53f04` on the local branch `s20-25-round0-row-maps` (`core/database/deleteimpact/row_maps_test.go` *(new)*); T-1 takes that file's cases and helpers. Claim and handle fixtures: `soleMemberFixture` and `releaseClaim` in `core/database/deleteimpact/handle_release_test.go`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `storedrow` is its own package, `core/database/storedrow`, importing `database`, `catalogmodel`, `effects`, `rowchange` and no writer | One concern with its own tests; writers and `deleteimpact` both import it | Inside `core/database` beside `SetSource`: `storedrow` holds its own lookups and tests, and every package imports the base |
| D-2 | Encoding by stored value: `nil` → `nil`; `[]byte` → `database.UUIDJSON`; `string` → itself; `int64` → `bool` (`!= 0`) for a column in the table's `Bools`, else `int`; `float64` → itself. `Fields` never holds a `[]byte`, so `rowchange.Updated`'s `!=` compares safely | What writers record today; `int` keeps existing tests' `!= 1` comparisons true | `int64`: about ten writer tests compare with untyped constants |
| D-3 | `catalogmodel.Table.Bools []string` *(new)* names each 0/1 column; T-3 requires it to equal the `CHECK (col IN (0, 1))` columns of every table | STRICT has no boolean type; a declaration the schema test checks, as for FKs | Parsing `sqlite_schema` at run time |
| D-4 | `effects.Effect.IDColumn` *(new)*: `field_id` on the four layout tables (in `metadataEffects`), `graph_id` on `evidence_graph_artifacts`, `property_id` on `subject_type_properties`. `effects.IDColumnOf(table) string` *(new)* answers `IDColumn`, else the `catalogmodel` `PK`, else `id`; `pkOf` goes and its two callers use it. `EntityOf` stays | One answer to which column a change's `EntityID` names, for audit and for path walks | A `rowFacet` argument: a copy per call |
| D-5 | A create reads the row back after the write (and after any later `UPDATE` of it in the same call) with `storedrow.One` and records `Created()` | Working rule "A layout create is recorded from the stored row", for every table | Building the map from the writer's inputs |
| D-6 | A delete reads the row with `storedrow.One` before its `DELETE` and records `Deleted()` | One reader for facets and writers | — |
| D-7 | An update reads the row before its `UPDATE` (after the write's validation) and after it, and records `storedrow.Updated(before, after, keep...)`: `rowchange.Updated` over the two `Fields`, and when that is not nil, each `keep` key added as `{old → new}`; nil records nothing. A change keeps its place in the write's list. `keep` is the owner column and `field_id` for layouts, `subject_type_id` and `property_id` for bindings, none elsewhere | Keys as today; `effects` scopes layout and binding updates by those ids | — |
| D-8 | `rowFacet(parent, table, fkCol)` reads with `storedrow.Read(tx, table, fkCol+" = ?", parentID)` and deletes by `Row.RowID`; `releaseRow(tx, kind, id)` reads with `storedrow.One` on the kind's `PK`; `releaseObservation` is `releaseRow(tx, catalogmodel.KindObservation, id)`, its own select gone. `ownedRowMaps`' `date_values` and `depiction_values` entries read `storedrow.One(tx, table, "id = ?", id)` and return its `Fields`. `optionalPointer(parent, table, fkCol string, keep ...string)` reads with `storedrow.Read(tx, table, fkCol+" = ?", parentID)`, sets the FK to NULL by `RowID`, re-reads with `storedrow.One`, and records `storedrow.Updated(before, after, keep...)`; the `sources` call keeps `cover_mode` (user, 2026-12-16). `releaseClaimRow` keeps its typed scan for `subject_id`, `entity_id`, `status` and records `storedrow.One(…).Deleted()`; the handle delete records the same | Order (rowid) and keys as today | — |
| D-9 | `storedrow` returns an error for a table `catalogmodel` or `effects` does not know, or a row without its id column; `rowFacet` panics at init when `effects.EntityOf` has no entry | A writer bug fails its test; declarations fail at start, as `rowFacet` does today | Silent `nil` |
| D-10 | `observationrow.Row.AuditFields` is deleted; typed reads stay in their owners | Its last two callers move to `storedrow` | — |
| D-12 | `datevalues.PutTx` keeps its typed comparison, so a date that changes nothing writes nothing; the change it returns comes from `storedrow` (D-5, D-7) | Its doc promises no write when nothing differs | Writing and diffing — an `UPDATE` that changes nothing |
| D-11 | T-1 reads both changes back from the audit log (`dbtest.LatestRevision`) after a real create and a real parent delete | Tests what is stored, through the researcher's paths | Calling `storedrow` directly |

**Rules this plan bends.** The working rule "(Batch 2) A delete's change and its create's change come from one function for each table" asked for a row map per table. The user changed it on 2026-12-16 to one function for every audited table, `optionalPointer` included; the map carries the new wording.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/storedrow` *(new)* | package | `database.SetSource` (a generic update change), `colJSON` | `SetSource` records one column; `colJSON` takes declared kinds |
| `catalogmodel.Table.Bools` *(new)*, `catalogmodel.TableNamed(name) (Table, bool)` *(new)* | field / func | `TableOf(kind)`; `effects` `pkOf` and `graphcache` `mustTableName` loop by name | composite-key facet tables have no kind; the two loops move onto `TableNamed` |
| `effects.Effect.IDColumn` *(new)*, `effects.IDColumnOf` *(new)* | field / func | `effects` `pkOf` | `pkOf` answers `id` for tables without one; `IDColumnOf` replaces it |

**Builds on.** `catalogmodel.Tables`, `effects` registry, `database.UUIDJSON`, `rowchange`, `dbtest.LatestRevision`.

**Deletes.** In `deleteimpact`: `col`, `colKind` and its constants, `colScanDest`, `colJSON`, and every `col{}` list; `optionalPointer`'s entity and id-column arguments; `metadataValueFacet`; `releaseObservation`'s own select; the hand maps in `releaseClaimRow` and `handle_gone.go`; `nullStringJSON`. In `effects`: `pkOf`. In `graphcache`: `mustTableName`'s loop. In `datevalues` and `depictionvalues`: `RowMap`, `RowMapTx`. Elsewhere: `sourcemetadata` `auditFields`, `layoutChange`, `layoutCreated`; `evidencegraphs` `graphFields`, `linkFields`; `subjectvocab` `bindingFields`, `bindingOrderChange`; `observations` `observationUpdateChange`, `insertObservationNote` (no caller); `observationrow` `Row.AuditFields`; every inline audit map and `FieldDiff` literal in the §4 writers, `identityclaims` and `canonicalentities` included; `TestReleaseCitationChangeNamesEveryColumn` (T-1 covers it).

**Next adds.** A new audited facet table is its `Audited` FK, one `rowFacet` line and its `effects` entry (with `IDColumn` when its key is composite); T-1 fails until it has a case. A new 0/1 column fails T-3 until `Bools` names it.

### Reach

None — no new path into existing code; deletes reach the same rows.

### Scale

At the map's Scale (a Source page with 500 Artifacts and 300 Citations): a facet still runs one `SELECT` and one `DELETE` per row. A create adds one read by key; an update two. The widest is a graph delete of 500 links (unchanged reads) and a move of a Citation's Observations (two point reads each). Each read is a primary-key or unique-key lookup.

### Edges

- **Assumptions.** `effects` scopes a removed row by its owner column in the delete change; every stored column is recorded, so it stays. Verify mode counts rows only; `storedrow` adds no row.
- **Neighbors.** A nullable text column holding `""` (written outside the app) records `""`, as facets do today; writers bind empty text as NULL. `sources.is_public` is in `Bools` but `sources` keeps its own maps (Out), recording `0`/`1` through `boolInt`; moving `sources` onto `storedrow` later records it as a bool.
- **Removed inputs.** None — what a delete removes is unchanged.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** A crafted non-16-byte id records `nil` through `UUIDJSON`, as today; `Row.EntityID` carries the stored bytes as they are.

### Schema

None — no catalog change.

### Go core

```go
package storedrow

// Row is one stored row as an audit change records it.
type Row struct {
	Table, Entity string
	RowID         int64
	EntityID      []byte
	Fields        map[string]any
}

func Read(q database.Querier, table, where string, args ...any) ([]Row, error) // SELECT rowid, * … WHERE <where> ORDER BY rowid
func One(q database.Querier, table, where string, args ...any) (Row, error)    // sql.ErrNoRows when none; an error when more than one
func (r Row) Created() rowchange.Change
func (r Row) Deleted() rowchange.Change
func Updated(before, after Row, keep ...string) *rowchange.Change // D-7
```

| Package | Change |
| --- | --- |
| `deleteimpact` | `func rowFacet(parent catalogmodel.Kind, table, fkCol string) facetRelease`; `func releaseRow(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (released, error)`; `releaseClaimRow`, handle delete (D-8) |
| `sourcemetadata` | values: `One(…, "id = ?")`; layouts: `One(…, st.ownerColumn+" = ? AND field_id = ?")`; `Reorder` and `DismissSuggestion` per D-7 with `keep` |
| `citations`, `evidencegraphs`, `sources`, `observations`, `sourcecredibility`, `subjectvocab`, `identityclaims`, `canonicalentities` | each §4 site per D-5, D-6, D-7; a create whose ref is set by a second `UPDATE` reads after it. In `identityclaims` and `canonicalentities`, every change of their entities (`rg -n 'identity_claim\b|canonical_entity\b' core/database --glob '!*_test.go'`) |

### FFI

None — no proto or handler change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Declare 0/1 columns**
Files: `core/database/catalogmodel/model.go`, `core/database/catalogmodel/pragma_test.go`. Skill: `add-catalog-model`.
Do: add `Bools` and `TableNamed`; fill `Bools` for the 14 tables in §4; move `graphcache` `mustTableName` onto `TableNamed`; write T-3.
Check: `scripts/test.sh go ./core/database/catalogmodel ./core/database/graphcache` passes.

**STEP-2 — Id column in effects**
Files: `core/database/effects/registry.go`. Skill: `add-audit-scope`.
Do: add `IDColumn` and `IDColumnOf`; delete `pkOf` (D-4).
Check: `scripts/test.sh go ./core/database/effects` passes.

**STEP-3 — `storedrow`**
Files: `core/database/storedrow/storedrow.go` *(new)*, `storedrow_test.go` *(new)*.
Do: the API in Go core; T-2.
Check: `scripts/test.sh go ./core/database/storedrow` passes; `go list -deps ./core/database/storedrow | grep -c deleteimpact` prints `0`.

**STEP-4 — Facets read stored rows**
Files: `core/database/deleteimpact/facets.go`, `handle_gone.go`. Skill: `add-catalog-delete`.
Do: D-8, D-9; delete what **Deletes** names in `deleteimpact`.
Check: `scripts/test.sh go ./core/database/deleteimpact` passes unedited (`facet_order_test.go` included); `rg -n 'col\{|colJSON|colKind' core/database/deleteimpact` prints nothing.

**STEP-5 — Metadata**
Files: `core/database/sourcemetadata/sourcemetadata.go`.
Do: values and layouts per D-5 to D-7.
Check: `scripts/test.sh go ./core/database/sourcemetadata ./core/database/effects ./core/database/deleteimpact` passes.

**STEP-6 — Citations and graphs**
Files: `core/database/citations/citations.go`, `core/database/evidencegraphs/evidencegraphs.go`.
Do: create, notes, `Update`, `Link`, `Unlink` per D-5 to D-7.
Check: `scripts/test.sh go ./core/database/citations ./core/database/evidencegraphs` passes.

**STEP-7 — Notes, Observations, assessments, bindings**
Files: `core/database/sources/notes.go`, `core/database/observations/observations.go`, `write.go`, `update.go`, `move.go`, `core/database/observationrow/observationrow.go`, `core/database/sourcecredibility/assessments.go`, `core/database/subjectvocab/subjectvocab.go`, `subjectvocab_test.go`.
Do: each §4 site per D-5 to D-7; D-10; `subjectvocab_test.go:564` compares with the literal change `bindingOrderChange` built (its sort orders as `int`).
Check: `scripts/test.sh go ./core/database/sources ./core/database/observations ./core/database/sourcecredibility ./core/database/subjectvocab ./core/database/properties` passes.

**STEP-8 — Claims, handles and value rows**
Files: `core/database/identityclaims/identityclaims.go`, `core/database/canonicalentities/canonicalentities.go`, `core/database/datevalues/datevalues.go`, `core/database/depictionvalues/depictionvalues.go`, `core/database/observations/depiction.go`, `core/database/deleteimpact/register.go`.
Do: every change of `identity_claim` and `canonical_entity` per D-5 to D-7; value rows per D-8 and D-12.
Check: `scripts/test.sh go ./core/database/identityclaims ./core/database/canonicalentities ./core/database/datevalues ./core/database/depictionvalues ./core/database/observations ./core/database/sources ./core/database/deleteimpact` passes.

**STEP-9 — Guard test**
Files: `core/database/deleteimpact/row_maps_test.go` *(new)*, `facets_test.go`.
Do: T-1. Take `row_maps_test.go`'s cases and helpers from `git show 4c9a53f04:core/database/deleteimpact/row_maps_test.go`, not its `export_test.go` or its `facets_test.go` hunk. Delete `TestReleaseCitationChangeNamesEveryColumn` and any import it leaves unused.
Check: `scripts/test.sh go ./core/database/deleteimpact -run TestFacetDeleteMatchesCreate` passes with 22 subtests.

**STEP-10 — Docs and version**
Files: `.agents/skills/add-catalog-delete/SKILL.md` (:35, :36, :90, :106, and the `optionalPointer` example), `.agents/skills/add-catalog-model/SKILL.md` (:21, :50), `.agents/skills/add-audit-scope/SKILL.md` (:34, :76), `.cursor/rules/catalog-audit.mdc` (:12), `docs/catalog-deletes.md` (:10, :34, :99), `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md` (map row), this plan, `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: a new audited table records through `storedrow`; a `rowFacet` names its parent, table and FK column; a new 0/1 column is declared in `Bools` (`add-catalog-model`); an `optionalPointer` names only the columns a trigger changes as `keep`; a composite-key table's entity id column is `IDColumn` in `effects`. The patch bump rides this step's commit. Then per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Steps 4 to 8 add no test of their own: their evidence is the existing suites and T-1. One commit per step; the subject is one full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/deleteimpact/row_maps_test.go` `TestFacetDeleteMatchesCreate` *(new)* | One subtest per §3 table, sorted: the distinct `From` of `catalogmodel.FKs` with `Audited`, plus `observations`, `canonical_entities`, `date_values`, `depiction_values`; a table with no case in the `cases` map fails. Cases, `removal`, `only`, `fieldKeys`, `tableColumns` from `4c9a53f04`; `removal` gains `created []rowchange.Change`, used in place of the latest revision when set. New cases, each on the harness's catalog: `identity_claims` — `subjectvocabtest.Install`, the `person` type, `mustSource`, `mustSubject` James, `mustEntity`, `mustClaim` (accepted); remove = `subjects.Delete` of James under `delete_subject`. `canonical_entities` — the same, with `created` = `dbtest.LatestRevision` read right after `mustEntity`. `date_values` — `sources.SetDate(…, datevaluetest.YMD(1880, 0, 0), valuemark.Mark{})` under `set_source_date` on a bare Source; remove = `sources.Delete`. `depiction_values` — `observationstest.SaveCitation` with a likeness `DepictionInput` (`observationstest.FileArtifact`, `LikenessRegion`, `Crop(t, 300, 200, 128)`) on a `person` Subject and `properties.Lookup(c, "likeness", vocabkey.OriginProvenencia)`, as `observations_test.go` "likeness saves its region and image"; remove = `observations.Delete`. Each makes the row, takes the create change of `effects.EntityOf(table)` from `dbtest.LatestRevision`, deletes the parent, takes the delete change of that entity and id (for `evidence_graph_artifacts`, also matching `artifact_id`) → exactly one; key sets equal each other and `pragma_table_info`; create `new` = delete `old` per key. Subtest `source_notes_added_column`: after `testCatalog`, `db.Exec` the `ALTER TABLE source_notes ADD COLUMN extra TEXT`, then run `cases["source_notes"]` and the same assertions → both changes hold `extra: nil` | AC-1.1, AC-1.2, D-5, D-6, D-11 |
| T-2 | Go | `core/database/storedrow/storedrow_test.go` `TestRead`, `TestOne`, `TestUpdated` *(new)* | On a `dbtest` catalog: a citation with `transcription_uncertain` 1 and NULL `label` → `true`, `nil`, ids as UUID strings; a binding with `sort_order` 3 → `int(3)`, entity id = `property_id`; two layout rows → rowid order; `One` with none → `sql.ErrNoRows`, with two → error; an unknown table → error; `Updated` of a layout whose `sort_order` 1 → 2 with keep → owner and field ids `{x → x}` plus `sort_order`; equal rows → nil; only a keep key changed → that key alone; `IDColumnOf` of `evidence_graph_artifacts` → `graph_id`, of `citations` → `id` | AC-1.4, D-2, D-4, D-7, D-9 |
| T-3 | Go | `core/database/catalogmodel/pragma_test.go` `TestBoolColumnsHonesty` *(new)* | For every `catalogmodel.Tables` entry, the columns of its `sqlite_schema` SQL matched by `CHECK\s*\(\s*(\w+)\s+IN\s*\(\s*0\s*,\s*1\s*\)` equal `Bools` | D-3 |
| T-4 | Go | existing suites of every package in §7 | pass as at the base, in `go-verify` too; edited only: `subjectvocab_test.go:564`, `TestReleaseCitationChangeNamesEveryColumn` deleted | AC-1.3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `TestFacetReleaseAuditsSourceSide`, `TestMetadataValueAuditParity`, `TestMetadataFacetOrder`, `TestFacetReleaseHonesty`, `effects`' `released_metadata_scope_test.go`, the `sourcemetadata` layout tests (:1493, :4939–:5078), the `subjectvocab` binding tests.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf); the orchestrator's one full run on the head merged with main prints gate: PASS
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings — none in this PR
- [ ] Sweep: each deleted name `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` with no hit left (`graphFields`, `linkFields`, `bindingFields`, `bindingOrderChange`, `layoutChange`, `layoutCreated`, `auditFields`, `metadataValueFacet`, `observationUpdateChange`, `pkOf`, `nullStringJSON`, `insertObservationNote`, "`cols`" in a `rowFacet` sentence, a `rowFacet` entity-type argument); `col{` and `colJSON` swept too; `scripts/check-guidance-names.py` passes. Historical plans, ship logs and `completed.md` entries are not swept
- [ ] Rules this plan bends: the map's working rule carries the user's wording
- [ ] UI matches the brief inventory — no UI
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved — no brief
- [ ] Domain doc: catalog-deletes.md "Facet release" and checklist step 5 name storedrow
- [ ] PR description: what shipped, AC evidence, deviations
```

## 10. Manual check

None in the app — nothing on screen changes. The reviewer reads T-1's verbose output (22 subtests) in the PR description.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A writer records a column it did not record before and a test pinned the old keys | T-4 names the only edits; any other is a stop |

**Stop and report if:**

- `go list -deps ./core/database/storedrow` prints `deleteimpact` or a writer package from §4.
- An existing test outside T-4's list needs an edit to pass, `facet_order_test.go` included (rowid order against today's id order).
- A §3 table or `sources` (read by `optionalPointer`) has a BLOB column that is not an id, or a scanned value of a type D-2 does not name.
- `effects.EntityOf` has no entry for a §3 table, or `IDColumnOf` changes the column a path walk in `effects` used before (an `effects` suite fails).
- A T-1 case's parent delete is refused with the named fixtures.

## 12. Open questions

None.

## 13. PR

**Title:** S20-25 — An audited row is recorded from the stored row
**Body:** objective in one sentence; what shipped against US-1; AC evidence (T-1 output); deviations from the plan; `Plan: docs/deployment-plan/spike-20/prs/S20-25-facet-delete-row-map.md`.
