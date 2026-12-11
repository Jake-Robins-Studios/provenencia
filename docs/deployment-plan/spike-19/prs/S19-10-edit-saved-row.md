# S19-10 — Edit a saved row on the card

**Status:** Draft
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D3](../design/S19-D3-card.md), board agreed 2026-12-10. Ships CD-20 (double-click, not a click on the value: map re-scope 2026-12-10)
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D3", frame `cd-9` ("Edit a saved value in place"); the board's file "S19-D3 board decisions.md", line **Rows**. Frame `cd-9` in words: § 6 macOS
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-09 ([#1242](https://github.com/Jake-Robins-Studios/provenencia/pull/1242)), landed; S19-D3 (board)
**Blocks:** S19-16
**Branch:** `s19-10-edit-saved-row`
**Version bump:** minor — a new action on the card: editing a saved row in place ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Editing a saved row"); [canvas README](../../../../macos/App/Features/GraphCanvas/README.md#input-mapping); [S19-08](S19-08-add-property-on-card.md) and [S19-09](S19-09-negative-row.md) (their **Landed** notes); working rules "The open row's draft is a `PVInlineDraft`", "The selected Citation is UI state, remembered per Artifact", "An Observation write patches its graph", "One brief covers the whole card"
**Planned:** 2026-12-11 against `main` @ `0726527`
**Review:** — (not reviewed yet)

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

A researcher fixes a saved row on the card itself: a double-click on a text, whole-number, term or yes-or-no row opens it in place as an open row in its value step, the old value in the field and selected. Return saves the change onto the row's own Citation and the row closes; Escape puts the row back as it was. A single click on a row now only selects the card: the click that went to the composer's edit goes. While the row is open the Citations control selects the row's Citation (user, 2026-12-11).

**Why now.** Dogfood bar 5's first half; S19-16 removes the composer's edit, today the only way to change a row.

**What stays.** Name, date and picture rows, and a bridge's rows, open the composer's edit on a double-click until their sheets and the bridge's open row land (S19-11, S19-12, S19-15; user, 2026-12-11). The composer's own edit. The row's context menu is S19-13's; its Edit runs this PR's action.

## 2. User stories

Data: John Hale (Person) with rows Age 42 (on CIT-7K2QM, Page 23), Occupation Farmer (term, on CIT-9PW4D, Page 23), Can read Yes, Residence "Hale farm" (on CIT-3XF8N, Page 24), Birth date abt. 1838. Page 23 is shown, CIT-7K2QM selected.

**US-1.** As a researcher, I double-click a saved row to change it on the card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Click the Age row once | The card is selected; nothing opens; the composer does not open |
| AC-1.2 | Double-click the Age row | The row opens in its place (`cd-9`): "AGE" title, field "42" with all of it selected, cursor in it; the rows below move by the height difference; no Add property row; card live |
| AC-1.3 | AC-1.2, type "43", Return | One `UpdateObservation` (Age 43 on CIT-7K2QM); "Saving", then the row reads "43" at rest; no fresh row; card selected, not live |
| AC-1.4 | AC-1.2, type "43", Escape | The row closes reading "42"; nothing written |
| AC-1.5 | AC-1.2, Return with "42" unchanged | The row closes; nothing written |
| AC-1.6 | AC-1.2, clear the field, Return | Nothing happens; the row stays open |
| AC-1.7 | AC-1.2, type "forty", Return | The row stays open with the error mark and its message, as an add does |
| AC-1.8 | Double-click Occupation; Return on "Miner" in the list | Occupation = Miner saved on CIT-9PW4D; row closes |
| AC-1.9 | Double-click Can read; type "n", Return | Can read = No saved |
| AC-1.10 | Double-click Occupation; check Negative; Return | Saved as NOT Farmer; the pill shows |
| AC-1.11 | Double-click Age, type "43", leave the graph by the sidebar | The window's "Discard changes?" names "Age on John Hale" |
| AC-1.12 | Double-click Occupation, check Negative only, leave the graph | The same question (a polarity change is unsaved work on an edit) |
| AC-1.13 | A new row open on Mary Hale with "Farm" typed; double-click John's Age | Mary's row closes with no question; John's Age opens |
| AC-1.14 | Double-click Birth date (a date), the Likeness, or a row on a bridge card | The composer's edit opens, as a click did before |
| AC-1.15 | A save of the edit fails | The row stays open with the error and the typed value |

**US-2.** As a researcher, the Citations control shows the Citation of the row I am editing.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Double-click Occupation (CIT-9PW4D, Page 23) | The control selects CIT-9PW4D; after the row closes it stays selected |
| AC-2.2 | Double-click Residence (CIT-3XF8N, Page 24) | The control shows Page 24 with CIT-3XF8N selected |
| AC-2.3 | Double-click Age (CIT-7K2QM, already selected) | No change in the control |

## 3. Scope

| In | Covered by |
| --- | --- |
| A double-click action in the canvas pointer | STEP-1, AC-1.1 |
| Saved rows on both card kinds run on a double-click | STEP-2, AC-1.1, AC-1.14 |
| The edit's unsaved-work rule | STEP-3, AC-1.11, AC-1.12 |
| The open row in a saved row's place (CD-20) | STEP-4, AC-1.2 |
| The controller's edit: open, Escape, save | STEP-5, AC-1.2 – AC-1.10, AC-1.13, AC-1.15 |
| The card action and the row's Citation | STEP-6, AC-1.14, AC-2.1 – AC-2.3 |
| The live row on an edit | STEP-7, AC-1.2 – AC-1.4 |

| Out | Home |
| --- | --- |
| The row's context menu and its Edit item | S19-13 (its Edit runs `editPropertyActionID`, D-2) |
| Editing a name or date row in its sheet | S19-11 |
| Editing a picture row in its sheet | S19-12 |
| Editing a bridge's rows inline | S19-15 |
| VoiceOver actions per row ("Actions, Edit") and rows as VoiceOver elements | S19-19 |
| Changing a saved row's Property | not planned (Delete and add, S19-13) |
| Moving a row to another Citation | S19-14 |

## 4. Current state

App paths are under `macos/App/` unless shown whole; tests under `macos/ProvenenciaTests/`.

| Area | Where | Today |
| --- | --- | --- |
| Pointer | `Features/GraphCanvas/GraphCanvasPointerController.swift` `mouseDown(gridPoint:windowPoint:shiftDown:)`, `mouseUp`; `GraphCanvasDocumentView.mouseDown(with:)`; `GraphCanvasHitTarget.swift` `GraphCanvasActionTarget` | Every action runs on any click; no click count |
| Row targets | `Features/EvidenceGraph/EvidenceSubjectCard.swift` `actionTargets(for:availability:dragOffset:layout:)`; `EvidenceBridgeCard.swift` `actionTargets` (the `extraObservations` loop) | Each saved row is an `editPropertyActionID` target run by a single click |
| Card action | `Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` `performCardAction` `default:` | An edit-property action returns `locations.composerLocation(forObservationID:subjectID:)` |
| Card layout | `EvidenceSubjectCardLayout.swift` `rows`, `add`, `init(placed:connectingFrom:orders:cardinalityByKey:openRow:width:)`, `stack(rows:add:)`, `restacked(rows:add:)`, `openRow`, `hitMap`; `EvidenceCardLayout.swift` `EvidenceCardShape.init(card:)`, `rows`, `openRow` | The open row is only ever at Add property's place |
| Part layouts | `EvidenceCardPartLayouts.swift` `EvidenceCardRowLayout.stacked(_:from:)`, `regions(of:)`; `EvidenceCardAddSlot` | Rows are saved rows only |
| Paint | `EvidenceCardView.swift` `paintSubject` (`switch layout.add.part`), `paintRows` (rows and the bracket from row indexes), `paintBridge`, `placeLive`, `applyAccessibility` | No open row among the rows |
| Open row value | `EvidenceCardOpenRow.swift` `EvidenceCardOpenRow`, `EvidenceCardRowStep.move(for:hasProperty:hasValue:)` | No edited Observation; Escape in the value step goes back |
| Controller | `EvidenceCardEntryController.swift` `draft` (`PVInlineDraft<ObservationRowValues>`), `open(subjectID:)`, `reopenOn`, `liveOpenRow`, `handle(_:)`, `submit()` | Adds only |
| Entry rules | `Features/Catalog/ObservationEntry/ObservationRowValues.swift` `init(saved:)`, `valueDiffers(from:)`, `updated(id:ref:property:vocabulary:)`, `trimmedValue()`; `ObservationEntryModel.updateObservation(_:depictionInput:)` | Nothing wrong; `valueDiffers` compares only whether a yes or no is picked |
| Live row | `EvidenceCardLiveRowView.swift` `rebuild()` | Builds the value step's control from the draft; nothing edit-specific |
| Citations | `EvidenceGraphCitationsModel.swift` `selectCitation(_:)` (shown Artifact only), `listedCitationsHandle`; `EvidenceGraphCitations.swift` `EvidenceGraphCitationMemory.selecting(citationID:artifactID:)` | No way to select a Citation of another Artifact |
| Store | `Platform/GenealogyStore.swift` `getCitation(projectDir:graphID:citationID:)`; `Platform/FakeStore.swift` `updateObservation` | The fake ignores `citationID`; Go's update matches `id` **and** `citation_id` (`core/database/observations/update.go`) |
| Docs | `Features/GraphCanvas/README.md` "Input mapping"; feature doc "Open questions" (editing from another Citation) | No double-click; the question open |
| Tests | `GraphCanvasPointerHitTestingTests`, `GraphCanvasEdgeGeometryTests` (`citedCardExposesPropertyEditAndDelete`), `EvidenceSubjectCardLayoutTests` (`openRowTakesAddPropertysPlace`, `restackingMovesThePartsBelow`), `EvidenceBridgeCardLayoutTests`, `EvidenceCardEntryControllerTests`, `EvidenceCardLiveRowHostedTests`, `EvidenceGraphModelTests` | Pin the add flow and single-click rows |

**Precedent.** A row draft carries its row id in its value and `saved` looks the row up by it: `SourceNoteEdit` in `Features/Sources/SourceNotesSection.swift` (`edit`). Copy that shape for the card's draft. The composer's row update (`CitationObservationRows`, `values.updated(…)` then `observation.citationID = …`, then `updateObservation`) is the write precedent. S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)) put the open row in the add slot; this PR puts it in a row slot, as its plan's Next adds named.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `GraphCanvasActionTarget.trigger: GraphCanvasActionTrigger = .click`. The pointer keeps the press's `clickCount` (the document view passes `event.clickCount`); on release a `.doubleClick` action runs only when that count is 2, after `onSelect`; any other click on it is a plain select. `.click` actions run as today. Hover and press paint are unchanged | Product-agnostic, in the kit that owns clicks | A double-click recognizer in the Evidence layer |
| D-2 | Every saved row target (subject and bridge) is `.doubleClick`; its id stays `editPropertyActionID`, so S19-13's Edit and the card's "Edit property" named action run the same action | One action, three ways in | A second action id |
| D-3 | `performCardAction`'s edit-property branch calls `entry.edit(observationID:subjectID:)`; when it returns false it returns the composer location as today (user, 2026-12-11). It opens inline only for a Subject card's row whose Property the vocabulary knows and whose `ObservationValueEditor` is `.text`, `.number`, `.term` or `.choice` | Sheet rows wait for S19-11, S19-12; bridges for S19-15 | Doing nothing on those rows |
| D-4 | The draft becomes `PVInlineDraft<EvidenceCardRowDraft>`: `observationID` (nil for a new row) and `values`. `saved` for an edit returns `ObservationRowValues(saved:)` of that Observation on the Subject's card, nil when the Observation or its Property is gone (the row closes); for a new row it is today's | The row-draft precedent (`SourceNoteEdit`) | A separate id property beside the draft |
| D-5 | Dirty: a new row by `valueDiffers` (unchanged, so S19-09's AC-1.10 holds); an edit by `ObservationRowValues.differsAsEdit(from:)`: trimmed text, trimmed whole-number text, term id, the yes or no itself, and polarity | A yes-to-no or a Negative flip is a change to a saved row | One rule for both: breaks S19-09 |
| D-6 | An edit opens in the value step on the saved values and has no property step. `move(for:hasProperty:hasValue:isEditing:)`: in the value step, Escape is `.close` when editing, `.back` otherwise | Escape cancels (map, `cd-9`); the Property of a saved row is not changed here | Escape back to a property step |
| D-7 | Return on an edit: not dirty → the row closes, no write; dirty and complete → `values.trimmedValue().updated(id:ref:property:vocabulary:)` with `citationID` the saved Observation's, through `entry.updateObservation`; `.saved` closes the row with no fresh row (user, 2026-12-11); a refusal or failure keeps it, as an add does. An empty value does nothing (`hasValue`) | No needless audited write | A fresh row after an edit |
| D-8 | Opening an edit while another row is open ends that row with no question, as Add property on another card does; mid-save it waits: `reopenOn` becomes `EvidenceCardRowTarget?` (`.add(subjectID:)`, `.edit(observationID:subjectID:)`). An edit of the Observation already open calls `draft.show()` | S19-08's rule for a second row | Asking first |
| D-9 | The open row takes the saved row's place: `EvidenceSubjectCardLayout.rows` holds `EvidenceCardRowSlot`s; the edited row is `.open`; `add` is nil while a row is edited, so Add property hides (user, 2026-12-11; `cd-9`). The new row's open row stays in the add slot. The open row has no hit region | One stack; the conflict bracket keeps its row indexes | Removing the edited row from `rows` (breaks the bracket) |
| D-10 | `EvidenceCardOpenRow.observationID: String? = nil`; `liveOpenRow` sets it from the draft | The layout's one input | — |
| D-11 | On an edit that opens, the graph model selects the row's Citation (user, 2026-12-11): none when it is selected; `citations.selectCitation(_:)` when the shown Artifact's list holds it; else one `store.getCitation(projectDir:graphID:citationID:)` and `citations.selectCitation(_:onArtifact:)` with its `artifactID`, only if that edit is still open. A failed read leaves the selection. It stays selected after the row closes | The researcher sees the Citation the edit writes to | Selecting from the cached lists only: other Artifacts' lists are not loaded |
| D-12 | An edit bumps `revealRequest` and warms the Property's terms for a term row, as `open` and `choose` do. The field's text is selected by AppKit's field editor when it takes focus; no code | `cd-9`: "the old value, selected" | Selecting in code |
| D-13 | The unsaved-work label, the "Saving" state, the error panel and the Negative checkbox are the add row's, unchanged; no new string | Same row, same words | — |

**Rules this plan bends.** None. The working rule "The selected Citation is UI state, remembered per Artifact" and feature §3 "Editing a saved row" record D-11 and D-7 (user, 2026-12-11), updated with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `GraphCanvasActionTrigger` *(new)* (`.click`, `.doubleClick`), `GraphCanvasActionTarget.trigger` | enum, field | `GraphCanvasActionTarget.help` | Extends it |
| `EvidenceCardRowDraft` *(new)* (`observationID: String?`, `values: ObservationRowValues`) in `EvidenceCardOpenRow.swift` | struct | `SourceNoteEdit` | Same shape, card's values |
| `EvidenceCardRowTarget` *(new)* in `EvidenceCardOpenRow.swift` | enum | `reopenOn: String?` | Replaces it |
| `EvidenceCardRowSlot` *(new)* (`.saved(EvidenceCardRowLayout)`, `.open(observationID: String, EvidenceCardOpenRowLayout)`; `height`, `saved`, `open`) in `EvidenceCardPartLayouts.swift` | enum | `EvidenceCardAddSlot` | A row's place, not Add property's |
| `ObservationRowValues.differsAsEdit(from:)` *(new)* | func | `valueDiffers(from:)` | An add's rule ignores polarity and the yes or no itself |
| `EvidenceCardEntryController.edit(observationID:subjectID:) -> Bool`, `editingObservationID: String?` *(new)* | funcs | `open(subjectID:)`, `liveSubjectID` | The edit's own start |
| `EvidenceGraphModel.selectRowCitation(_:observationID:)` *(new)* in `EvidenceGraphModel+CardActions.swift` | func | `beginDeleteCitation` (reads the store for a Citation) | — |
| `EvidenceGraphCitationsModel.selectCitation(_:onArtifact:)` *(new)* | func | `selectCitation(_:)` | Names the Artifact; writes `memory.selecting(citationID:artifactID:)` as the session's `selectFromComposer` does |
| `FakeStore.updatedObservations: [CatalogObservation]` *(new)* | test helper | `recordedCalls` | Records the `citationID` the Go write matches on |

**Builds on.** S19-08's open row, draft and live view; S19-09's checkbox; S19-23's patch (`updateObservation` already applies `.wroteEvidenceGraph`); S19-02's one stacking rule per kind.
**Deletes.** The single click's route from a saved row to the composer (by D-1, D-2). `EvidenceCardEntryController.reopenOn: String?` (replaced by `EvidenceCardRowTarget`). `restacked(rows:add:)`'s `[EvidenceCardRowLayout]` parameter becomes `[EvidenceCardRowSlot]` and `add` optional; its tests follow.
**Next adds.** S19-11 and S19-12: `edit` opens their sheets for `.sheet` rows instead of returning false. S19-13: the menu's Edit runs `editPropertyActionID`. S19-15: a bridge's rows become `EvidenceCardRowSlot`s and its targets call `edit`. S19-16 then has no caller of `composerLocation(forObservationID:)` from a card.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| An open row mid-card | `EvidenceCardView.placeLive`, `EvidenceGraphDocument.revealOpenRow`, `GraphCanvasItemLayer.applyLive` | `placeLive` reads `shape.openRow` (both places); the live view swaps on the same card id (`applyLive` content check); reveal reads the card frame |
| The edited Observation deleted or moved meanwhile (composer, S19-13) | `draft.saved` | Returns nil: the row reads closed, T-6 |
| A double-click on a live card's saved row | `GraphCanvasDocumentView.mouseDown` (`isOnLiveItem`) | The open row keeps the cursor on the first click; the second ends it (D-8) |
| Selecting a Citation on another Artifact | `EvidenceGraphCitationsModel`, `followShownArtifact` | As switching Artifact in the control does today |

### Scale

At the map's Scale (110 Subjects, about 5 Citations on an Artifact): a save is one `UpdateObservation` and one card patch (S19-23), no graph reload. Opening an edit on a row of another Artifact reads one Citation (`getCitation`, with its Observations, tens of rows); on the shown Artifact it reads nothing.

### Edges

- **Assumptions.** `paintRows`' bracket indexes rows by Observation order: the edited row keeps its index as an `.open` slot (T-2). `EvidenceGraphRows.write` upserts the edited row in place; a card's rows sort in `EvidenceGraphSnapshot.build`, so a changed value may sort elsewhere, as any write does today.
- **Neighbors.** A row that is the only Age: saves one value. One of two Birth dates: a date row, so the composer (AC-1.14). A negative row whose Property no longer offers a negative: no checkbox; `observation(property:vocabulary:)` writes positive when the value changed, as the composer does; unchanged, no write (D-7).
- **Removed inputs.** The Observation gone: the row closes (D-4). The Property gone from the vocabulary: `edit` returns false, or an open edit closes. The selected Citation gone: the edit does not need it.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no new list from outside the app.

### Schema

None — no catalog change.

### Go core

None — `UpdateObservation` exists.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Open row on a saved row | Snowflake, Extend | `EvidenceCardOpenRowLayout` in an `EvidenceCardRowSlot` | Same layout and paint as the add's value step |
| Value field, term picker, Negative | Canvas kit, Ship | `GraphCanvasInputView`, `GraphCanvasPickerView`, `GraphCanvasCheckboxView` | Unchanged |
| Error panel | Canvas kit, Ship | `GraphCanvasMessagePanel` | Its second call site, as the inventory says |
| Double-click | Canvas kit, Extend | `GraphCanvasPointerController` | D-1 |

Frame `cd-9` in words: John Hale's card, 264 pt, live (kind-ink border and 2 pt ring). Rows Name, two Birth dates with the bracket and "1 of 2 values", then the Age row open: the card's tint one step deeper, 2 pt kind-ink rules above and below, "AGE" in 9 pt mono caps at 10 pt from its top, the field under it flat on a 1 pt underline holding "42", selected, with the cursor. Sex, Occupation and Residence follow under it, then the footer (Promote) with no Add property row. VoiceOver: "Age, text field, 42".

### Strings

None — D-13. The card's "Edit property" named action keeps its words; it now opens the first row in place.

## 7. Steps

**STEP-1 — Double-click in the canvas**
Files: `GraphCanvasHitTarget.swift`, `GraphCanvasPointerController.swift`, `GraphCanvasDocumentView.swift`, `Features/GraphCanvas/README.md` (Input mapping row "Double-click on a `.doubleClick` action"). Skill: `add-ui-component`.
Do: D-1. `mouseDown(gridPoint:windowPoint:shiftDown:clickCount: Int = 1)`; `pendingClick` keeps it.
Check: T-1; `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasPointerHitTestingTests` passes.

**STEP-2 — Rows run on a double-click**
Files: `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`.
Do: D-2.
Check: T-3; `GraphCanvasEdgeGeometryTests` passes.

**STEP-3 — The edit's dirty rule**
Files: `ObservationRowValues.swift`.
Do: D-5's `differsAsEdit(from:)`.
Check: T-4.

**STEP-4 — The open row in a row's place**
Files: `EvidenceCardPartLayouts.swift`, `EvidenceSubjectCardLayout.swift`, `EvidenceCardLayout.swift`, `EvidenceCardOpenRow.swift` (D-10), `EvidenceCardView.swift`.
Do: D-9. `init` builds the saved rows, then swaps the slot whose `observationID` is `openRow.observationID` for `.open` (value step, `offersNegative` from the open row); `add` is nil then. `stack` places slots on hairlines as `stacked` does. `openRow` returns the `.open` slot's placed layout, else the add slot's. `hitMap` takes regions of saved slots only and no add region when `add` is nil. `EvidenceCardShape.rows` returns the saved rows (spoken text, likeness paths). `paintRows` takes slots, paints saved ones and draws the bracket over slots; `paintSubject` paints the `.open` slot with `paintOpenRow`. The bridge passes its rows as `.saved` slots.
Check: T-2; `EvidenceSubjectCardLayoutTests`, `EvidenceBridgeCardLayoutTests`, `EvidenceCardLayoutTests` pass.

**STEP-5 — The controller's edit**
Files: `EvidenceCardEntryController.swift`, `EvidenceCardOpenRow.swift` (`EvidenceCardRowDraft`, `EvidenceCardRowTarget`, `move(…isEditing:)`), `EvidenceCardLiveRowView.swift` (reads `draft.value?.values`), `Platform/FakeStore.swift` (`updatedObservations`), `EvidenceCardEntryControllerTests.swift`, `EvidenceCardEntryFixtures.swift`.
Do: D-4 – D-8, D-10, D-12. `submit()` branches on `observationID`: an edit runs D-7 and announces the written row's `EvidenceCardRowLayout.spoken`; an add is unchanged.
Check: T-5 – T-9; existing `EvidenceCardEntryControllerTests` pass.

**STEP-6 — The card action and the row's Citation**
Files: `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphCitationsModel.swift`.
Do: D-3, D-11. On `edit` → true: select the card's Subject when the selection is not it alone (as `addProperty` does, before `edit`), then `selectRowCitation`; return nil.
Check: T-10, T-11.

**STEP-7 — The live row on an edit**
Files: `EvidenceCardLiveRowView.swift`.
Do: nothing beyond STEP-5's read unless T-12 fails; the value step builds from the draft's saved values.
Check: T-12; `EvidenceCardLiveRowHostedTests` pass.

**STEP-8 — Docs**
Files: `../deployment-plan.md` (map row status), `../completed.md`, `../design/README.md` (S19-10 shipped CD-20), this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-10-edit-saved-row.md` reports no error.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period.

## 8. Tests

Swift Testing; fixtures from `EvidenceCardEntryFixtures` and the existing graph-model helpers.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `GraphCanvasPointerHitTestingTests` `aDoubleClickActionRunsOnTheSecondClickOnly` *(new)* | `.doubleClick` action: press-release count 1 → `onSelect`, no action; count 2 → `onSelect` then the action; a `.click` action at count 1 → the action | D-1, AC-1.1 |
| T-2 | Swift | `EvidenceSubjectCardLayoutTests` `anEditedRowOpensInItsPlace` *(new)* | 3 rows, the middle one 68 pt, `openRow.observationID` = it → slot 1 `.open`, 56 pt; slot 2 12 pt higher; `add` nil; `hitMap` has no region for it and no Add property; `openRow` is slot 1; a conflict run over slots keeps its indexes | D-9, AC-1.2 |
| T-3 | Swift | `GraphCanvasEdgeGeometryTests` `citedCardExposesPropertyEditAndDelete` *(extended)*, `bridgeRowsRunOnADoubleClick` *(new)* | Row targets `.doubleClick`; header Edit and Delete `.click` | D-2 |
| T-4 | Swift | `ObservationEntryModelTests` `differsAsEditComparesWhatASaveWrites` *(new)* | " 42 " vs "42" → false; Yes vs No → true; positive vs negative → true; term a vs b → true | D-5 |
| T-5 | Swift | `EvidenceCardEntryControllerTests` `anEditOpensOnTheSavedValues` *(new)* | `edit` Age → true; step `.value`; values = saved; `liveOpenRow.row.observationID` = it; not dirty; `revealRequest` +1. Date row → false | D-3, D-4, D-12, AC-1.2 |
| T-6 | Swift | `EvidenceCardEntryControllerTests` `anEditSavesOnItsOwnCitationAndCloses` *(new)* | Row on CIT-9PW4D, CIT-7K2QM selected, "43", submit → `updatedObservations.last` id, value 43, `citationID` CIT-9PW4D; no `addObservationsToCitation`; draft closed, no fresh row. `updateObservationError` set → row open with the error. Observation removed from the snapshot → `isOpen` false | D-4, D-7, AC-1.3, AC-1.15 |
| T-7 | Swift | `EvidenceCardEntryControllerTests` `anUnchangedEditWritesNothingAndEscapeCancels` *(new)* | Return on "42" → closed, no call; "43" then `.cancel` → closed, no call; empty then `.submit` → still open | D-6, D-7, AC-1.4 – AC-1.6 |
| T-8 | Swift | `EvidenceCardEntryControllerTests` `aNegativeFlipIsUnsavedWorkOnAnEdit` *(new)* | Edit Occupation, `setNegative(true)` → `.dirty`; submit → written polarity negative. A new row with only Negative → not dirty (unchanged) | D-5, AC-1.10, AC-1.12 |
| T-9 | Swift | `EvidenceCardEntryControllerTests` `anEditEndsAnotherRowAndWaitsForASave` *(new)* | Mary's row with "Farm"; `edit` John's Age → Mary's closed, John's open. Mid-save on Mary, `edit` → opens after the save | D-8, AC-1.13 |
| T-10 | Swift | `EvidenceGraphModelTests` `editPropertyOpensInPlaceOrInTheComposer` *(new)* | Text row → nil location, entry open on it, card selected; date row → composer location as before | D-3, AC-1.14 |
| T-11 | Swift | `EvidenceGraphModelTests` `editingSelectsTheRowsCitation` *(new)* | Row on CIT-3XF8N of Page 24 while Page 23 shown → after `getCitation`, memory shows Page 24 with CIT-3XF8N; row on the selected one → no `getCitation` call; read fails → selection unchanged | D-11, AC-2.1 – AC-2.3 |
| T-12 | Swift | `EvidenceCardLiveRowHostedTests` `editKeyFlow` *(new)* | Hosted card, `edit` Age: input text "42", field editor's selection the whole text; type "43", Return → row at rest reads 43; edit again, type, Escape → reads 43 | D-12, AC-1.2 – AC-1.4 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceSubjectCardLayoutTests`, `EvidenceCardLayoutTests`, `EvidenceCardEntryControllerTests`, `EvidenceCardLiveRowHostedTests`, `GraphCanvasEdgeGeometryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected, D-13)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] UI matches the brief inventory and frame cd-9; no new kit primitive
- [ ] Version bump minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief stays in spike-19/design/ (it gates later PRs); design/README.md notes S19-10 shipped
- [ ] Domain doc updated: canvas README (double-click, STEP-1)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On the dogfood project's 110-Subject Source, light and dark, at Regular and Wide:

1. AC-1.1, then AC-1.2 against `cd-9`; VoiceOver reads "Age, text field, 42".
2. AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7.
3. AC-1.8, AC-1.9, AC-1.10 on Promote: the Person's Occupation reads "not Farmer".
4. AC-1.11, AC-1.12 (Keep editing returns to the row), AC-1.13, AC-1.14.
5. AC-2.1, AC-2.2, AC-2.3 on a Source with two Artifacts.
6. Bar 5's first half: the pencil is gone and a double-click edits.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The first click of a double-click on a live card ends its row | `isOnLiveItem` keeps the cursor; D-8 ends it on the second; T-9, manual 4 |
| The bracket drifts while a conflicted row is edited | Slots keep indexes; T-2 |

**Stop and report if:**

- `NSEvent.clickCount` does not reach 2 on the canvas document view (a double-click arrives as two count-1 presses).
- A text or term saved row's Observation in the snapshot has an empty `citationID` or `ref`.
- The field editor does not select the text when the input takes focus, so T-12's selection needs code in the kit.
- Frame `cd-9` and an AC disagree.

## 12. Open questions

None.

## 13. PR

**Title:** S19-10 — Edit a saved row on the card
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-10-edit-saved-row.md`.
