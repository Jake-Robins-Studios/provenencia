# Metadata board redesign

**Status:** idea, not scheduled. A redesign of the metadata board (`MetadataBoardView`, `MetadataBoardModel`, the kit's `PVReorderableList`). Started 2026-12-01 when S15-51 (keyboard reorder, [#1065](https://github.com/Jake-Robins-Studios/provenencia/pull/1065)) was closed unmerged; its ship log is on the closed branch `s15-51-keyboard-reorder`. S15-73 (field help and Return) was moved out of Spike 15 into this file the same day ([Parked scope](#parked-scope-s15-73)).

The first sections are observations about why the board keeps producing focus, height and keyboard bugs. The parked scope is the requirements a redesign has to meet.

## What happened in S15-51

- The plan made each saved row's grip a Tab stop, with ⌥↑ / ⌥↓ and VoiceOver actions on it. The code and its tests passed. In the running app, Tab never reached the grip or any other control inside a saved row. One Tab stop had no focus ring at all.
- `.focusable(false)` on the `List` did not help. The table keeps its cells out of the Tab order whether or not the table itself is a stop.
- The plan had already named this as a stop condition. The plan review and both code review rounds could not test it, so it only showed up in the manual check.
- Not affected, and still sound: the ordered reorder writes (`OrderedWrites`) and the doubled Tab stop on a `PVButton` with a focus handle. Both are on the closed branch.

## The `List` under the saved rows

`PVReorderableList` puts the saved rows in a SwiftUI `List`, which is an `NSTableView` on macOS, and turns off nearly everything a table is for:

- no scrolling (`.scrollDisabled(true)`);
- a one-point minimum row height (`defaultMinListRowHeight: 1`);
- a fixed frame height, summed from row heights that a preference key measures;
- no background, separators or insets.

The only thing the list provides is `.onMove`, which gives drag reorder for free. Most of the board's workarounds exist to make a table behave like part of a page:

| Workaround or bug | Cause |
| --- | --- |
| Row heights measured through `PVReorderRowHeightsKey` and summed into a frame | A table inside a page can't size itself to its content |
| `freezesHeight` while a row is edited, growth only | A height change rebuilds the table, and the open text field loses focus |
| Editors keep their text in local `@State` rather than in the model's `drafts` (comment on `MetadataBoardTextEditor`) | A model change on every keystroke rebuilt the table: focus dropped and typing lagged for seconds |
| Focus set again on the next main-queue turn after a write or a move | Rows are rebuilt as cells, so focus has to be put back |
| Tab can't reach anything inside a saved row | The table keeps its cells out of the Tab order |
| Whether the table or the focused grip gets ⌥↑ / ⌥↓ first was never checked | The table has its own arrow-key handling |

The suggestion rows sit right under the saved rows in a plain `ForEach` inside a `VStack`. Tab reaches them, and they need none of the workarounds above.

## Four ways to enter a value

A board row's value is typed in one of four ways, each with its own draft, Escape, focus and save rules:

- **Saved row:** click the value, edit in place, then Save or Cancel (`PVInlineEdit` through `MetadataBoardTextEditor`).
- **Inherited row:** click to open an empty edit that overrides the inherited value, then Save or Cancel (the same editor, with different start text).
- **Suggested row:** an input that is always open, with a Save button and Escape to clear it.
- **Add row:** a field picker and an input, with ✓ and ✕; the sheet's Escape steps aside while it is open.

The state behind those four (`drafts`, `typedFieldIDs`, `markDrafts`, `editingFieldID`, `savingFieldID`, `addRow`, "Supplied waits for text", and `pvSheetInnerEdit` per row type) is where much of `MetadataBoardModel` (537 lines) and `MetadataBoardView` (948 lines) goes.

## Process

- Each bug was fixed where it showed up, one PR at a time. Spike 15 put about 45 commits into the board and its kit list. The `List` choice was never questioned because each fix worked locally.
- The plan template had a stop condition for exactly this risk. Neither the code nor the tests could test it, so it was found only in the manual check, after two review rounds.
- Some requirements describe a look ("the grip takes focus", "a drag from the grip") where the requirement underneath is a behaviour ("a keyboard user can move a row"). The look then fixes the mechanism.

## Open questions

- Would a plain stack with its own drag and drop (`.draggable` / `.dropDestination`, an insertion line) remove the table workarounds, and what would drag feel like?
- Should the four ways to enter a value become fewer, and which ones?
- Does a saved row's order need dragging at all, or would move commands (a row menu, keys) be enough?

## Parked scope: S15-73

Moved out of Spike 15 on 2026-12-01 (user), with its brief S15-D40 (not written). These are requirements a redesigned board should meet, recorded as Spike 15 decided them. A redesign may meet them with a different look.

**Bar** (was Spike 15 bar 15). On any metadata board (the Source's Metadata section, the Artifact sheet, the graph form, the composer's Citation board):

- A field with a description has an ⓘ beside its name, and hovering it shows the description. For example, the census board's Jurisdiction shows "The county, province, state or country whose office registered…".
- VoiceOver reads the description as the input's hint.
- The Add field picker shows each field's description under its name, so a researcher can choose between Item and Format without leaving the list.
- On a census Source's suggested fields, typing a jurisdiction and pressing Return saves it and puts focus in the next suggested field's input. A researcher can type, Return, type, Return down the list without the mouse.
- Editing a saved value behaves the same: Return saves it, and ⌥Return types a line break for the rare value that needs one (user, 2026-11-26).

**Rules as they stood:**

- **A field's description is behind an ⓘ** (user, 2026-11-26: an icon, with a brief).
  - A field whose `CatalogMetadataField.description` is not empty gets an ⓘ beside its name on every row: saved, suggested and inherited. The ⓘ is the kit's `PVHelpIcon(icon: .info, …)`, which Tab reaches and Space opens (rule "Board tooltips open from the keyboard", user, 2026-11-28).
  - The Metadata header's help icon moves onto it, unchanged.
  - Inputs that take typing (a suggestion's input, the inline edit, and the Add field value once a field is picked) carry the description as their accessibility hint, with no `.help` of their own.
  - A resting value keeps its own tooltip ("Open link", a truncated inherited value's whole text).
  - Hints already on a control (the inherited row's `metadataInheritedHint`, S15-39's chain hint) are joined by one board helper.
  - A field with no description gets no ⓘ and no hint.
  - The ⓘ speaks "About <field>", a new `L10n.Sources` string.
- **The field picker shows each field's description.**
  - The Add field `PVComboBox` passes its own `row`: the label, with the description under it in `PVComboBoxPlainRow`'s muted second-line style, at most two lines.
  - The option's `subtext` stays the field key, so the filter matches label and key, never the description. Typing "date" should not match every field that mentions a date.
  - The kit's combo box is unchanged. The Source type page's suggestion picker keeps its own row.
- **Return on a suggestion moves to the next suggestion.**
  - When Return saves a suggested row's value, and the save succeeds, focus goes to the next suggested row that takes typing.
  - An inherited row is skipped: it already shows a value.
  - After the last suggestion nothing opens. A refusal or a failure keeps focus in the row with its error.
  - The Save button's click saves as today and does not move focus.
  - Planned as the model answering the next field (`saveSuggestion(fieldID:) async -> String?`), with the board holding one `@FocusState` keyed by `MetadataBoardFocus`.
- **Return saves an inline value edit** (user, 2026-11-26: metadata values are single-line text in practice).
  - A saved row's edit and an inherited row's override save on Return. ⌥Return types a line break.
  - The editor stays a wrapping text area (`lineLimit: 1...6`) so a long title or URL reads whole.
  - Planned as an optional `onReturn` on the kit's `PVTextArea`, so every other text area keeps Return as a newline.

**Not in that scope:** an ⓘ that opens a popover; a change to `PVComboBox`; descriptions in the Source type page's picker; matching the picker's filter on descriptions; a description on a resting value or in a card's read-only details; Return moving focus after an inline edit or the Add field row; `onReturn` on any other text area.

**Check as written:**

- On a census Source, Jurisdiction has an ⓘ and hovering it shows the seeded description. A user field with no description has none.
- Add field lists each field with its description, and typing "date" finds Accessed date by its label.
- Return walks down the suggested fields, skipping inherited rows. A refused value keeps focus in its row. Escape in a suggestion clears its text and the sheet stays open.
- Return saves a saved value's edit, and ⌥Return types a line break there.
- The Source description and credibility areas still take Return as a newline.
- The same holds on the Artifact sheet, the graph form and the composer's Citation board.
