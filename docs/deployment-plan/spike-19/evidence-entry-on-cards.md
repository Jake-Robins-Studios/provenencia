# Evidence entry on the cards

**Status:** design for [Spike 19](README.md). Started 2026-12-01 from dogfooding as an idea; pulled into Spike 19 on 2026-12-07, when the user reshaped the Citations sidebar into a floating Citations control, settled the row's key flow and the composer's two columns, and took keyboard navigation and Move to Citation into the spike. PR order is the [map](deployment-plan.md), not this file. It replaces parts of what Spikes 7 and 8 built ([Spike 7](../archive/spike-7/README.md), [Spike 8](../archive/spike-8/README.md)).

**In one line:** pick a Citation in a floating control on the Evidence graph, then type Observations straight into the Subject cards. The Citation composer shrinks to the Citation itself: locator, transcription, citation fields and its metadata board. It stops being a second place to read and write Observations.

## What dogfooding showed

1. **Few Citations, many Observations.** We assumed the two would be roughly even. In practice a Source usually has one Citation, or a handful. A single-page document rarely needs more than one. A census page gets one Evidence graph per household, so a graph rarely has more than about five Citations on one Artifact. Most of the typing goes into Observations.
2. **Too much travel between two places.** Adding a property means leaving the graph for the composer, filling in a modal dialog, saving, and going Back. The researcher keeps crossing between two views of the same Observations.
3. **Observations are shown twice.** The cards show a Subject's Observations, and the composer's right-hand column (`CitationComposerSubjectGroups`) shows them again, grouped by Subject. The cards are the better of the two: they are clear, and working with them feels good.
4. **The fastest rhythm is one Subject at a time.** Pick a person, then type name, birth date, age and residence one after another. Today every property is its own trip through the New observation dialog.
5. **The composer's narrow layout is bad.** Below a width (`CitationComposerColumnLayout.panel`) the evidence column moves above the Artifact viewer and takes 55% of the height. The user wants it gone (2026-12-07).

## How it works today

- **Evidence graph** (`EvidenceGraphView`, `EvidenceGraphModel`). Each card is painted into a cached image (`GraphCanvasItemView`, since S11-21). A card has a header, a ruled row for each cited property, an Add property row and the Promote footer. The canvas already has an armed tool (`EvidenceGraphTool`) and an input mode (`EvidenceCanvasInputMode`). The header at the top right lists the Source's files (`EvidenceGraphFiles`) with an **Open** button (`artifact.openSelectedFile`, `ProjectFiles.openObject`) that hands the file to its default app.
- **Citation composer** (`CitationComposerView`). A workspace place (Spike 7, Option B). Three columns: the Artifact viewer, the evidence column (440 pt: locator, transcription, citation fields, depictions, and an Edit metadata… line that opened `CitationMetadataSheet`; S19-17 replaces the line and the sheet with the Metadata panel), and the 520 pt observations column, which lists every Observation on the Citation grouped by Subject. A new Observation is entered in a 520 pt form dialog (`CitationComposerAuthoringBox`) with property and bridge modes. Below a width, the evidence column stacks above the viewer (`CitationComposerColumnLayout.panel`).
- **Ways in** (`CitationComposerEntry`): `addProperty` (a card's Add property row), `edit` (a row's pencil), and `connect` (the Connect tool, which writes a cited bridge).
- **Citations on an Artifact** are listed by `sqlListByArtifact` in `core/database/citations`, sorted by ref.
- **The rules that stay** (Spike 8): the Citation is the document; Observations commit one row at a time; nothing is deleted by omission; Connect writes the bridge and its edges in one transaction.

## 1. Split the composer's two jobs

The composer does two things today:

- **It edits the Citation:** where on the Artifact (page, region), the transcription, the citation fields, and its metadata.
- **It edits the Observations on that Citation.**

The cards do the second job better. The composer keeps the first and becomes a **Citation editor**. Because Citations are few, a heavier and more deliberate place for them is fine. Observations are where speed matters. Section 6 has the editor's layout.

## 2. The Citations control

