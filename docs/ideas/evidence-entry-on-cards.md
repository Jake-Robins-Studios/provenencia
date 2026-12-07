# Evidence entry on the cards

**Status:** idea, not scheduled. Started 2026-12-01 from dogfooding. This would replace parts of what Spikes 7 and 8 built ([Spike 7](../deployment-plan/archive/spike-7/README.md), [Spike 8](../deployment-plan/archive/spike-8/README.md)). It is large enough to need an odd-numbered spike of its own, with briefs.

**In one line:** arm a Citation on the Evidence graph, then type Observations straight into the Subject cards. The Citation composer shrinks to the Citation itself: locator, transcription, citation metadata and depictions. It stops being a second place to read and write Observations.

## What dogfooding showed

1. **Few Citations, many Observations.** We assumed the two would be roughly even. In practice a Source usually has one Citation, or a handful. A single-page document rarely needs more than one. Most of the typing goes into Observations.
2. **Too much travel between two places.** Adding a property means leaving the graph for the composer, filling in a modal dialog, saving, and going Back. The researcher keeps crossing between two views of the same Observations.
3. **Observations are shown twice.** The cards show a Subject's Observations, and the composer's right-hand column (`CitationComposerSubjectGroups`) shows them again, grouped by Subject. The cards are the better of the two: they are clear, and working with them feels good.
4. **The fastest rhythm is one Subject at a time.** Pick a person, then type name, birth date, age and residence one after another. Today every property is its own trip through the New observation dialog.

## How it works today

- **Evidence graph** (`EvidenceGraphView`, `EvidenceGraphModel`). Each card is painted into a cached image (`GraphCanvasItemView`, since S11-21). A card has a header, a ruled row for each cited property, an Add property row and the Promote footer. The canvas already has armed tools (`armedKind`, `armedConnect`, `armedSelect`) and an input mode (`EvidenceCanvasInputMode`). The header lists the Source's files with their citation counts (`EvidenceGraphFiles`).
- **Citation composer** (`CitationComposerView`). This is a workspace place (Spike 7, Option B). It has three columns: the Artifact viewer, the evidence column (locator, transcription, citation fields, depictions), and the observations column, which lists every Observation on the Citation, grouped by Subject. A new Observation is entered in a 520 pt form dialog (`CitationComposerAuthoringBox`) with property and bridge modes.
- **Ways in** (`CitationComposerEntry`): `addProperty` (a card's Add property row), `edit` (a row's pencil), and `connect` (the Connect tool, which writes a cited bridge).
- **The rules that stay** (Spike 8): the Citation is the document; Observations commit one row at a time; nothing is deleted by omission; Connect writes the bridge and its edges in one transaction.

## The idea

### 1. Split the composer's two jobs

The composer does two things today:

- **It edits the Citation:** where on the Artifact (page, region), the transcription, the citation-level metadata, and depictions.
- **It edits the Observations on that Citation.**

The cards can do the second job better. The composer keeps the first and becomes a **Citation editor**. Because Citations are few, a heavier and more deliberate place for them is fine. Observations are where speed matters.

The simplified composer is two parts: the existing document viewer, and the Citation's form: every field a Citation has today (label, locator, transcription, uncertain transcription and its note, notes, citation metadata). No new field. It is reached from the Citations sidebar ([section 2](#2-arm-a-citation-on-the-graph)): Add for a new Citation, and Edit or a double-click for an existing one. Save goes back to the graph with that Citation armed.

### 2. Arm a Citation on the graph

Add one more armed state beside the existing tools: **the armed Citation**. It is the Citation every new Observation on the canvas goes onto.

**The Citations sidebar.** Described by the user 2026-12-01. A sidebar on the right edge of the Evidence graph lists every Citation on this graph. The rhythm is: click a Citation, edit the graph; click another Citation, edit the graph.

