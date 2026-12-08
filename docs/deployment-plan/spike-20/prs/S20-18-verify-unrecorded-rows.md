# S20-18 — Verify mode fails on an unrecorded row

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a test-mode check and an unrecorded change; the app records and shows what it does today)
**Board:** —
**Depends on:** S20-04 (landed [#1217](https://github.com/Jake-Robins-Studios/provenencia/pull/1217))
**Blocks:** —
**Branch:** `s20-18-verify-unrecorded-rows`
**Version bump:** patch — a behavior-preserving rework of a shipped feature: the engine passes a derived File's change along unrecorded ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-catalog-delete`](../../../../.agents/skills/add-catalog-delete/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/catalog-deletes.mdc`
**Context:** [audit M8](../app-audit.md#m8--a-delete-does-not-record-the-child-rows-it-removes) (its gate); the map's [S20-18 scope entry](../deployment-plan.md#s20-18--verify-mode-fails-on-an-unrecorded-row); working rule "(Batch 2) The audit gate is verify mode, and it counts rows"; [`audit-revision-history.md`](../../../audit-revision-history.md) §3.2; S20-04's plan and its Landed note
**Planned:** 2026-12-08 against `main` @ `77ea978`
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

S20-04 made every delete record the rows it removes. This PR keeps that true: in verify mode (`PROVENENCIA_GRAPH_VERIFY=1`, which the gate's `go-verify` leg and CI set), SQLite's update hook counts the rows each write adds to and removes from every audited table. The write fails, and rolls back, when those counts differ from the create and delete changes it returns. A derived File (a thumbnail) stays unrecorded, as it is today, but the code that writes or deletes one now returns its change marked unaudited, so the check counts it and the audit and `effects.Resolve` skip it.

**Why now.** Audit M8's gate, split from S20-04 by the map (2026-12-07); S20-04 has landed.

**What stays.** What the audit log records, for every write; what a write's effects name; production (the hook is registered only in verify mode); updates are not compared (working rule).

**What the check finds today.** A prototype of this check, run over `./api/... ./core/...` at the planning base, failed 203 writes: every one is a derived File's create in `derivatives.Commit` or its delete in `releaseFile`, or a test closure that returns a made-up change or drops the one it was given. §4 lists each. No production write records a wrong count. Run time: 4m50s without the hook, 5m16s with it (Linux container, `-count=1`, warm build cache).

## 2. User stories

**US-1.** As a contributor, when a write I add or change removes or adds an audited row and does not return its change, `go-verify` fails on that write, so that the audit log cannot silently miss a row again.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Verify mode; a write inserts one `files` row and returns its `file` create | The write commits |
| AC-1.2 | Verify mode; a write inserts one `files` row and returns a `file_derivative`-only list (no `file` change) | `RunChanges` returns an error that `errors.Is(err, writes.ErrUnrecordedRow)`, its message names `files`, 1 added and 0 created; the row is not in the catalog |
| AC-1.3 | Verify mode; a write deletes one `date_values` row and returns no change for it | `ErrUnrecordedRow` naming `date_values`, 1 removed, 0 deleted; the row is still there |
| AC-1.4 | Verify mode; a write returns a `file` create and inserts no row | `ErrUnrecordedRow` naming `files`, 0 added, 1 created |
| AC-1.5 | Verify mode; a write inserts a `files` row and deletes it again, and returns only a `subject_position` change | The write commits (a row added and removed in one write counts for neither) |
| AC-1.6 | Verify mode; a write updates a `files` row's `original_filename` and returns no change | The write commits (updates are not compared) |
| AC-1.7 | Verify mode; a write's closure inserts an unrecorded `files` row and returns no change at all | `ErrUnrecordedRow`; nothing commits |
| AC-1.8 | Verify mode off; the write of AC-1.2 | The write commits, as today |
| AC-1.9 | The slice Check: S20-04's `released` changes of `releaseSnapItem` dropped (STEP-7's mutation); delete an Observation with a date in verify mode | `ErrUnrecordedRow` naming `date_values` |

**US-2.** As a researcher, a thumbnail made or removed leaves history as it is today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A raster Artifact's thumbnail is made (`derivatives.Commit`), in verify mode | It commits with no revision; the Source search documents are reprojected as today |
| AC-2.2 | An Artifact whose File has a thumbnail is deleted, in verify mode | One `file delete` is recorded, for the Artifact's File; the thumbnail's File row and both objects are gone; the write commits |
| AC-2.3 | A list holding a marked `file` change beside an audited change | `effects.WithoutUnaudited` drops the marked change; `effects.Resolve` resolves nothing for it; `audit.Record` refuses it |

## 3. Scope

| In | Covered by |
| --- | --- |
| The update hook and its per-connection counts, registered in verify mode (D-1, D-2) | STEP-1, T-1 |
| The comparison in `writes.RunChanges` and `ErrUnrecordedRow` (D-3 to D-6) | STEP-2, T-1, AC-1.1–1.8 |
| `rowchange.Change.Unaudited`, read by `WithoutUnaudited`, `Resolve` and `validateChange` (D-7, D-8) | STEP-3, T-2, AC-2.3 |
| `derivatives.Commit` and `releaseFile` return the derived File's change marked (D-9) | STEP-4, T-3, AC-2.1, AC-2.2 |
| The seven test sites the check fails (§4 Tests row) | STEP-5 |
| The whole `go-verify` run passes; the slice Check's mutation fails it | STEP-6, STEP-7, AC-1.9 |
| The guides and documents that name verify mode or the derived File | STEP-8 |

| Out | Home |
| --- | --- |
| Comparing updates, or matching a row by its id (the pre-update hook) | not planned (working rule "The audit gate is verify mode, and it counts rows") |
| Recording a derived File in the audit log | not planned (working rule: a derived File is unaudited) |
| Writes outside `writes.RunChanges` (migrations, `database.Create`, test setup on `c.DB()`) | not planned: they record no revision by design |
| Rows written after the closure returns (audit, the auto-reconciler, the search index) | not planned: every table they write is in the skip bucket (§6 Edges) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Driver | `core/database/driver.go` `setUpConn` (`:25`) | Registers `uuid7` on each connection; no hook |
| Verify switch | `core/database/graphcache/verify.go` `VerifyMode`, `ErrVerify` | `ErrVerify` names a cache mismatch after COMMIT; nothing counts rows |
| Write | `core/writes/run.go` `RunChanges` (`:44`, closure at `:52`) | Takes the closure's changes on trust |
| Unaudited | `core/database/effects/resolve.go` `WithoutUnaudited` (`:31`), `Resolve` (`:58`); `effects.Unaudited`, `effects.EntityOf` (`registry.go`) | Unaudited is a property of a table's entry; no change can be unaudited on its own |
| Audit | `core/database/audit/audit.go` `validateChange` (`:124`) | Refuses an entity whose entry is `Unaudited` |
| Change | `core/database/rowchange/change.go` `Change` | `EntityType`, `EntityID`, `Action`, `Fields` |
| Derived File create | `core/derivatives/ensure.go` `Commit` (`:225`, closure at `:245`) | Drops `InsertTx`'s `file` change (comment at `:246`) |
| Derived File delete | `core/database/deleteimpact/release.go` `releaseFile` (`:303`) | Its recursion keeps derived Files' objects and drops their changes (comment at `:301`) |
| Tests the check fails | `core/writes/run_test.go` `oneChange` (`:643`, ten callers in the file) | Returns a `property_term` create for a row it never writes |
| | `core/writes/run_test.go` `TestRunUnauditedOnlyCommits` (`:125`) | Inserts two `files` rows inside the write and returns only the link's change |
| | `core/database/deleteimpact/purge_test.go` `TestReleaseSchedulesPurge` (`:28`), cases "ReleaseReplaced after the commit" and "ReleaseOwner" | `release` drops the changes `ReleaseReplaced` and `ReleaseOwner` return; the closure returns a `subject_position` change instead |
| | `core/database/deleteimpact/release_test.go` `TestCountFilePointersIfUnused` (`:105`) | Asserts `releaseFile` returns `file delete` only |
| | `core/database/artifacts/artifacts_test.go` `TestArtifactDeleteAuditsFile` case "AC-1.7 a thumbnail goes unrecorded" (`:1533`) | Asserts the delete's returned changes are `artifact delete`, `file delete` |
| Tests that cover the derived File | `core/derivatives/thumbnail_test.go` `TestEnsureThumbnailCommitsWithoutRevisionAndRefreshesSearch` (`:565`) | Holds AC-2.1's no revision and its search reprojection |
| Docs | `core/writes/README.md:7`; `core/database/effects/README.md:5`; `core/database/rowchange/README.md`; `.cursor/rules/go-tests.mdc:11`; `docs/catalog-caches.md:7`; `scripts/test.sh` header (`go-verify`); `docs/audit-revision-history.md` §3.2; `add-audit-scope` | Say verify mode compares caches only, and that the derived `files` row "stays off the list" |

**Precedent.** `graphcache.Verify` (`core/database/graphcache/commit.go:186`, `verify.go`) is the verify-mode check that already fails a write: copy its shape (on only under `VerifyMode`, an error sentinel the write returns, tests that `t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")` before they open a catalog, as `core/database/namealiases/verify_test.go`). Do not copy its timing: that check runs after COMMIT; this one runs before it. `setUpConn`'s `uuid7` registration is the shape for a per-connection SQL function.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `setUpConn` registers, only when `graphcache.VerifyMode()`, an update hook and the SQL function `provenencia_row_counts()` over one counter held by that connection (`registerRowCounts`, in Codebase fit) | Working rule; the catalog has one connection (`SetMaxOpenConns(1)`), and a function reaches its own connection's counter through the write's transaction | A package-level counter — not tied to a connection; the pre-update hook — working rule |
| D-2 | The counter keeps, per table, the rowids added in this window and a count of rows removed; a delete of a rowid in the added set removes it from the set and counts nothing. Updates are ignored. `provenencia_row_counts()` returns the counts as JSON text and empties the counter | "A row added and removed in one write counts for neither" | Two plain counters — would count AC-1.5 |
| D-3 | `RunChanges` empties the counter right after `BeginWrite` (`tx.TakeRowCounts()`, result dropped) and compares right after the closure returns without error, before the empty-list return, `Resolve` and `audit.Record` | Counts only the closure's rows; a closure that writes and returns nothing fails too (AC-1.7) | Comparing after the audit — counts derived tables' work |
| D-4 | A table is compared when `effects.EntityOf(table)` finds an entity and `effects.Unaudited(entity)` is false. Its recorded counts are the closure's `create` and `delete` changes of that entity, marked or not. Both sides are compared for every such table either side names | Working rule: the exemptions are `Unaudited` entries and marked changes, with no list beside them | A list of tables to skip |
| D-5 | A mismatch returns `fmt.Errorf("%w: %s", ErrUnrecordedRow, …)`, one clause per table in table order: `files: 1 added, 0 removed; recorded 0 created, 0 deleted`. The deferred rollback undoes the write | Before COMMIT, so nothing unrecorded lands even in a test | Wrapping `graphcache.ErrVerify` — that names a cache after COMMIT |
| D-6 | Off verify mode `RunChanges` neither calls `provenencia_row_counts()` nor compares, and no hook is registered | Production pays nothing | — |
| D-7 | `rowchange.Change` gains `Unaudited bool`, with `rowchange.Unaudited(ch Change) Change` returning a copy with it set. A producer marks a change only for a row the working rule names unaudited: a derived File | One field, read where the entity's `Unaudited` is read | A second change list — every caller would carry two |
| D-8 | `WithoutUnaudited` drops a marked change; `Resolve` skips it before its entity lookup; `validateChange` refuses it (`ErrInvalid`), as it refuses an `Unaudited` entity | The audit and the effects behave as when the change was dropped | Resolving it — would reproject the Sources of a thumbnail's File, which the link's change already names |
| D-9 | `derivatives.Commit` appends `InsertTx`'s changes marked, ahead of the link's change. `releaseFile`'s recursion appends each derived File's changes marked | The code that writes a derived File says so (working rule) | Marking inside `InsertTx` — it also writes audited Files |
| D-10 | Each test the check fails is fixed by making its closure return the changes of the rows it writes, never by turning verify mode off (STEP-5's list) | The check is the point; a test that lies to it hides the next miss | `t.Setenv(…, "0")` in those tests |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/rowcounts.go` *(new)*: `rowCounter`, `registerRowCounts(conn)` | file, type, func | `setUpConn`'s `uuid7` | Extends `setUpConn`, which calls it (D-1) |
| `database.RowCount{Added, Removed int}` *(new)* | type | — | Searched `RowCount`, `update hook`, `RegisterUpdateHook`: none |
| `(*database.Tx).TakeRowCounts() (map[string]RowCount, error)` *(new)* | method | `(*Tx).DeferForeignKeys` | Same shape: one statement on the write's transaction |
| `core/writes/rowcounts.go` *(new)*: `checkRowCounts(tx *database.Tx, changes []rowchange.Change) error` | file, func | `graphcache.Verify` | Runs before COMMIT, over the closure's changes, which `Verify` never sees |
| `writes.ErrUnrecordedRow` *(new)* | var | `graphcache.ErrVerify` | D-5 |
| `rowchange.Change.Unaudited`, `rowchange.Unaudited` *(new)* | field, func | `effects.Unaudited(entity)` | That is per table; this is one row of an audited table (D-7) |

**Builds on.** `effects`' registry (`EntityOf`, `Unaudited`) as the one list of audited tables; `graphcache.VerifyMode`; `setUpConn`'s per-connection registration; S20-04's `released` changes.
**Deletes.** The comments at `ensure.go:246` and `release.go:301` that say the change is dropped; the "derived `files` row stays off the list" sentence of `core/writes/README.md:7`; `oneChange` in `run_test.go` (replaced, STEP-5).
**Next adds.** A new audited table is checked with no line here: its `effects` entry is enough. A new derived row of an audited table returns its change through `rowchange.Unaudited`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A marked change in a write's list | `WithoutUnaudited`, `Resolve`, `audit.Record`, `deleteimpact`'s callers that pass `released.Changes` on | Dropped, skipped, refused (D-8); every caller passes the list to `RunChanges` unchanged |
| A write that fails the check in verify mode | `RunChanges`' deferred rollback | Returns before COMMIT; `AfterCommit` work does not run; listeners get no notice |

### Scale

At the map's Scale: the hook adds one Go call per row a write adds or removes, and one map entry per row added; the comparison is one pass over the closure's changes. The largest write in the suite, a Source copy or a Promote of a 60-household census, adds a few thousand rows. Verify mode only. The whole `go-verify` run went from 4m50s to 5m16s in the prototype; STEP-6 records the figure on the implementer's machine beside today's.

### Edges

- **Assumptions.** The hook reports every row a write adds or removes in a rowid table, including `ON DELETE CASCADE` children (it reported `evidence_graph_artifacts` in the prototype). It is not called for a `WITHOUT ROWID` table (`catalog_search_inputs`, skip bucket), for a row an `INSERT OR REPLACE` displaces (no audited table uses `OR REPLACE`; `rg "OR REPLACE" core` finds none), or for a `DELETE` with no `WHERE` (only `auto_reconciler_*` and `catalog_search_*`, all skip bucket). A connection opened before a test sets verify mode has no function: `TakeRowCounts` returns SQLite's "no such function" error (Stop conditions).
- **Neighbors.** An insert-then-delete of one row in one write counts for neither (AC-1.5); a delete then an insert that reuses its rowid counts one of each. An update, an `ON CONFLICT DO UPDATE`, or an `INSERT OR IGNORE` that inserts nothing counts nothing (AC-1.6). A reused File (`InsertTx`'s `ingested_as` update) adds no row and records no create.
- **Removed inputs.** A derived File's change, marked, is counted and recorded nowhere (AC-2.1, AC-2.2).
- **Real data.** The registry decides which tables are compared: every non-skip table whose entry is not `Unaudited`. The prototype compared all of them over the whole suite; its findings are §1's.
- **Untrusted size.** None — the counts come from the write itself.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database` | `rowcounts.go` (D-1, D-2); `setUpConn` calls `registerRowCounts` when `graphcache.VerifyMode()` |
| `core/writes` | `rowcounts.go`; `RunChanges` per D-3 to D-6 |
| `core/database/rowchange` | D-7 |
| `core/database/effects` | D-8 in `WithoutUnaudited` and `Resolve` |
| `core/database/audit` | D-8 in `validateChange` |
| `core/derivatives`, `core/database/deleteimpact` | D-9 |

```go
// core/database
type RowCount struct{ Added, Removed int }
func (t *Tx) TakeRowCounts() (map[string]RowCount, error)

// core/writes
var ErrUnrecordedRow = errors.New("writes: a write added or removed an audited row it did not record")

// core/database/rowchange
func Unaudited(ch Change) Change
```

### FFI

None — no wire change.

### macOS

None — no client change.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — Count rows on the connection**
Files: `core/database/rowcounts.go` *(new)*, `core/database/driver.go`.
Do: D-1, D-2; `TakeRowCounts` runs `SELECT provenencia_row_counts()` on the transaction and decodes it.
Check: `go build ./core/...`; `scripts/test.sh go ./core/database` passes.

**STEP-2 — Compare in `RunChanges`**
Files: `core/writes/rowcounts.go` *(new)*, `core/writes/run.go`, `core/writes/run_test.go`.
Do: D-3 to D-6; T-1.
Check: `scripts/test.sh go ./core/writes -run TestRunCountsRows` passes.

**STEP-3 — The unaudited mark**
Files: `core/database/rowchange/change.go`, `core/database/effects/resolve.go`, `core/database/audit/audit.go`, their tests. Skill: `add-audit-scope`.
Do: D-7, D-8; T-2.
Check: `scripts/test.sh go ./core/database/rowchange ./core/database/effects ./core/database/audit` passes.

**STEP-4 — Derived Files return their change marked**
Files: `core/derivatives/ensure.go`, `core/database/deleteimpact/release.go`. Skill: `add-catalog-delete`.
Do: D-9; rewrite the two comments to say the change is returned marked.
Check: `scripts/test.sh go --verify ./core/derivatives ./api/ffi/handlers ./core/database/sources ./core/database/sourcecopy` passes.

**STEP-5 — Tests return what they write**
Files: `core/writes/run_test.go`, `core/database/deleteimpact/purge_test.go`, `core/database/deleteimpact/release_test.go`, `core/database/artifacts/artifacts_test.go`.
Do:
- `oneChange(t)` becomes `oneWrite(t, tx)`: it upserts a source type with `sourcetypes.UpsertTx(tx, sourcetypes.Type{Key: "t-" + database.UUIDString(mustID(t)), Origin: vocabkey.OriginProvenencia, Label: "Book"}, nil)` and returns its changes; each caller passes its `tx`.
- `TestRunUnauditedOnlyCommits` inserts the two `files` rows on `dbtest.MustDB(t, c)` before the write; the write inserts only the link.
- In `TestReleaseSchedulesPurge`, `release` returns the `[]rowchange.Change` the release returned and the closure returns them after `commitChange`; the "ReleaseOwner" case passes `rowchange.Deleted("artifact", artID, map[string]any{"id": database.UUIDString(artID), "source_id": database.UUIDString(src.ID)})`.
- `TestCountFilePointersIfUnused` and the "AC-1.7 a thumbnail goes unrecorded" case expect the derived File's `file delete` after the File's own, with `Unaudited` set on it only (T-3).
Check: `scripts/test.sh go --verify ./core/writes ./core/database/deleteimpact ./core/database/artifacts` passes.

**STEP-6 — The whole verify run**
Files: none.
Do: run `scripts/test.sh go --verify -count=1` with `time`, then the same on `main` at the planning base.
Check: it passes; both wall times go in the PR body. A failure not in §4 is a Stop condition.

**STEP-7 — The slice Check's mutation**
Files: `core/database/deleteimpact/release.go` (temporary, not committed).
Do: in `releaseSnapItem`, build `out` as `released{}` in place of `released{Changes: []rowchange.Change{rowchange.Deleted(…)}}`, so the row is deleted and not recorded; run `scripts/test.sh go --verify ./core/database/observations -run TestValueRowDeleteIsAudited`; restore the file.
Check: the run fails with `ErrUnrecordedRow` naming `date_values` (AC-1.9); `git diff --quiet core/database/deleteimpact/release.go` after the restore.

**STEP-8 — Docs**
Files: `core/writes/README.md`, `core/database/effects/README.md`, `core/database/rowchange/README.md`, `.cursor/rules/go-tests.mdc:11`, `docs/catalog-caches.md:7`, `scripts/test.sh` header, `docs/audit-revision-history.md` §3.2, `.agents/skills/add-audit-scope/SKILL.md`, `completed.md`, `deployment-plan.md` (map row), this plan.
Do: say that verify mode also fails a write whose audited rows differ from its changes, before COMMIT; that a derived File's change is returned marked `Unaudited`; `add-audit-scope` gains a "Verify mode counts rows" paragraph saying a write returns a change for every row it adds or removes in an audited table, and how to mark a derived row. Per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Fail a verify-mode write that adds or removes an audited row it does not record.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/writes/run_test.go` `TestRunCountsRows` *(new)*, table-driven, verify mode set before `newCatalog` | Each row of AC-1.1 to AC-1.8: the closure, then the error (`errors.Is(err, writes.ErrUnrecordedRow)` and the table clause) or nil, and the `files` / `date_values` row count after | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, AC-1.8, D-2, D-3, D-4, D-5, D-6 |
| T-2 | Go | `core/database/effects/unaudited_change_test.go` *(new)* `TestMarkedChangeIsUnaudited` *(new)*; `core/database/audit/audit_test.go` `TestRecord` case "rejects a marked change" *(new)*, beside "rejects bad action" | A marked `file` create beside a `source` update → `WithoutUnaudited` keeps the `source` change only; `Resolve` of the marked change alone → empty `Set`; `audit.Record` of it → `ErrInvalid` | AC-2.3, D-8 |
| T-3 | Go | `release_test.go` `TestCountFilePointersIfUnused`; `artifacts_test.go` `TestArtifactDeleteAuditsFile` "AC-1.7 a thumbnail goes unrecorded"; `thumbnail_test.go` `TestEnsureThumbnailCommitsWithoutRevisionAndRefreshesSearch` run under `--verify` | Changes `file delete` (unmarked), `file delete` (marked); the revision holds one `file delete`; a thumbnail commit records no revision | AC-2.1, AC-2.2, D-9 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `go-verify` over `api/ffi/handlers` (136 thumbnail commits) and `core/database/sourcecopy`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: audit-revision-history.md §3.2, catalog-caches.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check, STEP-6's two run times, STEP-7's output
```

## 10. Manual check

Nothing a researcher sees changes, so nothing is checked in the app.

1. AC-1.9: the reviewer reads STEP-7's failing output in the PR body (`ErrUnrecordedRow` naming `date_values`) and may rerun STEP-7.
2. The reviewer reads STEP-6's two `go-verify` times in the PR body.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A write the prototype did not reach records a wrong count | `go-verify` runs every suite; a new failure stops the PR (below) |
| The hook slows `go-verify` | STEP-6 measures it beside today's run |

**Stop and report if:**

- `go-verify` fails on a write not listed in §4 that needs more than a missing change returned in a helper or a test (the map's limit for this PR): name the write and the counts.
- A production write's fix needs a change marked unaudited for a row that is not a derived File.
- `TakeRowCounts` fails with "no such function" in a suite: a test opened its catalog before setting verify mode.
- The hook reports an audited table's row that the write cannot see (a cascade from a table outside the closure).
- STEP-6's run is more than 25% slower than `main`'s on the same machine.

## 12. Open questions

None.

## 13. PR

**Title:** S20-18 — Verify mode fails on an unrecorded row
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; STEP-6's run times and STEP-7's output; deviations from the plan; `Plan: docs/deployment-plan/spike-20/prs/S20-18-verify-unrecorded-rows.md`.
