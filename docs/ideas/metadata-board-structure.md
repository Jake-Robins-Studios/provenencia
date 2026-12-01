# Metadata board structure

Why the metadata board keeps producing focus, height and keyboard bugs. Observations only, written when S15-51 (keyboard reorder, [#1065](https://github.com/Jake-Robins-Studios/provenencia/pull/1065)) was closed unmerged on 2026-12-01. Its ship log is on the closed branch `s15-51-keyboard-reorder`.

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
