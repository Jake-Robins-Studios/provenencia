# Review — S19-11 Name, date and structured values in a sheet, and its brief S19-D4

**Verdict:** Fits with changes — Ready with changes. Every blocker is answered Fixed; no round 2 was needed for open items, since no fix reshaped the plan.
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)
**Cost:** the plan grew from 4,418 to 4,811 words, mostly the test fixtures and D-5's return paths the dry run asked for.

## To user
- None. The one product call (⌥↑ / ⌥↓ on the focused part, M27) was asked before the review (2026-12-11). Deleting the uncalled name dialog (M-4) widens the PR; it is listed in the report for a veto.

## Writer's own calls
- D-1: the sheet edits the open row's draft; the sheet case holds ids only.
- D-9: a failed save shows in the sheet, not also on the card; it is still spoken.
- D-10: the cursor starts in the name's Form field and the date's earliest Year.
- D-11: the sheet has a Negative checkbox, since names and dates are negatable.

## Round 1

Findings are condensed; each answer names the section that changed.

### M-1 · blocker · Two hand-kept compare lists
**Answer:** Fixed. D-7 is one projection, `ObservationValueInput.Fields.written`; both compares go through it. T-2 tests it once.

### M-2 · blocker · Cancel rule written again
**Answer:** Fixed. D-6: Save and Cancel are `handle(.submit)` and `handle(.cancel)`; D-5 makes `handle` return the Bool.

### M-3 · major · No controller mutator for the editors
**Answer:** Fixed. D-11: `setName(_:)`, `setDate(_:)` beside `setText`, guarded while saving.

### M-4 · major · Dead name dialog left
**Answer:** Fixed. Deletes lists `NameValueFormDialog.swift`, `NameValueHostControl.swift` and their eight strings; STEP-7 removes them; the Out row is gone; a Stop condition covers a caller found at the base.

### M-5 · minor · Two editor reads
**Answer:** Fixed. D-2: `start(of:)` and `rowPropertyOptions` read `offeredOnCard`; STEP-1 changes `start(of:)`.

### M-6 · minor · Payload of label strings named for the graph
**Answer:** Fixed. `EvidenceCardValueSheet { target, propertyID, kind }` in `EvidenceCardOpenRow.swift`; `copy(labels:)` widens the existing lookup.

### M-7 · minor · Enum doc comment
**Answer:** Fixed. D-1 says the comment changes.

### M-8 · minor · Focus helper and width
**Answer:** Fixed. D-10 names `FocusClaim.claim` and `SourceDateForm`; D-13 adds `EvidenceGraphSheet.width`.

### M-9 · minor · `.picture`
**Answer:** Fixed. `.depiction`.

### M-10, M-12 · nits · Brief precedent and the 560pt dialog
**Answer:** Fixed in the brief (§ 2.1, VS-4, inventory).

### M-11 · nit · D-8 repeats Deletes
**Answer:** Fixed. D-8 now keeps the reads on the enum with `RowState`; nothing is deleted there.

### X-1 · blocker · STEP-3 uses a type STEP-4 makes
**Answer:** Fixed. The payload is `EvidenceCardValueSheet` in `EvidenceCardOpenRow.swift`, a STEP-3 file.

### X-2 · blocker · Tests with no harness
**Answer:** Fixed. `entryGraphModel(...)` moves from the private `graphModel()` into the fixtures with Birth date and `entryLikeness`; `entryObservation` gains name, date and depiction parameters; T-5 – T-9 live in `EvidenceGraphRowValueTests.swift`; T-6 names `store.script.fail`.

### X-3 · blocker · How the sheet writes the drafts
**Answer:** Fixed with M-3 (D-11) and D-10.

### X-4 · major · `sheetCanConfirm` and the moved reads
**Answer:** Fixed. D-8: the enum's reads take `RowState`; its rule for `.rowValue` is stated; other cases and their tests are unchanged. `copy(labels:)` is named.

### X-5 · major · `submit()` return paths
**Answer:** Fixed. D-5 lists each path.

### X-6 · major · D-7's mechanism
**Answer:** Fixed with M-1; Edges says an incomplete date compares by `toInput()`.

### X-7 · major · Edge states
**Answer:** Fixed. D-3 (handler always wired; tests wire a recorder); D-6 (Cancel while saving: the kit's running state and `handle`'s guard); Reach rows for a Subject that leaves, `selectRowCitation` behind the sheet, and `open` on the open row.

### X-8 · major · STEP-7 choices
**Answer:** Fixed. D-12 names `NamePartFocus`, the Form field outside it, and one focus mechanism replacing `partValueToFocus`. The keyboard check stays manual: SwiftUI key equivalents are not reachable from the hosted-window tests.

### X-9 · minor · STEP-1 and the `.sheet` pattern
**Answer:** Fixed. STEP-1 names `start(of:)` and its check.

### X-10 · minor · Small choices
**Answer:** Fixed: width (D-13), VoiceOver still speaks a failure (D-9), STEP-5's check runs the new suite. Plans stay in `prs/` (the spike has no `prs/archive/`).

### Brief
**Answer:** VS-6 asks the board to record its stand-in for a new row and an edit; `vs-4` adds Negative on the date sheet and an edit of a negative Name.

## Board (2026-12-11)

The S19-D4 board was agreed after round 1. The plan took its decisions without reopening a Decision: D-13's width is 520; VS-6's stand-in is `EvidenceCardOpenRow.savedValue` or `L10n.EvidenceGraph.rowInSheet`, painted in the open row's `field` rect with no field and no row checkbox while `inSheet`; VS-1's mark is painted by the canvas kit's picker list from `markedValues`, not carried in `PVComboBoxOption.subtext` (which the user's typing matches). § 6 describes each frame. The change adds one canvas kit parameter and two fields, so no second round was run.