Described by the user 2026-12-07; it replaces the right-edge sidebar of the 2026-12-01 idea.

**A floating control on the graph,** like the add-card toolbar at the top left today. It is unobtrusive and sits over the canvas rather than as a panel bolted onto the side. It holds everything about Citations and files in one place:

- **The Artifact switcher,** moved from the header at the top right, with a control to step through the Source's file-bearing Artifacts (`EvidenceGraphFiles.fileBearing`).
- **The Open button,** moved with it. It still hands the file to its default app.
- **The Artifact's Citations,** for this graph (Citations carry a `graph_id`).
- **New Citation,** always visible.

**The list.**

- **Oldest first, and fixed.** Citations are listed in the order they were made, so a researcher learns where each sits and can click one without reading it. Citation IDs are UUIDv7, so `ORDER BY c.id` gives that order with no new column (`sqlFirstOfSource` already relies on it). `sqlListByArtifact` changes from `ORDER BY c.ref`, everywhere it is read.
- **Expanded,** each Citation shows its label and the start of its transcription, cut to fit.
- **Collapsed,** the control takes less room, and every Citation is still there as a condensed button that can be clicked. The collapsed shape is the designer's call.
- **One Citation is selected.** Clicking a Citation selects it. Nothing else happens: no dialog, no navigation.

**Which Citation is selected.**

- **Per Artifact, the last one used.** Switching to another Artifact selects the Citation last selected on that Artifact (user, 2026-12-07). An Artifact never visited this visit selects its first Citation; while an Artifact has Citations, one is always selected (user, 2026-12-10).
- **A new or saved Citation is selected.** New Citation opens the composer; its Save comes back to the graph with that Citation selected. The same after Edit.
- **Remembered on Back,** like other workspace state (`WorkspaceRevisit`).
- **Not a tool.** The selected Citation does not change the input mode. It sets context for the tools: Add property, Connect and placing a card all cite it.
- **For new rows only.** Decided 2026-12-01. A card keeps showing every Observation from every Citation together, with nothing marking which Citation backs which row, as today.
- **No Citation.** When the Artifact has none, the control shows only New Citation, and a card's Add property says a Citation is needed first and points at New Citation.

