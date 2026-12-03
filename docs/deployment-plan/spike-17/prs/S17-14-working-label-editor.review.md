# Review — S17-14 Working label editor

**Verdict:** Fits — Ready (after round-2 fixes)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-5 (answered): the Evidence graph already calls a card's label a "working label". The user chose a new noun for the handle: **research label** (user, 2026-12-03). Copy, keys, RPC (`SetResearchLabel`) and audit action (`set_research_label`) use it; the map gains a working rule.

## Writer's own calls
- D-3: `SetLabel` accepts any unmerged handle, association handles included; no primary-kind check.
- D-5: FFI method number 131; Go keeps the column's name, `canonicalentities.SetLabel`.
- D-7: the saved label reaches the header through the model (`ResearchLabelModel.saved`, read from the detail handle), not a new `ConclusionDetailBody` field.
- WL-5 in the brief: no success toast; the title changes in place.
- Out: no length cap or line-break rule for labels (matches `InsertTx`).
- Brief copy is draft; the board fixes the final wording (D-11).

## Round 1

### X-1 · blocker · The saved label has no route from the page to the header or the model
`ConclusionDetailBody` carries no label; the model is built in `init` before the handle exists; `saved` must be `""` for no label, nil only while unloaded.
**Answer:** Fixed — D-7 names the carrier: `ResearchLabelModel.saved` reads the page's `conclusionDetail` handle through `session.queryHandle`, nil while unloaded, `""` for none; the header computes the slot from `content.title` and `saved`. `ConclusionDetailBody` stays as is.

### X-2 · major · How the editor shows in the `.add` slot, and when the slot flips
**Answer:** Fixed — D-9: every slot opens with `begin()`; `.add` draws the `.line` editor while `draft.isOpen`; after a save the header redraws from the new slot with the draft closed.

### X-3 · major · Title-slot display and the Event title source are not pinned
`eventtitle.Choose` ranks label above type and place (`core/eventtitle/eventtitle.go` `Choose`), so a labeled Event with no name or participants is `.label`.
**Answer:** Fixed — T-2 adds a Place with no toponym and an Event with no participants, each asserting `title_source` label; T-2 now covers AC-1.4.

### X-4 · major · T-3 and T-4 can't be written from their rows alone
**Answer:** Fixed — T-4 names its fixture (`UnpromoteFlowTests.personPage()`, detail seeded in `FakeStore.seededConclusionDetails`) and its starting saved value; STEP-3 says FakeStore writes the label as sent into a seeded detail (no trim, the engine owns it).

### X-5 · minor · Choices left in the header (note spacing, resting alignment, Return/Escape, a11y wording, error text)
**Answer:** Fixed in part — STEP-5 says alignment and spacing follow the frames; macOS says Return and Escape come from `PVInlineEdit` (`onSubmit`, `.cancelAction`); the line's accessibility label is `researchLabelLine(label)`. Error text stays the existing `canonicalentities.invalid` message: no new code for one refusal the UI cannot normally reach.

### X-6 · minor · Checks that would not prove the step
**Answer:** Declined — STEP-3's build check is the precedent for a store method (`setPreferredLikeness` has no Swift GoStore test); the GoStore path is exercised by the manual check. STEP-5's check waits on the board by design. The non-ASCII trim note is now in Edges.

### M-1 · blocker · The slot rule trims the label again in Swift, a second normalizer
`conclusiontitle.Label` is the one normalizer (S17-16 D-2, D-7); Swift trims survive in `ConclusionSummaryDisplay.unsummarized` and `ReconciledValueRowModel.Opens.event`.
**Answer:** Fixed — D-2 says Swift never trims a label; D-6 tests a non-empty label; T-3's blank row is `""`; Deletes removes the two Swift trims (both writers now store normalized labels).

### M-2 · blocker · No kit field shows the editor at the title's size
`PVInput`'s largest font is `bodySmall`; the Source title edits with `PVTextArea(typography: .display)`.
**Answer:** Fixed — D-9: the title slot edits with `PVTextArea(typography: .display, lineLimit: 1...1)` and `.onSubmit`, the line with `PVInput`; brief inventory and WL-4 say the same; a Stop condition covers a typography `PVTextArea.Typography` lacks.

### M-3 · major · `showsRef` is written three times, S17-08 would add a fourth
**Answer:** Fixed — D-6 moves it to the `ConclusionDetailBody` extension; Deletes removes the three copies; STEP-5 lists the files.

### M-4 · major · `SetLabel` loads the whole graph node to check one column
**Answer:** Fixed — D-1 and the Go core row read one row with `GetTx`; missing or merged → `ErrInvalid`.

### M-5 · major · "Working label" already means the Evidence graph card's label
**Answer:** To user → answered: "research label" for the handle (see To user). Brief §2.1 says the board never uses "working label".

### M-6 · minor · One concept goes by four names
**Answer:** Fixed — one name once M-5 settled: `SetResearchLabel` / `set_research_label` / `setResearchLabel` / `ResearchLabelModel` / `ResearchLabelSlot` / `researchLabel*`; Go keeps `SetLabel`, the column's name.

### M-7 · minor · Facts written twice
**Answer:** Fixed — D-4 points at Current state; the Go core row no longer cites D-1–D-3; D-6 no longer points at Codebase fit.

### M-8 · nit · Effects registry comment becomes incomplete
**Answer:** Fixed — STEP-1 rewords it.

## Round 2

Maintainability (opus): **Fits**. Every round-1 answer checked against the code; no new blocker. Two wording notes (the unsaved entry's surface, where `showsRef` lands) are closed by X-7 and X-10 below. One pre-existing note, logged: `ConclusionSummaryDisplay.unsummarized` and `ReconciledValueRowModel.Opens.event` still choose label-or-ref in Swift with `isEmpty`, a copy of `conclusiontitle.Choose(false, …)`; this PR does not make it worse.

Executability (sonnet): **Ready with changes**.

### X-7 · blocker · The model's unsaved-work surface is described three ways
**Answer:** Fixed — D-10: `ResearchLabelModel.unsavedEntry` wraps `draft.unsavedEntry(label:)` with `unsavedResearchLabel`; the page installs `.pvUnsavedWork(.asked(label.unsavedEntry))`; Codebase fit lists `draft` as internal.

### X-8 · blocker · T-4's fixture is private to `UnpromoteFlowTests`
**Answer:** Fixed — T-4 copies `makeFixture()` and `personPage()` into the new file and seeds `seededConclusionDetails["h-maria"]` (entity label, no summary) before `navigation.go`.

### X-9 · major · Copying the Source title's `saveDisabled` would break clearing
**Answer:** Fixed — D-9: `saveDisabled` is false in every slot.

### X-10 · major · Moving `showsRef` leaves its protocol requirement
**Answer:** Fixed — D-6: the requirement goes; one rule in the extension; the kind tests stay.

### X-11, X-12 · minor
**Answer:** Fixed in part — D-7 names the `PVInlineDraft.text(saved:)` factory and why `saved` is non-nil while a slot shows; Deletes names the `PVProvenanceSheetContent` caller of `unsummarized`. The hint's placement, the Add button's accessibility label and Save/Cancel key reuse follow the board and the Strings list.

### X-13 · note
Logged.

## Cost
Plan: 3,821 words at round 1, 4,142 at the verdict (+8%).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 189k |
| 1 | executability | sonnet | 127k |
| 2 | maintainability | opus | 165k |
| 2 | executability | sonnet | 151k |
