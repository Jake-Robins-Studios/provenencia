# Metadata board redesign

**Status:** idea, not scheduled. A redesign of the metadata board (`MetadataBoardView`, `MetadataBoardModel`, the kit's `PVReorderableList`). Started 2026-12-01 when S15-51 (keyboard reorder, [#1065](https://github.com/Jake-Robins-Studios/provenencia/pull/1065)) was closed unmerged; its ship log is on the closed branch `s15-51-keyboard-reorder`. The same day the user descoped Spike 15's slice 10, S15-51 and S15-73, and moved their scope here ([Parked scope: S15-51](#parked-scope-s15-51), [Parked scope: S15-73](#parked-scope-s15-73)). Neither had a written brief (S15-D40 was not drawn).

**Same project as [Dates as metadata](dates-as-metadata.md)** (user, 2026-12-18). That idea adds a `date` data type to metadata fields and drops the Source's first-class date, so a board row's value can be a structured date, not only text or a URL. The board becomes the one place any date is entered, the Source's date included (on the Source page, in Add Source and in Copy Source). It's one more kind of value for the board to enter, inherit and override. The redesign should treat it as a requirement from the start, and the two are planned and deployed together.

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

The state behind those four (`drafts`, `typedFieldIDs`, `markDrafts`, `editingFieldID`, `savingFieldID`, `addRow`, "Supplied waits for text", and `pvSheetInnerEdit` per row type) is where much of `MetadataBoardModel` (about 520 lines) and `MetadataBoardView` (about 950 lines) goes.

## Process

- Each bug was fixed where it showed up, one PR at a time. Spike 15 put about 45 commits into the board and its kit list. The `List` choice was never questioned because each fix worked locally.
- The plan template had a stop condition for exactly this risk. Neither the code nor the tests could test it, so it was found only in the manual check, after two review rounds.
- Some requirements describe a look ("the grip takes focus", "a drag from the grip") where the requirement underneath is a behaviour ("a keyboard user can move a row"). The look then fixes the mechanism.

## Open questions

- Would a plain stack with its own drag and drop (`.draggable` / `.dropDestination`, an insertion line) remove the table workarounds, and what would drag feel like?
- Should the four ways to enter a value become fewer, and which ones?
- Does a saved row's order need dragging at all, or would move commands (a row menu, keys) be enough?

## A leave can report an earlier refusal

The Source page's unsaved-work entry for the live board reads `MetadataBoardModel.fieldError` to say a save failed, and `clear(fieldID:)` never clears it, so a leave after a later save can report an older field's refusal. The leave ends as Keep editing with the board's standing error shown; nothing is lost. The fix is in `Features/MetadataBoard`, which Spike 18 left unchanged. (S18-04 review)

## Parked scope: S15-51

Moved out of Spike 15 on 2026-12-01 (user). Earlier it was `ideas/keyboard-reorder.md` (from the S15-09 review, UX-4), then `spike-15/keyboard-reorder.md`, then a plan (deleted with this move; it is in git and on the closed branch). These are the requirements and the user's decisions. "The handle takes focus" is the look that failed in the app (see above), so a redesign should meet the requirement another way.

**Bar** (was Spike 15 bar 12). On any metadata board (the Source's Metadata section, the Artifact sheet, the graph form):

- A keyboard user can move a saved row up or down, and focus stays on the moved row.
- With VoiceOver, "Move down" on the first saved row makes it second and announces "Provider, 2 of 3".
- The order survives a reload.

**Decisions as they stood:**

- **One mechanism in the kit.** Every board gets keyboard and VoiceOver moves from the kit's list, and every move goes through one path (`onMove` today), so the board model keeps one move path.
- **Keyboard: ⌥↑ / ⌥↓** (user, 2026-11-17).
  - It is the name editor's part-row shortcut (`NameValueEditorForm`), so the app has one reorder shortcut.
  - It is bound to the focused row, not window-wide. Nothing happens at the ends.
- **VoiceOver.** Each saved row offers Move up and Move down, hidden at the ends. A move announces "<label>, n of m" through `AccessibilityAnnouncement`, with `L10n.DesignSystem` strings. A drag announces nothing.
- **No highlight** (user, 2026-11-17). Focus staying on the moved row, plus the announcement, is the confirmation.
- **One write per move, in order** (user, 2026-12-01).
  - The row moves on screen at once.
  - Its write waits for the board's previous reorder write, so a reply or a revert never undoes a later move.
  - A failure shows what the store holds and drops the writes queued behind it.
  - Held arrows are not batched into one write.
  - The closed branch has this as `OrderedWrites` (`macos/App/Platform/OrderedWrites.swift`, with tests). The queue stays alive until it drains, so writes still land after the researcher leaves the page.
- **On the closed branch and still sound:** a `PVButton` with a focus handle is one Tab stop, not two (`14ee5fd44`; the user confirmed Add Field). The quick review found the doubling comes from `pvFieldFocus(alwaysFocusable: true)` wrapping a `Button`, so `PVCheckbox` and `PVSegmentedControl`'s chip likely still take two stops.

**Not in that scope:** a highlight on the moved row; batching held arrows; moving the name editor's part rows onto the kit list; reordering suggestions.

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

## Parked scope: opening another row discards typed text (audit H4)

Found by the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) as its H4, and deferred to this redesign by the user the same day; Spike 20 does not change the board.

On any metadata board, start typing a value in one row or in the add row, then begin editing another row: the typed text is gone with no question. `MetadataBoardModel.beginEdit` (`macos/App/Features/MetadataBoard/MetadataBoardModel.swift:175`) calls `closeAddRow()` and then `cancelEdit()` before it opens the new editor; the add row's opener (`openAddRow`, `:350`) calls `cancelEdit()` in the other direction. The board's unsaved-work entry (Spike 18, S18-02) guards leaving the page, not an action inside it.

A redesigned board should meet the rule Spike 20 gives the other pages: an action inside a page never replaces an open draft. `PVInlineDraft.refuseReplacement()` is the pattern (the page announces on `refusalCount`): refuse, show the editor that is open, announce why. The audit proved it with a test that was not kept (it would go in `MetadataBoardModelTests`): type into the add row, call `beginEdit` on a saved row, and expect the add row still open with its text.

## A citation preview beside each metadata board

Parked from Spike 15 (S15-65, descoped 2026-11-22: "skip the previews for now"); moved here from `citation-composer-followups.md` 2026-12-11. The Artifact sheet, the graph form and the composer would show the full citation their owner's values give, re-rendered as the draft changes, so a researcher sees how an inherited or overridden value prints.

**Shape:** one render request (`RenderCitationPreview`) whose `sourcemetadata.CitationValues` takes the unsaved draft's rows at the owner's level; no second resolver. One render per pause in typing. The Source page's own preview was refused 2026-11-13; reopening this idea should ask about it again. Brief S15-D34 was never written.
