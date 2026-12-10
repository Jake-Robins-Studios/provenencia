# Review — S20-19 A write that saved is never reported as failed

**Verdict:** round 1: Reshape — Ready with changes (round 2 below)
**Rounds:** 1 so far. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **M-1: where the rule lives.** **Answered** (user, 2026-12-10): "Catalog entry". The rule moves from a helper each handler adopts to `withProjectCatalog`. The map's Batch 2 rule is reworded in STEP-7.

## Writer's own calls

- The client wraps only the 31 store calls whose handlers read after their commit. Other writes (deletes, plain creates) can still answer `saved_not_read` in principle; their catch shows "Your change is saved…" (D-7), not "unknown".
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

## Cost

Plan: 4,388 words at round 1, 4,699 after.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 182k |
| 1 | executability | sonnet | 140k |
