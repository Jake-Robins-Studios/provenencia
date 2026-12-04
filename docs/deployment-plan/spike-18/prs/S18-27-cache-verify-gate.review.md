# Review — S18-27 The cache verify run is a gate

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- Asked before review and answered (2026-12-04): a Verify mismatch is returned in verify mode (the Batch 5 rule's exception); W4 and W5 get a 250 ms ceiling; the gate runs verify mode in `check-pr.sh` and CI. Nothing else is open.

## Writer's own calls

- D-1: `RunChanges` returns `Result{}, err` on a Verify mismatch; `Run[T]`'s zero `T` with it is accepted.
- D-4: `loadVocab` becomes a projection of `g.Vocabulary()`; the label map stays a typed field. Dropping it would touch about ten `vocabulary(g)` callers, which is not this PR's job (Out, not planned).
- D-4: one owner hook, `SetSummaryChecks(display, labels)`, replaces `SetDisplayCheck`; the labels check is handed the vocabulary Verify just compared.
- D-7, D-8: the large fixture writes through an extended `evidencegraphstest.ScaleSeed` (`SubjectOf`, `ObsOf`, `Tx`, a statement cache), on `ScaleSeed.Source(1)`'s book type.
- D-9: witnesses and informants are a fixed one event in ten; the count is logged, not asserted.
- No `check-patterns.py` rule against turning verify off: `go-tests.mdc` carries the rule, and D-6's Stop condition catches a test that needs it.

## Round 1

### M-1 · blocker · The label map is a second load of the vocabulary, and the new check verifies that second load
`conclusionsummaries.loadVocab` runs its own selects on `properties`, `property_terms` and `subject_types`, every column of which `graphcache.Vocabulary` already holds.
**Answer:** Fixed. D-4: `loadVocab` projects `g.Vocabulary()` with no SQL; the labels check compares the stored map with that projection, after the vocabulary check (D-2). Dropping the field: not planned (Writer's own calls).

### M-2 · blocker · `bulkWriter` is a third bulk writer of the same seed rows
`evidencegraphstest.ScaleSeed` already writes Sources, graphs, Citations, Subjects and Observations in one transaction.
**Answer:** Fixed. `bulkWriter` is gone. Codebase fit adds `ScaleSeed.SubjectOf`, `ObsOf`, `Tx` and a per-query statement cache; `Subject` and `Obs` call them. `bulkCanon(tb, c, city, shape)` uses the seed (STEP-3, STEP-4); its four callers are named.

### M-3 · blocker · `doctable.Columns` is a second parser of the same table rows as `FirstColumn`
**Answer:** Fixed. One private `rows` parser; `FirstColumn` and `Columns` read through it (Codebase fit, STEP-7).

### M-4 · major · The rule that fixtures are valid under Verify is not written in the test rule
**Answer:** Fixed. STEP-10 adds four lines to `.cursor/rules/go-tests.mdc`; the DoD's domain-doc line names it. The optional `check-patterns.py` rule is declined (Writer's own calls).

### M-5 · minor · `SetLabelsCheck` is a third package-level Verify hook
**Answer:** Fixed. `SetSummaryChecks(display, labels)` replaces `SetDisplayCheck` (D-4, Codebase fit, Deletes, DoD sweep).

### M-6 · minor · `verifyTyped` leaves out the `displays` check
**Answer:** Fixed. The `displays` loop moves into `verifyTyped`, after labels (D-2, STEP-1).

### M-7 · minor · STEP-8 and the DoD re-add a map rule exception that is already there
**Answer:** Fixed. No Step writes the Batch 5 exception; the DoD says it was done in planning.

### M-8 · nit · T-8 pins the fixture's own arithmetic (800 participations)
**Answer:** Fixed. AC-3.2 and T-8 assert at least one `witness` and one `informant` and log the count.

### X-1 · major · STEP-3 hides a rewrite of a 350-line function behind three decisions
**Answer:** Fixed. STEP-3 extends `ScaleSeed`; STEP-4 rewrites `bulkCanon` and `bulkTree` on it; STEP-5 adds D-9. Go core has a table giving each value kind's Observation column, the city's Subject query, and the toponym's `value_text`. D-8 names the Source, Artifact and graph rows.

### X-2 · major · AC-3.3 and AC-3.4 are not checkable as written
**Answer:** Fixed. AC-3.3: more than 0 rows before the reindex and the same count after (T-7). AC-3.4: the logged key count goes in the PR body beside 86,392 (manual check 5).

### X-3 · major · D-1 leaves the return shape of `RunChanges` open
**Answer:** Fixed. D-1: `return Result{}, err`; `Run[T]`'s zero `T` is accepted.

### X-4 · major · STEP-2 is open-ended and its stop route does not fit
**Answer:** Fixed. Current state lists the four other raw `INSERT INTO evidence_graphs` sites and says a drop is needed only when the index is loaded before them. D-6: `TestActivity` seeds each commit's audit rows with `seedActivity`. §11 adds a Stop for a failure that is neither fixture nor production.

### X-5 · minor · STEP-2 and STEP-4 checks cannot be run here; STEP-3's check has no pass condition beyond "passes"
**Answer:** Fixed. T-8's `Verify` case moves into STEP-4, so the fixture step checks that Verify passes. The run times are measured (§4) and stay.

### X-6 · minor · STEP-7 and AC-4.3 do not map benchmark output to doc cells
**Answer:** Fixed. STEP-9 changes only cells whose figure is a `BenchmarkCacheSizes` metric of that run; other benchmarks' figures and dated history stay.

### X-7 · minor · The doc-test helper and formatting are underspecified
**Answer:** Fixed. `Columns` trims cells and fails on a missing header or a short row (Codebase fit); T-5 formats `Cap` with commas in the test and gives `none` for a whole entry.

### X-8 · nit · D-9 numbering and the `check-pr.sh` header
**Answer:** Fixed. Scale says 800 holds at 6,000 city and 2,000 town events; STEP-8 widens the `--help` `sed` range.

## Round 2

Both reviewers confirmed every round-1 answer is in the plan. No new blocker.

### M-9 · minor · The labels check can load the vocabulary during `Verify`
**Answer:** Fixed. D-4: a pure `labelsOf(v)`; `verifyTyped` hands the check the vocabulary it just compared, so the check reads nothing.

### M-10 · minor · `ScaleSeed.Commit` leaves the D-6 cache drop to each caller
**Answer:** Fixed. STEP-3: `Commit` drops the graph; the callers' drops go (Deletes).

### M-11 · minor · The `core/writes` row is in the column table
**Answer:** Fixed. Moved back into the package table.

### M-12 · nit · Leftover hedges and stale references after M-5
**Answer:** Fixed. Deletes names `scanVocab` outright; Builds on and Precedent no longer name `SetDisplayCheck`.

### X-9 · major · "No test outside `graphcache` turns verify off" is false today
`promotealign` `TestVerifyLeavesEntriesAlone` runs with verify `"1"` and `"0"` on purpose.
**Answer:** Fixed. D-6, the STEP-10 rule line and the Stop condition exempt a test that compares verify on with off.

### X-10 · major · D-7 names the Observation columns but not the rows besides them
**Answer:** Fixed. D-7: per handle, the entity row, the Subject (same type id), the claim's columns, then its Observations; every vocabulary id, the two role terms included, is read before `NewScaleSeed`.

### X-11 · minor · D-4 leaves the origin filter open
**Answer:** Fixed. D-4: properties and types of origin `provenencia`, every term.

### X-12 · minor · `RecomputeReported`'s argument and the tx type are implicit
**Answer:** Fixed. D-7: `RecomputeReported(seed.Tx(), ids)` over every bulk handle id; its returned deps are ignored.
