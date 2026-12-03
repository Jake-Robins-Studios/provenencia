# Review — S18-18 A hard original never fails the page or a saved edit

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1: put the new thumbnail's search write on the effects registry (a `None` entry may declare Search) instead of moving the private lookup into the transaction. Recommended the registry. **Answered (user, 2026-12-03): registry path.** Now D-6.
- M-7: rename the effects flag `None`, which after D-6 means "not audited, may move search". Recommended renaming to `Unaudited` in this PR. **Answered (user, 2026-12-03): rename to `Unaudited`.** Now D-11 and STEP-1.

## Writer's own calls

- D-1: `run` and `runThen` split by type, so only `SetSourceCover` can fail from the pass.
- D-3: only a checksum mismatch is held; a permission or I/O error is retried on every load.
- D-4: the hold ends when the file's identity (same file, size, mtime) changes, with no signal from ingest.
- D-8: handler tests fail a stage through a package variable, since tests may run as root.
- D-9: the process-caches doc table lists package-level `sync.Map` vars, held by a test.
- D-12: an all-unaudited batch still returns `Result{}` (no revision, no effects to the client).
- The map's S18-18 scope entry now says the pass fails no call once the response is built (was "only a session or commit failure fails the call").

## Round 1

### M-1 · blocker · The search reprojection for a new thumbnail stays a hand-written copy of an effects-registry path
`reprojectSourcesForNewThumbnail` repeats the `files` Search path (`registry.go` `"files"`); `writes.RunChanges` already resolves and reprojects in the transaction. Let a `None` entry declare Search and have `RunChanges` reproject for a no-audit batch; delete the private lookup and `searchindex.SourceIDsForFile`.
**Answer:** To user → answered: registry path. Fixed — D-6, STEP-1, STEP-3, Deletes, T-7, T-8, AC-4.3.

### M-2 · major · `corruptHeld` opens and classifies the object a second time beside `readSourceObject`
Open once in `generate` before the slot, check the hold on that file's `FileInfo`, read the same file.
**Answer:** Fixed — D-5; `readSourceObject` takes the open file.

### M-3 · major · The new `## Process caches` table has no guard, which is how L7 happened
Add a test beside `TestCacheDocListsEveryEntry`.
**Answer:** Fixed — D-9, T-9, STEP-5.

### M-4 · minor · The `skipped` flag on `thumbnailFill` is read by nothing, and this PR makes it mean two things
**Answer:** Fixed — D-10 drops it; the refused-image glyph Out line notes it needs refusal apart from failure.

### M-5 · minor · Facts written twice across Decisions, Codebase fit and Go core
**Answer:** Fixed — Go core and Scope name Decision IDs; Codebase fit's reasons are one clause.

### M-6 · nit · `(*Job).Skip` only logs
**Answer:** Fixed — `LogSkip`.

### X-1 · blocker · `runThen` after a session failure: which error, and does `then` still run?
**Answer:** Fixed — D-1 and D-2: `thenRan` tells `then`'s error from a session error; `run` stops and logs a count; fills stay because each follows its own committed `derivatives.Commit`.

### X-2 · major · The log AC has no test, and the "first File" cannot be picked through `stageJob`
**Answer:** Fixed — T-3 fails the first call, delegates the rest to `(*derivatives.Job).Stage`, captures the log with `log.SetOutput`.

### X-3 · major · `corruptObjects` hold lifecycle edges are not decided
**Answer:** Fixed — D-4: `Store` overwrites and logs, a differing identity deletes, a failed `Stat` holds nothing; T-1 uses its own project; T-2 checks the entry is gone.

### X-4 · minor · Order and detail of `Commit`'s search write
**Answer:** Fixed by M-1: the closure no longer reprojects; `RunChanges` does, on `tx.Tx`, as for every write.

### X-5 · minor · Docs steps leave format choices
**Answer:** Fixed — STEP-5 names the columns and Owner paths; STEP-7 gives full paths, the data model line and the sweep list.

### X-6 · minor · Current state line numbers
**Answer:** Fixed — §4 Tests row. `thumbSource` is in `thumbnails_test.go` :259 (the finding's "defined elsewhere" was wrong).

### X-7 · nit · Checks the reviewer could not run
**Answer:** Logged.

## Round 2

### M-7 · blocker · D-6 changes what `None` means, and the plan says no rule bends and updates only one of the four places that teach it
`add-catalog-model`, `core/writes/README.md`, the `RunChanges` comment and `add-audit-scope` teach "`None` is the explicit empty entry".
**Answer:** To user → rename. Fixed — D-11, STEP-1, **Rules this plan bends** lists every doc that teaches it (eight, found with `rg`), the STEP-8 sweep adds the old names.

### M-8 · blocker · "Reprojects before commit in both branches" makes two copies of the resolve-and-reproject step in `RunChanges`
**Answer:** Fixed — D-12: one pipeline; the all-unaudited flag gates only audit, handles and notice.

### X-8 · blocker · T-2 cannot pass after T-1's second step
`WriteIfAbsent` does not rewrite a file that already matches.
**Answer:** Fixed — T-1 and T-2 are separate subtests; T-2 starts from a fresh tampered object.

### X-9 · major · `runThen` when an earlier batch's session fails
**Answer:** Fixed — D-1: a session failure before `then` returns at once, with no later batch and no `then`; the only session failures are `catalogsession.Key` and the session open. D-2 gives the log text.

### X-10 · major · The registry change leaves the validate and Resolve shape to the implementer
**Answer:** Fixed — D-6 gives the exact path and that `validate` runs Search checks for every entry; T-8 lists every refused field.

### X-11 · major · `RunChanges` leaves a few returns and orderings unspecified
**Answer:** Fixed — D-12 gives the order and the `Result{}` return; STEP-4 says `TestRunUnauditedOnlyCommits` keeps its fixture.

### X-12 · minor (also in M round 2) · Reach row is not true: no Deleted `file_derivative` change exists
**Answer:** Fixed — row removed; §4 records `releaseFile`'s raw delete as unchanged.

### X-13 · minor · T-5 fixture, hold log text, Stat timing
**Answer:** Fixed — `coverSourceFixture` *(new)* extracted for T-5 and T-6; D-4 gives the log text and takes the `Stat` at open.

### X-14 · minor · T-9 detection method
**Answer:** Fixed — T-9 uses `go/parser`, the package clause, and a backticked first cell (STEP-6).

### X-15 · nit · The registry path reprojects for any derivative type
**Answer:** Fixed — D-6 says so.

## Cost

Plan: 3,540 words at round 1, 4,493 at the verdict (check-plan-docs info line). The growth is the two changes you asked for: the registry path and the rename. It stays within the 4,500 budget.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 96k |
| 1 | executability | sonnet | 65k |
| 2 | maintainability | opus | 80k |
| 2 | executability | sonnet | 93k |
