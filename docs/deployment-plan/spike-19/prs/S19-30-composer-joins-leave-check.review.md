# Review — S19-30 The composer joins the window's leave check

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1, answered (user, 2026-12-16): a transcription longer than the check's 30-second wait drops the leave with nothing shown. Accepted until S19-29; recorded under the plan's **Rules this plan bends** and on S19-29's scope entry. (Recommended a toast; the user chose to accept the gap.)

## Writer's own calls
- D-4: `PendingNavigation.inPlace` carries no location (the Artifact switch learns its Citation only after loading).
- D-6: the composer's own transcribing guard on switching goes; the check's wait covers it.
- D-8: Save keeps its move only when nothing was typed during the save; its toast stays even when a waiting Back moved first.
- D-9: the label "the changes to this citation".
- The hold on a running Auto Transcribe ships here rather than in S19-29 (removing the guard would otherwise leave it ungated); S19-29's scope entry says so.

## Round 1

### M-1 · blocker · A long transcription's wait ends silently, accepted by the writer
**Answer:** To user — answered: accept until S19-29. §5 Rules this plan bends; STEP-6 notes it on S19-29's scope entry; the Risks row went.

### M-2 · major · Work in flight defined twice (`citationSaveBlocked`)
**Answer:** Fixed — D-1 names `isWorkInFlight`, read by `citationSaveBlocked` and the entry; Codebase fit row.

### M-3 · major · `saveFailed` inferred from `fields.error`
**Answer:** Fixed — D-2: `CitationFieldsDraft.saveFailed` records the save's own failure; T-5 asserts delete errors are not failed saves.

### M-4 · major · "saving" docs become false
**Answer:** Fixed — STEP-5 rewords `PVUnsavedState`, `PVUnsavedAsked.state`, `Kind.isSaving` and the check's step 0; STEP-6 rewords `add-workspace-location` and writes S19-29's scope entry.

### M-5 · minor · `menusDisabledWithUnsavedWork` is misnamed
**Answer:** Fixed — added to Deletes.

### M-6 · minor · `moveInPlace` vs `refuseReplacement()`
**Answer:** Fixed — STEP-6's sentence says when each applies.

### M-7 · minor · Only tests read `held`'s case
**Answer:** Fixed — Codebase fit row says so; no change to `held`.

### M-8 · minor · `WorkspaceLeaveConfirm` generic with one caller
**Answer:** Declined — logged here only; S19-28 and S19-29 do not touch it, and narrowing it is outside this PR's files' purpose.

### M-9 · minor · Deletes stated twice
**Answer:** Fixed — "Goes" dropped from §4.

### X-1 · blocker · Build checks with no command; tests break mid-PR
**Answer:** Fixed — §7 opens with the `swift-build` rule; each step rewrites the tests of the names it deletes and runs named suites; old STEP-6 folded into STEP-2 to STEP-5.

### X-2 · major · T-2 fixture missing
**Answer:** Fixed — T-2 gives the navigation, location, entry install and the history asserts; T-3 reuses it.

### X-3 · major · A composer dialog up while the window asks
**Answer:** Fixed — Edges: every composer dialog is a `pvSheet` that asks itself first (metadata, Auto Transcribe and paste confirms, Delete impact).

### X-4 · major · Toast after a waiting Back
**Answer:** Fixed — D-8: the toast stays, as today.

### X-5 · minor · Wiring choices
**Answer:** Fixed — D-6 `[weak self]`; D-7 placement and no clearing on disappear; Edges: a running delete reports through its sheet; STEP-5 drops `.hostedWindows`; T-4 says how `.saving` is reached.

### X-6 · minor · ACs with no automated test
**Answer:** Fixed — §8 names the ACs the manual check is evidence for.

## Cost
Plan: 4,148 words at round 1, 4,563 at the verdict (10% growth; the fixes added T-2's fixture, per-step test moves and the doc rewording, then two rows were cut).
Plan: 4,148 words at round 1; see the check-plan-docs info line at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 106k |
| 1 | executability | sonnet | 82k |
