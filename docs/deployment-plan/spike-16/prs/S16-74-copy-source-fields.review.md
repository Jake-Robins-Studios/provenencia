# Review — S16-74 Copy Source edits the date, description and Private

**Verdict:** round 1: Fits with changes — Ready with changes. Round 2: pending
**Rounds:** 1 so far. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-2 — one Source fields value for `createSource` and `copySource`, with `date_mark` on `CreateSourceRequest` now. **Answered** (user, 2026-11-29): one type, both calls; `date_mark` moves from S15-42 into this PR.
- M-3 — the kit owns scroll-to-top after a refusal. **Answered** (user, 2026-11-29): inside S16-74.
- Clear date on both sheets, asked before the review. **Answered** (user, 2026-11-29): both sheets.

## Writer's own calls
- D-3: the Copy sheet fills from the opener's `CatalogSource` at open, not at the first ready load (the scope entry said the latter; updated).
- D-5: the date mark lives on `SourcesModel.Draft`.
- D-10: the kit type keeps each model's choice of which refusals scroll, rather than scrolling on every failed confirm, because a board-row refusal must stay at its row.
- D-6: Add's dirty is rewritten onto `Draft.sent` with the sole-type rule kept.

## Round 1

### M-1 · blocker · Clear date belongs in the shared date block, not in `SourceFields`
`SourceDateEditor` is the shared date block; the date dialog already draws the same button; rule "One date form, every host".
**Answer:** Fixed — D-7: `SourceDateEditor` takes `onClear` and `clearFocus` and draws the button; `SourceFields` and `SourceDateForm` pass their own action and policy. The Out row for the dialog's Clear went.

### M-2 · blocker · One projection of "what a Source draft sends"
`create()`, `addSheetIsDirty` and the planned Copy dirty and send each derived the values; the trim rule disagreed between send and dirty.
**Answer:** Fixed with the user's answer — D-4 `CatalogSourceFieldsInput` and `Draft.sent`, taken by both store calls; D-2 adds `CreateSourceRequest.date_mark`; D-6 compares `sent` everywhere.

### M-3 · blocker · The fifth copy of scroll-to-top after a failed save
Four models and `SourcesModel` each count scroll requests.
**Answer:** Fixed with the user's answer — D-10 `PVFormDialogScroll` replaces the dialog's `scrollTarget`/`scrollRequest`; the counters, `scrollToTop()` helpers and `.id(…top)` anchors go (STEP-4). Declined the "scroll on every false" shape: `ArtifactSheetModel.save()` returns false for `board.showRefusal(error)` without scrolling.

### M-4 · major · `CopyInput` should carry the head as one value
**Answer:** Fixed — D-1: `CopyInput.Source sources.CreateInput` plus `Date`, `DateMark`.

### M-5 · major · The Source date dialog's dirty has the same defect
**Answer:** Fixed — D-6 date-dialog half; T-7 `dateFormMoreOptionsIsNotDirty`; AC-3.4.

### M-6 · major · `FakeStore.copySource` should reuse `createSource`'s builder
**Answer:** Fixed — D-12 `makeSource(fields:)`.

### M-7 · minor · Doc comments that become false
**Answer:** Fixed — §6 macOS lists the docs; `SourceCopyChoices` drops `Equatable` (D-6).

### M-8 · minor · Brief inventory contradicts the plan; Clear date has no home view
**Answer:** Fixed — the brief's Title and Type row says folded into `SourceFields`; Clear date's home is `SourceDateEditor`.

### M-9 · minor · STEP-3's sweep cannot pass
**Answer:** Fixed — STEP-3 searches the Copy Source files only. Same as X-1.

### M-10 · nit · T-1 re-tests the settle table
**Answer:** Fixed — T-1 keeps one case that the sent mark reaches `SetDate`.

### X-1 · blocker · STEP-3's `rg` check cannot pass
**Answer:** Fixed — as M-9; the DoD sweep excludes `docs/deployment-plan/`.

### X-2 · major · A second `CopyDescription` test site
**Answer:** Fixed — STEP-2 names the "copies a source with its Artifact" case and the helper's new signature.

### X-3 · major · FakeStore mark and sort key
**Answer:** Fixed — D-12.

### X-4 · major · `hasSameValues` / `hasSameChoices` bodies
**Answer:** Fixed — D-6 names the compared fields; `SourceCopyChoices` drops `Equatable`.

### X-5 · major · Docs on `SourceFields`
**Answer:** Fixed — §6 macOS lists the docs. No Copy preview: not needed by any AC (logged).

### X-6 · major · Focus order with a conditional `.clearDate`
**Answer:** Fixed — D-8 (instance `order`, Shift-Tab, the two call sites).

### X-7 · withdrawn by the reviewer.

### X-8 · major · Swift test edits and the fixture
**Answer:** Fixed — §8 names every edited test and the `original(date:)` helper's new parameters.

### X-9 · major · `description_p`
**Answer:** Fixed — §6 macOS GoStore line.

### X-10 · major · Proto regeneration needs `protoc-gen-swift`
**Answer:** Fixed — header **Runs on** and STEP-2.

### X-11 · major · Round-trip of a stored date
**Answer:** Fixed — a Risks row; AC-1.6 and the date dialog already open stored dates this way.

### X-12 · major · The Batch 9 rule edit
**Answer:** Fixed — STEP-9 gives the exact substitution; `PersonSourcesContent` calls `SourceDateText.spokenR…`, not the line, and the rule is not enumerated further.

### X-13 · minor · STEP for docs and `completed.md` path
**Answer:** Fixed — full paths; the Landed note is written once the PR number exists.

### X-14 · minor · No step for the version bump
**Answer:** Fixed — STEP-9.

### X-15 · minor · Finding the xcstrings entries
**Answer:** Fixed — STEP-8 names the ids and runs `check-localizable-xcstrings.py`.

### X-16 · minor · STEP order breaks the build
**Answer:** Fixed — the store change, the model and the tick removal are ordered so each step builds (STEP-4 to STEP-7).

### X-17 · minor · Identifier collision
**Answer:** Fixed — Clear is `<prefix>.clear` inside the date block's prefix (`sources.copy.date.clear`), which the form's own ids do not use.

### Brief notes (executability)
Inventory row for Title and Type: Fixed (as M-8). Divider named: Fixed.

## Cost
Plan: 4,680 words at round 1, 5,784 after the answers (check-plan-docs info line); the growth is the two scope additions the user chose.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 174k |
| 1 | executability | sonnet | 132k |
