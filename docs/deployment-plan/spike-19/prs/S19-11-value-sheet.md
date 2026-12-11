# S19-11 — Name, date and structured values in a sheet

**Status:** Blocked — on board S19-D4
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D4](../design/S19-D4-value-sheet.md), board not agreed. Ships VS-1 – VS-8, VS-W1
**Board:** — (not drawn). Once agreed: the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, section "Spike 19 · S19-D4", frames `vs-1` – `vs-5`, each described in words in § 6 macOS when this plan moves to Planned
**Depends on:** S19-08 ([#1238](https://github.com/Jake-Robins-Studios/provenencia/pull/1238)), S19-09 ([#1242](https://github.com/Jake-Robins-Studios/provenencia/pull/1242)), S19-10 ([#1246](https://github.com/Jake-Robins-Studios/provenencia/pull/1246)), landed; S19-D4 (board)
**Blocks:** S19-15, S19-16
**Branch:** `s19-11-value-sheet`
**Version bump:** minor — a name or date is entered on the card ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3](../evidence-entry-on-cards.md#the-rows-key-flow) ("Complex values open a sheet", "Editing a saved row"); [S19-10](S19-10-edit-saved-row.md) and [S19-08](S19-08-add-property-on-card.md) (their **Landed** notes); working rules "The row's key flow is property, Enter, value, Enter, and a fresh row", "The open row's draft is a `PVInlineDraft`", "The selected Citation is UI state, remembered per Artifact", "An Observation write patches its graph", "One Observation entry model, not a copy"
**Planned:** 2026-12-11 against `main` @ `3a3572c`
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

A researcher enters a name or a date on a Subject card. Picking a name or date Property in the open row opens a sheet over the graph with the app's existing name or date editor and the cursor in its first field; Save writes the row on the selected Citation and a fresh Add property row opens, as a typed row does. A double-click on a saved name or date row opens the same sheet on its value; Save writes it onto the row's own Citation and the row closes. In the name editor, ⌥↑ and ⌥↓ move only the part whose row has the cursor (Spike 18 audit M27; user, 2026-12-11).

**Why now.** Dogfood bar 4 for names and dates. S19-15 (Connect's sheet) and S19-16 (the composer loses its Observation entry) wait on it.

**What stays.** Picture rows: not listed in the property step, and a double-click still opens the composer's edit until S19-12. A bridge's rows (S19-15). The composer's New observation dialog and its name and date fields until S19-16. The name and date editors' layout.

## 2. User stories

Data: John Hale (Person) with rows Age 42 on CIT-7K2QM, Name "John Hale" (no parts) on CIT-9PW4D, Birth date abt. 1838 on CIT-7K2QM, Likeness on CIT-7K2QM; all on Page 23, CIT-7K2QM selected. Person binds Name, Birth date, Occupation, Likeness.

**US-1.** As a researcher, I add a name or a date on a card through a sheet.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Add property; type "bir" | The list lists Birth date; Likeness is not listed (VS-1) |
| AC-1.2 | Return on Birth date | The date sheet opens: title "Birth date", subtitle "John Hale", cursor in the earliest Year; Save off; the row behind shows VS-6's stand-in (VS-3) |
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
| AC-2.1 | Double-click Birth date | The date sheet opens on abt. 1838; the open row takes the saved row's place; the composer does not open; CIT-7K2QM stays selected |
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
| ⌥↑ / ⌥↓ on the focused part only (M27; user, 2026-12-11) | STEP-7, US-3 |

| Out | Home |
| --- | --- |
| Picture Properties and the picture sheet | S19-12 |
| A bridge's rows | S19-15 |
| Removing the composer's name and date fields, its edit entry | S19-16 |
| The row's context menu Edit | S19-13 (runs this PR's action) |
| `NameValueFormDialog.swift` and `NameValueHostControl`, which have no caller | not planned here: a separate quick-pr |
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
| D-1 | The sheet edits the controller's `draft`; `EvidenceGraphSheet.rowValue` carries only what is fixed at open (Codebase fit) | Working rule "The open row's draft is a `PVInlineDraft`": one owner, and the unsaved-work check already reads it | A draft copy in the case, as `.newTerm` has — two owners |
| D-2 | `ObservationValueEditor.sheet` carries its `ObservationValueSheet`; `offeredOnCard` is false only for `.sheet(.picture)`, and `rowPropertyOptions` filters by it | One table of editors (its doc says so); S19-12 deletes the one exception | A value-type filter in `ObservationVocabulary` |
| D-3 | The controller asks for the sheet through `onValueSheet`, as `onNewTerm` does, whenever its value step starts on a name or date: `choose(propertyID:)` and `open(.edit)` | The controller knows no view or graph | The graph model reading `open`'s result — misses the `choose` path |
| D-4 | `open(.edit)` on a name or date row returns `.opened`; `.sheet` now means "a sheet the card does not host yet" (a picture) and still leads to the composer | One opening path; S19-10's `selectRowCitation` runs as for any edit | A new `EvidenceCardOpening` case |
| D-5 | `submit()` returns whether the row is done (saved, or an unchanged edit closed); the sheet closes only then | The sheet's Save must know; the add path already begins the fresh row | Reading `draft.error` after the call |
| D-6 | Cancel and Escape: a new row `back()`s (Property kept); an edit `close()`s. The kit's dirty confirm comes first | Working rule "The row's key flow is property, Enter, value, Enter, and a fresh row" (Escape steps back); S19-10 (an edit has no property step) | — |
| D-7 | A name or date compares by `toInput()`: part ids, `formTouched`, `partsHandEdited`, `showAdvanced` never count, in both `valueDiffers` and `differsAsEdit` | Compare as a save writes it (their own docs) | `Equatable` on the drafts |
| D-8 | The view reads `sheetIsDirty`, `sheetCanConfirm`, `sheetIsRunning` from the model; the enum's three reads go | `.rowValue`'s state is the controller's, which the enum cannot see | Enum reads that answer `false` for `.rowValue` |
| D-9 | While `.rowValue` shows, the card's open row has no control and no error panel; the error shows in the sheet | One place for the message (VS-5) | Both |
| D-10 | Cursor on open: the name editor's Form field (`formFocus`), the date editor's earliest Year (`yearFocus`) | Feature §3 "the cursor in its first field": the first field typed into | The date's Kind control |
| D-11 | The sheet's Negative is `PVCheckbox` bound to `isNegative`, shown when `offersNegative`; names and dates are negatable (`core/propertymeta/propertymeta.go`) | The row is a form with value and Negative (feature §3) | — |
| D-12 | ⌥↑ / ⌥↓ go on the move buttons of the part row whose value or type holds the editor's own focus, through `keyboardShortcut(_: KeyboardShortcut?)`; nil on every other row | Key equivalents run before the field editor, so the shortcut must exist only where it belongs (user, 2026-12-11) | `onKeyPress` on the row — an `NSTextField`'s field editor takes ⌥↑ first |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ObservationValueSheet` *(new)*: `.name`, `.date`, `.picture` | enum | `ObservationValueEditor` | Extends it: the payload of its `.sheet` case |
| `ObservationValueEditor.offeredOnCard` *(new)* | property | `editsInline` | `editsInline` stays: the live row and `start(of:)` read it |
| `EvidenceCardEntryController.onValueSheet` *(new)* `((EvidenceGraphRowValueSheet) -> Void)?` | callback | `onNewTerm` | Same shape |
| `EvidenceCardEntryController.valueSheet` *(new)* | read | `liveOpenRow` | The sheet's fixed facts from the draft: kind, Property label, Subject label, `isEdit` |
| `EvidenceCardOpenRow.inSheet` *(new)* | field | `offersNegative` | The card paints VS-6 from it |
| `EvidenceGraphRowValueSheet` *(new)* `{ kind: ObservationValueSheet, propertyLabel, subjectLabel, isEdit }` in `EvidenceGraphSheet.swift` | struct | `ObservationNewTermDraft` | Holds no value (D-1); the copy reads it while the sheet animates away |
| `EvidenceGraphSheet.rowValue(EvidenceGraphRowValueSheet)` *(new)* | case | `.newTerm` | The enum is where the spike's sheets become cases |
| `EvidenceGraphModel.confirmRowValue()`, `cancelRowValue()`, `sheetIsDirty`, `sheetCanConfirm`, `sheetIsRunning` *(new)* in `+Sheets` | funcs | `confirmNewTerm`, `cancelNewTerm` | Same file, same shape |
| `EvidenceGraphRowValueForm` *(new)* `macos/App/Features/EvidenceGraph/EvidenceGraphRowValueForm.swift` | view | `EvidenceGraphNewTermForm`; `CitationComposerAuthoringBox.valueControls` | The composer's view binds `CitationComposerModel` and goes in S19-16; this hosts the same two editors |
| `entryLikeness` *(new)* in `ObservationEntryFixtures.swift`, bound to the Person in `EvidenceCardEntryHarness` | fixture | `entryBirthDate` | — |

**Builds on.** S19-08's sheet wiring; `ObservationRowValues` and `ObservationValueInput` already write names and dates; S19-10's edit path and `selectRowCitation`; S19-23's patch.
**Deletes.** `EvidenceGraphSheet.isDirty`, `canConfirm`, `isRunning(modelSaving:)` and their tests in `EvidenceGraphSheetTests.swift` (moved to the model, D-8); `anEditOpensOnTheSavedValues`'s `.sheet` expectation for `obs-birth`; the `.sheet` arm of `performCardAction` for names and dates (picture only).
**Next adds.** S19-12: `.sheet(.picture)` becomes offered and `.rowValue`'s `kind` gains a picture body; `.sheet` in `EvidenceCardOpening` and the composer arm go. S19-15: Connect's sheet is another case.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Name and date drafts on the card's `PVInlineDraft` | `ObservationRowValues.observation` / `updated` → `ObservationValueInput.apply` | Writes names and dates today for the composer; `trimmedValue()` leaves them to `toInput()` |
| A sheet over the live card | `EvidenceGraphView.onChange(of: model.sheet)` refocus | Close → `entry.refocus()` → the fresh row's or kept Property's picker |
| The row's Subject leaves the graph while the sheet shows (a reload) | `draft.isOpen` false | `sheetCanConfirm` false; `confirmRowValue` closes the sheet with nothing written |

### Scale

At the map's Scale (110 Subjects): one write per Save, patched by S19-23 onto one card. No new read.

### Edges

- **Assumptions.** `PVInlineDraft.isDirty` re-reads `saved(opened)` each call, which rebuilds `NameValueDraft(from:)` with new ids: D-7 makes the compare id-free (T-2).
- **Neighbors.** Text, number, term and yes-or-no rows open in place as before (S19-10's tests stay). A picture stays unlisted and goes to the composer (T-1, T-8). A name with no parts, a name with parts, a point date and a range each round-trip unchanged as clean (T-2).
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
| The value sheet | `PVFormDialog` via the graph's one `.pvFormDialog` | `EvidenceGraphView` | Body `EvidenceGraphRowValueForm` for `.rowValue`; width per board (VS-4) |
| Name editor | `NameValueEditorForm` in `PVValueBox` | `Features/Names/` | `formFocus` claimed on appear (D-10) |
| Date editor | `DateValueEditorForm` | `Features/Dates/` | `yearFocus` claimed on appear |
| Negative | `PVCheckbox` | the form | `L10n.EvidenceGraph.rowNegative`, help `rowNegativeHelp` |
| Save error | `PVCallout` danger | the form | `entry.draft.error` |
| Row behind | `EvidenceCardOpenRowLayout`, `paintOpenRow` | `EvidenceCardView` | VS-6's stand-in when `inSheet` |
| Property list mark | `GraphCanvasPickerView` option | `EvidenceCardLiveRowView` | Only if the board draws one (VS-1) |

Copy from the payload: verbatim title `propertyLabel`, verbatim subtitle `subjectLabel`, confirm `L10n.EvidenceGraph.editConfirm` ("Save"), cancel `createCancel`. Identifier prefix `evidenceGraph.rowValue`. Accessibility: the editors' own; the sheet's title names the Property.

### Strings

None — new only if the board's VS-6 stand-in or VS-1 mark has words: then `L10n.EvidenceGraph.rowInSheet` / `rowOpensSheet` *(new)*, written when this plan moves to Planned.

## 7. Steps

**STEP-1 — The editor table offers names and dates**
Files: `ObservationValueEditor.swift`, `ObservationVocabulary.swift`, `EvidenceCardLiveRowView.swift` (`case .sheet` pattern), `ObservationEntryModelTests.swift`. Do: D-2. Check: T-1 passes.

**STEP-2 — Names and dates compare as written**
Files: `ObservationRowValues.swift`, `ObservationEntryModelTests.swift`. Do: D-7. Check: T-2 passes.

**STEP-3 — The controller opens and finishes a sheet row**
Files: `EvidenceCardEntryController.swift`, `EvidenceCardOpenRow.swift`, `EvidenceCardEntryControllerTests.swift`, `ObservationEntryFixtures.swift`, `EvidenceCardEntryFixtures.swift`. Do: D-3, D-4, D-5, D-9; `liveOpenRow` sets `inSheet` when the value step's editor is a sheet; `syncMessage` shows no panel then. Check: T-3, T-4 pass; S19-10's tests pass.

**STEP-4 — The graph presents, saves and cancels it**
Files: `EvidenceGraphSheet.swift`, `EvidenceGraphModel.swift` (wire `onValueSheet`), `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphSheetTests.swift`, `EvidenceCardEntryControllerTests.swift`. Do: D-1, D-6, D-8; `confirmRowValue` returns `await entry.submit()` and sets `sheet = nil` on true; `cancelSheet` routes `.rowValue`. Check: T-5 – T-9 pass.

**STEP-5 — The sheet's form**
Files: `EvidenceGraphRowValueForm.swift` *(new)*, `EvidenceGraphView.swift`. Skill: `add-ui-component`. Do: the inventory rows above; `saveSheet()` routes `.rowValue` to `confirmRowValue`; `.pvFormDialog` reads D-8's three. Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceCardEntryControllerTests` passes; AC-1.2 and AC-2.1 in the app.

**STEP-6 — The row behind and the list mark, from the board**
Files: `EvidenceCardView.swift`, `EvidenceCardLiveRowView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`. Do: VS-6 and VS-1 as § 6 describes once the board is agreed. Check: manual check 1–2.

**STEP-7 — ⌥↑ / ⌥↓ on the focused part**
Files: `NameValueEditorForm.swift`. Skill: `add-name-value`. Do: D-12: a `@FocusState` over part ids for each row's value `PVInput` and type `PVSelect` (both take `focus: PVFieldFocus`); the move buttons' shortcut is set only for the focused part. Check: manual check 4.

**STEP-8 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row; S19-12's scope entry names `ObservationValueSheet.picture` and `EvidenceCardOpening.sheet`), this plan, `design/S19-D4-value-sheet.md` → `design/archive/`, `design/README.md`. Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior; the subject is one full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `ObservationEntryModelTests.swift` `rowEditorsAndOptions` *(change)* | date → `.sheet(.date)`, name → `.sheet(.name)`, depiction → `.sheet(.picture)`; `offeredOnCard` false only for the picture; `rowPropertyOptions` with Name used lists Name last, after Can read and Occupation; a depiction Property is not listed | AC-1.1, D-2 |
| T-2 | Swift | `ObservationEntryModelTests.swift` `differsAsEditComparesWhatASaveWrites` *(extend)*, `valueDiffersCountsANameOrADate` *(new)* | a name with parts read twice from one Observation → not differing; Form changed → differs; `showAdvanced` flipped → not; year set → differs; an add with Form typed → `valueDiffers` true; with nothing → false | AC-2.3, AC-2.6, AC-1.6, D-7 |
| T-3 | Swift | `EvidenceCardEntryControllerTests.swift` `aNameOrDatePropertyAsksForTheSheet` *(new)* | `choose(Birth date)` → step `.value`, `onValueSheet` once with `.date`, "Birth date", "John Hale", not edit; `liveOpenRow.row.inSheet`; `back()` keeps the Property | AC-1.2, AC-1.5, D-3, D-9 |
| T-4 | Swift | same, `anEditOpensOnTheSavedValues` *(change)*, `anEditOfANameOrDateOpensTheSheet` *(new)* | `open(.edit(obs-birth))` → `.opened`, value step, `onValueSheet` with `isEdit`; `obs-likeness` → `.sheet` | AC-2.1, AC-2.7, D-4 |
| T-5 | Swift | same, `aSheetRowSavesAndOpensAFreshRow` *(new)* | add Birth date, year 1840, `confirmRowValue()` → true, one add on `cit-1` with year 1840, `model.sheet == nil`, step `.property` on a fresh row | AC-1.3 |
| T-6 | Swift | same, `aFailedSheetSaveKeepsTheSheet` *(new)* | the add fails → false; sheet still `.rowValue`; `draft.error` set; `liveOpenRow` shows it to the sheet only (`inSheet`) | AC-1.9, D-9 |
| T-7 | Swift | same, `cancellingASheetRow` *(new)* | add: `cancelSheet()` → property step, Property kept, nothing written; edit: row closed, nothing written | AC-1.5, AC-2.4, D-6 |
| T-8 | Swift | same, `doubleClickOnANameOrDateRowOpensTheSheet` *(new)* | `performCardAction` on Birth date's edit action → nil location, `sheet` is `.rowValue`; on Likeness → the composer location | AC-2.1, AC-2.7 |
| T-9 | Swift | same, `anUnchangedNameEditWritesNothing` *(new)* | Name with parts edited, `confirmRowValue()` untouched → true, no update; `sheetIsDirty` false before, true after a Form change, true after Negative | AC-2.3, AC-2.6, D-7, D-8 |
| T-10 | Swift | `EvidenceGraphSheetTests.swift` `rowValueCopyReadsThePayload` *(new)* | `.rowValue` copy → title "Birth date", subtitle "John Hale", confirm "Save" | AC-1.2 |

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
| The sheet's body re-reads the fresh row while it animates away | The copy reads the payload; manual check 1 looks for a flash |

**Stop and report if:**

- Opening either editor with nothing typed changes the draft (T-2's clean case fails in the app: Cancel asks "Discard changes?").
- `keyboardShortcut(_: KeyboardShortcut?)` with nil on all but one row still moves a part with the cursor in the Form field (D-12 is wrong).
- The board's frames and an AC above disagree.
- `EvidenceCardEntryController` no longer has `onNewTerm`, `start(of:)` or `submit()` as § 4 says.

## 12. Open questions

None.

## 13. PR

**Title:** S19-11 — Name, date and structured values in a sheet
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-11-value-sheet.md`.
