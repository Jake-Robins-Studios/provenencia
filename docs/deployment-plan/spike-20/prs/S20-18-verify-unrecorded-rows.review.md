# S20-18 — review log

Plan: [`S20-18-verify-unrecorded-rows.md`](S20-18-verify-unrecorded-rows.md). Lint: `scripts/check-plan-docs.py` clean before round 1 (the map-link warning is cleared when the map row links the plan).

## Round 1 (2026-12-08)

Maintainability: **Fits with changes**. Executability: **Ready with changes**.

### M-1 · blocker · "Is this change recorded?" decided in two packages
`WithoutUnaudited` and `audit.validateChange` each decide it, and the plan added the mark to both and a third copy in `checkRowCounts`.
**Answer:** Fixed. D-8: `effects.Recorded(ch)` is the one rule; `WithoutUnaudited` and `validateChange` read it; `effects.Unaudited` goes. D-4 and Codebase fit: `effects.AuditedTable(entity)` (which also answers X-2) is what `checkRowCounts` reads. `Resolve` keeps its own skip of marked changes, because it still resolves `Unaudited` entries for their search documents.

### M-2 · major · `add-catalog-delete` would teach the old derived-File rule
**Answer:** Fixed. STEP-8 rewrites `add-catalog-delete/SKILL.md:90` and links `add-audit-scope`'s new paragraph.

### M-3 · major · `VerifyMode`'s and `RunChanges`' comments go stale
**Answer:** Fixed. STEP-8's first bullet rewrites both. The DoD sweep names `graphcache.VerifyMode`.

### M-4 · minor · Whether rows are counted is decided twice
**Answer:** Fixed. D-1, D-2, D-3, D-6: `Catalog.countsRows` is set at `Create` and `Open`. `BeginWrite` empties the counter, `TakeRowCounts` returns `on`, and `RunChanges` never reads the environment. The "no such function" stop condition became "a suite sets verify mode after it opens its catalog".

### M-5 · minor · Codebase fit omits `CountSelects`
**Answer:** Fixed. There is a Codebase fit row saying why its `conn.Raw` route cannot be used inside a write.

### M-6 · nit · T-2 in a new file
**Answer:** Fixed. T-2 lives in `derivative_search_test.go` beside `TestDerivativeSearch`.

### X-1 · blocker · STEP-7's mutation leaves `fields` unused
**Answer:** Fixed. STEP-7 gives the exact replacement with `_ = fields`, and restores with `git checkout`.

### X-2 · blocker · No entity→table export
**Answer:** Fixed by `effects.AuditedTable` (M-1). An unknown entity in a change returns its error (D-4).

### X-3 · major · STEP-4's check cannot pass before STEP-5
**Answer:** Fixed. The `release_test.go` and `artifacts_test.go` edits move into STEP-4. STEP-4's check names the one test that waits for STEP-5, and STEP-3's check says the other `core/writes` tests fail under `--verify` until STEP-5.

### X-4 · major · `oneWrite` leaves choices open
**Answer:** Fixed. §4 lists the twelve callers, each inside a closure with `tx`. STEP-5 gives the key expression, says the closure-error cases write a row that rolls back, and says an `Effects` assertion that differs is updated to the `source_type` create.

### X-5 · major · `TestReleaseSchedulesPurge` ambiguous
**Answer:** Fixed. STEP-5 gives the `release` signature and the closure's return expression for every case, and confirms that `releaseOwner` deletes the `artifacts` row (`release.go:96`).

### X-6 · major · T-1 setup
**Answer:** Fixed. AC-1.3 uses a `files` row instead of a `date_values` row. STEP-3 says how T-1 writes rows: a raw insert, a pre-existing row through `dbtest.MustDB`, and changes from `files.RowMap`.

### X-7 · minor · `ghostsFrom`
**Answer:** Fixed. D-8 says `Resolve` drops marked changes before `ghostsFrom`; AC-2.3 and T-2 check it.

### X-8 · minor · Gating implied
**Answer:** Fixed with M-4.

### X-9 · minor · Baseline checkout
**Answer:** Fixed. STEP-6 names the `git worktree` commands.

### X-10 · minor · Counts and Docs rows
**Answer:** Fixed. There are six sites. The Docs row points at STEP-8, which now says per file what each sentence says.

### X-11 · nit
**Answer:** Fixed. T-3 reads the `Unaudited` field directly, and STEP-8 gives the full path of `completed.md`.

Cost: the plan grew from 4,129 to 4,682 words (13%). After the fixes it was trimmed of the Docs rows that repeated STEP-8, the Risks rows that repeated the Stop conditions, and parts of Scale and Edges.

## Round 2 (2026-12-08)

Maintainability: **Fits**. No new blocker. The answers to M-1, M-2 and M-4 to M-6 hold.

### M-3 (round 2) · major · `README.md:7` and `:37` still describe verify mode as the cache check only
**Answer:** Fixed. STEP-8's third bullet names both lines.

### M-7 · minor · An audited entry with no `Entity` would escape the check silently
`Effect.validate` (`core/database/effects/registry.go:726`) requires `Entity` only when `Deleted` is set.
**Answer:** Fixed. In D-4, `validate` refuses an audited entry with no `Entity`. Every audited entry has one today, so no entry changes.

Executability: **Ready with changes**. The answers to X-1 to X-6 hold.

### X-12 · blocker · `BeginWrite` cannot reach the counter
**Answer:** Fixed. D-1: when `countsRows` is set, `BeginWrite` runs `SELECT provenencia_row_counts()` on `c.db` before `Begin` and drops the result. `registerRowCounts`' signature is given. D-2 gives the JSON shape and says one function serves both the empty and the take.

### X-13 · major · Message format
**Answer:** Fixed. D-5 gives only mismatched tables, sorted by name, joined by ` | `, with a two-table example; T-1 asserts `errors.Is` and the clause.

### X-14 · major · The artifacts test
**Answer:** Fixed. STEP-4 gives the full kinds list, the indexes and the `Unaudited` value of each. T-3 no longer claims a revision check for that test; the derivatives test holds "no revision".

### X-15 · major · AC-1.2 and AC-1.8 closures
**Answer:** Fixed. The closures return a zero-id `subject_position` create, as `TestReleaseSchedulesPurge`'s `commitChange` does, so `Resolve` reads no link row.

### X-16 · minor · `TestCountFilePointersIfUnused` row
**Answer:** Fixed. The row is relabeled "Tests whose assertion D-9 changes", with `:20` and the raw `Begin`.

### X-17 · minor · STEP-7's restore
**Answer:** Fixed. STEP-7 starts "with STEP-4 committed".

### X-18 · minor · Version bump
**Answer:** Fixed. STEP-8 names the three files and 0.76.5.

### X-19 · minor · Citations
**Answer:** Fixed for `Verify` (`verify.go:57`, `commit.go:192`). Declined for `setUpConn :25` and `RunChanges :44`: `grep -n` shows those lines at the planning base.

### X-20 · minor · Other tests that assert a thumbnail delete's changes
**Answer:** Fixed. STEP-4 updates any such test the same way, and the first Stop condition names a test's hand-written change list as in scope.

## Verdict

**Planned.** No blocker is open after two rounds, and nothing goes to the user. The plan grew from 4,129 to 4,849 words (17%): what grew is the exact choices the dry run asked for, after the trim noted under round 1.
