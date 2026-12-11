# S19-11 — Name, date and structured values in a sheet

**Status:** Landed in #1252 (2026-12-11)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D4](../design/archive/S19-D4-value-sheet.md), board agreed 2026-12-11. Ships VS-1 – VS-8, VS-W1
**Board:** agreed 2026-12-11. The Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, canvas "Evidence graph canvas", section "Spike 19 · S19-D4", frames `vs-1`, `vs-2a`, `vs-2b`, `vs-3`, `vs-4`, `vs-5`; its notes are the board's file "S19-D4 board decisions.md". Each frame is described in words in § 6 macOS
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-09 ([#1242](https://github.com/Jake-Robins-Studios/provenencia/pull/1242)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), landed; S19-D4 (board agreed 2026-12-11)
**Blocks:** S19-15, S19-16
**Branch:** `s19-11-value-sheet`
**Version bump:** minor — a name or date is entered on the card ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Complex values open a sheet", "Editing a saved row"); [S19-10](S19-10-edit-saved-row.md) and [S19-08](S19-08-add-property-on-card.md) (their **Landed** notes); working rules "The row's key flow is property, Enter, value, Enter, and a fresh row", "The open row's draft is a `PVInlineDraft`", "The selected Citation is UI state, remembered per Artifact", "An Observation write patches its graph", "One Observation entry model, not a copy"
**Planned:** 2026-12-11 against `main` @ `3a3572c`
**Landed:** `main` was 0.81.2, so the bump is 0.81.2 to 0.82.0. The value sheet's Cancel is the sync `EvidenceCardEntryController.cancelValueSheet()`, which runs `handle(.cancel)`'s move (`EvidenceCardRowStep.move`) without an await, so `cancelSheet()` stays synchronous; Save is `handle(.submit)`. `EvidenceGraphSheet.canConfirm` and `isDirty` stay as properties for the sheets that read none of the open row, beside `canConfirm(row:)` and `isDirty(row:)`. `newTermPropertyLabel` became `EvidenceGraphModel.sheetLabels(propertyID:subjectID:)`. The saved date reads as the app displays it ("About 1838"), not "abt. 1838". `liveOpenRow.savedValue` is read only while the row is in the sheet. Split puts the cursor in the first part it made. `EvidenceGraphModelTests.editPropertyOpensInPlaceOrInTheComposer` became `editPropertyOpensInPlaceOrInTheSheet` and `propertyOptionsListOnlyWhatARowCanEdit` became `propertyOptionsListOnlyWhatTheCardEdits`. T-6 sets `addObservationsToCitationError`, as the suite does. `entryGraphModel` also seeds the Artifact `art-0` and selects `cit-1`. The picker mark and the gallery's marked options (`birth`, `death`) are as § 6.
**Review:** [`S19-11-value-sheet.review.md`](S19-11-value-sheet.review.md) — Fits with changes · Ready with changes, 1 round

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

A researcher enters a name or a date on a Subject card. Picking a name or date Property in the open row opens a sheet over the graph with the app's existing name or date editor and the cursor in its first field; Save writes the row on the selected Citation and a fresh Add property row opens, as a typed row does. A double-click on a saved name or date row opens the same sheet on its value; Save writes it onto the row's own Citation and the row closes. In the name editor, ⌥↑ and ⌥↓ move only the part whose row has the cursor (Spike 18 audit M27; user, 2026-12-11).

**Why now.** Dogfood bar 4 for names and dates. S19-15 (Connect's sheet) and S19-16 (the composer loses its Observation entry) wait on it.

**What stays.** Picture rows: not listed in the property step, and a double-click still opens the composer's edit until S19-12. A bridge's rows (S19-15). The composer's New observation dialog and its name and date fields until S19-16. The name and date editors' layout.

## 2. User stories

Data: John Hale (Person) with rows Age 42 on CIT-7K2QM, Name "John Hale" (no parts) on CIT-9PW4D, Birth date abt. 1838 on CIT-7K2QM, Likeness on CIT-7K2QM; all on Page 23, CIT-7K2QM selected. Person binds Name, Birth date, Occupation, Likeness.

**US-1.** As a researcher, I add a name or a date on a card through a sheet.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Add property; type "bir" | The list lists Birth date with a trailing "…" in faint mono; Age has none; Likeness is not listed (VS-1) |
| AC-1.2 | Return on Birth date | The date sheet opens: title "Birth date", subtitle "John Hale", cursor in the earliest Year; Save off; the row behind reads BIRTH DATE over "In the sheet" in faint italic, with no field, cursor or underline (VS-3, VS-6) |
| AC-1.3 | Type 1840 in Year; Save | One `AddObservationsToCitation` on CIT-7K2QM with Birth date 1840; the sheet closes; the card shows the row and a fresh open row in its property step with the cursor in it (VS-8) |
| AC-1.4 | Return on Name; type "John Henry Hale" in Form; Save | Name saved with form "John Henry Hale"; fresh row (VS-2) |
| AC-1.5 | AC-1.2, Cancel with nothing typed | The sheet closes with no question; the row is in its property step, "Birth date" in the field, cursor in it (VS-7) |
| AC-1.6 | AC-1.2, type 1840, Escape | "Discard changes?"; Discard → AC-1.5's row; Keep editing → the sheet stays with 1840 |
| AC-1.7 | AC-1.5, Return | The date sheet opens again, empty |
| AC-1.8 | AC-1.2, check Negative, Year 1840, Save | Saved negative; the row reads "NOT 1840" |
| AC-1.9 | AC-1.3 with the write failing | The sheet stays, 1840 kept, the engine's message in a danger Callout; no error panel on the card (VS-5) |
| AC-1.10 | AC-1.2, type 1840, click the sidebar | Nothing happens: the sheet is modal |

**US-2.** As a researcher, I change a saved name or date from its card.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Double-click Birth date | The date sheet opens on abt. 1838; the open row takes the saved row's place, reading "abt. 1838" in muted type with no field; the composer does not open; CIT-7K2QM stays selected |
| AC-2.2 | AC-2.1, Year 1839, Save | One `UpdateObservation` on CIT-7K2QM; the row closes reading "abt. 1839"; no fresh row |
| AC-2.3 | AC-2.1, Save with nothing changed | Nothing written; the row closes |
| AC-2.4 | AC-2.1, Cancel | No question; the row closes reading abt. 1838 |
| AC-2.5 | Double-click Name | The name sheet opens, Form "John Hale", cursor in Form; the Citations control selects CIT-9PW4D (S19-10's rule) |
| AC-2.6 | AC-2.5, Cancel with nothing changed | No question; nothing written |
| AC-2.7 | Double-click Likeness | The composer's edit opens, as today |

**US-3.** As a researcher, ⌥↑ and ⌥↓ in the name editor move the part I am on.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Name sheet, parts John · Henry · Hale, cursor in part 2's value, ⌥↑ | Henry is part 1, the cursor stays in Henry |
| AC-3.2 | Cursor in the Form field, ⌥↑ | No part moves; the cursor goes to the start of the field (macOS's own) |
| AC-3.3 | The composer's New observation dialog, same as AC-3.1 and AC-3.2 | The same |

## 3. Scope

| In | Covered by |
| --- | --- |
| Name and date Properties listed in the property step (VS-1) | STEP-1, STEP-6, AC-1.1 |
| The value sheet for a new row: open, save, fresh row (VS-2 – VS-5, VS-8) | STEP-3 – STEP-5, AC-1.2 – AC-1.4, AC-1.8, AC-1.9 |
| Cancel and Escape back to the property step; Discard question (VS-7) | STEP-3, STEP-4, AC-1.5 – AC-1.7 |
| A double-click on a saved name or date row opens the sheet; save onto its Citation | STEP-3, STEP-4, US-2 |
| Name and date compared as a save writes them | STEP-2, AC-2.3, AC-2.4, AC-2.6 |
| The open row behind the sheet (VS-6); the sheet at Wide (VS-W1) | STEP-6 |
| ⌥↑ / ⌥↓ on the focused part only (M27; user, 2026-12-11); the dead name dialog removed | STEP-7, US-3 |

| Out | Home |
| --- | --- |
| Picture Properties and the picture sheet | S19-12 |
| A bridge's rows | S19-15 |
| Removing the composer's name and date fields, its edit entry | S19-16 |
| The row's context menu Edit | S19-13 (runs this PR's action) |
| Date matches from the Citation's transcription in the date sheet | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Value editor table | `macos/App/Features/Catalog/ObservationEntry/ObservationValueEditor.swift` `ObservationValueEditor` | One `.sheet` case for date, name and depiction; `editsInline` cannot tell a name from a picture |
| Property step list | `ObservationVocabulary.swift` `rowPropertyOptions` | Filters by `editsInline`, so names and dates are not offered |
| Dirty and edit compare | `ObservationRowValues.swift` `valueDiffers`, `differsAsEdit` | `valueDiffers` ignores `nameDraft` and `dateDraft`, so a typed name on a new row is not unsaved work. `differsAsEdit` compares whole drafts: `NameValueDraft(from:)` mints new part `UUID`s on each read, so an unchanged name edit with parts reads dirty and writes; `DateValueDraft.showAdvanced` counts |
| Open row controller | `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` `start(of:)`, `choose(propertyID:)`, `submit()`, `onNewTerm` | `start` refuses a sheet row with `.refused(.sheet)`; `choose` enters the value step with no control for a sheet editor; `submit()` returns nothing |
| Live row | `EvidenceCardLiveRowView.swift` `syncMessage()` | `case .sheet, nil: break` builds no control; the error panel shows `liveOpenRow.row.error` |
| Open row value | `EvidenceCardOpenRow.swift` `EvidenceCardOpenRow` | No way to say the value is in a sheet |
| Card paint | `EvidenceCardView.swift` `paintOpenRow(_:open:style:painter:)` | Paints the value step's underline for a field the sheet case does not have |
| Card actions | `EvidenceGraphModel+CardActions.swift` `performCardAction` | `.sheet, .unavailable` → `composerLocation(forObservationID:subjectID:)` |
| Sheets | `EvidenceGraphSheet.swift` `EvidenceGraphSheet`; `EvidenceGraphModel+Sheets.swift` `cancelSheet`, `confirmNewTerm`; `EvidenceGraphModel.swift` `entry` (wires `onNewTerm`) | Three cases; `isDirty`, `canConfirm`, `isRunning(modelSaving:)` read only the case's own state |
| Sheet view | `EvidenceGraphView.swift` `body` (`.pvFormDialog`), `saveSheet()`, `.onChange(of: model.sheet)` refocus | Body is `EvidenceGraphNewTermForm` or `EvidenceGraphCreateForm` |
| Editors | `macos/App/Features/Names/NameValueEditorForm.swift` (`formFocus`, `partRow(at:)` `.keyboardShortcut(.upArrow/.downArrow, modifiers: .option)`); `macos/App/Features/Dates/DateValueEditorForm.swift` (`yearFocus`; draws its own `PVValueBox`) | Every part row's move buttons claim ⌥↑ / ⌥↓ whatever has focus (M27) |
| Composer host | `CitationComposerAuthoringBox.swift` `valueControls` (`.name`, `.date`) | Hosts both editors; reference only, not changed |
| Tests | `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift` `anEditOpensOnTheSavedValues` (expects `.sheet` for `obs-birth`); `ObservationEntryModelTests.swift` (editor table, `differsAsEdit`); `EvidenceGraphSheetTests.swift`; fixtures `ObservationEntryFixtures.swift` (`entryName`, `entryBirthDate`), `EvidenceCardEntryFixtures.swift` `EvidenceCardEntryHarness` | Cover today's refusal and compare |

**Precedent.** S19-08's New term sheet ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)): `onNewTerm` callback, a sheet case, `confirmNewTerm`, the form view switched in `EvidenceGraphView`, refocus on close. Copy that wiring; do not copy its own draft (D-1).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The sheet edits the controller's `draft`; `EvidenceGraphSheet.rowValue` carries only ids fixed at open, and its doc comment says so | Working rule "The open row's draft is a `PVInlineDraft`": one owner, which the unsaved-work check already reads | A draft copy in the case, as `.newTerm` has: two owners |
| D-2 | `ObservationValueEditor.sheet` carries its `ObservationValueSheet`; `offeredOnCard` is false only for `.sheet(.depiction)`. `rowPropertyOptions` and `start(of:)` read `offeredOnCard`; `editsInline` stays only for the live row's control | One table of editors; S19-12 deletes the one exception | A value-type filter in `ObservationVocabulary` |
| D-3 | The controller asks for the sheet through `onValueSheet`, as `onNewTerm` does, whenever its value step starts on a name or date: `choose(propertyID:)` and `open(.edit)`. The app always wires it; tests wire a recorder | The controller knows no view or graph | The graph model reading `open`'s result: misses `choose` |
| D-4 | `open(.edit)` on a name or date row returns `.opened`; `.sheet` now means "a sheet the card does not host yet" (a picture) and still leads to the composer | One opening path; S19-10's `selectRowCitation` runs as for any edit | A new `EvidenceCardOpening` case |
| D-5 | `handle(_:)` and `submit()` return `Bool`, `@discardableResult`: true when the row is done with what the sheet showed (`.close`, `.back`, a save that saved, an unchanged edit that closed, a save that ended mid-save by `closeAfterSave`); false for `.none`, a refused or failed save, and the `isSaving` guard | The sheet's Save and Cancel must know | Reading `draft.error` after the call |
| D-6 | The sheet's Save is `handle(.submit)` and its Cancel and Escape are `handle(.cancel)`, through `EvidenceCardRowStep.move`; the kit's dirty confirm comes first | The key-flow rule keeps one home: a new row goes back, an edit closes | A branch on `editingObservationID` in the graph model |
| D-7 | One projection `ObservationValueInput.Fields.written` compares a value as a save writes it: trimmed text and whole-number text, term id, boolean, `dateDraft.toInput()`, the name's `toInput()` form and parts. `valueDiffers` compares it; `differsAsEdit` compares it plus Subject, Property and polarity | `NameValueDraft(from:)` mints new part ids per read and `showAdvanced` is not written; one list S19-12 extends with the depiction | `Equatable` on the drafts; a list in each function |
| D-8 | `EvidenceGraphSheet`'s `isDirty`, `canConfirm` and `isRunning(modelSaving:)` take the open row's state, `EvidenceGraphSheet.RowState`, defaulting to empty; `.rowValue` reads it, the other cases ignore it. The model builds it: dirty `draft.isDirty`, can confirm `hasValue && !draft.isSaving`, running `draft.isSaving` | The row's state is the controller's; the enum keeps its own rules and tests | Enum reads answering `false` for `.rowValue` |
| D-9 | While `.rowValue` shows, the card's open row has no control and no error panel; the error shows in the sheet's danger `PVCallout` and is still spoken | One place to read it (VS-5) | Both |
| D-10 | On appear the form claims focus with `FocusClaim.claim`: the name editor's Form field through `formFocus`, the date editor's earliest Year through `yearFocus`, as `SourceDateForm` does | Feature §3 "the cursor in its first field" | The date's Kind control |
| D-11 | The form writes through the controller only: `setName(_:)`, `setDate(_:)` beside `setText`, and `setNegative(_:)`, each ignored while saving; Negative shows when `offersNegative` (names and dates are negatable, `core/propertymeta/propertymeta.go`) | Every write to the draft goes through a guarded controller method | Binding `draft.current` from the view |
| D-12 | `NameValueEditorForm` holds `@FocusState partFocus: NamePartFocus?` (`.value(UUID)`, `.type(UUID)`) on each part's `PVInput` and `PVSelect`; the move buttons take `keyboardShortcut(_: KeyboardShortcut?)`, non-nil only on the focused part's row. Add part and Split claim `.value(id)` with `FocusClaim.claim`, replacing `partValueToFocus` and `activateOnAppear` | Key equivalents run before the field editor, so the shortcut must exist only where it belongs (user, 2026-12-11); one focus mechanism | `onKeyPress`: the field editor takes ⌥↑ first |
| D-13 | `EvidenceGraphSheet.width` *(new)* is the dialog's width per case: 480 (today's default) for the others, 520 for `.rowValue` (the board; `SourceDateForm`'s width) | No width branch in the view | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ObservationValueSheet` *(new)*: `.name`, `.date`, `.depiction` | enum | `ObservationValueEditor` | The payload of its `.sheet` case |
| `ObservationValueEditor.offeredOnCard` *(new)* | property | `editsInline` | Different question (D-2) |
| `ObservationValueInput.Fields.written` *(new)* and its `Written` *(new)* `Equatable` struct | projection | `ObservationValueInput.isComplete`, `apply` | The per-type rules' owner |
| `EvidenceCardValueSheet` *(new)* `{ target: EvidenceCardRowTarget, propertyID, kind: ObservationValueSheet }` in `EvidenceCardOpenRow.swift` | struct | `ObservationNewTermDraft` | Holds no value (D-1) |
| `EvidenceCardEntryController.onValueSheet` *(new)* `((EvidenceCardValueSheet) -> Void)?`; `setName(_:)`, `setDate(_:)` *(new)* | callback, funcs | `onNewTerm`; `setText(_:number:)` | Same shapes |
| `EvidenceCardOpenRow.inSheet`, `savedValue: String?` *(new)* | fields | `offersNegative` | The card paints VS-6 from them: `savedValue` is an edit's value as it was, `ObservationValueDisplay.string(for:orders:)` of the saved Observation, nil on a new row |
| `GraphCanvasPickerView.markedValues: Set<String>` *(new)*, passed to `GraphCanvasPickerListView.show(…, marked:)` | property, param | `PVComboBoxOption.subtext` | `subtext` is matched as the user types and the canvas list does not paint it; the mark is not text to match |
| `EvidenceCardEntryController.sheetPropertyIDs()` *(new)* | read | `propertyOptions()` | The ids among the options whose editor is `.sheet`; the live row sets `markedValues` from it |
| `EvidenceGraphSheet.rowValue(EvidenceCardValueSheet)`, `RowState`, `width` *(new)* | case, struct, read | `.newTerm`, `identifierPrefix` | The enum is where the spike's sheets become cases |
| `EvidenceGraphSheet.copy(labels:)` *(changed from `copy(propertyLabel:)`)*: one lookup from a Property id and a Subject id to their labels | func | `copy(propertyLabel:)`, `EvidenceGraphModel.newTermPropertyLabel` | Widened, not doubled |
| `EvidenceGraphModel.rowSheetState` *(new)* in `+Sheets` | read | `newTermPropertyLabel` | Same file |
| `EvidenceGraphRowValueForm` *(new)* `macos/App/Features/EvidenceGraph/EvidenceGraphRowValueForm.swift` | view | `EvidenceGraphNewTermForm`; `CitationComposerAuthoringBox.valueControls` | The composer's view binds `CitationComposerModel` and goes in S19-16 |
| `NamePartFocus` *(new)* private in `NameValueEditorForm.swift` | enum | `partValueToFocus` | Replaces it (D-12) |
| `entryGraphModel(projectDir:graphID:observations:)` *(new, moved)* in `EvidenceCardEntryFixtures.swift` | test helper | private `graphModel()` in `EvidenceCardEntryControllerTests.swift` | Moved and widened: Birth date and `entryLikeness` bound to the Person, the observations on the graph; the old helper's callers use it |
| `entryLikeness` *(new)*; `entryObservation`'s `nameForm:`, `nameParts:`, `date:`, `valueDepictionID:` parameters *(new)* | fixtures | `entryBirthDate`, `entryObservation` | — |

**Builds on.** S19-08's sheet wiring; `ObservationRowValues` and `ObservationValueInput` already write names and dates; `EvidenceCardRowStep.move`; S19-10's edit path and `selectRowCitation`; S19-23's patch; `SourceDateForm`'s focus claim and danger Callout.
**Deletes.** `macos/App/Features/Names/NameValueFormDialog.swift` (`nameValueFormDialog`, `NameValueFormDialogMode`, its modifier) and `NameValueHostControl.swift`, which have no caller, with their eight strings: `L10n.NameValue.titleAdd`, `titleEdit`, `confirmAdd`, `confirmSave`, `cancel`, `summaryNotNormalized`, `summaryEdit`, `summaryAdd` (L10n and `Localizable.xcstrings`). `partValueToFocus` and the parts' `activateOnAppear`. The private `graphModel()` test helper. `anEditOpensOnTheSavedValues`'s `.sheet` expectation for `obs-birth`. `performCardAction`'s composer arm for names and dates (it stays for `.sheet`, a picture).
**Next adds.** S19-12: `.sheet(.depiction)` becomes offered, `Written` gains the depiction id, `.rowValue`'s form gains a picture body; `EvidenceCardOpening.sheet` and the composer arm go. S19-15: Connect's sheet is another case.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Name and date drafts on the card's `PVInlineDraft` | `ObservationRowValues.observation` / `updated` → `ObservationValueInput.apply` | Writes names and dates today for the composer |
| A sheet over the live card | `EvidenceGraphView.onChange(of: model.sheet)` refocus | Close → `entry.refocus()` → the fresh row's or the kept Property's picker |
| The row's Subject or Property leaves while the sheet shows (a reload) | `draft.isOpen` false | `RowState.canConfirm` false; Cancel's `handle(.cancel)` → `.close` ends it; the title reads its labels by id, empty if gone |
| `selectRowCitation` lands while the sheet shows | the Citations control behind the sheet | Accepted: it selects the row's Citation, as S19-10 does |
| `open` on the row already open | `draft.show()`, no `onValueSheet` | Unreachable for a sheet row: the sheet is modal while that row is open |

### Scale

At the map's Scale (110 Subjects): one write per Save, patched by S19-23 onto one card. No new read.

### Edges

- **Assumptions.** `PVInlineDraft.isDirty` re-reads `saved(opened)` each call, which rebuilds `NameValueDraft(from:)` with new ids: `written` is id-free (T-2).
- **Neighbors.** Text, number, term and yes-or-no rows open in place as before (S19-10's tests stay). A picture stays unlisted and goes to the composer (T-1, T-8). An empty new row is clean; a name with no parts, a name with parts, a point date and a range each read back clean; an incomplete date compares by its `toInput()` like any other (T-2).
- **Removed inputs.** None — no input is decided or excluded.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no list from outside data.

### Schema

None — no catalog change.

### Go core

None — the writes exist.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The value sheet | `PVFormDialog` via the graph's one `.pvFormDialog` | `EvidenceGraphView` | Body `EvidenceGraphRowValueForm` for `.rowValue`; `width:` from `EvidenceGraphSheet.width` |
| Name editor | `NameValueEditorForm` in `PVValueBox` | `Features/Names/` | Bound through `setName` |
| Date editor | `DateValueEditorForm` | `Features/Dates/` | Bound through `setDate` |
| Negative | `PVCheckbox` | the form | `L10n.EvidenceGraph.rowNegative`, help `rowNegativeHelp` |
| Save error | `PVCallout` danger | the form | `entry.draft.error`, as `SourceDateForm` shows its error |
| Row behind | `EvidenceCardOpenRowLayout`, `paintOpenRow` | `EvidenceCardView` | VS-6's stand-in in the layout's `field` rect when `inSheet`; no `negative` rect then (the sheet has it) |
| Property list mark | `GraphCanvasPickerListView` row | `Features/GraphCanvas/Kit/` | An ellipsis (U+2026) trailing in a marked row, `PVFont.nsMono(size: 11)`, `PVColor.textFaint`, the label's rect narrowed by its width and 6 pt; not spoken; a marked option in the kit gallery's picker section |

Copy: verbatim title the Property's label, verbatim subtitle the Subject's label, confirm `L10n.EvidenceGraph.editConfirm` ("Save"), cancel `createCancel`. Identifier prefix `evidenceGraph.rowValue`. Accessibility: the editors' own; the sheet's title names the Property.

The board's frames, in words:

- **`vs-1`** — the open row's property step with "bir" typed: the drawer lists Birth date highlighted, a trailing ellipsis (U+2026) in faint mono on it and on Name; typed Properties carry none. Order as S19-08 (not yet on the card, a hairline, then used). Likeness is not listed.
- **`vs-2a`** — the name sheet, empty, over the graph: 520 pt wide, centred over the window. Title "Name", subtitle "John Hale". The kit's name form as it is (Full form, Split into parts), the cursor in Full form; under it, left-aligned, the kit's checkbox "Negative"; footer Cancel, Save, Save off. Behind it the John Hale card stays live; its open row in the value step reads NAME over "In the sheet" in faint italic, with no field, cursor or underline.
- **`vs-2b`** — the same sheet filled: Full form "John Henry Hale" split into Given, Given, Surname, each part with ↑ ↓ ×, Add part and Stored as; Save on. About 720 pt tall with five parts; it does not scroll in a 900 pt pane.
- **`vs-3`** — the date sheet for an edit of Birth date in the middle of the card: the same sheet, title "Birth date", the kit's date form in its sunken value box (segmented Kind and Qualifier, Year/Month/Day, the time row, Calendar and phrase behind a link) on abt. 1838, the cursor in Year; Negative under it. Behind it the open row takes the saved row's place and reads BIRTH DATE over "abt. 1838" in muted regular type, no field.
- **`vs-4`** — the sheet alone in its states: the name sheet empty with Save off; a range, labelled Earliest and Latest; Save running (the kit's running state); a failed save, everything kept, the engine's message in a danger Callout above the buttons; Negative on in the name and the date sheet; an edit of a saved negative Name with Negative checked.
- **`vs-5`** — Wide: the sheet keeps 520 pt, centred; the canvas behind shows more cards.

Save is on when the Full form holds a name (`NameValueDraft.isValid`) or the date has at least one part and is valid (`DateValueDraft.isValid`), which is `hasValue` (D-8).

### Strings

`L10n.EvidenceGraph.rowInSheet` *(new)*: "In the sheet" (comment: the open row's words while its value is edited in the sheet over the graph). The list mark, an ellipsis (U+2026), is a glyph, painted verbatim, not a string.

## 7. Steps

**STEP-1 — The editor table offers names and dates**
Files: `ObservationValueEditor.swift`, `ObservationVocabulary.swift`, `EvidenceCardEntryController.swift` (`start(of:)` reads `offeredOnCard`, D-4), `ObservationEntryModelTests.swift`. Do: D-2. Check: T-1 passes; `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceCardEntryControllerTests` passes except `anEditOpensOnTheSavedValues`'s `obs-birth` line, which STEP-3 changes.

**STEP-2 — Values compare as written**
Files: `ObservationValueInput.swift`, `ObservationRowValues.swift`, `ObservationEntryModelTests.swift`. Do: D-7. Check: T-2 passes.

**STEP-3 — The controller opens and finishes a sheet row**
Files: `EvidenceCardOpenRow.swift`, `EvidenceCardEntryController.swift`, `EvidenceCardLiveRowView.swift`, `ObservationEntryFixtures.swift`, `EvidenceCardEntryFixtures.swift`, `EvidenceCardEntryControllerTests.swift`. Do: D-3, D-4, D-5, D-9, D-11's setters; `liveOpenRow` sets `inSheet` when the value step's editor is a sheet; `syncMessage` shows no panel then; the fixtures in Codebase fit. Check: T-3, T-4 pass; S19-10's tests pass.

**STEP-4 — The graph presents, saves and cancels it**
Files: `EvidenceGraphSheet.swift`, `EvidenceGraphModel.swift` (wire `onValueSheet`), `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphSheetTests.swift`, `EvidenceGraphRowValueTests.swift` *(new)*. Do: D-1, D-6, D-8, D-13, the `copy(labels:)` change; `cancelSheet` routes `.rowValue` to `handle(.cancel)` and sets `sheet = nil` on true; `confirmRowValue()` *(new)* runs `handle(.submit)` and does the same. Check: T-5 – T-10 pass.

**STEP-5 — The sheet's form**
Files: `EvidenceGraphRowValueForm.swift` *(new)*, `EvidenceGraphView.swift`. Skill: `add-ui-component`. Do: § 6 macOS; `saveSheet()` routes `.rowValue` to `confirmRowValue`; `.pvFormDialog` reads D-8's three with `model.rowSheetState` and the width. Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphRowValueTests` passes; AC-1.2 and AC-2.1 in the app.

**STEP-6 — The row behind and the list mark**
Files: `EvidenceCardOpenRow.swift`, `EvidenceCardEntryController.swift` (`liveOpenRow` sets `savedValue`; `sheetPropertyIDs()`), `EvidenceCardPartLayouts.swift` (no `negative` rect when `inSheet`), `EvidenceCardView.swift` (`paintOpenRow`), `EvidenceCardLiveRowView.swift` (no field or checkbox, and no focus taken, while `inSheet`; `markedValues`), `GraphCanvasPickerView.swift`, `GraphCanvasPickerListView.swift`, `macos/App/Features/GraphCanvas/Kit/Gallery/GraphCanvasKitGallery.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`. Do: `paintOpenRow` paints, in the `field` rect when `inSheet`, `savedValue` in `EvidenceCardFonts.value` and `PVColor.textMuted`, else `rowInSheet` in `PVFont.nsBody(size: 13, italic: true)` and `PVColor.textFaint`; the list mark as § 6's table says. Check: manual check 1–2; the gallery's picker shows the mark, light and dark.

**STEP-7 — The name editor: ⌥↑ / ⌥↓ on the focused part; the dead dialog goes**
Files: `NameValueEditorForm.swift`, `NameValueFormDialog.swift`, `NameValueHostControl.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-name-value`, `add-localized-string`. Do: D-12; the Deletes for `Features/Names/`. Check: `scripts/lint.sh` passes; manual check 4.

**STEP-8 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row; S19-12's scope entry names `ObservationValueSheet.depiction`, `Written`'s depiction id and `EvidenceCardOpening.sheet`), this plan, `design/S19-D4-value-sheet.md` → `design/archive/`, `design/README.md`. Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior; the subject is one full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `ObservationEntryModelTests.swift` `rowEditorsAndOptions` *(change)* | date → `.sheet(.date)`, name → `.sheet(.name)`, depiction → `.sheet(.depiction)`; `offeredOnCard` false only for the depiction; with Name used, `rowPropertyOptions` lists Can read, Occupation, then Name; a depiction Property passed as `personProperties` is not listed | AC-1.1, D-2 |
| T-2 | Swift | `ObservationEntryModelTests.swift` `writtenComparesWhatASaveWrites` *(new)*; `differsAsEditComparesWhatASaveWrites` *(change)* | empty vs empty → equal; a name with parts read twice from one Observation → equal; Form changed → differs; `showAdvanced` flipped → equal; year set → differs; " 42 " vs "42" → equal; `differsAsEdit` also differs on polarity | AC-1.6, AC-2.3, AC-2.6, D-7 |
| T-3 | Swift | `EvidenceCardEntryControllerTests.swift` `aNameOrDatePropertyAsksForTheSheet` *(new)* | `choose(Birth date)` → step `.value`, the recorder gets one `EvidenceCardValueSheet` (`.date`, Birth date's id, `.add`); `liveOpenRow.row.inSheet`; `setDate` with year 1840 → `hasValue`; `handle(.cancel)` → true, step `.property`, Property kept | AC-1.2, AC-1.5, D-3, D-6 |
| T-4 | Swift | same, `anEditOpensOnTheSavedValues` *(change)*, `anEditOfANameOrDateOpensTheSheet` *(new)* | `open(.edit(obs-birth))` → `.opened`, value step, the recorder gets `.edit`, `liveOpenRow.row.savedValue` "abt. 1838"; a new row's `savedValue` nil; `obs-likeness` → `.sheet`; on a new Person row `sheetPropertyIDs()` holds Name and Birth date, not Occupation | AC-1.1, AC-2.1, AC-2.7, D-4 |
| T-5 | Swift | `EvidenceGraphRowValueTests.swift` *(new)* `aSheetRowSavesAndOpensAFreshRow` | `entryGraphModel`; add Birth date, `setDate` year 1840, `confirmRowValue()` → true, one `addObservationsToCitation` on `cit-1` with year 1840, `model.sheet == nil`, step `.property` on a fresh row | AC-1.3 |
| T-6 | Swift | same, `aFailedSheetSaveKeepsTheSheet` | `store.script.fail(CoreMethod.addObservationsToCitation, with: WriteFailed())`, a private `WriteFailed` as `EvidenceCardEntryControllerTests` declares → false; sheet still `.rowValue`; `draft.error` set; `inSheet` true | AC-1.9, D-9 |
| T-7 | Swift | same, `cancellingASheetRow` | add: `cancelSheet()` → property step, Property kept, sheet nil, nothing written; edit of `obs-birth`: row closed, nothing written | AC-1.5, AC-2.4, D-6 |
| T-8 | Swift | same, `doubleClickOnANameOrDateRowOpensTheSheet` | `performCardAction` with `EvidenceSubjectCard.editPropertyActionID(observationID: "obs-birth")` → nil location, `sheet` is `.rowValue`; for `obs-likeness` → the composer location | AC-2.1, AC-2.7 |
| T-9 | Swift | same, `anUnchangedNameEditWritesNothing` | Name with parts: `rowSheetState.isDirty` false; `confirmRowValue()` → true, no `updateObservation`; reopened, `setName` with a new Form → dirty; `setNegative(true)` alone → dirty | AC-2.3, AC-2.6, D-7, D-8 |
| T-10 | Swift | `EvidenceGraphSheetTests.swift` `rowValueReadsTheRowAndItsLabels` *(new)* | `.rowValue` copy → title "Birth date", subtitle "John Hale", confirm "Save"; `canConfirm`, `isDirty`, `isRunning` follow `RowState`; the other cases' existing tests unchanged | AC-1.2, D-8 |

Must stay green: everything `scripts/gate.sh` runs; most at risk: `EvidenceCardEntryControllerTests`, `EvidenceCardLiveRowHostedTests`, `ObservationEntryModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a project with a Source whose graph has a Person cited with a Birth date, a Name with three parts and a Likeness; window at 1366 × 900, then stretched past 1600.

1. Add property, "bir", Return: the date sheet over the graph, cursor in Year; the row behind as the board's `vs-2a`/`vs-3`. Type 1840, Return: the row saves and a fresh row opens with the cursor in it (AC-1.2, AC-1.3, bar 4). Repeat with Name, typing "John Henry Hale" (AC-1.4). With the sheet open, click the sidebar: nothing happens (AC-1.10).
2. Escape with a year typed: "Discard changes?"; Discard returns to the property step with "Birth date" kept; Return opens the sheet again, empty (AC-1.6, AC-1.7). Check Negative, Year 1840, Save: the row reads "NOT 1840" (AC-1.8). Wide: the sheet keeps its width, centred (VS-W1).
3. Double-click the saved Birth date: its sheet; change the year, Save: the row reads the new date, no fresh row (AC-2.2). Double-click Name: Form filled, cursor in it, the Citations control selects the Name's Citation (AC-2.5); Cancel: no question. Double-click Likeness: the composer.
4. In the name sheet, cursor in part 2, ⌥↑: Henry moves to 1 and keeps the cursor (AC-3.1); cursor in Form, ⌥↑: nothing moves (AC-3.2). The same in the composer's New observation dialog (AC-3.3).
5. Light and dark; VoiceOver reads the sheet's title and the Negative checkbox.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The name editor fills parts on the Form field's blur, so tabbing out of an untouched name makes it dirty | Existing editor behaviour, as the composer has it; T-9 covers an untouched Save |
| The sheet's body re-reads the fresh row while it animates away | The title reads labels by id from the payload; manual check 1 looks for a flash in the body |

**Stop and report if:**

- Opening either editor with nothing typed changes the draft (T-2's clean case fails in the app: Cancel asks "Discard changes?").
- `keyboardShortcut(_: KeyboardShortcut?)` with nil on all but one row still moves a part with the cursor in the Form field (D-12 is wrong).
- A caller of `NameValueFormDialog.swift`, `NameValueHostControl` or one of the eight `L10n.NameValue` strings exists at your base.
- The board's frames and an AC above disagree.
- `EvidenceCardEntryController` no longer has `onNewTerm`, `start(of:)` or `submit()` as § 4 says.

## 12. Open questions

None.

## 13. PR

**Title:** S19-11 — Name, date and structured values in a sheet
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-11-value-sheet.md`.
