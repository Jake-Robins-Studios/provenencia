# Review — S20-10 The Properties and Metadata fields pages keep typed work

**Verdict:** Fits — Ready with changes (round 2's two blockers fixed)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None. The two product calls were asked before the plan was written (2026-12-11): a row click on the Metadata fields page keeps asking "Discard changes?"; a click on a field while adding opens it.

## Writer's own calls
- Copy: "Save or revert the changes to this field first." for a refused Add field.
- The audit's third L17 part (a note delete during an add does nothing) is dropped: the delete confirm's buttons are disabled while any note saves, so the silent path cannot be reached. The map's scope entry and row say so (STEP-6).
- After a held omnibar pick answered Discard, the query stays as typed with the list closed (D-7).
- A Property create's errors move to their own `createError` (D-6), as `SourcesModel` does.
- `submitCreate` keeps its name (M-5).
- Test holds and failures for `updateMetadataField` and `createProperty` go through `FakeStore.script` (`FakeScript`), not a new `FakeHold` property.

## Round 1

### X-1 · blocker · STEP-4 and §8 name a `.row` / `.isFailed` reader and a file that do not exist
**Answer:** Declined — `macos/ProvenenciaTests/CatalogSheetSaveRow.swift` exists at the planning base and defines `CatalogSheetSave.row` and `isFailed` for tests. §8 now gives its full path.

### X-2 · blocker · T-3 needs a held metadata write that does not exist
**Answer:** Fixed — `updateMetadataFieldHold` in Codebase fit and STEP-3's files; T-3 uses it.

### X-3 · major · D-7's location comparison may fail with history attached
**Answer:** Fixed with M-3 — `go(to:onKeepEditing:)` returns whether it went; T-6 runs on an attached navigation.

### X-4 · major · STEP-4 hides several edits
**Answer:** Fixed — STEP-4 lists its five edits in order, with an `rg` check for the combo.

### X-5 · major · The risk row claims a mitigation T-4 does not give
**Answer:** Fixed — the row is gone; T-4 re-syncs the add's own place after `openAdd()` from a field.

### X-6 · minor · short-circuit of two delete refusals
**Answer:** Fixed by M-1 — the delete refusal is gone.

### X-7 · minor · edge states of `refuses`
**Answer:** Fixed by M-4 — one private `unsavedState` decides.

### X-8 · minor · version target and exact map strings
**Answer:** Fixed — 0.81.2 named; STEP-6 quotes the map row and scope entry text exactly.

### X-9 · minor · map link; `ReplyBox` file membership
**Answer:** Fixed — the map row links the plan (wired with this commit); `ReplyBox` moves into the existing `LeaveCheckFixtures.swift` (M-6), so no new file.

### M-1 · major · The note-delete refusal guards a path `PVConfirm` already closes
**Answer:** Fixed — checked: `SourcePageView.swift` presents the confirm with `isRunning: model.notes.isSaving`. `.writeBeside`, the new string, the composer announcement, the fake hold and the delete test are gone; the kit method takes no argument. L17's part is dropped in the map (writer's call above).

### M-2 · major · STEP-3 sets `mode` to get past a dead guard
**Answer:** Fixed — D-5 and STEP-3 delete `clearHistorySelection()`'s `guard !isAdding`; Deletes lists it.

### M-3 · major · D-7 re-derives "held?"
**Answer:** Fixed — D-7, STEP-5, Codebase fit.

### M-4 · major · the refusal restates the unsaved rule
**Answer:** Fixed — D-1: private `unsavedState`, read by `unsavedEntry(label:)` and the refusal.

### M-5 · minor · precedent and `submitCreate` name
**Answer:** Precedent fixed (`SourcesModel` / `SourcesAddDialog`). Rename declined: `PropertiesModel` names its other save `submitEdit`, and S20-20's scope entry names `submitCreate`.

### M-6 · minor · `ReplyBox` home
**Answer:** Fixed — `LeaveCheckFixtures.swift`.

### M-7 · minor · the idea file names `beginEdit` as the pattern
**Answer:** Fixed — STEP-6 edits `docs/ideas/metadata-board-redesign.md`; the sweep includes `docs/ideas/`.

### M-8 · nit · `refuses` has side effects
**Answer:** Fixed — `refuseReplacement()`.

### M-9 · minor · the create sheet's draft in view `@State`
**Answer:** Fixed — Out line; logged in `docs/ideas/unsaved-work-followups.md`.

## Round 2

Maintainability: no new blocker; every round-1 answer checked against the code. Two notes taken: the map's Changes line still named the note delete and the double announcement (trimmed), and `go(to:)`'s new return is taught in `macos-client-patterns.md` (STEP-6).

### X-10 · blocker · `refusedEditCount` is read by `deletedNoteReadsClosed`, not `noteAddKeepsAnOpenNoteEdit`
**Answer:** Fixed — Current state, T-2.

### X-11 · blocker · T-5 needs a fake failure that does not exist
**Answer:** Fixed — `createProperty` (and `updateMetadataField` for T-3) join `FakeStore.script`; T-5 fails it with a coded duplicate and with `savedNotRead`. Codebase fit and STEP-3/4 files name it.

### X-12 · minor · T-3 and T-4 fixtures
**Answer:** Fixed — fields and the `submit()` call named.

### X-13 · minor · T-6 has no Discard case
**Answer:** Fixed — `reply.proceed()` case added.

### X-14 · minor · AC-3.1 and AC-3.3 manual only
**Answer:** Declined — the change is view wiring onto `goAfterSaveFromHere()`, whose held-leave rule `WorkspaceNavigationTests.goAfterSaveOnlyFromThePage` already pins; manual check 3 and 4 cover the wiring.

### X-15 · minor · Deletes wording
**Answer:** Fixed — the guard's deletion is required (D-5 reaches it); the inspector's callout stays.

### X-16 · minor · docs housekeeping
**Answer:** Fixed — Review line set; the map's L17 row says the delete part cannot happen. The map's scope entry, row, rule and Goal bar 12 were already edited with the plan, so STEP-6 does not touch them.

## Cost
Plan: 4,555 words at round 1, 4,621 at the verdict (+1%).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 178k |
| 1 | executability | sonnet | 145k |
| 2 | maintainability | opus | 183k |
| 2 | executability | sonnet | 140k |
