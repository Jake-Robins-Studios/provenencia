# Review — S18-18 A hard original never fails the page or a saved edit

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1: put the new thumbnail's search write on the effects registry (a `None` entry may declare Search) instead of moving the private lookup into the transaction. Recommended the registry. **Answered (user, 2026-12-03): registry path.** Now D-6.

## Writer's own calls

- D-1: `run` and `runThen` split by type, so only `SetSourceCover` can fail from the pass.
- D-3: only a checksum mismatch is held; a permission or I/O error is retried on every load.
- D-4: the hold ends when the file's identity (same file, size, mtime) changes, with no signal from ingest.
- D-8: handler tests fail a stage through a package variable, since tests may run as root.
- D-9: the process-caches doc table lists package-level `sync.Map` vars, held by a test.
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

## Cost

Plan: 3,540 words at round 1, about 4,170 at the verdict (check-plan-docs info line); the growth is M-1's registry change and its tests.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 96k |
| 1 | executability | sonnet | 65k |
