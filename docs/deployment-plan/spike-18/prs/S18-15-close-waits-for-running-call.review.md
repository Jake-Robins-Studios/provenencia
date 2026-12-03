# Review — S18-15 Closing a project waits for its running call

**Verdict:** (round 2 pending)
**Rounds:** 1 so far. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- `WorkspaceSession.close()` also closes the engine's session (D-4), so the model awaits one call; the map's Batch 4 rule and S18-15 scope entry were reworded to say so.
- Close Project and Sign out close the workspace after their own RPC succeeds, not before (D-7), so a failed RPC leaves a working workspace.
- `close()` awaits the tasks it cancelled before closing the engine's session (D-4).
- Feature code that calls the store directly is not gated (Out, not planned).

## Round 1

### M-1 · blocker · `closeCatalogSession` wired into `FakeScript` while `lastClosedCatalogProjectDir` stays bends `add-swift-test`
**Answer:** Fixed — D-9 deletes `lastClosedCatalogProjectDir` and moves its four readers to `script.calls(CoreMethod.closeCatalogSession)`; Deletes, § 4 Fake and Swift tests rows, STEP-2 and STEP-4 (skill Tests line) updated.

### M-2 · major · `TestClose` repeats `TestDo`'s table
**Answer:** Fixed — T-1 adds rows to `TestDo`; `TestCloseAll` becomes a row; Codebase fit row changed.

### M-3 · major · D-8's closed check sits in the view
**Answer:** Fixed — D-6 `WorkspaceSession.loadOpeningReads()` (renamed `loadNameFormat()` plus the recount through `onNavCountsMoved`), gated in the session; the view's `.task` calls it alone.

### M-4 · major · `.cursor/rules/catalog-session.mdc` line 13 still names the store call
**Answer:** Fixed — STEP-4 and the DoD name the rule and its new line.

### M-5 · minor · `getOrOpen` forgets before it closes
**Answer:** Fixed — D-3 swaps the order under `reg.mu` and forgets on a close error.

### M-6 · minor · Onboarding holds the Workspace cache type
**Answer:** Fixed — D-7 is a closure hook `OnboardingModel.closeWorkspace`, set by `WorkspaceView` (D-8). Moving session creation to the model logged as an Out line (not planned).

### M-7 · nit · Precedent stated twice
**Answer:** Fixed — Builds on no longer repeats `runLocked`/`forget`.

### X-1 · blocker · T-2 – T-4 cannot fail because `settleWrites` returns at once after close
**Answer:** Fixed — D-4: `close()` awaits the tasks it cancelled; T-2 and T-3 assert after `await close()`; T-2 states why it fails without the D-5 check (a cancelled task still runs its body).

### X-2 · blocker · T-4 reads `listSourceTypes`, which is not wired
**Answer:** Fixed — T-4 uses `.metadataFieldsList` only.

### X-3 · major · `apply` after close leaves `beginRefresh` unbalanced; handle status
**Answer:** Fixed — D-5: `apply` returns first thing when closed; Reach states handles keep value and status.

### X-4 · major · `refreshCached` and `loadNameFormat` after their await
**Answer:** Fixed — D-5 drops `refreshCached`'s part after `read` when closed; D-6 drops the name format result likewise; § 4 Loader entry names the `read:` closures.

### X-5 · major · `.home` exits row
**Answer:** Fixed — § 4 row states `load()` runs only from `OnboardingView.task` at mount and `goBack()` only from `OnboardingIdentifyView`; the Stop condition says so.

### X-6 · minor · payload cast and keeping the session alive
**Answer:** Fixed — T-5 uses `arguments(as: String.self)`; D-7 is a closure and T-6 keeps the session.

### X-7 · minor · small open choices
**Answer:** Fixed — `completed.md` path, version source and `project.pbxproj`, map status `Landed #N`, `onAppear` placement (after existing lines), forget on close error (D-1). Declined: `-race` — `scripts/check-pr.sh` does not run it and the repo's gate is that script.

## Cost
Plan: 3,717 words at round 1, 4,050 after the answers (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 149k |
| 1 | executability | sonnet | 127k |