**Edit and Delete live in a context menu.** Right-click a Citation for **Edit** (opens the composer on it, the same screen as New Citation with the fields filled in) and **Delete** (with its Impact, as the composer's Delete does today). The control carries no Edit or Delete buttons.

## 3. Entry on the Subject card

### The row's key flow

Settled by the user 2026-12-07.

1. **Add property.** Click a card's Add property row, or press Return on it from the keyboard. The row becomes a **property picker**: a type-ahead combo box with the cursor in it, filtered by the Subject type's bindings (`subject_type_properties`), with properties not yet used on this card first.
2. **Enter picks the property.** The row changes again: the property's name becomes the row's title, as a saved row shows it, and a **value field** opens under it with the cursor in it. Text, integer, term and boolean are entered in the row. A boolean is picked like a term, from Yes and No: type "y", Enter. Nothing is chosen until one is picked, so Enter alone never records a No (user, 2026-12-10).
3. **Enter saves the value.** The row commits (one row-level write, as in Spike 8) and a **fresh Add property row opens** on the same card, with the cursor in its property picker. So the rhythm is property, Enter, value, Enter, property, Enter, value, Enter.
4. **Escape goes back one step.** In the value field, Escape returns to the property picker with the property still chosen. In an empty property picker, Escape closes the row.
5. **Clicking off closes it.** Clicking anywhere off the card turns an open row back into the Add property button, discarding what was typed. Cancelling must be that easy (user, 2026-12-07). Leaving the graph with a typed value in an open row goes through the window's unsaved-work check, as every inline draft does ([the unsaved-work rules](../../macos-client-patterns.md#workspace-session--place-registry-spike-4)).

**The open row is a form (user, 2026-12-11).** Two fields: the value and, where the Property takes one, Negative (the Property's name is the row's title, not a field; to change it, Escape goes back to the property step). Return submits from either: Return on a highlighted term takes it and then saves; with nothing typed it does nothing. Tab and Shift-Tab move between the value and Negative and never save; Tab on a highlighted term fills the field and moves on. A click on a list row fills a term or yes or no field only, and the cursor stays in it; a click on a Property in the property step chooses it and moves to the value step. Escape on a held pick lets it go. Escape is as above. This replaces "a pick saves" for terms and yes or no.

**Polarity.** A small Negative checkbox on the row makes a negative Observation (S19-D3 board).

**Complex values open a sheet.** Names, dates and other structured values open a sheet from the row, with their existing editor in it and the cursor in its first field. Enter (or Save) saves the row, the sheet closes, and a fresh row opens on the card. Because of this, the row never has to fit a name or date form, so the card's width isn't driven by them.

**Pictures open a tight sheet with a draw tool.** A likeness or picture value (a depiction value) opens a minimal sheet: the Citation's page and a draw tool for the region, nothing else. This replaces drawing a depiction in the composer.

**No links to other Subjects in the row.** A property whose value is another Subject is a connection, and Connect makes it ([section 5](#5-connections)).

**Editing a saved row.** Double-click it, or choose Edit from its context menu, and it opens inline in its value step, the old value selected; a single click selects the card (S19-D3 board, 2026-12-10). Return saves onto the row's own Citation and closes the row; Escape puts it back. While it is open the Citations control selects the row's Citation, switching to its Artifact, and keeps it selected after (user, 2026-12-11). This replaces the pencil → composer → edit dialog path.

### The row's context menu

Decided 2026-12-07. Right-click a saved row:

- **Edit.** Opens the row as a double-click does: inline for a text, number, term or yes-or-no row, in its sheet for a name, date or picture, in the composer for a bridge's extra row (S19-10, S19-13). Added by the S19-D3 board (2026-12-10).
- **Delete.** The Delete Impact recipe's confirm, then the existing `DeleteObservation` write (S19-13). No card row is an edge Observation (a bridge's sentence keys are not its rows), so the recipe's edge-row notice never shows from the menu.
- **Move to Citation…** A small sheet with an Artifact selector and a Citation selector (this graph's Citations, oldest first). It is for a row added to the wrong Citation by mistake. A bridge's sentence has its own right-click menu with Move to Citation… alone (user, 2026-12-12; S19-14).

**The move is a true move**, decided 2026-12-01: one audited write that changes the Observation's `citation_id`, keeping its ID and ref. A delete and re-add would lose what points at the Observation:

- its `observation_notes` (cascade-deleted);
- Identity Claim pins in `identity_claim_evidence` (cascade-deleted, which weakens the claims that pinned it);
- a person's chosen portrait, `canonical_entities.preferred_likeness_observation_id` (set to null);
- one continuous audit history, and the `OBS-` ref.

The move checks three things:

- **Same graph.** Already enforced by the writes (`requireSameGraph`), and the sheet only lists this graph's Citations.
- **Connection rows.** Each row moves on its own (user, 2026-12-12). A bridge's extra row (a date on a marriage) moves alone. The sentence's rows (its edges, locked by `edge_locked`, and its type) move together, in the one write, from the sentence's menu.
- **Pictures.** A depiction's region is validated against its Citation's locator (`ValidateDepictionRegion`). A picture moves only to a Citation on the same Artifact (user, 2026-12-12); the move runs the region check against the new Citation and refuses if it fails.

There is no such write today: the Observation update matches on `id` **and** `citation_id` (`core/database/observations/update.go`), so it can't change the Citation. The move is a new write and RPC, with its audit scope ([`add-audit-scope`](../../../.agents/skills/add-audit-scope/SKILL.md)) and its effects.

### Built in AppKit, by hand

Decided 2026-12-01. The form is AppKit, not SwiftUI. The canvas already is: `GraphCanvasItemView` is an `NSView` that paints itself into a cached image, and `EvidenceCardView` paints the cards with `PVPainter`. The form is low-level and hand-built: its own field views, its own key handling (Return, Tab, Escape) and its own focus ring. That costs more up front. It pays off because nothing sits between us and the responder chain, which is where SwiftUI and `List` caused trouble before.

**The canvas constraint:** cards are cached images, not live views. While a card is being edited, it stops showing its cached image and hosts real AppKit controls in its own subviews. When editing ends, it goes back to the image. Only one card is live at a time. While it is live, the card grows downward, and its edges follow its measured height. `EvidenceSubjectCard.edgeFrame` already reads a measured layout.

**Learn from the metadata board.** [`metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md) records why an inline row editor inside a SwiftUI `List` kept producing focus, height and Tab bugs. Building in AppKit by hand avoids the table. The other lessons still apply: one owner of the draft, one way to enter a value (not four), and Tab order and focus proven in hosted-window tests and the running app before anything is built on top of them.

### 3a. The card's design is open

The cards were designed for reading, before inline entry was on the table. **The look they have today is not a requirement.** If a ground-up card makes the form simpler, easier to build or better to use, redesign the card. Don't fit the form around the current layout.

The parts of today's card that were drawn for reading and may not survive editing:

- **The fixed 264 pt width** (`EvidenceSubjectCard.width`). Names and dates open sheets, so the width only has to suit the simple row; the designer may still change it.
- **The 46 pt ruled property rows,** with a label above the value and a conflict gutter.
- **The quiet Add property row and the dashed uncited footer.** With a selected Citation, every card can always take a new row, so the empty state may change.
- **The polarity checkbox** is new to the row and needs a place.
- **The Promote footer.** It may need to move or hide while a card is live, so the form doesn't end in a button that does something unrelated.

Ideally the painted card and the live card are the same layout, one painted and one with controls in it. Then switching between them moves nothing. If one layout can't serve both, the brief says how the card changes when it becomes live.

### 3b. One brief for the whole card

Decided 2026-12-01. **One design brief covers every change this spike makes to how a Subject or bridge card looks.** The card is designed once, as a whole. It is not reshaped a little by each PR.

This is a deliberate exception to [`add-design-brief`](../../../.agents/skills/add-design-brief/SKILL.md)'s "one brief, one PR" rule. That rule exists because a requirement in a brief that no PR ships gets missed (S15-D1). So each card requirement in this brief names the PR that ships it, and the [map](deployment-plan.md#design-track) lists the brief against every one of those PRs. Views that are not the card (the Citations control, the value sheets, the picture sheet, the Move sheet, the Connect sheet, the composer) keep their own briefs.

The card brief covers every state and part of the card that this spike touches:

- **Painted and live:** the reading card and the editing card, ideally one layout.
- **Rows:** a saved row, the Add property row, the open row in its property step and its value step, a row being edited, a row with an error, and a row saving.
- **Value editors in a row:** text, integer, term and boolean typed inline. How a name, date or picture row shows its sheet is the sheets' briefs (S19-D4, S19-D5).
- **Polarity:** the checkbox, and how a negative row reads.
- **A row's context menu:** Delete (Move to Citation… is S19-D6's).
- **Conflicts:** today's conflict bracket and negated marks, redrawn for the new row.
- **Empty and uncited states:** a new card with no rows, and Add property on an Artifact with no Citations or a graph with no Artifact (a Citation is always selected otherwise, [section 2](#2-the-citations-control)).
- **Footer:** Promote and the promoted membership row, and what happens to them while the card is live. Since S17-16 the membership row shows the handle's title on one line, so a long event title or place name is cut off, and the canvas has no hover tooltip. The brief decides how a long title fits.
- **Bridge cards:** the cited sentence, and extra properties on a bridge. The bridge's Edit action and its description go ([section 5](#5-connections)).
- **Selection, focus and hover:** the selected card, the live card's focus ring, and how a card shows keyboard focus when arrows will move it ([section 7](#7-keyboard-and-voiceover)).
- **Width and growth:** the card's width (fixed or not), and how it grows downward while edges follow it.
- **Paint fixes:** shadows that fall downward in the flipped canvas, and cached images in the same color space as the live views ([`evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md) had both).
- **Light and dark,** and what VoiceOver reads for each state.

## 4. Seeing the Artifact while typing

The reason to visit the composer today is that it puts the Artifact next to the form. In practice the researcher opens the Source's file in its default app with **Open** and types beside it. Open moves into the Citations control, next to the Artifact it opens.

**A Citation window is not this spike** (user, 2026-12-07): a read-only window showing a Citation's page with its region outlined, opened from the control. It is parked in [`ideas/citation-window.md`](../../ideas/citation-window.md).

## 5. Connections

Connect works as today: arm it, click one card, click the other (user, 2026-12-07). The bridge is written onto the selected Citation, with no trip through the composer. When the bridge type needs more (a role, a term, a required property), **a small sheet** asks for it before the write. When it needs nothing, the bridge is saved at once. Extra properties on a bridge (a date on a marriage) use the same inline form as a Subject card.

**The bridge edit sheet goes** (user, 2026-12-02, at the S17-D2 board review). A bridge card's Edit opens a sheet with only a Description field, which is never used. A bridge's Observations are edited on the card and the card can be deleted, which is enough. Dropping it removes the Description field for bridges, the Edit action on bridge cards, `EvidenceGraphSheet`'s bridge `.edit` (`CardKind.bridge`) and `L10n.BridgeKindCopy.editTitle`.

**The sentence's Edit changes the term** (S19-15). A connection whose rule has a term (a role, a relationship type) lists Edit on its sentence's right-click menu, above Move to Citation…. It opens the Connect sheet on the term, which updates the term's row, or adds one on the sentence's Citation when there is none. A connection with no term lists Move alone. The bridge card keeps no Edit icon and no citation pencil.

## 6. The Citation editor

**Since 2026-12-10 the composer is a page of the Evidence graph**, not a place of its own: [the composer as a page of the graph](composer-in-graph.md). The layout below is unchanged by that; the table's "new entries for a new Citation and editing one" are S19-07's temporary entries, which S19-28 replaces with the graph's location.

Described by the user 2026-12-07. The composer keeps the Artifact viewer on the left and, **always to its right at every window width**, two columns:

1. **The Citation's fields:** label, locator, transcription, Auto Transcribe and Paste from selection, uncertain transcription and its note, description, notes, and Delete Citation.
2. **The metadata board** for the Citation's level, shown in the column instead of `CitationMetadataSheet` (S19-17: two 400 pt panels, both open at Wide; at Regular one open and the other a rail; Return to graph replaces Done).

**Collapsible, for one screen.** The metadata board column collapses so a researcher on one screen can see the Artifact. Whether only the board collapses or the two columns become an accordion where one is open at a time is the designer's call.

**No stacked layout.** `CitationComposerColumnLayout.panel` and the stacking it drives go.

**Room for the board's changes.** The user expects the design board to bring small changes of its own (moving buttons, adjusting column widths and the like). They are in scope for the composer layout PR once the board is agreed.

| Keeps (Citation editor) | Goes or moves |
| --- | --- |
| Artifact viewer and the locator (page, region) | The observations column (`CitationComposerObservationsColumn`, `CitationComposerSubjectGroups`, `CitationObservationRows`) |
| Transcription, Auto Transcribe, Paste from selection | The New observation dialog (`CitationComposerAuthoringBox`), replaced by the card form |
| Citation fields and metadata, now a column | The `addProperty`, `edit` (of an Observation) and `connect` entries; new entries for a new Citation and editing one |
| Delete Citation, with its Impact | Drawing a depiction moves to the picture sheet |
| | The metadata sheet, replaced by the column |
| | The narrow stacked layout |

**What else the reshape settles.** The composer's two scrolling columns each remember their scroll on Back (`pvRemembersScroll` needs a second y on the entry). The graph draws once every one of its reads has answered and takes its cards from the positions key alone, so the rows no longer read positions (`EvidenceGraphRows.positions` went in S19-28).

## 7. Keyboard and VoiceOver

Agreed with the user 2026-12-01 and taken into this spike 2026-12-07.

**Two audiences.**

- **Everyone** gets the typing loop inside a card ([section 3](#the-rows-key-flow)).
- **Keyboard navigation users** get everything below. This follows the system setting (System Settings → Keyboard → Keyboard navigation, read as `NSApp.isFullKeyboardAccessEnabled`). With it off, Tab reaches only text fields, as everywhere else on macOS, except a card row's own controls: the open row's Negative checkbox takes Tab whatever the setting (user, 2026-12-11).

Before S19-18 the canvas took the keys (since S19-08) but no card could be reached from the keyboard (Spike 18's audit M15); VoiceOver reached them only through the canvas's custom rotors.

**Three levels.** macOS has no ARIA-style landmarks. The same shape is built from AppKit's Tab order (the key view loop), views that handle their own keys once focused, and VoiceOver groups: one stop per group, and keys move inside it.

1. **Regions.** The graph page sits in the window's regions ([`keyboard-regions.md`](keyboard-regions.md): sidebar, toolbar, page, moved between with ⌃`). Inside the page, the add-card toolbar (top left), the Citations control and the cards are sections. The toolbar and the control are SwiftUI focus sections; the cards are the canvas's own. Each remembers its last focused item. ⌃Tab leaves the cards for the next section, the macOS meaning of ⌃Tab for a view that keeps Tab (settled 2026-12-07).
2. **Items in a region.**
   - In the toolbar, Left and Right move between buttons; Space or Return arms the tool.
   - In the Citations control, Up and Down move between Citations; Space or Return selects the Citation.
   - On the graph, **Tab and Shift-Tab move between cards** (by their top, then their left, wrapping; user, 2026-12-17). Tab moves a focus ring, not the selection: Space selects the focused card. **Arrows move the focused card** on the grid. Because the graph keeps Tab, ⌃Tab leaves it for the next section, and ⌃` for the next window region.
3. **Inside a card.** Return enters the focused card and selects it. Tab and Shift-Tab then cycle inside it: the header's Edit, the saved rows, the Add property row, then Delete, Promote (or the open handle) and Unpromote; on a bridge, its sentence when its type has a term, its extra rows, Add property and Delete (user, 2026-12-17). Return or Space presses the focused part; Return on a saved row opens it for editing.

**Escape always goes up one level:** value step to property step, an empty open row to the card, the card back to the graph with the card still focused.

**Placing a card by keyboard.** Arm a tool from the keyboard. A ghost card appears beside the focused card or in the middle of the view. Arrows move it a grid cell at a time, Return places it, Escape cancels. The canvas's placement preview already draws a ghost for the mouse; the keyboard moves the same one.

**Connecting by keyboard.** Decided 2026-12-01. Armed by a mouse click, Connect works as today. Armed by keyboard (the shortcut, or Space on the focused toolbar button) with keyboard navigation on, a picker opens: the focused card is the first end, the picker lists the cards it can connect to (the connect matrix already says which kinds pair), and Return makes the connection on the selected Citation, through the sheet of section 5 when the type needs more. With no card focused, the picker asks for both ends.

**Moving a card by keyboard.** Arrows move the focused card one grid cell; **Shift-arrow** moves it one card's width. A run of presses is one move, written once the keys stop or focus leaves. Edges follow as the card moves.

**The Graph menu.** Every shortcut is a menu item first. A **Graph** menu in the menu bar (between View and Window) holds the graph's commands with their shortcuts. Its items are enabled only while an Evidence graph is on screen, through the graph view publishing its model to the menu (SwiftUI's focused scene values), not a shared coordinator. Watch the known issue on Back / Forward in `ProvenenciaApp`: a Scene command kept its first enabled state.

Proposed keys (2026-12-01; the PR that builds the menu checks them against the app's menus as they are then, and against macOS's list):

| Command | Proposed | Why this key |
| --- | --- | --- |
| Add Person | ⌥⌘P | P for Person |
| Add Event | ⌥⌘E | E for Event |
| Add Place | ⌥⌘L | L for Location; P is taken |
| Add Organization | (to choose) | Spike 17 added a fourth kind after the table was drawn |
| Connect | ⌥⌘K | ⌘K is the omnibar, so the Option form |
| New Citation… | ⌥⌘N | N for New |
| Next Citation / Previous Citation | ⌥⌘↓ / ⌥⌘↑ | Down and up the control's list |
| Show / Hide Citations (collapse the control) | ⌥⌘I | The Mac convention for an inspector |
| Delete (the focused card or row) | ⌘⌫ | The standard Delete |
| Select All cards | ⌘A | The standard Select All |

Kept clear: the standard menus' ⌘ keys; ⌥⌘ with C, V, F, T, H, M, W, D, 8, = or Esc; ⌃⌘ with F, Q, S, D, Space; everything on ⌃⌥ (VoiceOver); the app's own ⌘[ ⌘] ⌘K ⌘F ⌘N; ⌥↑ / ⌥↓ in the name editor (Spike 18's audit M27; since S19-11 they act only on the focused name part); bare arrows and Shift-arrows (they move the card).

**VoiceOver reads the same structure.** Each region is an accessibility group with a label ("Add cards", "Citations", "Evidence graph"). A card is a group whose children are its rows and controls. The live card reads as a form. Keep the existing rotors. The floating control and the sheets need labels and a sensible reading order too.

**As built (S19-19).** The graph page's three sections (cards, "Add cards" toolbar, Citations) are reached with ⌃Tab and ⌃⇧Tab; each is one Tab stop with a cursor inside (the kit's `pvKeyboardCursor`), and the Citations remember their list's cursor, which selecting a Citation sets. A card is a VoiceOver group whose children are its parts in order, each a `GraphCanvasAccessibilityElement` built from the card's hit targets; a saved row's custom actions are its right-click menu (Edit, Move to Citation…, Delete…), the card's own actions are its buttons, and an open row's controls come in place of Add property.

**One focus model for the cards.** The cards' levels are one plain Swift type in the canvas (`GraphCanvas/`, beside `GraphCanvasSelection`), separate from any view: the cards region contains cards, cards contain parts, and the rules above say where each key goes. The floats around the canvas are SwiftUI focus sections, not part of this model.

- Key moves are pure functions ("from card A, Tab goes to card B") with unit tests.
- The AppKit views draw the focus ring where the model says and pass keys to it.
- VoiceOver's groups and children come from the same tree.
- Another canvas (a family tree, [`graph-canvas-second-host.md`](../../ideas/graph-canvas-second-host.md)) gets the same navigation by describing its own regions.

## 8. An AppKit component library for the canvas

Decided 2026-12-01. **The card's AppKit pieces are built as a small, contained component library, with clean separation of concerns and unit tests for each piece.** Every piece (a text field in a row, a type-ahead property picker, a checkbox, a focus ring, a row that opens and saves) is hand-built, so they are built well from the start, with real time set aside.

**Two layers, like the rest of the app** ([`design-system-layers.md`](../../design-system-layers.md)):

| Layer | Holds | Rule |
| --- | --- | --- |
| **Canvas kit** (content-agnostic, beside `GraphCanvas`) | The field, the type-ahead picker, the checkbox, the button, the focus ring, the live-item host (swapping a painted item for live controls and back), the focus model ([section 7](#7-keyboard-and-voiceover)) | No Evidence, catalog or store types, like `GraphCanvas` today |
| **Evidence card** (in `EvidenceGraph`) | The card's layout, the row (saved, open, editing, saving, error), the add-row form, the footer, the bridge card | Composes the canvas kit. Knows about Observations; never talks to the store directly |

Both layers use the kit's tokens (`PVColor`, `PVSpacing`, type styles) and paint through `PVPainter`. **The pieces may diverge from the `PV*` controls** (user, 2026-12-07): the card has its own visual style and key path, so these controls will likely be more bespoke than the rest of the app's, and today's combo box and field are not constraints. What they share is the pure rules underneath (matching, highlight, spoken text) where those fit.

**Each component splits the same way:**

- **Layout:** a value type that computes frames from content and width. Pure and unit-tested. The painted card and the live card read the same layout.
- **State:** a value type for the component's states and the moves between them (a row: rest → property → value → saving → saved or error). Pure, unit-tested for each move.
- **View:** a thin `NSView` that draws the state at the layout's frames and passes events up.
- **Controller:** the one place that talks to the store and the session, at the Evidence card layer only.

**Testing.**

- Layout, state and the focus model: plain unit tests ([`add-swift-test`](../../../.agents/skills/add-swift-test/SKILL.md)).
- Views: hosted in an offscreen window (`hostInBorderlessWindow` in `HostedWindow.swift`), sent real key events (`NSEvent.keyEvent`, as `SourcesOutlineHostedTests` and `PVPopupTests` do), and checked for first responder, Tab order and what was saved.
- A debug-only gallery window that shows each component on its own, in each state, in light and dark. The card brief's frames can be checked against it.

**Existing code is in scope.** Decided 2026-12-01. Where today's Evidence graph code doesn't meet these standards, refactoring it comes first. What stands out:

- **Layout and paint are one function.** Done in S19-02: each part of a card (header, row, Add property row, footer) is a layout value built from content and width, `EvidenceSubjectCardLayout` and `EvidenceBridgeCardLayout` stack them, and `EvidenceCardView` only paints them. The live card can now share the painted card's layout.
- **Geometry is spread across constants and measurement.** Done in S19-02: the part layouts and the kind layouts own the heights (row minimum 46, header, footer 36), and `EvidenceSubjectCard` and `EvidenceBridgeCard` keep only the card width, the action ids and the frame and hit reads from a recorded layout.
- **The graph model does many jobs.** `EvidenceGraphModel` (about 1,400 lines) holds the files row, armed tools, create and edit sheets, Promote and Unpromote, composer locations and the graph read. Split it by concern first, so the selected Citation and the focus model have a home.
- **Tool and sheet state are two enums.** The loose flags became `EvidenceGraphTool` and `EvidenceGraphSheet`, and the selection became `GraphCanvasSelection` (A-32, S12-37, S19-01).
- **`EvidenceGraphView`** (about 1,200 lines) holds the header, files row, callouts, palette and sheets together. The Citations control and the Graph menu aren't added to it as is.

**Documented like `GraphCanvas`.** The canvas kit gets a README with a table of its types and a reuse contract, like [`GraphCanvas/README.md`](../../../macos/App/Features/GraphCanvas/README.md). [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md) and `design-system-layers.md` get a line on where AppKit canvas components go.

## One Observation entry model

The composer's authoring path holds model state the cards need: the vocabulary, the value checks, custom terms and the Observation writes. That logic moves into one Observation entry model the card hosts, not a copy (`CitationComposerModel+Authoring`, `CitationComposerVocabulary`, `CitationComposerAuthoring`). Anything later (a Person page "add a fact", Promote) can host it too.

## Data model

No schema change. Every Observation already has exactly one Citation ([`interpretation-layer-data-model.md`](../../interpretation-layer-data-model.md) §7), and the write RPCs already take a Citation ID. The selected Citation is UI state. The engine changes are the Citation list's order and the Move write and RPC.

## What this makes moot

- In the composer follow-ups (`ideas/citation-composer-followups.md`, since deleted): the bridge-mode subject filter, the cropped preview in the New observation dialog, saved lines rebuilding on each keystroke, and the draft state on observation rows. They go with the dialog and the column.
- The handoff problem in [`evidence-graph-structure-shortcuts.md`](../../ideas/evidence-graph-structure-shortcuts.md): with a selected Citation, a placed cluster is cited when it is created. Those shortcuts are planned for Spike 21.
- A Property rename leaving the canvas on an old label ([`evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md)) matters more, because the cards become the only place Observations are read. It stays an idea.

## Open questions

Product calls left for the PR plans; `plan-pr` asks them again:

- **The collapsed control's shape, and whether the composer's columns are an accordion.** The boards decide (S19-D1, S19-D9).
