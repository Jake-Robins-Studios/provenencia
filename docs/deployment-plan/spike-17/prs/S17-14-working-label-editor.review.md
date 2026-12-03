# Review — S17-14 Working label editor

**Verdict:** pending — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- D-3: `SetLabel` accepts any unmerged handle, association handles included; no primary-kind check.
- D-5: FFI name `SetConclusionLabel` (method 131) and audit action `set_working_label`.
- D-7: the saved label reaches the header through the model (`ConclusionLabelModel.saved`, read from the detail handle), not a new `ConclusionDetailBody` field.
- WL-5 in the brief: no success toast; the title changes in place.
- Out: no length cap or line-break rule for labels (matches `InsertTx`).
- Brief copy is draft; the board fixes the final wording (D-11).

## Round 1

### X-1 · blocker · The saved label has no route from the page to the header or the model
`ConclusionDetailBody` carries no label; the model is built in `init` before the handle exists; `saved` must be `""` for no label, nil only while unloaded.
**Answer:** Fixed — D-7 names the carrier: `ConclusionLabelModel.saved` reads the page's `conclusionDetail` handle through `session.queryHandle`, nil while unloaded, `""` for none; the header computes the slot from `content.title` and `saved`. `ConclusionDetailBody` stays as is.

### X-2 · major · How the editor shows in the `.add` slot, and when the slot flips
**Answer:** Fixed — D-9: every slot opens with `begin()`; `.add` draws the `.line` editor while `draft.isOpen`; after a save the header redraws from the new slot with the draft closed.

### X-3 · major · Title-slot display and the Event title source are not pinned
`eventtitle.Choose` ranks label above type and place (`core/eventtitle/eventtitle.go` `Choose`), so a labeled Event with no name or participants is `.label`.
**Answer:** Fixed — T-2 adds a Place with no toponym and an Event with no participants, each asserting `title_source` label; T-2 now covers AC-1.4.

### X-4 · major · T-3 and T-4 can't be written from their rows alone
**Answer:** Fixed — T-4 names its fixture (`UnpromoteFlowTests.personPage()`, detail seeded in `FakeStore.seededConclusionDetails`) and its starting saved value; STEP-3 says FakeStore writes the label as sent into a seeded detail (no trim, the engine owns it).

### X-5 · minor · Choices left in the header (note spacing, resting alignment, Return/Escape, a11y wording, error text)
**Answer:** Fixed in part — STEP-5 says alignment and spacing follow the frames; macOS says Return and Escape come from `PVInlineEdit` (`onSubmit`, `.cancelAction`); the line's accessibility label is `workingLabelLine(label)`. Error text stays the existing `canonicalentities.invalid` message: no new code for one refusal the UI cannot normally reach.

### X-6 · minor · Checks that would not prove the step
**Answer:** Declined — STEP-3's build check is the precedent for a store method (`setPreferredLikeness` has no Swift GoStore test); the GoStore path is exercised by the manual check. STEP-5's check waits on the board by design. The non-ASCII trim note is now in Edges.