- **It blends into the graph.** The sidebar is transparent, and its Citations float over the canvas as buttons, the way the Connect controls do today. It doesn't read as a separate panel bolted onto the side.
- **Listed in the order they were made.** Oldest first, so a new Citation lands at the bottom. Citation IDs are UUIDv7, so `ORDER BY id` gives that order with no new column (`sqlFirstOfSource` in `core/database/citations` already relies on it). Today's per-Artifact list sorts by ref instead.
- **It collapses.** Expanded, each Citation shows its label, its ref (`CIT-…`) and the start of its transcription. Collapsed, the list is still there, in a condensed button shape that takes less room. Either way, every Citation can be clicked.
- **One Citation is highlighted: the armed one.** Clicking a Citation moves the highlight. Nothing else happens; there is no dialog and no navigation.
- **An Add button** opens the simplified composer to make a new Citation ([section 6](#6-what-the-composer-keeps-and-what-goes)). Save brings the researcher back to the graph, with the new Citation in the list, highlighted and ready to use.
- **Edit and Delete live in a context menu,** so the sidebar carries no Edit or Delete buttons. Right-click a Citation for Edit (opens the composer on that Citation) and Delete (with its Impact). **Double-click** also opens it in the composer.
- **When there is only one Citation, it is armed automatically.** In the common case the researcher never touches the list.
- **When there are none,** the sidebar shows only Add. Add property on a card says a Citation is needed first, and points at Add.
- **Arming is sticky** for the graph's visit and is remembered on Back, like other workspace state (`WorkspaceRevisit`). Coming back from the composer's Save arms the Citation just made.
- **Armed Citation versus armed tool:** the Citation is not a pointer tool. It does not change the input mode. It sets context for the tools: Place, Connect and Add property all cite it.
- **Arming is for new rows only.** Decided 2026-12-01. A card keeps showing every Observation from every Citation, together, with nothing marking which Citation backs which row, as today. The one link the screen does show: while a row is open (new or being edited), the sidebar highlights that row's Citation. Opening a saved row on another Citation arms that Citation.
- **More on the context menu:** **Open in new window** shows the Source's document with this Citation highlighted ([section 4](#4-see-the-citation-while-typing)).

### 3. An inline form on the Subject card

A card's Add property row becomes a small form inside the card:

1. **Property:** a type-ahead picker, filtered by the Subject type's bindings (`subject_type_properties`), with properties not yet used first.
2. **Value:** typed in the row for the simple types: text, integer, term and boolean.
3. **Polarity:** a small toggle on the row for a negative Observation. Its look is left to the designer.
4. **Return** saves the row (one row-level commit, as in Spike 8) and opens a fresh empty row on the same card, with focus back on Property. **Escape** abandons the open row. This loop works for everyone, whatever their keyboard settings ([section 7](#7-keyboard-and-voiceover)).

**Complex values open a sheet.** Decided 2026-12-01. Names, dates and other structured values open a sheet from the row, with their existing editor in it. A sheet is cheap now, because the researcher never left the graph to get here. When the sheet saves, the row is saved, and a fresh row opens on the card. Because of this, the row never has to fit a name or date form, so the card's width isn't driven by them.

**Pictures open a tight sheet with a draw tool.** Decided 2026-12-01. A likeness or picture value (a depiction value) opens a new, minimal sheet: the Citation's picture and a draw tool for the region, nothing else. This replaces drawing a depiction in the composer.

**No links to other Subjects in the row.** A property whose value is another Subject is a connection, and the Connect tool makes it ([section 5](#5-connections)). The row form doesn't offer it.

**Move to Citation…** Decided 2026-12-01. A saved row's context menu on the card offers Move to Citation…, which opens a sheet to pick the Citation. It is rare, so it stays out of the row form.

It is a true move, decided 2026-12-01: one audited write that changes the Observation's `citation_id`, keeping its ID and ref. A delete and re-add would lose what points at the Observation:

- its `observation_notes` (cascade-deleted);
- Identity Claim pins in `identity_claim_evidence` (cascade-deleted, which weakens the claims that pinned it);
- a person's chosen portrait, `canonical_entities.preferred_likeness_observation_id` (set to null);
- one continuous audit history, and the `OBS-` ref.

The move has to check three things:

- **Same graph.** Already enforced by the writes (`requireSameGraph`), and the sidebar only lists this graph's Citations.
- **Connection rows.** A bridge's edge Observations are locked to it (`edge_locked`). Either all of a connection's rows move together, or Move to Citation isn't offered on them.
- **Pictures.** A depiction's region is validated against its Citation's locator (`ValidateDepictionRegion`). The move re-runs that check against the new Citation and refuses if it fails.

There is no such write today: the Observation update matches on `id` **and** `citation_id` (`core/database/observations/update.go`), so it can't change the Citation. A move needs a small new write and RPC, with its audit scope ([`add-audit-scope`](../../.agents/skills/add-audit-scope/SKILL.md)).

This matches the one-Subject-at-a-time rhythm: click a card, then type property, value, Return, property, value, Return.

Editing a saved row works the same way. Click its value and it opens inline. This replaces the pencil → composer → edit dialog path.

**Built in AppKit, by hand.** Decided 2026-12-01. The form is AppKit, not SwiftUI. The canvas already is: `GraphCanvasItemView` is an `NSView` that paints itself into a cached image, and `EvidenceCardView` paints the cards with `PVPainter`. The form will be low-level and hand-built: its own field views, its own key handling (Return, Tab, Escape) and its own focus ring. That costs more up front. It pays off because nothing sits between us and the responder chain, which is where SwiftUI and `List` caused trouble before.

**The canvas constraint:** cards are cached images, not live views. While a card is being edited, it stops showing its cached image and hosts real AppKit controls (field editors and pop-ups) in its own subviews. When editing ends, it goes back to the image. Only one card is live at a time. While it is live, the card grows downward, and its edges have to follow its measured height. `EvidenceSubjectCard.edgeFrame` already reads a measured layout.

**Learn from the metadata board.** [`metadata-board-redesign.md`](metadata-board-redesign.md) records why an inline row editor inside a SwiftUI `List` kept producing focus, height and Tab bugs. Building in AppKit by hand avoids the table. The other lessons still apply: one owner of the draft, one way to enter a value (not four), and Tab order and focus proven in the running app before anything is built on top of them.

### 3a. The card's design is open

The cards were designed for reading, before inline entry was on the table. **The look they have today is not a requirement.** If a ground-up card makes the form simpler, easier to build or better to use, redesign the card. Don't fit the form around the current layout.

The parts of today's card that were drawn for reading and may not survive editing:

- **The fixed 264 pt width** (`EvidenceSubjectCard.width`). Names and dates open sheets, so the width only has to suit the simple row; the designer may still change it.
- **The 46 pt ruled property rows,** with a label above the value and a conflict gutter. An entry row may want label and value side by side, with the property field and the value field lined up in columns, so a run of rows reads like a form.
- **The quiet Add property row and the dashed uncited footer.** With an armed Citation, every card can always take a new row, so the empty state may change.
- **The polarity toggle** is new to the row and needs a place.
- **The Promote footer.** It may need to move or hide while a card is live, so the form doesn't end in a button that does something unrelated.

Ideally the painted card and the live card are the same layout, one painted and one with controls in it. Then switching between them moves nothing. If one layout can't serve both, the brief should say how the card changes when it becomes live.

### 3b. One brief for the whole card

Decided 2026-12-01. **One design brief covers every change this work makes to how a Subject or bridge card looks,** across the whole spike. The card is designed once, as a whole. It is not reshaped a little by each PR.

This is a deliberate exception to [`add-design-brief`](../../.agents/skills/add-design-brief/SKILL.md)'s "one brief, one PR" rule. When the spike is planned, its working rules should name the exception. That rule exists because a requirement in a brief that no PR ships gets missed (S15-D1). So each card requirement in this brief names the PR that ships it, and the spike's PR map lists the brief against every one of those PRs. Views that are not the card (the Citations sidebar, the Citation window, the value sheets, the reduced composer) keep their own briefs.

The card brief should cover every state and part of the card that this idea touches:

- **Painted and live:** the reading card and the editing card, ideally one layout.
- **Rows:** a saved row, an open entry row, a row being edited, a row with an error, and a row saving.
- **Value editors in a row:** text, integer, term and boolean typed inline; how a name, date or picture row shows that it opens a sheet.
- **Polarity:** the small toggle that makes a row negative, and how a negative row reads. The designer decides its look.
- **A row's context menu:** Move to Citation… and the other row actions.
- **Conflicts:** today's conflict bracket and negated marks, redrawn for the new row.
- **Empty and uncited states:** a new card with no rows, and a card when no Citation is armed.
- **Footer:** Promote and the promoted membership row, and what happens to them while the card is live. Since S17-16 the membership row shows the handle's title for every kind, painted on one line, so a long event title ("Marriage of John Smith and Mary Jones at …") or place name is cut off. The canvas shows a hover tooltip only for a nested action that sets `help` (today Unpromote), and the title's target sets none, so a mouse user can read the full title only by opening the page (VoiceOver already reads it). The brief decides how a long title fits: wrapping, a tooltip on the canvas, or another layout.
- **Bridge cards:** the cited sentence, the term picked inline on a new bridge, and extra properties on a bridge.
- **Selection, focus and hover:** the selected card, the live card's focus ring, and how a card shows keyboard focus when arrows will move it ([section 7](#7-keyboard-and-voiceover)).
- **Width and growth:** the card's width (fixed or not), and how it grows downward while edges follow it.
- **Light and dark,** and what VoiceOver reads for each state ([section 7](#7-keyboard-and-voiceover)).

### 4. See the Citation while typing

The reason to visit the composer today is that it puts the Artifact next to the form. Without that, entry on the cards would mean typing from memory.

**What the researcher does today.** In practice the user opens the Source's file in a separate window with the Open file button at the top right of the graph, and types beside it. That button (`openSelectedFile`, `ProjectFiles.openObject`) hands a read-only copy of the file to its default app, usually Preview (S18-16). It shows the whole file and knows nothing about Citations.

**The idea: a Citation window.** Described by the user 2026-12-01. The Citations sidebar's context menu gets **Open in new window**. It opens a window, built for this, that shows the Source's document with that Citation highlighted: its page, and its region outlined. It sits beside the main window while the researcher types on the cards.

- **Built on what the composer has.** The composer's viewer (`CitationComposerViewerPane`, the Artifact viewer) already shows a Citation's page and region. The window should reuse it, not be a second viewer.
- **It stays put.** Decided 2026-12-01. A Citation window stays on the Citation it was opened for; arming another Citation doesn't change it. Revisit if that turns out unintuitive.
- **The transcription in the window too?** Probably, under the image, so either can be read at a glance.
- **One workspace window.** Spike 16 locked the app to one workspace window (S16-60, [`multiple-windows-and-sync.md`](multiple-windows-and-sync.md)). This window is not a second workspace: it is a read-only viewer that writes nothing, so most of what that file lists (sessions, commit announcements, menu commands following the key window) shouldn't apply. The plan has to confirm that. It does need to close when the project closes, and to cope with its Citation being deleted.

### 5. Connections

The Connect tool already writes a cited bridge. With an armed Citation, Connect needs no trip through the composer. Drag from one card to another, choose the term inline on the new bridge card (where the type has terms), and it is saved. Extra properties on a bridge (a date on a marriage) use the same inline form as a Subject card.

### 6. What the composer keeps and what goes

| Keeps (Citation editor) | Goes or moves |
| --- | --- |
| Artifact viewer and the locator (page, region) | The observations column (`CitationComposerSubjectGroups`, `CitationObservationRows`) |
| Transcription, Auto Transcribe, Paste from selection | The New observation dialog (`CitationComposerAuthoringBox`), replaced by the card form |
| Citation metadata (Spike 15's citation level) | The `addProperty` and `connect` entries |
| | Drawing a depiction moves to its own tight sheet ([section 3](#3-an-inline-form-on-the-subject-card)) |
| | Most of the edit-sheet path for a single Observation |
| Delete Citation, with its Impact | |

The composer might still show a read-only count or list of what the Citation supports ("12 Observations on 4 Subjects"), with each item linking back to its card on the graph.

### 7. Keyboard and VoiceOver

Agreed with the user 2026-12-01. Part of this redesign, not a later add-on.

**Two audiences.**

- **Everyone** gets the typing loop inside a card: property, value, Return, and again. That's the fast path for a mouse user too: click a card's Add property row, then type without reaching for the mouse.
- **Keyboard navigation users** get everything below: moving between regions, cards, rows and controls without a mouse. This follows the system setting (System Settings → Keyboard → Keyboard navigation, read as `NSApp.isFullKeyboardAccessEnabled`). With it off, Tab reaches only text fields, as everywhere else on macOS. Treat the users who turn it on as keyboard power users: give them shortcuts, not just reachability.

Today none of this exists. The canvas turns down keyboard focus (`GraphCanvasDocumentView.acceptsFirstResponder` is `false`), so cards can't be reached from the keyboard. VoiceOver reaches them only through the canvas's custom rotors.

**Three levels.** macOS has no ARIA-style landmarks. The same shape is built from AppKit's Tab order (the key view loop), views that handle their own keys once focused, and VoiceOver groups. It follows the web's composite-widget pattern: one stop per group, and keys move inside it.

1. **Regions.** The add-card toolbar (top left), the controls at top right, the cards, and the Citations sidebar. Tab and Shift-Tab move between regions. Each region remembers its last focused item, so coming back lands where the researcher left.
2. **Items in a region.**
   - In the toolbar, Left and Right move between buttons; Space or Return arms the tool.
   - In the sidebar, Up and Down move between Citations; Space or Return arms the Citation.
   - On the graph, **Tab and Shift-Tab move between cards** (in reading order: top to bottom, then left to right). **Arrows move the focused card** on the grid, as in Keynote and Figma. Because the graph keeps Tab for itself, **Control-Tab** leaves the graph for the next region. This is the macOS convention for views that use Tab, such as text views.
3. **Inside a card.** Return enters the focused card. Tab and Shift-Tab then cycle only inside it: the saved rows, the add-row form, then Delete, Promote and Unpromote. Return on a saved row opens it for editing; Tab moves between its fields; Return saves.

**Escape always goes up one level:** it cancels an open row, then leaves the card with the card still focused. Return goes down, Escape goes up, the same in every region.

**Placing a card by keyboard.** Arm a tool (Tab to the toolbar and press Space, or its shortcut). A ghost card appears on the graph, beside the focused card or in the middle of the view. Arrows move the ghost a grid cell at a time, Return places it, Escape cancels. The canvas's placement preview already draws a ghost for the mouse; the keyboard moves the same one.

**Connecting by keyboard.** Decided 2026-12-01. What arming Connect does depends on how it was armed:

- **By a mouse click** on the toolbar button: today's behavior, whatever the setting. A free line follows the pointer, and a click on the second card makes the connection.
- **By keyboard** (the shortcut, or Space on the focused toolbar button), with keyboard navigation on: a picker opens. The focused card is the first end; the picker lists the cards it can be connected to (the connect matrix already says which kinds pair), and Return makes the connection on the armed Citation. With no card focused, the picker asks for both ends.

**Moving a card by keyboard.** With a card focused, arrows move it one grid cell, and **Shift-arrow** moves it one card's width (decided 2026-12-01; tune it when building). A run of presses should be one move, written once the keys stop or focus leaves, not one write per press. Edges follow as the card moves, as they do during a drag.

**Shortcuts and the menu bar.** Every shortcut is a menu item first. A **Graph** menu in the menu bar (between View and Window) holds the graph's commands with their shortcuts, so they can be found, VoiceOver reads them, and a mouse user can learn them. The same items, with the same shortcuts shown, appear in the toolbar's tooltips and the context menus. The menu's items are enabled only while an Evidence graph is on screen. That should come from the graph view publishing its model to the menu (SwiftUI's focused scene values), not from a shared coordinator. Watch for the known issue noted on Back / Forward in `ProvenenciaApp`: a Scene command kept its first enabled state.

Proposed keys (2026-12-01, accepted for now; reviewed again when the spike is planned), chosen to avoid the system's reserved shortcuts and the app's own:

| Command | Proposed | Why this key |
| --- | --- | --- |
| Add Person | ⌥⌘P | P for Person |
| Add Event | ⌥⌘E | E for Event |
| Add Place | ⌥⌘L | L for Location; P is taken |
| Connect | ⌥⌘K | ⌘K is the usual "link" key in Mac apps. Here ⌘K is the omnibar, so the Option form |
| New Citation… | ⌥⌘N | N for New |
| Next Citation / Previous Citation (arms it) | ⌥⌘↓ / ⌥⌘↑ | Down and up the sidebar's list |
| Show / Hide Citations | ⌥⌘I | The Mac convention for a right-hand inspector (Pages, Keynote, Finder's Inspector) |
| Open Citation in New Window | ⌥⌘O | O for Open |
| Delete (the focused card or row) | ⌘⌫ | The standard Delete in the Edit menu |
| Select All cards | ⌘A | The standard Select All in the Edit menu |

Kept clear, and why:

- **⌘C, ⌘V, ⌘X, ⌘Z, ⌘A, ⌘S, ⌘W, ⌘Q, ⌘H, ⌘M, ⌘N, ⌘O, ⌘P, ⌘F, ⌘G, ⌘,** are the standard menus. Copy and Paste stay free for pasting a cluster of cards ([`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md)).
- **⌥⌘ with C, V, F, T, H, M, W, D, 8, = or Esc:** Copy Style and Paste Style in text, Find and Replace, Show Toolbar, Hide Others, Minimize All, Close All, the Dock, Zoom, Force Quit.
- **⌃⌘ with F, Q, S, D, Space:** full screen, Lock Screen, Show Sidebar (the left sidebar may already use it), Look Up, the emoji picker.
- **⌃⌥ with anything:** the VoiceOver keys. A shortcut there would be taken from VoiceOver users.
- **The app's own:** ⌘[ and ⌘] (Back and Forward), ⌘K (the omnibar), ⌘F and ⌘N (the Properties page), ⌘F (the composer's viewer), and ⌥↑ / ⌥↓ (moving a name part in the name editor).
- **Bare arrows and Shift-arrows** move the focused card, so the Citation commands use ⌥⌘ arrows.

The plan should check this table against the app's menus as they are then, and against macOS's own list of keyboard shortcuts.

**VoiceOver reads the same structure.** Each region is an accessibility group with a label ("Add cards", "Citations", "Evidence graph"). VoiceOver users step into a group and back out (VO-Shift-Down, VO-Shift-Up), which is the same three levels. A card is a group whose children are its rows and controls. The live card reads as a form, and a painted card as a group the user can enter. Keep the existing rotors. The floating sidebar and the sheets need labels and a sensible reading order too.

**One focus model.** Build the levels as one plain Swift type, separate from any view: regions contain items, items contain parts, and the rules above say where each key goes. Then:

- Key moves are pure functions ("from card A, Tab goes to card B"; "Escape from an open row returns to its card") and get unit tests. Unlike the metadata board, the rules don't depend on the running app to be checked; only the AppKit wiring does.
- The AppKit views draw the focus ring where the model says and pass keys to it.
- VoiceOver's groups and children come from the same tree, so keyboard focus and the VoiceOver cursor agree on the levels (macOS keeps them separate).
- Another canvas (a family tree, [`graph-canvas-second-host.md`](graph-canvas-second-host.md)) gets the same navigation by describing its own regions. The rules and the card-moving belong in `GraphCanvas`, not in the Evidence graph.

### 8. An AppKit component library for the canvas

Decided 2026-12-01. **The card's AppKit pieces are built as a small, contained component library, with clean separation of concerns and unit tests for each piece.** Without SwiftUI, every piece (a text field in a row, a type-ahead property picker, a toggle, a focus ring, a row that opens and saves) is hand-built and complex. So they get built well from the start, with real time set aside for it. This is not something to rush to get the card on screen.

**Two layers, like the rest of the app.** The library follows the layering in [`design-system-layers.md`](../design-system-layers.md) and the boundary `GraphCanvas` already keeps:

| Layer | Holds | Rule |
| --- | --- | --- |
| **Canvas kit** (content-agnostic, beside `GraphCanvas`) | The field, the type-ahead picker, the toggle, the button, the focus ring, the live-item host (swapping a painted item for live controls and back), the focus model ([section 7](#7-keyboard-and-voiceover)) | No Evidence, catalog or store types, like `GraphCanvas` today. A family-tree canvas could use every piece |
| **Evidence card** (in `EvidenceGraph`) | The card's layout, the row (saved, open, editing, saving, error), the add-row form, the footer, the bridge card | Composes the canvas kit. Knows about Observations; never talks to the store directly |

Both layers use the kit's tokens (`PVColor`, `PVSpacing`, type styles) and paint through `PVPainter`, as the cards do today. The library adds no second set of colors or metrics. Where a piece looks like an existing `PV*` component, it looks the same; the AppKit version is a second implementation of the same design, not a new design.

**Each component splits the same way:**

- **Layout:** a value type that computes frames from content and width. Pure, so it's unit-tested without a view. The painted card and the live card read the same layout ([3a](#3a-the-cards-design-is-open)), so nothing moves when a card goes live.
- **State:** a value type for the component's states and the moves between them (a row: rest → open → editing → saving → saved or error). Pure, and unit-tested for each move.
- **View:** a thin `NSView` that draws the state at the layout's frames and passes events up. No decisions of its own.
- **Controller:** the one place that talks to the store and the session, at the Evidence card layer only.

**Testing.**

- Layout, state and the focus model: plain unit tests ([`add-swift-test`](../../.agents/skills/add-swift-test/SKILL.md)).
- Views: hosted in an offscreen window (`hostInBorderlessWindow` in `HostedWindow.swift`), sent real key events (`NSEvent.keyEvent`, as `SourcesOutlineHostedTests` and `PVPopupTests` do), and checked for first responder, Tab order and what was saved. This is the check the metadata board never had: there, Tab order and focus were only found broken in the manual check.
- A debug-only gallery window that shows each component on its own, in each state, for checking by eye in light and dark. It could also be what the design brief's frames are checked against.

**Existing code is in scope.** Decided 2026-12-01. Where today's Evidence graph code doesn't meet these standards, refactoring it is part of this work, not a later cleanup. The new card must not sit on top of code that mixes the concerns this section separates. What stands out now:

- **Layout and paint are one function.** `EvidenceCardView.subject(…)` and `.bridge(…)` measure a card by running the paint code with an optional `PVPainter` (`painter?.text(…)`, `painter?.fill(…)`); with no painter they only measure. `EvidenceCardLayout` is the result, not a pure layout of its own. Splitting these into a layout value and a painter that reads it is what lets the live card share the painted card's layout.
- **Geometry is spread across constants and measurement.** `EvidenceSubjectCard` holds fixed heights (row 46, header 28, footer 36, and so on) beside the measured layout, with comments keeping the two in step. One layout type should own them.
- **The graph model does many jobs.** `EvidenceGraphModel` (about 1,460 lines) holds the files row, armed tools, create and edit sheets, Promote and Unpromote, composer locations and the graph read. The armed Citation and the focus model need a clear home, not more in this file. Split it by concern first.
- **Tool and sheet state are loose flags** (`armedKind`, `armedConnect`, `armedSelect`, `isCreating`, `editingSubjectID`). One tool enum and one sheet enum, already parked in [`evidence-graph-followups.md`](evidence-graph-followups.md), become needed here: the armed Citation, keyboard placement and the Connect picker all join that state.
- **`EvidenceGraphView`** (about 1,220 lines) holds the header, files row, callouts, palette and sheets together. The Citations sidebar and the Graph menu shouldn't be added to it as is.
- **Paint bugs the new card would inherit:** shadows that fall upward, and cached images in untagged device RGB on wide-gamut screens ([`evidence-graph-followups.md`](evidence-graph-followups.md)). Fix them in the new painter rather than carry them over.

The plan for each refactor names what it moves, and the tests that show behavior didn't change, before the new work builds on it.

**Documented like `GraphCanvas`.** The canvas kit gets a README with a table of its types and a reuse contract (what a host supplies, what the kit supplies), like [`GraphCanvas/README.md`](../../macos/App/Features/GraphCanvas/README.md). When the spike is planned, [`add-ui-component`](../../.agents/skills/add-ui-component/SKILL.md) and `design-system-layers.md` need a line on where AppKit canvas components go, so later work finds the kit instead of adding a one-off.

## What this would make moot

- Most of [`citation-composer-followups.md`](citation-composer-followups.md): the bridge-mode subject filter, the cropped preview in the New observation dialog, saved lines rebuilding on each keystroke, the draft state on observation rows, and the composer's two remembered scroll positions.
- The handoff problem in [`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md): "the open problem is the Citation." With an armed Citation, a placed wedding cluster or a pasted copy is cited when it is created. That makes both shortcuts much smaller.
- A Property rename leaving the canvas on an old label ([`evidence-graph-followups.md`](evidence-graph-followups.md)) matters more, because the cards become the only place Observations are read.

## Data model

No schema change is expected. Every Observation already has exactly one Citation ([`interpretation-layer-data-model.md`](../interpretation-layer-data-model.md) §7), and the write RPCs already take a Citation ID. Arming is UI state. The change is in the macOS client and in which RPCs it calls from where.

One check: the composer's authoring path may depend on composer-only model state (vocabulary, duplicates, custom terms, new Subject). That logic should move into something the graph can use, not be copied. In the spirit of shared infrastructure, this could be one Observation entry model that both the card and anything later (a Person page "add a fact", Promote) can host.

## Open questions

None open as of 2026-12-01. New ones go here as the idea is worked on.

## Possible order of work

A rough cut for when this is pulled into a spike. It is not a PR map.

1. The one card brief ([3b](#3b-one-brief-for-the-whole-card)): every card change in the spike, drawn together, starting from entry rather than from today's card.
2. An AppKit spike: one live card with one hand-built field, proving key handling, Tab, focus, the swap from image to live and back, and edges that follow as the card grows. Do this before building anything on top of it. Its lessons shape the component library; its code may not survive.
3. Refactor today's Evidence graph to the section 8 standards: layout apart from paint, one layout type for card geometry, `EvidenceGraphModel` and `EvidenceGraphView` split by concern, one tool enum and one sheet enum, and the shadow and color-space fixes. No visible change; tests show behavior held.
4. The focus model in `GraphCanvas`: regions, items and parts, and the key rules, with unit tests. Built before the card form, so the form plugs into it from the start.
5. The canvas kit ([section 8](#8-an-appkit-component-library-for-the-canvas)): the field, the type-ahead picker, the toggle, the focus ring and the live-item host, each with its layout, state, view and tests, plus the gallery and the README. Give this a slice of its own in the spike, and the time it needs.
6. A shared Observation entry model, pulled out of `CitationComposerModel+Authoring`, with tests.
7. The armed Citation on the graph: the Citations sidebar (expanded and collapsed, the highlight, the context menu, double-click), the default when there is one Citation, and remembering it on Back.
8. The new card and its live form, for text, integer, term and boolean, with the polarity toggle and Return-to-next-row.
9. Sheets from a row for names, dates and other structured values.
10. The tight picture sheet with its draw tool, for depiction values.
11. Move to Citation… on a row's context menu: the new move write and RPC, then the menu item and its sheet.
12. The Citation window, opened from the sidebar.
13. Connect writing straight onto the armed Citation, with the term picked inline.
14. Shrinking the composer to the Citation editor, with Add and Save going to and from the sidebar, and removing the observations column, the authoring dialog, depiction drawing and the `addProperty` / `connect` entries.
15. Keyboard navigation for keyboard users: regions and Control-Tab, Tab between cards, arrows moving a card, the keyboard ghost for placing, and the Graph menu shortcuts.
16. VoiceOver groups from the focus model, checked on the running app.
17. Then reconsider the structure shortcuts on top of the armed Citation.

Steps 8, 11 and 13 build cards from the step 1 brief and need no card brief of their own. The other views need their own briefs: the Citations sidebar, the Citation window, the picture sheet and the reduced composer. The name and date sheets reuse today's editors and may need none.
