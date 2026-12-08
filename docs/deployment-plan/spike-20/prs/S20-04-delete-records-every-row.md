# S20-04 — A delete records every row it removes

**Status:** Draft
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
**Context:** [audit M8, L9 (a), L15](../app-audit.md#m8--a-delete-does-not-record-the-child-rows-it-removes); the map's [S20-04 scope entry](../deployment-plan.md#s20-04--a-delete-records-every-row-it-removes); working rules "(Batch 2) An owned child's release returns its change, from one declaration" and "No migration carries stored data"; [`audit-revision-history.md`](../../../audit-revision-history.md) §3.2 Delete and §10 rule 7; [`catalog-deletes.md`](../../../catalog-deletes.md) rules 1–2
**Planned:** 2026-12-08 against `main` @ `b9bafcd`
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

History records what a delete removed. Today deleting an Observation, a Source or an Artifact removes the date, name and depiction rows it owns and its File row, and the audit log keeps their creation with no deletion, so history reads as if they still exist. After this PR each removed row and File has a delete change in the same revision as its owner's delete, from one declaration of the owned tables that both releases read. The first metadata value on a Source also records the layout row it creates.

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
| AC-1.5 | An Artifact whose File no other row holds; delete it | The revision holds `artifact delete` and `file delete` with the File's checksum, name, type and size |
| AC-1.6 | Two Artifacts holding one File; delete the first | No `file delete`; the File row stays |
| AC-1.7 | An Artifact whose File has a stored thumbnail; delete it | One `file delete`, for the Artifact's File; the thumbnail's File row and both objects are gone, and the thumbnail records nothing |
| AC-1.8 | An Observation's depiction redrawn on a new image File; save | The revision holds `depiction_value delete` for the old row and `file delete` for the old image File |
| AC-1.9 | An Observation's depiction region redrawn on the same image File; save | `depiction_value delete` for the old row; no `file delete` |
| AC-1.10 | A bridge Subject with a connection Observation whose value is a date; delete the Subject | The revision holds the connection `observation delete` and its `date_value delete` |

**US-2.** As a researcher, when I fill the first metadata value on a Source, the history records the place the field takes in the Source's order.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A Source with no metadata; set Publication to "Medicine Hat News" | The revision holds the value's create and the layout row's create, `sort_order` 0, `dismissed` false |
| AC-2.2 | The same Source; set a second field | The layout create has `sort_order` 1 |
| AC-2.3 | A field whose layout row already exists (dismissed, or placed by Reorder); set its value | The value's create only |
| AC-2.4 | A field with a value; change the value | The value's update only |

## 3. Scope

| In | Covered by |
| --- | --- |
| The owned-child declaration beside `ownedPlan` (D-1) | STEP-3, T-1 |
| `releaseSnapItem` and `releaseFile` return `released`; `ReleaseSnapshot` and `ReleaseReplaced` return a change for each row and File they remove | STEP-3, AC-1.1–1.10 |
| `ReleaseReplaced` drops its `entity` and `rowMap` parameters | STEP-3, AC-1.8 |
| The Observation, Source and Artifact deletes and `eraseObservation` pass the changes on | STEP-4, AC-1.1–1.7, AC-1.10 |
| A File's change fields move from `core/ingest` to `core/database/files` | STEP-1, AC-1.5 |
| `sourcemetadata.Set` returns the layout row it creates | STEP-6, AC-2.1–2.4 |
| `ReleaseOwned` and `releaseOwned` go | STEP-5 |
| The delete and value guides are corrected | STEP-7 |

| Out | Home |
| --- | --- |
| Audit rows for deletes made before this PR | not planned (working rule "No migration carries stored data") |
| The verify check that fails a write with an unrecorded row | S20-18 |
| A derived File's change, marked unaudited | S20-18 |
| The release of a value row two owners share | [`docs/ideas/value-row-owner-check.md`](../../../ideas/value-row-owner-check.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Snapshot release | `core/database/deleteimpact/release.go` `ReleaseSnapshot`, `releaseSnapshot`, `releaseOwnedSnap` | Return the released Files' objects; no change for any row or File |
| Replace release | same file `ReleaseReplaced(tx, column, entity, prevID, newID, rowMap)` | Each caller passes the entity and a row map; returns one `*rowchange.Change` for the row child, none for a File, and none for a depiction's image File |
| Item release | same file `releaseSnapItem`, `releaseFile`, `lookupFileObject` | Return `[]files.Object`; `releaseFile` recurses into derived Files |
| Dead code | same file `ReleaseOwned`, `releaseOwned` | No caller (audit L15) |
| Owned plan | `core/database/deleteimpact/register.go` `ownedPlan`, `ownedPlanFrom`, `productionPlan` | Owned edges and PKs from `catalogmodel`; nothing about how a child is audited |
| Release result | `core/database/deleteimpact/facets.go` `released`, `merge` | Changes and Objects of a facet release; the owned release does not use it |
| Connection erase | `facets.go` `eraseObservation` | Appends `releaseSnapshot`'s objects only |
| Callers | `core/database/observations/write.go` `Delete` (`:108`); `core/database/sources/sources.go` `Delete` (`:457`); `core/database/artifacts/artifacts.go` `Delete` (`:281`) | Call `ReleaseSnapshot` and drop nothing, because it returns no changes |
| Callers | `core/database/observations/update.go` `:91–105`; `core/database/sources/sources.go` `:329–338` | Pass `entity` and `RowMapTx` to `ReleaseReplaced` |
| Row maps | `datevalues.RowMapTx`, `namevalues.RowMapTx`, `depictionvalues.RowMapTx` | Return a `func() (map[string]any, error)` closure, the shape `ReleaseReplaced`'s parameter needs |
| File fields | `core/ingest/file.go` `insertFile` (`:121`) | Builds a File's create fields inline; nothing in `files` builds them, so a delete cannot |
| File reads | `core/database/files/files.go` | `Lookup` takes a `*database.Catalog`; there is no lookup by id on a `*sql.Tx` |
| Entity of a table | `core/database/effects/registry.go` `tableEntity`; `path.go` `entityOf` | Unexported; `deleteimpact` cannot read a table's entity |
| Layout row | `core/database/sourcemetadata/sourcemetadata.go` `Set` (`:169–175`); `owner.go` `layoutAppend` (`:136`) | The first value's layout row is inserted with no change |
| Tests | `core/database/deleteimpact/release_audit_test.go` `TestReleaseReplacedAudits`; `purge_test.go` `TestReleaseSchedulesPurge`; `impact_test.go` `TestSnapshotOwnedThenRelease`; `release_test.go` (`:95`, `:204`); `pragma_test.go` `checkOwnedPlan`, `TestOwnedPlanShapes` | Call today's signatures |

**Precedent.** S18-28 ([#1165](https://github.com/Jake-Robins-Studios/provenencia/pull/1165)) made `ReleaseReplaced` return the audited delete of a row child, built from a row map read before the release, and `TestReleaseReplacedAudits` holds it: copy that order (read, then delete). `facets.go` `releaseRow` is the shape of a release that returns `released` with a change per removed row. `sourcemetadata.DismissSuggestion` (`:578`) is the shape for the layout change: read the layout row, write, then `layoutChange`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The declaration is `ownedRowMaps`, a map in `register.go` from owned child table to its row map: `date_values`, `name_values`, `depiction_values`, `files`. The entity is read at release from `effects.EntityOf(table)`. Names in Codebase fit | Working rule (Batch 2) "one declaration"; the entity has one home, `effects` | An entity string in the declaration — a second copy of `effects`' entity |
| D-2 | `ownedPlan` gains no field; `releaseSnapItem` looks the table up in `ownedRowMaps`. A child table with no entry, or no `effects` entity, is an error naming the table, as "owned child %s declares no PK" is | Test plans built by `ownedPlanFrom` use tables with no row map and release nothing | A field on `ownedPlan` — every test plan would need row maps |
| D-3 | Each `RowMapTx` changes shape to `func RowMapTx(tx *sql.Tx, id []byte) (map[string]any, error)`; the declaration holds the functions themselves | Its only callers become the declaration | Keeping the closure shape — a wrapper per entry |
| D-4 | A row child is read with its row map, then deleted, then its own children released; its change comes before theirs. A File is read with `files.LookupTx`, then deleted | Read before delete, as S18-28 | — |
| D-5 | A child row or File that is not there (a damaged catalog) deletes nothing and records nothing; no error | A missing child must not make its owner undeletable | Failing the delete on `sql.ErrNoRows` |
| D-6 | A File released as another File's derivative (the recursion in `releaseFile`) keeps its object for the purge and records no change; a comment says S20-18 marks it | Working rule: a derived File is unaudited on create, so on delete | Recording it now — S20-18's rule marks it instead |
| D-7 | `ReleaseSnapshot(tx, snap) ([]rowchange.Change, error)` and `ReleaseReplaced(tx, column, prevID, newID) ([]rowchange.Change, error)`; changes in release order | A depiction's release removes two rows | `*rowchange.Change` — cannot hold the image File |
| D-8 | A delete returns facet changes, then the owner's delete, then the owned changes: the order the rows went | `effects.Resolve` reads ghosts from the whole batch, so order is for the reader only | — |
| D-9 | `Set` reads the layout row before `layoutAppend`; with none, it reads the new row back with `getLayoutTx` and appends `layoutChange(create, {sort_order, dismissed: false})` after the value's change | As `DismissSuggestion`; `layoutAppend` computes the order in SQL | `RETURNING` — no precedent in `core` |
| D-10 | No timing test. A delete's fan-out is bounded per owner (Scale) | The map's "Source with 500 Artifacts" delete is refused while it holds Artifacts | Timing a Source delete — measures a refusal |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `deleteimpact.ownedRowMaps` *(new)* | var | `ownedPlan` | D-2 |
| `effects.EntityOf(table string) (string, bool)` *(new)* | func | `effects.entityOf` (unexported) | Exported wrapper over `tableEntity`; `entityOf` stays for `path.go` |
| `files.LookupTx(tx *sql.Tx, id []byte) (File, error)` *(new)* | func | `files.Lookup`, `LookupByChecksumTx` | `Lookup` takes a Catalog; same `sqlLookup`, `scanFile` |
| `files.RowMap(f File) map[string]any` *(new)* | func | `ingest.insertFile`'s inline map | Moves it, same fields, so create and delete share it |
| `files.RowMapTx(tx *sql.Tx, id []byte) (map[string]any, error)` *(new)* | func | `datevalues.RowMapTx` | Same shape (D-3) |
| `TestOwnedChildrenDeclared` *(new)* | test | `TestOwnedPlanShapes` | That test runs on test plans too (D-2) |

**Builds on.** `released` and `merge` in `facets.go`; `catalogmodel`'s owned edges; `effects`' entity map; S18-28's read-then-release.
**Deletes.** `ReleaseOwned`, `releaseOwned`; `lookupFileObject` (replaced by `files.LookupTx`); the `entity` and `rowMap` parameters of `ReleaseReplaced` and the `entity` and `rowMap` fields of the loop in `core/database/observations/update.go`; `insertFile`'s inline field map; the guide lines in STEP-7.
**Next adds.** S20-18 marks the derived File's change in `releaseFile` and counts these changes. A new owned value table is one `ownedRowMaps` entry, which `TestOwnedChildrenDeclared` demands.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A `date_value`, `name_value`, `depiction_value` or `file` delete change in a delete revision | `effects.Resolve`, `audit.Record` | Their paths start with `inbound("observations", …)` or `inbound("artifacts", "file_id")`, which find no row once the owner is gone, so the change adds no scope, read or handle; the owner's own change carries those. All four entities are audited effects, so `Record` accepts them |
| A `file delete` change in an Observation update (AC-1.8) | same | Same as above; the Observation's update change carries its graph |
| A metadata layout create from `Set` | `effects` layout entry (`metadataEffects`) | The shape `insertLayoutTx` and `DismissSuggestion` already record |

### Scale

At the map's Scale: an Observation delete records at most four more changes (date, name, depiction, its image File), each after one primary-key read. A Source delete is refused while it holds an Artifact, so it adds one date change. An Artifact delete adds at most one File change; its thumbnails record nothing. A bridge Subject's delete adds at most four per connection Observation, and a bridge holds a few. No list or loop grows with the project.

### Edges

- **Assumptions.** The release walks a tree (`checkOwnedPlan` refuses a cycle); every owned child has a PK or is `files`. `TestOwnedChildrenDeclared` adds: every child table reached by an owned edge has a row map and an `effects` entity.
- **Neighbors.** A File held by a second Artifact or by a depiction is kept and records nothing (AC-1.6, AC-1.9); a File released as a derivative records nothing (AC-1.7); a File released as an owned child records its delete (AC-1.5, AC-1.3).
- **Removed inputs.** A child row already gone records nothing (D-5), T-1's row "a dangling child".
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — the walk follows the catalog's own foreign keys.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/files` | `LookupTx`, `RowMap`, `RowMapTx` *(new)*. `RowMap` holds `id` (UUID string), `checksum_sha256`, `byte_size`, and `original_filename` and `media_type` when not empty, as `insertFile` does today |
| `core/ingest` | `insertFile` returns `rowchange.Created("file", row.ID, files.RowMap(row))` |
| `core/database/effects` | `EntityOf` *(new)* |
| `core/database/datevalues`, `namevalues`, `depictionvalues` | `RowMapTx` shape (D-3); doc comments name the declaration in `deleteimpact` |
| `core/database/deleteimpact` | `ownedRowMaps` *(new)*. `releaseSnapItem(tx, p, item) (released, error)`, `releaseFile(tx, p, id) (released, error)`, `releaseOwnedSnap` and `releaseSnapshot` return `released`; `releaseReplaced` returns `released`. `ReleaseSnapshot` and `ReleaseReplaced` per D-7, each scheduling `files.PurgeAfterCommit` on `r.Objects` as today |
| `core/database/observations`, `sources`, `artifacts` | Delete callers per D-8; `update.go`'s loop holds `column, prevID, newID` |
| `core/database/sourcemetadata` | `Set` per D-9 |

```go
// register.go
var ownedRowMaps = map[string]func(*sql.Tx, []byte) (map[string]any, error){
	"date_values":      datevalues.RowMapTx,
	"name_values":      namevalues.RowMapTx,
	"depiction_values": depictionvalues.RowMapTx,
	"files":            files.RowMapTx,
}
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
Files: `core/database/files/files.go`, `core/database/files/files_test.go`, `core/ingest/file.go`.
Do: add `LookupTx`, `RowMap`, `RowMapTx`; `insertFile` uses `RowMap`.
Check: `scripts/test.sh go ./core/database/files ./core/ingest` passes, T-6 included.

**STEP-2 — `effects` names a table's entity**
Files: `core/database/effects/resolve.go` (beside `Unaudited`), its test file. Skill: `add-audit-scope`.
Do: add `EntityOf`.
Check: `scripts/test.sh go ./core/database/effects` passes, T-7 included.

**STEP-3 — The owned release returns a change for each row and File**
Files: `core/database/deleteimpact/register.go`, `release.go`, `facets.go` (`eraseObservation` only), `pragma_test.go`, `release_audit_test.go`, `purge_test.go`, `release_test.go`, `impact_test.go`; the three `RowMapTx`; `core/database/observations/update.go`, `core/database/observations/write.go`, `core/database/sources/sources.go`, `core/database/artifacts/artifacts.go`. Skill: `add-catalog-delete`.
Do: D-1 to D-8. The callers of `ReleaseSnapshot` keep the changes but drop them for now (`_`), so the tree builds; STEP-4 passes them on. `ReleaseReplaced`'s callers append every change it returns.
Check: `scripts/test.sh go ./core/database/deleteimpact ./core/database/observations ./core/database/sources` passes, T-1 and T-2 included.

**STEP-4 — The deletes pass the changes on**
Files: `core/database/observations/write.go`, `core/database/sources/sources.go`, `core/database/artifacts/artifacts.go`, `core/database/deleteimpact/facets.go`, and the tests in §8.
Do: D-8 in each `Delete`; `eraseObservation` merges the `released`.
Check: `scripts/test.sh go ./core/database/...` passes, T-3 to T-5 included.

**STEP-5 — `ReleaseOwned` goes**
Files: `core/database/deleteimpact/release.go`.
Do: delete `ReleaseOwned` and `releaseOwned`.
Check: `rg -n "ReleaseOwned|releaseOwned" core api` finds nothing; `go build ./...` passes.

**STEP-6 — The first metadata value records its layout row**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `sourcemetadata_test.go`; any test that counts `Set`'s changes.
Do: D-9.
Check: `scripts/test.sh go ./core/database/... ./api/...` passes, T-8 included.

**STEP-7 — The guides say what the code does**
Files: `.agents/skills/add-catalog-delete/SKILL.md` lines 53, 84, 90, 106; `docs/catalog-deletes.md` lines 10 and 100; `.cursor/rules/catalog-deletes.mdc:11`; `.agents/skills/add-depiction-value/SKILL.md:39`; `add-date-value/SKILL.md:66`; `add-name-value/SKILL.md:65`; `.cursor/rules/date-values.mdc:11`; `.cursor/rules/name-values.mdc:11`.
Do: `ReleaseSnapshot` returns the changes the delete records, after the parent's change; `ReleaseReplaced(tx, column, prevID, newID)` returns every change; a new owned table adds one `ownedRowMaps` entry; drop every `ReleaseOwned` sentence; the value guides say the release returns the audited delete from the declaration.
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-8 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/deleteimpact/pragma_test.go` `TestOwnedChildrenDeclared` *(new)* | Every `To` of an owned edge in `productionPlan()` has an `ownedRowMaps` entry and `effects.EntityOf` ok; `files` included | D-1, D-2 |
| T-2 | Go | `core/database/deleteimpact/release_audit_test.go` `TestReleaseReplacedAudits` (rewritten to the new signature) | Malformed, empty and equal prev ids → no change, no release; a cleared Source date → one `date_value delete` with `start_year` 1880; `artifacts.file_id` cleared → one `file delete`; a dangling child id → no change, no error | D-5, D-7 |
| T-3 | Go | `core/database/observations/observations_test.go` `TestValueRowDeleteIsAudited` *(new)*, table-driven | Rows AC-1.1, 1.2, 1.3, 1.8, 1.9, 1.10 → the listed `entity/action` sequence (`changeKinds`); AC-1.1's row also reads one `audit_changes` delete for the date's id after `writes.RunChanges` | AC-1.1, AC-1.2, AC-1.3, AC-1.8, AC-1.9, AC-1.10, D-8 |
| T-4 | Go | `core/database/sources/sources_test.go` `TestSourceDelete` (new row) | AC-1.4 → `source delete`, `date_value delete` | AC-1.4 |
| T-5 | Go | `core/database/artifacts/artifacts_test.go` `TestArtifactDeleteAuditsFile` *(new)*, table-driven | AC-1.5 (fields as `files.RowMap`), AC-1.6, AC-1.7 | AC-1.5, AC-1.6, AC-1.7, D-6 |
| T-6 | Go | `core/database/files/files_test.go` `TestRowMap` *(new)* | A File with and without name and type → the four or five fields; `RowMapTx` on a missing id → `sql.ErrNoRows` | AC-1.5, D-1 |
| T-7 | Go | `core/database/effects` `TestEntityOf` *(new)* | `date_values` → `date_value`, ok; `files` → `file`; `nope` → "", false | D-1 |
| T-8 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestSetRecordsLayoutRow` *(new)*, table-driven | AC-2.1–2.4 | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-9 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: tests that count a delete's or `Set`'s changes (`sources_test.go` `TestSourceDateMarks`, `effects` tests that read `Set`'s change slice by index) and `TestSnapshotOwnedThenRelease`. Update a count only where the new change is the one this plan adds.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/catalog-deletes.md rules 2 and step 6 (STEP-7)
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
| A test elsewhere asserts the exact change list of a delete or of `Set` | §8 names the likely ones; a count changes only by the rows this plan adds |
| An `effects` path errors on a value or File delete whose owner is gone | Reach: the paths find no row and return none; T-3 and T-5 run through `writes.RunChanges` |

**Stop and report if:**

- `effects.Resolve` or `audit.Record` returns an error for one of the new delete changes in T-3 or T-5.
- A depiction redraw on the same image File (AC-1.9) releases the File.
- A test outside §8 needs a change other than counting a change this plan adds.
- `go-verify` fails on a test this plan does not touch.
- An owned edge in `catalogmodel` leads to a table other than the four in D-1.

## 12. Open questions

None.

## 13. PR

**Title:** S20-04 — A delete records every row it removes
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-04-delete-records-every-row.md`.
