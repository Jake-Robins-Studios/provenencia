# Review — S20-19 A write that saved is never reported as failed

**Verdict:** round 1: Reshape · round 2: Not ready / Fits with changes → all blockers fixed; Planned
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **M-1: where the rule lives.** **Answered** (user, 2026-12-10): "Catalog entry". The rule moves from a helper each handler adopts to `withProjectCatalog`. The map's Batch 2 rule is reworded in STEP-7.

## Writer's own calls

- Only audited commits mark a call as saved (D-3). Unaudited writes (type–field joins, positions, thumbnails) whose call then fails keep their error; a join's retry changes nothing.
- The client wraps only the 29 store calls whose handlers read after their commit. Other writes (deletes, plain creates) can still answer `saved_not_read` in principle; their catch shows "Your change is saved…" (D-7), not "unknown".
- The Citation composer's own catches get no clause. A failed read there shows the "saved" copy inline and leaves the typed row open; S19-16 removes those rows from the composer.
- An Artifact created with a file but saved without its row is left without the file (no id to ingest into); the sheet closes and Attach file fixes it.
- `SetSourceCover`'s save point answers `false` on the clause, so the thumbnail buttons raise no second toast.
- No lasting test checks that Swift store calls sit inside `saving` (M-4 declined).

## Round 1

### X-1 · blocker · The fault seam's `action` has no defined value for 8 handlers
**Answer:** Fixed, then superseded by M-1: the seam is `afterCommitFault func() error` in `withProjectCatalog`, set per T-3 subtest; no key.

### X-2 · major · The `rg` check and the handler count disagree
**Answer:** Fixed — §6 macOS and STEP-6 say 31 calls to 29 methods; `ReorderSubjectTypeProperties` has no Swift caller; the check counts 31 lines and reads each.

### X-3 · major · `useAsThumbnail` and `revertCoverToTypeIcon` toast after `setSourceCover`
**Answer:** Fixed — D-6 row: the clause returns `false`.

### X-4 · major · `AssignTypeField` and `RemoveTypeField` have no `effects` field
**Answer:** Superseded by M-1: no handler builds a closure; the entry builds the error's effects.

### X-5 · major · T-3 has no fixture or action list
**Answer:** Fixed — §8 table of handler, fixture and action.

### X-6 · minor · The new code's copy needs the `message(code:params:)` case too
**Answer:** Fixed — §6 Strings and STEP-1.

### X-7 · minor · Composer catches show the copy inline; say so
**Answer:** Fixed — Out line, and in Writer's own calls for the user.

### X-8 · minor · Staged and thumbnail-pass paths untested for `errors.As`
**Answer:** Fixed — T-3 rows go through `withStaged`, `withStagedDepictions` and `runThen`; Reach names the thumbnail pass; a stop condition covers it.

### M-1 · blocker · Thirty opt-in adoptions where one door exists (`withProjectCatalog`)
**Answer:** To user → answered "Catalog entry". Fixed — D-2, D-3, D-5; STEP-2–4 of the first draft are gone; **Rules this plan bends** records the reworded rule.

### M-2 · blocker · `saving` reloads only visible keys; hidden lists keep the old row
**Answer:** Fixed — D-6 runs `applyHiddenPolicy(to:)` over every warmed key; T-5 has a hidden `.markStale` row. `invalidateAll(matching:)` is not reused: S20-11 deletes it.

### M-3 · blocker · The code bypasses `EngineErrorCode` and its parity row
**Answer:** Fixed — D-1, Codebase fit, STEP-1 (`swift_vocabulary_test.go`).

### M-4 · major · Client wrapping is opt-in with no lasting gate
**Answer:** Declined — the proto cannot say which methods read after their commit (any write can now answer `saved_not_read`), so a proto-built list would wrap every write, and a Go scan of Swift call shapes (multi-line calls, nested closures) would be brittle. D-7 makes an unwrapped call say "saved". Out line records it.

### M-5 · major · Swift writers learn the pattern from skills the plan does not update
**Answer:** Fixed — STEP-7 adds `add-workspace-place` and `docs/macos-client-patterns.md`.

### M-6 · minor · `CoreInvoke` reaches into `GoStore` for the mapper
**Answer:** Fixed — `CatalogWriteEffects.init(_:)`; `mapWriteEffects` forwards.

### M-7 · minor · Platform's copy learns a Feature type
**Answer:** Fixed — `CatalogSavedWithoutRow` lives in `CoreInvoke.swift`.

### M-8 · minor · Two signals for one outcome
**Answer:** Fixed — D-8's flat `CatalogSheetSave<Row>`.

### M-9 · minor · Facts stated more than once
**Answer:** Fixed — the handler list is only in T-3's table; the Go section lists none.

### M-10 · nit · Closer seam precedent `commitSession`
**Answer:** Fixed — §4 Precedent.

## Round 2

### X-1 · blocker · Seam fires in every session; `runThen` drops the entry's answer
**Answer:** Fixed. D-5: the seam fires only after `TakeCommit` found a commit. D-3 and STEP-1: `runThen` returns the session's error when `then` ran. T-1 row: seam set, no commit → nil.

### X-2 · blocker · A refusal after the thumbnail commit would read as saved
**Answer:** Fixed. D-3 records only audited commits; thumbnail batches are unaudited. T-3 row: invalid cover after a thumbnail commit → the refusal. Edges "Neighbors" rewritten.

### X-3 · major · `apperr.From` is outermost-first, not innermost
**Answer:** Fixed — D-4 and Assumptions.

### X-4 · major · No action for `IngestArtifactFile`; thumbnail state unclear
**Answer:** Fixed — action `update_artifact`; fixture is `CreateArtifact` + `dbtest.WritePNG`, the faulted call is the first ingest.

### X-5 · major · Record `Result{}` for unaudited writes
**Answer:** Superseded — unaudited writes record nothing (D-3).

### X-6 · minor · `saving` skips the in-flight guard
**Answer:** Fixed — Assumptions: `applyHiddenPolicy` on a key with a load in flight cancels it and reloads.

### X-7 · minor · Bridge-row setup
**Answer:** Fixed — STEP-3 names the Organization, second Person and positions.

### X-8 · minor · Composer session path
**Answer:** Fixed — `CitationFieldsDraft` reaches it as `context.session`.

### M-11 · blocker · Thumbnail-pass session breaks the rule
**Answer:** Fixed with X-1 and X-2: (b) `runThen` returns the session's error, (c) seam after `TakeCommit`, (d) Neighbors line, (e) `TakeCommit` keeps one slot, (f) T-3/T-1 rows. (a) `TakeCommit` before `then` is Declined: audited-only recording already keeps thumbnail commits out, with no edit to the pass.

### Notes below the bar
- `use-catalog-session` "thin wrapper": Fixed — STEP-7.
- Double reload in `saving`: Fixed — D-6 evicts deletions and runs one `applyHiddenPolicy` pass instead of `apply`.

## Cost

Plan: 4,388 words at round 1, 4,699 after round 1, 4,977 after round 2.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 182k |
| 1 | executability | sonnet | 140k |
| 2 | maintainability | opus | 171k |
| 2 | executability | sonnet | 137k |
