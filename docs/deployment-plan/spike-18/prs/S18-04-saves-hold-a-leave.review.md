# Review — S18-04 A save in flight holds a leave

**Verdict:** Fits with changes — Ready with changes. No blocker open.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet), fresh each round

## To user

None. Answered before the review (user, 2026-12-02): Done off until the first load needs no brief; a waiting leave draws nothing new and ends after a time limit.

## Writer's own calls

- **The limit is 30 seconds**, from the leave's press. The user chose "with a timeout"; 30 s was the option's example.
- **Settle by observation** (`withObservationTracking`, the app's first use), not a callback each saving entry makes.
- **Failure is a separate read (`saveFailed`)**, not a `.failed` state, so the confirm's rules do not change; a save that ends dirty with no failure is asked about by the confirm.
- **At the limit and on failure, one entry is shown**: the first in list order.
- **Every `.kept` inline save counts as failed**, an empty note's included: the draft stays open, so cancelling the leave keeps it in view.
- **The board's refusals count as failed; its store failures do not** (they go to the page banner, which the board does not own), so those fall back to the confirm.

## Round 1

### M-1 · blocker · The wait reads only `.asked` entries, so S18-05's running sheets have no place to report saving
**Plan:** D-1, D-3, `savingAsked()`, Next adds "with no check change".
**Codebase:** `PVUnsavedEntry.Kind.asksItself(ask:)` carries no state; S18-05 adds sheets as self-asking entries that report saving.
**Better shape:** a saving and failed read on either kind of entry.
**Answer:** Fixed — Codebase fit adds `asksItself(ask:saving:saveFailed:)` with `{ false }` defaults and `Kind.isSaving` / `Kind.saveFailed`; D-1 to D-4 read every entry; T-14 *(new)*; Next adds rewritten.

### M-2 · blocker · "A save's own navigation" goes in a private Promote helper that reads the leave check
**Plan:** D-7, `PromoteModel.goToGraphIfStillOnPage()`.
**Codebase:** unsaved-work.md §2 states the rule generally; `SourcesListView`, `SourceCopyDialog`, `SourceMoveDialog`, `SourceTypePageModel.open(copy:)` navigate after a save too.
**Better shape:** `WorkspaceNavigation.goAfterSave(from:to:)`.
**Answer:** Fixed — D-7 and Codebase fit add `goAfterSave(from:to:)` (location `==`) and `PromoteEntry.location`; STEP-3 loads `add-workspace-location`; T-10 tests it in `WorkspaceNavigationTests`; moving the four sheet call sites is Out to S18-05, which makes those saves report saving.

### M-3 · major · `lastSaveFailed` sits beside `error` with the same lifecycle
**Answer:** Fixed — `PVInlineDraft.saveFailure` holds how the last save ended; `error` is a computed view of it, so `SourceNotesSection`'s outside `error = nil` clears both. T-9 covers it.

### M-4 · major · The skills that teach the unsaved entry are not updated
**Answer:** Fixed — STEP-6 updates `add-workspace-location` and `add-ui-component`.

### M-5 · minor · A `{ false }` default lets entries opt out unseen
**Answer:** Fixed — `saveFailed` is required on `PVUnsavedAsked` (D-9); the metadata entry passes the board's refusals. The self-asking default stays: the composer's saves are not tracked by rule.

### M-6 · minor · Facts written twice
**Answer:** Fixed — D-5 and D-9 no longer restate member shapes from Codebase fit.

### M-7 · nit · Say how the check observes
**Answer:** Fixed — STEP-6's patterns-doc line names `withObservationTracking`.

### X-1 · major · Does a second save restart the 30 s limit?
**Answer:** Fixed — D-5: from the press; a later save does not extend it; a replacing leave starts its own.

### X-2 · major · Promote's Done with no navigation
**Answer:** Fixed — D-7 (now `goAfterSave`): nil navigation does nothing.

### X-3 · major · Which failed entry is shown
**Answer:** Fixed — D-4 and D-5: the first in `work.entries` order, only one.

### X-4 · minor · The settle's no-ask branch
**Answer:** Fixed — sketch and Codebase fit: `finish()`, the tail of `proceed()`, shared.

### X-5 · minor · Re-arming and what the observation reads
**Answer:** Fixed — D-3 says when it is armed and re-armed and what it reads.

### X-6 · minor · T-13's second half
**Answer:** Fixed — T-13 uses a fresh `Draft` and delegate; the fixture row says the file imports `Observation`.

### X-7 · minor · `.kept` that is not a store failure
**Answer:** Fixed — D-9: every `.kept` counts (writer's call above).

### X-8 · minor · Which `completed.md`
**Answer:** Fixed — STEP-6 gives full paths.

### X-9 · minor · The sweep misses the promote doc
**Answer:** Declined — the promote doc has no let-through wording to sweep; STEP-6 names the sentence it adds.

### X-10 · nit · Building the Promote location and the stale error
**Answer:** Fixed — T-7 and T-8 name how.

## Round 2

### X-11 · blocker · Making `saveFailed` required breaks four test sites STEP-1 does not name
**Answer:** Fixed — STEP-1 Files names `WorkspaceNavigationTests.swift:1196`, `PVUnsavedWorkTests.swift:44, 62` (`saveFailed: { false }`) and `:97` (`.asksItself(let ask, _, _)`).

### X-12 · major · "Shown" has nothing to call for a self-asking entry
**Answer:** Fixed — D-4 and D-5 pick the first asked entry; a self-asking one is passed over.

### X-13 · minor · `beginWait()` is not in Codebase fit
**Answer:** Fixed — listed with what it does.

### X-14 · minor · Observation annotations on the new members
**Answer:** Fixed — `waitedOn` and `waitLimit` are `@ObservationIgnored`.

### X-15 · minor · A waiting Quit still brings the window forward
**Answer:** Fixed — §6 macOS says it stays (writer's call: the window shows the page whose save runs).

### M-8 · major · `goAfterSave` has no `onKeepEditing:` that `SourceTypePageModel.open(copy:)` needs
**Answer:** Fixed — Codebase fit: `goAfterSave(from:to:onKeepEditing:)`.

### M-9 · major · The S18-05 deferral is not written where S18-05 reads it
**Answer:** Fixed — STEP-6 adds the four call sites to S18-05's scope entry.

### M-10 · minor · `SaveFailure` repeats `Outcome.kept(error:)`
**Answer:** Declined — `Outcome` also has `.saved`, so a stored `Outcome?` would carry a state that never means failure; the one-field struct says exactly "the last save failed, with this message".

M-1's and M-5's test-site gaps were the same as X-11, fixed there.

## Cost

Plan: 4,306 words at round 1, about 4,800 at the verdict (+11%, the round 2 additions are test-site and file lists the implementer needs).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 96k |
| 1 | executability | sonnet | 80k |
| 2 | maintainability | opus | 98k |
| 2 | executability | sonnet | 73k |
