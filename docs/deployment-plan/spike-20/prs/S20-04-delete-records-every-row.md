# S20-04 — A delete records every row it removes

**Status:** Landed in #1217 (2026-12-08)
**Landed:** The version goes from 0.76.3 to 0.76.4, not 0.76.2 to 0.76.3: `main` was at 0.76.3 when the PR was cut. `OwnedSnapshot` is unexported (`ownedSnapshot`), since only `releaseOwner` uses it. `ReleaseReplaced` and the exported releases return through `released.commit`; `releaseRow` lost its `table` parameter (it reads the table from the kind). T-3 builds its own fixture (`TestValueRowDeleteIsAudited` has no access to `TestObservations`' `mustSeed`), so the date case uses an event Subject. The tests that counted a delete's or `Set`'s changes changed only by the change this PR adds: `TestObservations` (a redraw's `file/delete`), `TestSourceDelete` (the Source's change is found by entity, not last), and `TestOwnerTables`, `TestValueMarks`, `TestValueMarkChanges` in `sourcemetadata_test.go`. The STEP-4 `rg` finds `releaseOwnedSnap` and the two `TestSnapshotOwned…` names besides `snapshotOwned`: they are the plan's own names.
**Spike / slice:** Spike 20 · Slice 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: only the audit log gains rows; no view reads them differently)
**Board:** —
**Depends on:** —
**Blocks:** S20-18
**Branch:** `s20-04-delete-records-every-row`
**Version bump:** patch — a bugfix: history now holds the deletes it was missing ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md), [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/catalog-deletes.mdc`, `.cursor/rules/date-values.mdc`, `.cursor/rules/name-values.mdc`
**Context:** [audit M8, L9 (a), L15](../app-audit.md#m8--a-delete-does-not-record-the-child-rows-it-removes); the map's [S20-04 scope entry](../deployment-plan.md#s20-04--a-delete-records-every-row-it-removes); working rules "(Batch 2) An owned child's release returns its change, from one declaration" and "No migration carries stored data"; [`audit-revision-history.md`](../../../audit-revision-history.md) §3.2 Delete; [`catalog-deletes.md`](../../../catalog-deletes.md) rules 1–2
**Planned:** 2026-12-08 against `main` @ `b9bafcd`
**Review:** [`S20-04-delete-records-every-row.review.md`](S20-04-delete-records-every-row.review.md) — Fits with changes / Ready with changes, every finding answered; 2 rounds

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

History records what a delete removed. Today deleting an Observation, a Source or an Artifact removes the date, name and depiction rows it owns and its File row, and the audit log keeps their creation with no deletion, so history reads as if they still exist. After this PR each removed row and File has a delete change in the same revision as its owner's delete. The changes come from one declaration of the owned tables, and every delete of a row that owns children goes through one release in `deleteimpact`. The first metadata value on a record also records the layout row it creates.

**Why now.** Audit M8, L9 (a) and L15's `ReleaseOwned`, one PR by the map (2026-12-07). S20-18's verify check counts these changes and waits on it.

**What stays.** What a delete removes and refuses; when a File is kept (another row points at it) and when its object is purged; a derived File (a thumbnail) stays unrecorded on delete as it is on create; no audit row is written for deletes made before this PR; the FFI, proto and Swift client.

## 2. User stories

**US-1.** As a researcher, when I delete an Observation, a Source or an Artifact, the history holds a delete for each value and File that went with it, so that history never shows a row that is gone as still there.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | An Observation whose value is the date 1880; delete it | The revision holds `observation delete` and `date_value delete` for the date row's id, with `start_year` 1880 as its old value |
| AC-1.2 | An Observation whose value is the name "Smith, John"; delete it | The revision holds `name_value delete` with `form` "Smith, John" |
| AC-1.3 | An Observation whose value is a depiction on an image File no other row holds; delete it | The revision holds `depiction_value delete` and `file delete` for the image File, with its `checksum_sha256` |
| AC-1.4 | A Source with a date and no Artifacts; delete it | The revision holds `source delete` and `date_value delete` |
| AC-1.5 | An Artifact whose File no other row holds; delete it | The revision holds `artifact delete` and `file delete` whose fields are `files.RowMap` of the File: id, checksum, name, type and size |
| AC-1.6 | Two Artifacts holding one File; delete the first | No `file delete`; the File row stays |
| AC-1.7 | An Artifact whose File has a stored thumbnail; delete it | One `file delete`, for the Artifact's File; the thumbnail's File row and both objects are gone, and the thumbnail records nothing |
| AC-1.8 | An Observation's depiction redrawn on a new image File; save | The revision holds `depiction_value delete` for the old row and `file delete` for the old image File |
| AC-1.9 | An Observation's depiction region redrawn on the same image File; save | `depiction_value delete` for the old row; no `file delete` |

**US-2.** As a researcher, when I fill the first metadata value on a record, the history records the place the field takes in that record's order.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A Source with no metadata; set Publication to "Medicine Hat News" | The revision holds the value's create and the layout row's create, `sort_order` 0, `dismissed` false |
| AC-2.2 | The same Source; set a second field | The layout create has `sort_order` 1 |
| AC-2.3 | A field whose layout row already exists (dismissed, or placed by Reorder); set its value | The value's create only |
| AC-2.4 | A field with a value; change the value | The value's update only |
| AC-2.5 | An Artifact with no metadata; set a field | The value's create and the Artifact layout row's create, `sort_order` 0 |

## 3. Scope

| In | Covered by |
| --- | --- |
| The owned-row declaration, carried on `ownedPlan` (D-1, D-2) | STEP-3, T-1 |
| `releaseSnapItem` and `releaseFile` return `released` with a change for each row and File; `ReleaseReplaced` returns them all and drops its `entity` and `rowMap` parameters | STEP-3, AC-1.8, AC-1.9 |
| One release of a row that owns children, `releaseOwner`, which the Observation, Source, Artifact, Citation and graph removals use (D-7, D-8) | STEP-4, AC-1.1–1.7 |
| `ReleaseObservation`, the one Observation removal (D-9) | STEP-4, AC-1.1–1.3 |
| A File's change fields move from `core/ingest` to `core/database/files` | STEP-1, AC-1.5 |
| `sourcemetadata.Set` returns the layout row it creates, at every metadata level | STEP-5, AC-2.1–2.5 |
| `ReleaseOwned` and `releaseOwned` go | STEP-4 |
| The delete and value guides are corrected | STEP-6 |

| Out | Home |
| --- | --- |
| Audit rows for deletes made before this PR | not planned (working rule "No migration carries stored data") |
| The verify check that fails a write with an unrecorded row | S20-18 |
| A derived File's change, marked unaudited | S20-18 |
| The release of a value row two owners share | [`docs/ideas/value-row-owner-check.md`](../../../ideas/value-row-owner-check.md) |
| A layout create recording both columns whichever writer makes it (`DismissSuggestion`, `Reorder`) | `docs/ideas/audit-row-maps.md` *(new)*, written in STEP-6 |
| Facets that copy an owning package's audit fields in `col{}` lists (`rowFacet`, `releaseRow`, `metadataValueFacet`) | same idea file |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Snapshot release | `core/database/deleteimpact/release.go` `SnapshotOwned`, `ReleaseSnapshot`, `releaseSnapshot`, `releaseOwnedSnap` | Return the released Files' objects; no change for any row or File |
| Replace release | same file `ReleaseReplaced(tx, column, entity, prevID, newID, rowMap)` | Each caller passes the entity and a row map; returns one `*rowchange.Change` for the row child, none for a File or a depiction's image File |
| Item release | same file `releaseSnapItem`, `releaseFile`, `lookupFileObject` | Return `[]files.Object`; `releaseFile` recurses into derived Files |
| Dead code | same file `ReleaseOwned`, `releaseOwned` | No production caller (audit L15); `release_test.go:333` calls `releaseOwned` |
| Owned plan | `core/database/deleteimpact/register.go` `ownedPlan`, `ownedPlanFrom`, `productionPlan` | Owned edges and PKs from `catalogmodel`; nothing about how a row child is audited |
| Release result | `core/database/deleteimpact/facets.go` `released`, `merge`; `ReleaseFacets` (`:70`), `ReleaseClaim`, `ReleaseCitation`, `ReleaseGraph` | Each exported release repeats `files.PurgeAfterCommit(tx, r.Objects); return r.Changes` |
| Removals | `facets.go` `eraseObservation` (`:425`), `releaseRow` (`:376`); `core/database/observations/write.go` `Delete` (`:95–111`); `core/database/sources/sources.go` `Delete` (`:446–459`); `core/database/artifacts/artifacts.go` `Delete` (`:270–284`) | Five copies of facets → snapshot → DELETE → release (`releaseRow` has no snapshot); an Observation has two removals, against `add-catalog-delete`'s one-release rule |
| Replace callers | `core/database/observations/update.go` `:91–105`; `core/database/sources/sources.go` `:329–338` | Pass `entity` and `RowMapTx` to `ReleaseReplaced` |
| Row maps | `datevalues.RowMapTx`, `namevalues.RowMapTx`, `depictionvalues.RowMapTx` | Return a closure; on a lookup error it returns a map of a zero value beside the error |
| File fields | `core/ingest/file.go` `insertFile` (`:121`) | Builds a File's create fields inline |
| File reads | `core/database/files/files.go` | No lookup by id on a `*sql.Tx` |
| Entity of a table | `core/database/effects/registry.go` `tableEntity` (`:620`); `path.go` `entityOf` (`:426`) | Unexported |
| Layout row | `core/database/sourcemetadata/sourcemetadata.go` `Set` (`:169–175`); `owner.go` `layoutAppend` (`:136`) | The first value's layout row is inserted with no change, at every level |
| Tests | `core/database/deleteimpact/release_test.go` `newOwnedPlanFixture` (`:424`, a test-only owned table `test_values`), `TestOwnedPlanRelease` (`:480`, `:534`, `:547`), `TestSnapshotOwnedRequiresParent` (`:333`), `:95`, `:204`; `release_audit_test.go` `TestReleaseReplacedAudits`; `purge_test.go` `TestReleaseSchedulesPurge`; `impact_test.go` `TestSnapshotOwnedThenRelease`; `pragma_test.go` `TestOwnedPlanShapes` | Call today's signatures |

**Precedent.** S18-28 ([#1165](https://github.com/Jake-Robins-Studios/provenencia/pull/1165)) made `ReleaseReplaced` return the audited delete of a row child, read before the release; `TestReleaseReplacedAudits` holds it. `releaseCitation` / `ReleaseCitation` is the shape for one removal with an exported wrapper (`add-catalog-delete`, "one unexported release and one exported wrapper in `facets.go`"). `insertLayoutTx` (`:282`) is the shape of a layout write that returns its change.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ownedRowMaps` in `register.go` maps each owned row-child table to its row map: `date_values`, `name_values`, `depiction_values`. A File is not in it: `releaseFile` reads the row with `files.LookupTx` and builds its change with `files.RowMap` | Working rule (Batch 2); a File already has its own branch in the release | A `files` entry — no production read of it |
| D-2 | `ownedPlan` gains `rows map[string]ownedRow` (entity, row map); `ownedPlanFrom(fks, tables, rows)` takes it. `productionPlan` fills it from `ownedRowMaps` with each entity from `effects.EntityOf`. A row child with no entry is an error naming the table, raised in `snapshotEdgeChild` and `releaseSnapItem` as "declares no PK" is; callers that release nothing pass nil | Test plans declare their own row child (`test_values`) and must audit it | A package-level lookup — `test_values` has none |
| D-3 | Each `RowMapTx` becomes `func RowMapTx(tx *sql.Tx, id []byte) (map[string]any, error)`, nil map on error | Its only caller becomes the declaration | — |
| D-4 | A row child: row map, then DELETE, then its own children; its change comes first. A row map error that `errors.Is(err, sql.ErrNoRows)` deletes nothing and records nothing (its snapshot holds no children); any other error fails | Read before delete (S18-28); a damaged catalog must not make an owner undeletable | Failing on `sql.ErrNoRows` |
| D-5 | `releaseFile(tx, p, id) (released, error)` records the File's change when `LookupTx` finds it, its object as `files.Object{ChecksumSHA256, MediaType}`. Its recursion into derived Files keeps their objects and drops their changes, with a comment that S20-18 marks them | Working rule: a derived File is unaudited | — |
| D-6 | `ReleaseReplaced(tx, column, prevID, newID) ([]rowchange.Change, error)`; changes in release order | A depiction removes two rows | `*rowchange.Change` |
| D-7 | `releaseOwner(tx *sql.Tx, kind, id, parent rowchange.Change) (released, error)` runs `releaseFacets`, `snapshotOwned`, DELETE by the PK from `tableByKind`, `releaseOwnedSnap`, and returns facet changes, then `parent`, then owned changes. `ReleaseOwner` wraps it | One place for the order the rows went | Each `Delete` keeping its copy |
| D-8 | `releaseRow(tx, kind, entityType, id, cols...)` drops `table`, reads its columns from `tableByKind(kind)`'s table, builds its change, then calls `releaseOwner`. `sources.Delete` and `artifacts.Delete` keep their load, gates and parent fields, then call `ReleaseOwner` | Citation and graph removals share the path; a kind with no owned edge snapshots nothing | — |
| D-9 | `eraseObservation` becomes `releaseObservation(tx, id)` over `releaseOwner`, with `ReleaseObservation` wrapping it. `observations.Delete` keeps its gates (`isEdgeTx`, `Impact`, `Refuse`), then calls it | One Observation removal, as `add-catalog-delete` requires | — |
| D-10 | `released.commit(tx *database.Tx) []rowchange.Change` schedules the purge and returns the changes; every exported release returns through it | Six copies of two lines otherwise | — |
| D-11 | `appendLayoutTx(tx, st, owner, fieldID) (*rowchange.Change, error)` beside `insertLayoutTx`: read with `getLayoutTx`; a row there returns nil; else `layoutAppend`, read back, return `layoutChange(create, {sort_order, dismissed: false})`. `Set` appends it after the value's change | The package's write-and-return family | `RETURNING` — no precedent in `core` |
| D-12 | No timing test (Scale) | — | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `deleteimpact.ownedRowMaps`, `ownedRow`, `ownedPlan.rows` *(new)* | var, type, field | `ownedPlan.pks` | D-2 |
| `releaseOwner`, `ReleaseOwner` *(new)* | func | `releaseRow` | Extends it: `releaseRow` calls it (D-8) |
| `releaseObservation`, `ReleaseObservation` *(new)* | func | `eraseObservation` | Renames and widens it (D-9) |
| `released.commit` *(new)* | method | `released.merge` | D-10 |
| `effects.EntityOf(table string) (string, bool)` *(new)* | func | `effects.entityOf` | Replaces it, declared beside `tableEntity` in `registry.go`; `path.go` calls it |
| `files.LookupTx(tx *sql.Tx, id []byte) (File, error)` *(new)* | func | `files.Lookup` | Same `sqlLookup`, `scanFile`, on a Tx |
| `files.RowMap(f File) map[string]any` *(new)* | func | `ingest.insertFile`'s inline map | Moves it; `id` is `database.UUIDString(f.ID)` |
| `sourcemetadata.appendLayoutTx` *(new)* | func | `insertLayoutTx` | D-11 |
| `docs/ideas/audit-row-maps.md` *(new)* | idea file | — | Out lines' home |

**Builds on.** `released` in `facets.go`; `catalogmodel`'s owned edges; `effects`' entity map; S18-28's read-then-release; `ReleaseCitation`'s wrapper shape.
**Deletes.** `ReleaseOwned`, `releaseOwned`, `ReleaseSnapshot`, `releaseSnapshot` (folded into `releaseOwner`); `SnapshotOwned` becomes `snapshotOwned`; `lookupFileObject`; `effects.entityOf`; `eraseObservation` (renamed); `sqlDeleteObservationByID` (`observations.go:64`), `sqlDelete` in `sources.go:84` and `artifacts.go:49`; the `entity` and `rowMap` parameters of `ReleaseReplaced` and the matching loop fields in `update.go`; `insertFile`'s inline map; the inline `PurgeAfterCommit` pairs in `facets.go`; the guide lines in STEP-6.
**Next adds.** S20-18 marks the derived File's change in `releaseFile` and counts these changes. A new owned value table is one `ownedRowMaps` entry, which `checkOwnedPlan` demands; a new owner's `Delete` calls `ReleaseOwner`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A `date_value`, `name_value`, `depiction_value` or `file` delete in a delete revision | `effects.Resolve`, `audit.Record` | Their paths start with `inbound("observations", …)` or `inbound("artifacts", "file_id")`, which find no row once the owner is gone, so the change adds no scope or handle; the owner's change carries those. All four are audited effects |
| A Citation or graph delete now snapshots owned children | `snapshotOwned` | Neither has an owned edge; the snapshot is empty |
| An Observation delete through `releaseObservation` | `releaseFacets` | The same facets `observations.Delete` released |
| A layout create from `Set` at any level | `effects` layout entries (`metadataEffects`) | The shape `insertLayoutTx` records |

### Scale

At the map's Scale: an Observation delete records at most four more changes (date, name, depiction, its image File), each after one primary-key read. A Source delete is refused while it holds an Artifact, so it adds one date change. An Artifact delete adds at most one File change. A Citation or graph delete adds one owned-column read per row it removes. A bridge Subject adds at most four per connection Observation. No list grows with the project.

### Edges

- **Assumptions.** The release walks a tree (`checkOwnedPlan` refuses a cycle); every row child has a PK. `checkOwnedPlan` adds: every row child has a `rows` entry with an entity.
- **Neighbors.** A File held by a second Artifact or a depiction is kept and records nothing (AC-1.6, AC-1.9); a derived File records nothing (AC-1.7); an owned File records its delete (AC-1.3, AC-1.5).
- **Removed inputs.** A child row already gone records nothing (D-4); T-2's dangling row.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — the walk follows the catalog's own foreign keys.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/files` | `LookupTx`, `RowMap` *(new)*: `id`, `checksum_sha256`, `byte_size`, and `original_filename`, `media_type` when not empty |
| `core/ingest` | `insertFile` returns `rowchange.Created("file", row.ID, files.RowMap(row))` |
| `core/database/effects` | `EntityOf` replaces `entityOf` |
| `datevalues`, `namevalues`, `depictionvalues` | `RowMapTx` per D-3; comments name the declaration |
| `core/database/deleteimpact` | D-1, D-2, D-4 to D-10 |
| `observations`, `sources`, `artifacts` | `Delete` per D-8 and D-9; `update.go`'s loop holds `column, prevID, newID` |
| `core/database/sourcemetadata` | D-11 |

```go
type ownedRow struct {
	entity string
	rowMap func(*sql.Tx, []byte) (map[string]any, error)
}

var ownedRowMaps = map[string]func(*sql.Tx, []byte) (map[string]any, error){
	"date_values":      datevalues.RowMapTx,
	"name_values":      namevalues.RowMapTx,
	"depiction_values": depictionvalues.RowMapTx,
}

func ReleaseOwner(tx *database.Tx, kind catalogmodel.Kind, id []byte, parent rowchange.Change) ([]rowchange.Change, error)
func ReleaseObservation(tx *database.Tx, id []byte) ([]rowchange.Change, error)
```

Errors: none new.

### FFI

None — handlers pass a write's changes through `writes.RunChanges` unchanged.

### macOS

None — no client change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — A File's change fields live in `files`**
Files: `core/database/files/files.go`, `files_test.go`, `core/ingest/file.go`.
Do: add `LookupTx`, `RowMap`; `insertFile` uses `RowMap`.
Check: `scripts/test.sh go ./core/database/files ./core/ingest` passes, T-6 included.

**STEP-2 — `effects` names a table's entity**
Files: `core/database/effects/registry.go`, `path.go`, `core/database/effects/entity_test.go` *(new)*. Skill: `add-audit-scope`.
Do: `EntityOf` beside `tableEntity`; `path.go` calls it; `entityOf` goes.
Check: `scripts/test.sh go ./core/database/effects` passes, T-7 included.

**STEP-3 — The owned release returns a change for each row and File**
Files: `core/database/deleteimpact/register.go`, `release.go`, `facets.go` (`released.commit` only), `pragma_test.go`, `release_test.go`, `release_audit_test.go`, `purge_test.go`; the three `RowMapTx`; `core/database/observations/update.go`; `core/database/sources/sources.go` (`Update` only). Skill: `add-catalog-delete`.
Do: D-1 to D-6, D-10. `newOwnedPlanFixture` passes a `test_values` row (entity `test_value`, a row map reading `id` and `file_id`). `ReleaseSnapshot` keeps its signature for this step: it calls `r.commit(tx)`, drops the changes and returns the release's error, so its callers still build; STEP-4 replaces them.
Check: `scripts/test.sh go ./core/database/deleteimpact ./core/database/observations ./core/database/sources ./core/database/artifacts` passes, T-1 and T-2 included.

**STEP-4 — Every removal of a row that owns children goes through `releaseOwner`**
Files: `core/database/deleteimpact/release.go`, `facets.go`, `impact_test.go`, `purge_test.go`, `release_test.go`; `core/database/observations/write.go`, `observations.go`; `core/database/sources/sources.go`; `core/database/artifacts/artifacts.go`; the tests in §8.
Do: D-7 to D-9; the Deletes list in Codebase fit. `TestSnapshotOwnedThenRelease` and purge_test's snapshot case drop their own `DELETE FROM artifacts` and call `ReleaseOwner(tx, KindArtifact, id, rowchange.Deleted("artifact", id, nil))`, keeping their order (two Artifacts, one File, the File kept after the first); `release_test.go`'s `drop` helper calls `releaseOwnedSnap(tx, plan, snap.root)`; `TestSnapshotOwnedRequiresParent` keeps its `snapshotOwned` assertion and loses the `releaseOwned` one.
Check: `scripts/test.sh go ./core/database/...` passes, T-3 to T-5 included; `rg -n "ReleaseOwned|releaseOwned|ReleaseSnapshot|SnapshotOwned|eraseObservation" core api` finds only `snapshotOwned`.

**STEP-5 — The first metadata value records its layout row**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `sourcemetadata_test.go`; any test that counts `Set`'s changes.
Do: D-11.
Check: `scripts/test.sh go ./core/... ./api/...` passes, T-8 included.

**STEP-6 — The guides say what the code does**
Files: `.agents/skills/add-catalog-delete/SKILL.md` line 53, the code sample at lines 70–88 (rewritten whole), lines 90, 96 and 106; `docs/catalog-deletes.md` lines 10 and 100; `.cursor/rules/catalog-deletes.mdc:11`; `.agents/skills/add-depiction-value/SKILL.md:39`; `.agents/skills/add-date-value/SKILL.md:66`; `.agents/skills/add-name-value/SKILL.md:65`; `.cursor/rules/date-values.mdc:11`; `.cursor/rules/name-values.mdc:11`; `docs/ideas/audit-row-maps.md` *(new)*.
Do: a `Delete` with owned children loads, gates, builds its parent change, and calls `ReleaseOwner`, which records facets, parent and owned rows; `ReleaseReplaced(tx, column, prevID, newID)` returns every change; a new owned table is one `ownedRowMaps` entry; drop every `ReleaseOwned`, `SnapshotOwned` and `ReleaseSnapshot` sentence. The idea file holds the two Out lines it homes. In `docs/deployment-plan/spike-20/deployment-plan.md`, the Batch 2 working rule (`:134`) and S20-18's Check (`:355`) name `releaseSnapItem` and `releaseOwner` instead of `ReleaseSnapshot`.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-7 — Docs**
Files: `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done; the version goes from 0.76.2 to 0.76.3 in `VERSION`, `core/version.go` and `MARKETING_VERSION`.
Check: links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

Each delete test calls the domain write inside `writes.RunChanges` (as `observations_test.go` `deleteObservation` does), keeps the changes the closure returns, and reads them as `entity/action` with `changeKinds`. T-3's redraws use the depiction fixture of `TestObservations` (`observationstest.Crop`, `:724`).

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/deleteimpact/pragma_test.go` `TestOwnedPlanShapes` (extended) | `checkOwnedPlan` reports a row child with no `rows` entry or an empty entity; the production plan passes; new subtest "a row child with no row map fails"; the other subtests pass a `test_values` row | D-1, D-2 |
| T-2 | Go | `core/database/deleteimpact/release_audit_test.go` `TestReleaseReplacedAudits` (rewritten) | Malformed, empty and equal prev ids → no change; a cleared Source date → one `date_value delete`, `start_year` 1880; `artifacts.file_id` cleared → one `file delete`; a date id whose row was deleted beforehand → no change, no error | D-4, D-6 |
| T-3 | Go | `core/database/observations/observations_test.go` `TestValueRowDeleteIsAudited` *(new)*, table-driven | AC-1.1, AC-1.2, AC-1.3, AC-1.8, AC-1.9 → the listed changes; AC-1.1 also reads one `audit_changes` delete for the date's id | AC-1.1, AC-1.2, AC-1.3, AC-1.8, AC-1.9, D-9 |
| T-4 | Go | `core/database/sources/sources_test.go` `TestSourceDeleteAuditsDate` *(new)* | AC-1.4 → `source delete`, `date_value delete`, in that order | AC-1.4, D-7 |
| T-5 | Go | `core/database/artifacts/artifacts_test.go` `TestArtifactDeleteAuditsFile` *(new)*, table-driven | AC-1.5 (fields equal `files.RowMap`), AC-1.6, AC-1.7 | AC-1.5, AC-1.6, AC-1.7, D-5 |
| T-6 | Go | `core/database/files/files_test.go` `TestRowMap` *(new)* | A File with and without name and type → five or three fields; `LookupTx` on a missing id → `sql.ErrNoRows` | AC-1.5, D-1 |
| T-7 | Go | `core/database/effects/entity_test.go` `TestEntityOf` *(new)* | `date_values` → `date_value`, ok; `files` → `file`; `nope` → "", false | D-2 |
| T-8 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestSetRecordsLayoutRow` *(new)*, table-driven | AC-2.1 to AC-2.5 | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, D-11 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: tests that count a delete's or `Set`'s changes (`sources_test.go` `TestSourceDateMarks`, `effects` tests that index `Set`'s changes), `core/database/subjects/delete_test.go` (bridge deletes now go through `releaseObservation`) and the `deleteimpact` tests in §4. A count changes only by a change this plan adds.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it). Hits in `docs/deployment-plan/spike-20/app-audit.md` and the review logs stay as history
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/catalog-deletes.md rule 2 and step 6 (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

History has no screen, so the check reads the catalog.

1. In a copy of the dogfood project, on a Citation, add an Observation whose value is a date, then delete it.
2. `sqlite3 provenencia.sqlite "SELECT entity_type, action FROM audit_changes WHERE audit_transaction_id = (SELECT id FROM audit_transactions ORDER BY revision DESC LIMIT 1)"` lists `observation delete` and `date_value delete`.
3. Delete an Artifact with an image that no other Artifact holds; the same query lists `artifact delete` and one `file delete`. The Source page shows the Artifact gone, as before.
4. On a Source with no metadata, fill Publication; the query lists the value's create and the layout's create.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test elsewhere asserts the exact change list of a delete or of `Set` | §8 names the likely ones; a count changes only by a change this plan adds |
| `releaseRow`'s callers depended on no snapshot | Citations and graphs have no owned edge; Reach |

**Stop and report if:**

- `effects.Resolve` or `audit.Record` returns an error for one of the new delete changes in T-3 or T-5.
- A depiction redraw on the same image File (AC-1.9) releases the File.
- `observations.Delete` and `releaseObservation` release different facets for the same Observation (a test in `core/database/subjects/delete_test.go` or `observations_test.go` changes its rows beyond the added changes).
- A test outside §8 needs a change other than counting a change this plan adds.
- An owned edge in `catalogmodel` leads to a row-child table other than the three in D-1.

## 12. Open questions

None.

## 13. PR

**Title:** S20-04 — A delete records every row it removes
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-04-delete-records-every-row.md`.
