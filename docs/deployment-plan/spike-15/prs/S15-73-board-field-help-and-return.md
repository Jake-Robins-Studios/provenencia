# S15-73 — Board fields explain themselves and Return saves

**Status:** Blocked — on board S15-D40
**Spike / slice:** Spike 15 · Slice 10 — board keyboard and help
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D40](../design/S15-D40-board-field-help.md), board not drawn yet
**Board:** — (when agreed: the Source Detail and Citation Composer boards' `d40-*` frames, recorded here and on the brief's Board line; the implementer opens the links)
**Depends on:** S15-D40. Built on S15-39 (#1035), S15-41 (#1045), S15-66 (#1062), all landed
**Blocks:** —
**Branch:** `s15-73-board-field-help-and-return`
**Version bump:** minor, 0.63.0 (today's `VERSION`) → **0.64.0** (or the next minor after `main`'s when you rebase): boards explain their fields and save on Return ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** working rules "Board tooltips open from the keyboard", "A field's description is behind an ⓘ", "The Add field row explains its picked field", "Return on a suggestion moves to the next suggestion", "Return saves an inline value edit", "One metadata board" ([`../deployment-plan.md`](../deployment-plan.md#working-rules))
**Planned:** 2026-12-01 against `main` @ `9f5160d`
**Review:** [`S15-73-board-field-help-and-return.review.md`](S15-73-board-field-help-and-return.review.md) — round 1: maintainability Fits with changes, executability Ready with changes; two answers from the user (2026-12-01)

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

A researcher filling a board does not know what every field means, and types values one row at a time with the mouse. After this PR a described field has an ⓘ beside its name (hover, Tab and Space, or VoiceOver read its description), the Add field row explains the field it picked the same way, Return on a suggested row saves it and moves to the next suggested row, and Return in a value's inline edit saves it. From the user's request of 2026-11-26; descriptions stay behind a control, never drawn on the page (user, 2026-12-01).

**Why now.** Slice 10 closes the board's keyboard gaps; S15-41 landed the board's focus enum this PR needs.

**What stays.** The picker's list (label and key), its width and filter. Tab order between existing controls. The Save button's click (no focus move). Every other text area's Return. Resting values' own tooltips.

## 2. User stories

**US-1.** As a researcher, when I wonder what a field holds, I open its ⓘ so that I fill it as the citation wants.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Census Source, Jurisdiction saved (seeded description) | An ⓘ beside its name; hover shows the description; Tab reaches it, Space opens the card, Escape closes it |
| AC-1.2 | A researcher's field with description "" or "  " | No ⓘ; the input has no description hint |
| AC-1.3 | Suggested Schedule and inherited Repository rows; Provider in inline edit | Each has its ⓘ (FH-1, FH-6) |
| AC-1.4 | VoiceOver on Jurisdiction's ⓘ; then on the suggestion input of possibly required Creator with a waiting Supplied | ⓘ: "About Jurisdiction", hint the description. Input hint: description, then "Or fill in …", then "Supplied when saved" |
| AC-1.5 | Add field: open the picker; pick Jurisdiction; pick a field with no description | List rows show label and key only; ⓘ beside the picker with Jurisdiction's description, the value input's hint is the description; no ⓘ |
| AC-1.6 | A URL value at rest | Still says "Open link" on hover |

**US-2.** As a researcher, when I fill suggestions from the keyboard, Return saves and takes me to the next one.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Suggestions Schedule, Repository (inherited), Line, Page; type "Population" in Schedule, Return | Schedule saves; focus is in Line's input |
| AC-2.2 | In Page (the last), type "12", Return | Saves; no input takes focus |
| AC-2.3 | Return on a value the engine refuses, or a failed write, or an empty input | Focus stays in the row; a refusal shows its error; in a sheet, an empty input's Return does not confirm the sheet (user, 2026-12-01) |
| AC-2.4 | Type in Schedule, click **Save** | Saves; focus does not move to Line |
| AC-2.5 | Same on a draft board (Artifact sheet in add mode) | Same as AC-2.1 |
| AC-2.6 | Type in a suggestion inside a sheet, Escape | Text clears; the sheet stays open |

**US-3.** As a researcher, Return saves a value I am editing.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Edit saved Provider "Ancestors" → "Ancestors.com", Return | Saves; the edit closes |
| AC-3.2 | In the edit, ⌥Return | A line break is typed |
| AC-3.3 | Return with the text unchanged; with the text emptied | Both close the edit and write nothing; emptied puts the saved text back, as Cancel (the kit's inline-edit rule, user 2026-12-01) |
| AC-3.4 | Inherited Repository's override edit, type, Return | The override saves |
| AC-3.5 | The Source description area, Return | A newline, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| FH-1, FH-2, FH-3, FH-5, FH-6: the ⓘ in `MetadataBoardLabel` on every row kind | STEP-6, AC-1.1 – AC-1.3 |
| The description as the typing inputs' hint, through one helper | STEP-5, AC-1.4 |
| FH-4: the Add field row's ⓘ and value hint | STEP-7, AC-1.5 |
| FH-W1 | STEP-6, manual check |
| Return on a suggestion saves and focuses the next | STEP-3, STEP-4, US-2 |
| `PVTextArea` `onReturn`; Return saves an inline edit | STEP-1, STEP-2, US-3 |
| `add-ui-component` and DesignSystem README updates | STEP-8 |

| Out | Home |
| --- | --- |
| A description drawn on the page, or in the picker's rows | not planned (user, 2026-12-01) |
| Any change to `PVComboBox` or `PVHelpIcon` | not planned |
| An ⓘ on the Source type page's suggestion picker or a card's read-only details | not planned |
| Return moving focus after an inline edit or the Add field row | not planned |
| `onReturn` on any other text area | not planned: each is its own call |
| Keyboard reorder of saved rows | S15-51 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board view | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `MetadataBoardView` | Holds `@FocusState focus: MetadataBoardFocus?` and `moveFocus(_:)`; the suggestion rows' `onSave` calls `board.save` for both Return and Save |
| Label | same file, `MetadataBoardLabel` | 132pt name column with the status dot and the list-below icon; no ⓘ. Callers hide the whole label from VoiceOver (`.accessibilityHidden(true)` on suggestion and inherited rows, `(entry.mark != nil)` on `savedRow`), which would hide an ⓘ inside it |
| Suggestion row | same file, `MetadataBoardSuggestionRow` | `PVInput(focus: valueFocus)` `.onSubmit { onSave(draft) }`; hint joins `entry.boardChainHint` and `caption` inline |
| Inherited row | same file, `MetadataBoardInheritedRow` | Its edit is `MetadataBoardTextEditor` with `editHint: metadataInheritedHint` on the pencil |
| Inline edit | same file, `MetadataBoardTextEditor` | `PVTextArea(lineLimit: 1...6)`, hint `caption ?? ""`; doc comment "Return is a newline; Save saves." |
| Add row | same file, `MetadataBoardAddRowView` | `PVComboBox` plain rows from `board.fieldComboOptions` (label, key subtext); value `PVInput` with no hint; no ⓘ |
| Focus enum | `macos/App/Features/MetadataBoard/MetadataBoardFocus.swift` | `.value`, `.valueMark`, `.addField`: enough, unchanged |
| Chain hint | `macos/App/Features/MetadataBoard/MetadataBoardMarkKind+Board.swift` `CatalogMetadataEntry.boardChainHint` | One of the parts the new helper joins |
| Model | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `save(fieldID:) async` | Answers nothing; the private `write` answers `Bool`. No `saveSuggestion` |
| Text area | `macos/App/DesignSystem/Components/TextArea/PVTextArea.swift` `PVTextArea`, `PVTextEditorInsetClearer`, `PVTextEditorInsetView.setTabCallbacks`, `PVTextAreaTabRouting`, `PVTextAreaTabRouter.textView(_:doCommandBy:)` | Completion session first, then Tab routing; `insertNewline:` goes to the wrapped delegate (a newline). No `onReturn` |
| Help icon | `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift` `PVHelpIcon(icon:label:help:cardEdge:)` | The kit ⓘ; used by `SourcePageMetadataView` and `SourceFields`, unchanged here |
| Inline edit | `macos/App/DesignSystem/Components/InlineEdit/PVInlineEdit.swift` `submitFromKeyboard` (private), `.pvSheetInnerEdit(isEditing)` | The kit's Return rule (Save, or Cancel when Save is disabled) reaches only a single-line editor's `.onSubmit`; a `PVTextArea` editor never submits. Its open edit already makes the sheet's default button give up Return |
| Next row after a write | `MetadataBoardModel.rowOrder`, `focusFieldID(after:in:)` | The scan to share (D-3) |
| Blank text | `macos/App/Features/Workspace/WorkspaceLocationLabels.swift` `String.trimmedNonEmpty` | The app's blank-text rule |
| Fixture | `macos/ProvenenciaTests/CatalogFixtures.swift` `catalogMetadataField` | Hard-codes `description: ""` |
| Field | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataField.description` | On every entry and in `host.fields` |
| Tests | `macos/ProvenenciaTests/MetadataBoardModelTests.swift` (`TestMetadataBoardHost`, `saveFillsSuggestionThenReportsWrite`, `rereadRowsResetsDrafts` for a `MetadataDraftHost`); `PVTextAreaTests.swift` (`RouterFixture`, `routerMovesForTabAndForwardsEverythingElse`) | Patterns to copy |

**Precedent.** S15-41 (#1045): `choose(_:fieldID:)` notes `board.rowOrder` before the write and focuses what `focusFieldID(after:in:)` answers through `moveFocus`; copy that shape for Return. Tab routing in `PVTextAreaTabRouter` (S15-50, #862) is the shape for `onReturn`, and `tabAndBacktabCallTheNeighbourWhenSet` the test to copy.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PVTextArea` takes `onReturn: (@MainActor () -> Void)? = nil`, carried with the Tab claims through `setTabCallbacks`, renamed `setKeyCallbacks(onTab:onBacktab:onReturn:)`, to `PVTextAreaTabRouter.onReturn`. The selector rule is `PVTextAreaTabRouting.returnsToCaller(_:)` *(new)*: true for `insertNewline:` only. `doCommandBy` asks the completion session first, then calls `onReturn` and answers true; ⌥Return (`insertNewlineIgnoringFieldEditor:`) still reaches the wrapped delegate. The router's doc comment says so | Working rule "Return saves an inline value edit"; key rules stay pure beside `movesFocus` | A board-side key monitor |
| D-2 | `PVInlineEdit`'s keyboard rule moves into `PVInlineEditKeyboard.submit(isSaving:saveDisabled:save:cancel:)` *(new, internal static)*, which `submitFromKeyboard` calls. `MetadataBoardTextEditor` passes `onReturn` that calls it with its own `isSaving`, `saveDisabled`, Save and Cancel closures | One Return rule for every inline edit; empty Return closes as Cancel (user, 2026-12-01) | A board rule that ignores an empty Return |
| D-3 | `save(fieldID:)` becomes `@discardableResult … -> Bool` (true only when a write stored it). `saveSuggestion(fieldID:) async -> String?` notes `rowOrder`, calls `save`, and on true answers the first id after `fieldID` in the noted order that is in `suggested` with `inherited == nil`; nil otherwise, also when `fieldID` is no suggestion. The scan is a private `firstFieldID(after:in:where:)` *(new)* that `focusFieldID(after:in:)` also calls for its "row after" step | The map rule's signature; one "noted order, first still present" scan | A second scan in `saveSuggestion` |
| D-4 | The suggestion row takes `onReturn: (String) -> Void` beside `onSave`: `.onSubmit` calls it, the Save button calls `onSave`. The view's `onReturn` sets the draft, awaits `saveSuggestion`, and calls `moveFocus(.value(next))` when non-nil. The row raises `.pvSheetTakesReturn(valueFocus.isActive())` beside its inner-edit signal, so an empty focused input never confirms a sheet | Only Return moves focus (rule); a focused suggestion takes Return (user, 2026-12-01) | One closure with a flag; Return reaching Confirm |
| D-5 | `MetadataBoardLabel` takes `field: CatalogMetadataField` in place of `text:`, `nameHidden: Bool = false` and `helpIdentifier: String` (the caller's `<prefix>.<fieldID>.help`). It draws `field.label` and, when `field.boardHelp` is non-nil, `PVHelpIcon(icon: .info, label: L10n.Sources.metadataFieldHelpLabel(field:), help:)` with that identifier; it hides only the name. `savedRow` passes `nameHidden: entry.mark != nil`; the suggestion and inherited rows pass `true`; each drops its own `.accessibilityHidden` on the label | One place draws every row's ⓘ; an ⓘ inside a hidden label is unreachable | `text:` plus `help:`; an ⓘ per row view |
| D-6 | `CatalogMetadataField.boardHelp: String?` *(new)* is `description.trimmedNonEmpty` | AC-1.2; the app's blank-text rule | A new trim check |
| D-7 | `CatalogMetadataEntry.boardInputHint(caption: String?) -> String` *(new)*, beside `boardChainHint`, joins `field.boardHelp`, `boardChainHint` and `caption` with a space, skipping nil. The suggestion input and `MetadataBoardTextEditor`'s area speak it; the Add row's value input speaks `addRowField?.boardHelp ?? ""`; the inherited row's pencil keeps `metadataInheritedHint` alone | The rule's one hint helper with its order fixed; the pencil opens the input that speaks it | A free-form joiner each caller orders |
| D-8 | The Add row reads `MetadataBoardModel.addRowField: CatalogMetadataField?` *(new)*: the picked field from `host.fields`, nil before a pick or for an id not there. Its ⓘ is the same `PVHelpIcon` with identifier `<prefix>.addRow.help` | Lookup in the model, testable | A lookup in the view |
| D-9 | The ⓘ's place, the gap to the name and marks, a wrapped name's flow, and the Add row ⓘ's `cardEdge` come from the agreed board (§ 6 macOS); the icon, size and colour are `PVHelpIcon`'s own | Gated by S15-D40 | — |

**Rules this plan bends.** None. The map's rules were changed before this plan (user, 2026-12-01): "The Add field row explains its picked field" replaces the picker's descriptions; "Return saves an inline value edit" follows the kit's empty-Return rule; "Return on a suggestion moves to the next suggestion" says a focused suggestion takes Return.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVTextArea(onReturn:)`, `PVTextAreaTabRouter.onReturn`, `PVTextAreaTabRouting.returnsToCaller` *(new)* | parameter, func | `onTab` / `onBacktab`, `movesFocus` | Extends them, same path |
| `PVInlineEditKeyboard.submit` *(new)* | func | `PVInlineEdit.submitFromKeyboard` (private) | The same rule, made callable |
| `MetadataBoardModel.saveSuggestion(fieldID:)`, `firstFieldID(after:in:where:)` *(new)* | func | `focusFieldID(after:in:)` | Shares its scan |
| `MetadataBoardModel.addRowField` *(new)* | property | `fieldComboOptions` | Reads the same `host.fields` |
| `CatalogMetadataField.boardHelp`, `CatalogMetadataEntry.boardInputHint(caption:)` *(new)* | property, func | `CatalogMetadataEntry.boardChainHint`, `String.trimmedNonEmpty` | Beside the first, built on the second |
| `MetadataBoardLabel(field:nameHidden:helpIdentifier:)` | view params | `MetadataBoardLabel(text:…)` | Extends it |
| `L10n.Sources.metadataFieldHelpLabel(field:)` *(new)* | key | `L10n.Sources.metadataHelpLabel` ("About metadata") | That one names no field |
| `catalogMetadataField(…, description:)` | test fixture param | itself | Defaults to `""` |

**Builds on.** `PVHelpIcon` (rule "Board tooltips open from the keyboard"); the board's `MetadataBoardFocus` and `moveFocus` (S15-41); `PVTextAreaTabRouter`.
**Deletes.** The suggestion row's inline hint join (replaced by `boardInputHint`); the label callers' `.accessibilityHidden` modifiers (moved into `nameHidden`); `MetadataBoardLabel`'s `text:`; `focusFieldID`'s own forward scan (now `firstFieldID`); `MetadataBoardTextEditor`'s "Return is a newline" comment; `PVInlineEdit.editingBody`'s "A multiline editor inserts a newline and does not submit" comment (it now names `onReturn`).
**Next adds.** Another row control's hint reads `boardInputHint`; another inline edit on a `PVTextArea` (the Source title) passes `onReturn` with `PVInlineEditKeyboard.submit`; another focus-after-write case passes a predicate to `firstFieldID`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Focus put into the next suggestion's input from code | `MetadataBoardSuggestionRow` | Its inner-edit signal reads `valueFocus.isActive()`, so Escape in a sheet still clears text first (AC-2.6) |
| Return saving an inline edit | `PVInlineEditKeyboard.submit` → `MetadataBoardModel.save` | The same call as Save; while saving the area is disabled; the open edit already raises `.pvSheetInnerEdit`, so a sheet's default button gives up Return |
| A focused, empty suggestion input in a sheet | the sheet's default button | D-4 raises `.pvSheetTakesReturn`: Return does nothing there |
| The Add row's ⓘ | the Add row's Tab path | A new Tab stop between the picker and the value input once a described field is picked (rule "Board tooltips open from the keyboard") |
| A Tab stop per described row | the board's Tab path | Rule "Board tooltips open from the keyboard"; up to about 34 rows on a census board |

### Scale

At the map's Scale (30 suggestions, 72 seeded fields plus the researcher's): one write per Return, as today; `saveSuggestion` scans at most 30 ids; `addRowField` one linear lookup per draw of the Add row.

### Edges

- **Assumptions.** `suggested` keeps the board's draw order (it filters `entries`); held by T-3.
- **Neighbors.** The next row inherited → skipped (T-3); the next row gone or saved by the reply → the one after (T-6); no next → nil (T-4).
- **Removed inputs.** A refusal, a failure, a write in flight, an empty draft → nil, focus stays (T-5).
- **Real data.** Every seeded field has a description, so every seeded row shows an ⓘ; a description of only spaces shows none (T-7).
- **Untrusted size.** None — descriptions are catalog text drawn in the kit's card, which wraps.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —.

### macOS

From S15-D40's inventory. The ⓘ's place in the label and the Add row is drawn by the agreed board; fill this table's Notes from its frames when the board is agreed.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Field ⓘ | `PVHelpIcon(icon: .info, …)` | `MetadataBoardLabel` | FH-1 – FH-3, FH-6; place per board frames D40-1 – D40-4, D40-7 |
| Add row ⓘ | `PVHelpIcon(icon: .info, …)` | `MetadataBoardAddRowView` | FH-4; per D40-5, D40-6 |
| Picker | `PVComboBox` plain rows | `MetadataBoardAddRowView` | Unchanged |
| Inline edit | `PVTextArea(onReturn:)` | `MetadataBoardTextEditor` | No visual change |

Accessibility: the ⓘ speaks "About <field>" and the description as its hint; the inputs carry the joined hint (D-7).

### Strings

L10n key *(new)*: `L10n.Sources.metadataFieldHelpLabel(field:)` = "About %@" (`sources.page.metadataFieldHelpLabel`), VoiceOver label of a field's ⓘ. No copy names an old scope.

## 7. Steps

**STEP-1 — `PVTextArea` takes `onReturn`**
Files: `PVTextArea.swift`, `PVTextAreaTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: D-1. Add T-1.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/PVTextAreaTests` passes.

**STEP-2 — Return saves an inline edit**
Files: `PVInlineEdit.swift`, `MetadataBoardView.swift` (`MetadataBoardTextEditor`), `PVInlineEditKeyboardTests.swift` *(new)*.
Do: D-2; the editor's doc comment's last sentence becomes "Return saves as Save does, or closes as Cancel when Save is disabled; ⌥Return types a line break." Add T-2.
Check: the STEP-1 command with `-only-testing:ProvenenciaTests/PVInlineEditKeyboardTests` passes; AC-3.1 – AC-3.4 in the app.

**STEP-3 — The model answers the next suggestion**
Files: `MetadataBoardModel.swift`, `MetadataBoardModelTests.swift`, `CatalogFixtures.swift` (`description:` parameter).
Do: D-3. Add T-3 – T-6.
Check: the same command with `-only-testing:ProvenenciaTests/MetadataBoardModelTests` passes.

**STEP-4 — Return moves to the next suggestion**
Files: `MetadataBoardView.swift` (`MetadataBoardView`, `MetadataBoardSuggestionRow`).
Do: D-4.
Check: AC-2.1 – AC-2.6 in the app (the view wiring has no unit seam; the manual check is its evidence).

**STEP-5 — One hint helper**
Files: `MetadataBoardMarkKind+Board.swift`, `MetadataBoardView.swift`, `MetadataBoardModelTests.swift`.
Do: D-6, D-7 on the suggestion input and the text editor's area. Add T-7.
Check: tests pass; AC-1.4 with VoiceOver.

**STEP-6 — The ⓘ beside a field's name**
Files: `MetadataBoardView.swift` (`MetadataBoardLabel` and its three callers), `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-5, D-9, against the board's frames.
Check: AC-1.1 – AC-1.3 at Regular and Wide on every board.

**STEP-7 — The Add row explains its picked field**
Files: `MetadataBoardModel.swift`, `MetadataBoardView.swift` (`MetadataBoardAddRowView`), `MetadataBoardModelTests.swift`.
Do: D-8; the ⓘ per the board; the value input's hint per D-7. Add T-8.
Check: tests pass; AC-1.5.

**STEP-8 — Guidance**
Files: `.agents/skills/add-ui-component/SKILL.md`, `macos/App/DesignSystem/README.md`, `PVInlineEdit.swift` (the `editingBody` comment).
Do: README TextArea row gains "`onReturn:` takes Return for the caller (default off, a newline); ⌥Return still types a line break; an open completion list takes Return first". In the skill, after the inner-edit paragraph, add: "A list whose Return moves to the next row holds one `FocusState` keyed by row, and its model answers the next row after the write succeeds, from the order the view noted before it (`MetadataBoardModel.firstFieldID`, used by `saveSuggestion` and `focusFieldID`)." README InlineEdit row: "a `PVTextArea` editor submits through `onReturn` with `PVInlineEditKeyboard.submit`".
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-9 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/` (brief → `design/archive/`, README row to Archived).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` on the changed docs reports no error.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVTextAreaTests` `returnCallsOnReturnWhenSet` *(new)* | `onReturn` set; send `insertNewline:` → true, called once, spy saw nothing; `insertNewlineIgnoringFieldEditor:` → false, forwarded. Without `onReturn`, `routerMovesForTabAndForwardsEverythingElse` still forwards `insertNewline:` | D-1, AC-3.2, AC-3.5 |
| T-2 | Swift | `PVInlineEditKeyboardTests` `returnSavesOrCancels` *(new)* | Save enabled → save; disabled → cancel; saving → neither | D-2, AC-3.1, AC-3.3 |
| T-3 | Swift | `MetadataBoardModelTests` `saveSuggestionAnswersTheNextSuggestion` *(new)* | Suggestions a, b (inherited), c, d; save a → "c" | D-3, AC-2.1 |
| T-4 | Swift | `… saveSuggestionAnswersNilAfterTheLast` *(new)* | Save d → nil, the write happened; a saved row's id → nil, its save still runs | AC-2.2, D-3 |
| T-5 | Swift | `… saveSuggestionAnswersNilWhenNothingSaved` *(new)* | Refusal (error on the row), `boom` failure, empty draft, write held in flight → nil each | AC-2.3 |
| T-6 | Swift | `… saveSuggestionOnADraftBoardSkipsARowThatLeft` *(new)* | `MetadataDraftHost` as `rereadRowsResetsDrafts` builds it; a, c, d, e; the reply saves c and drops d → "e" | AC-2.5, D-3 |
| T-7 | Swift | `… boardInputHintJoinsDescriptionChainAndCaption` *(new)* | Field description " Desc " with caption "Supplied when saved" → "Desc Supplied when saved"; description "  " → `boardHelp` nil and hint ""; `focusFieldID` cases in `focusFollowsARowOffTheBoard` still pass | D-6, D-7, AC-1.2, AC-1.4 |
| T-8 | Swift | `… addRowFieldIsThePickedField` *(new)* | No pick → nil; pick "f-jur" (in `host.fields`) → that field; an id not in `host.fields` → nil | D-8, AC-1.5 |

Must stay green: everything `scripts/check-pr.sh` runs; most at risk: `MetadataBoardModelTests`, `PVTextAreaTests`, `PVTextAreaCompletionTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc: none — no docs/*.md rule changes
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. (AC-1.1, AC-1.2, AC-1.6) A census Source's Metadata section at Regular and Wide: Jurisdiction's ⓘ shows the seeded description on hover; Tab to it, Space opens the card, Escape closes it. Add a field "Box label" with no description in Metadata settings and save a value: no ⓘ. A URL value still says "Open link".
2. (AC-1.5) **Add field**: the list shows labels and keys only; pick Jurisdiction → its ⓘ beside the picker; pick Box label → none.
3. (AC-2.1, AC-2.2, AC-2.3, AC-2.4) Type in the first suggestion, Return: it saves and the cursor is in the next suggested input; repeat down the list; an inherited row is skipped; after the last nothing takes focus. Type a refused value, Return: the error shows and focus stays. Click Save instead: focus does not move.
4. (AC-3.1, AC-3.3, AC-3.4, AC-3.5) Edit a saved Provider, Return: saves and closes; reopen it, Return with no change: it closes; empty it, Return: nothing happens. ⌥Return types a line break; an inherited row's override saves on Return. The Source description area takes Return as a newline.
5. (AC-1.3, AC-2.5, AC-2.6) Repeat 1–4 on the Artifact sheet (edit and add), the graph form, the Copy Source sheet and the composer's Citation metadata sheet; suggested, inherited and in-edit rows each have their ⓘ; in a sheet, Escape in a typed suggestion clears it and the sheet stays.
6. (AC-1.4) VoiceOver: the ⓘ reads "About Jurisdiction" and the description; the suggestion input reads the description as its hint.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S15-51 (Planned) edits `savedRow`'s handle | Whichever lands second rebases |
| `.onSubmit` fires on the Save button's own Return path | D-4 splits the closures |
| The implementer works on Linux | Every Xcode and in-app check needs a Mac; `check-pr.sh` runs the Xcode tests only there |

**Stop and report if:**

- `PVHelpIcon` cannot sit where the agreed board draws it without a change to `PVHelpIcon` (Out).
- `doCommandBy` never sees `insertNewline:` from the board's `TextEditor`, so Return cannot be caught there.
- A `MetadataDraftHost` built as in `rereadRowsResetsDrafts` cannot answer a `set` in a test.
- With `.pvSheetTakesReturn` raised, Return in a focused suggestion still reaches the sheet's default button.
- The board's frames draw a description as text on the page or change the picker's list.

## 12. Open questions

None.

## 13. PR

**Title:** S15-73 — Board fields explain themselves and Return saves
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-73-board-field-help-and-return.md`.
