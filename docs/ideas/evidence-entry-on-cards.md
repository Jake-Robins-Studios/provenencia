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

The simplified composer is two parts: the existing document viewer, and the Citation's form (label, transcription, locator, citation metadata). It is reached from the Citations sidebar ([section 2](#2-arm-a-citation-on-the-graph)): Add for a new Citation, and Edit or a double-click for an existing one. Save goes back to the graph with that Citation armed.

### 2. Arm a Citation on the graph

Add one more armed state beside the existing tools: **the armed Citation**. It is the Citation every new Observation on the canvas goes onto.

**The Citations sidebar.** Described by the user 2026-12-01. A sidebar on the right edge of the Evidence graph lists every Citation on this graph. The rhythm is: click a Citation, edit the graph; click another Citation, edit the graph.

- **It blends into the graph.** The sidebar is transparent, and its Citations float over the canvas as buttons, the way the Connect controls do today. It doesn't read as a separate panel bolted onto the side.
- **It collapses.** Expanded, each Citation shows its label, its ref (`CIT-…`) and the start of its transcription. Collapsed, the list is still there, in a condensed button shape that takes less room. Either way, every Citation can be clicked.
- **One Citation is highlighted: the armed one.** Clicking a Citation moves the highlight. Nothing else happens; there is no dialog and no navigation.
- **An Add button** opens the simplified composer to make a new Citation ([section 6](#6-what-the-composer-keeps-and-what-goes)). Save brings the researcher back to the graph, with the new Citation in the list, highlighted and ready to use.
- **A context menu on each Citation:** Edit (opens the composer on that Citation), Hide and Delete (with its Impact). **Double-click** also opens it in the composer.
- **When there is only one Citation, it is armed automatically.** In the common case the researcher never touches the list.
- **When there are none,** the sidebar shows only Add. Add property on a card says a Citation is needed first, and points at Add.
- **Arming is sticky** for the graph's visit and is remembered on Back, like other workspace state (`WorkspaceRevisit`). Coming back from the composer's Save arms the Citation just made.
- **Armed Citation versus armed tool:** the Citation is not a pointer tool. It does not change the input mode. It sets context for the tools: Place, Connect and Add property all cite it.
- **The cards echo it,** perhaps with a quiet tint on rows cited by the armed Citation. Showing *which* Citation backs each row is new to the cards; rows don't show it today. That belongs in the card brief ([3b](#3b-one-brief-for-the-whole-card)).

### 3. An inline form on the Subject card

A card's Add property row becomes a small form inside the card:

1. **Property:** a type-ahead picker, filtered by the Subject type's bindings (`subject_type_properties`), with properties not yet used first.
2. **Value:** the value editor for the property's type (text, integer, date, name, term, subject, boolean).
3. **Return** saves the row (one row-level commit, as in Spike 8) and opens a fresh empty row on the same card, with focus back on Property. **Escape** abandons the open row. **Tab** moves Property → Value → (polarity / more) → Save.

This matches the one-Subject-at-a-time rhythm: click a card, then type property, value, Return, property, value, Return.

Editing a saved row works the same way. Click its value and it opens inline. This replaces the pencil → composer → edit dialog path.

**Built in AppKit, by hand.** Decided 2026-12-01. The form is AppKit, not SwiftUI. The canvas already is: `GraphCanvasItemView` is an `NSView` that paints itself into a cached image, and `EvidenceCardView` paints the cards with `PVPainter`. The form will be low-level and hand-built: its own field views, its own key handling (Return, Tab, Escape) and its own focus ring. That costs more up front. It pays off because nothing sits between us and the responder chain, which is where SwiftUI and `List` caused trouble before.

**The canvas constraint:** cards are cached images, not live views. While a card is being edited, it stops showing its cached image and hosts real AppKit controls (field editors and pop-ups) in its own subviews. When editing ends, it goes back to the image. Only one card is live at a time. While it is live, the card grows downward, and its edges have to follow its measured height. `EvidenceSubjectCard.edgeFrame` already reads a measured layout.

**Learn from the metadata board.** [`metadata-board-redesign.md`](metadata-board-redesign.md) records why an inline row editor inside a SwiftUI `List` kept producing focus, height and Tab bugs. Building in AppKit by hand avoids the table. The other lessons still apply: one owner of the draft, one way to enter a value (not four), and Tab order and focus proven in the running app before anything is built on top of them.

### 3a. The card's design is open

The cards were designed for reading, before inline entry was on the table. **The look they have today is not a requirement.** If a ground-up card makes the form simpler, easier to build or better to use, redesign the card. Don't fit the form around the current layout.

The parts of today's card that were drawn for reading and may not survive editing:

- **The fixed 264 pt width** (`EvidenceSubjectCard.width`). Names and dates may want a wider card, at least while it is live.
- **The 46 pt ruled property rows,** with a label above the value and a conflict gutter. An entry row may want label and value side by side, with the property field and the value field lined up in columns, so a run of rows reads like a form.
- **The quiet Add property row and the dashed uncited footer.** With an armed Citation, every card can always take a new row, so the empty state may change.
- **The Promote footer.** It may need to move or hide while a card is live, so the form doesn't end in a button that does something unrelated.
- **How a row shows its Citation.** No row shows its Citation today. The new card should decide that from the start, not add it as a mark later.

Ideally the painted card and the live card are the same layout, one painted and one with controls in it. Then switching between them moves nothing. If one layout can't serve both, the brief should say how the card changes when it becomes live.

### 3b. One brief for the whole card

Decided 2026-12-01. **One design brief covers every change this work makes to how a Subject or bridge card looks,** across the whole spike. The card is designed once, as a whole. It is not reshaped a little by each PR.

This is a deliberate exception to [`add-design-brief`](../../.agents/skills/add-design-brief/SKILL.md)'s "one brief, one PR" rule. When the spike is planned, its working rules should name the exception. That rule exists because a requirement in a brief that no PR ships gets missed (S15-D1). So each card requirement in this brief names the PR that ships it, and the spike's PR map lists the brief against every one of those PRs. Views that are not the card (the Citations sidebar, the viewer of the armed Citation, the reduced composer) keep their own briefs.

The card brief should cover every state and part of the card that this idea touches:

- **Painted and live:** the reading card and the editing card, ideally one layout.
- **Rows:** a saved row, an open entry row, a row being edited, a row with an error, and a row saving.
- **Value editors in a row:** text, integer, term, boolean and subject, plus name and date (inline, or a popover anchored on the row: [question 1](#open-questions)).
- **Polarity:** how a negative Observation is entered and shown ([question 3](#open-questions)).
- **Citations on the card:** which Citation backs each row, rows on the armed Citation, and rows on other Citations ([question 5](#open-questions)).
- **Conflicts:** today's conflict bracket and negated marks, redrawn for the new row.
- **Empty and uncited states:** a new card with no rows, and a card when no Citation is armed.
- **Footer:** Promote and the promoted membership row, and what happens to them while the card is live.
- **Bridge cards:** the cited sentence, the term picked inline on a new bridge, and extra properties on a bridge.
- **Selection, focus and hover:** the selected card, the live card's focus ring, and moving between cards by keyboard ([question 7](#open-questions)).
- **Width and growth:** the card's width (fixed or not), and how it grows downward while edges follow it.
- **Light and dark,** and what VoiceOver reads for each state ([question 8](#open-questions)).

### 4. See the Citation while typing

The reason to visit the composer today is that it puts the Artifact next to the form. Without that, entry on the cards would mean typing from memory.

- **A viewer on the graph,** showing the armed Citation: its page or region, zoomed in, with the transcription under it. It could reuse `CitationComposerViewerPane`.
- **Where it lives is open.** It could be part of the Citations sidebar: the armed Citation's entry opens up to show its region and transcription. Or it could be a separate collapsible pane. Folding it into the sidebar keeps one thing on the right edge instead of two.
- At narrow widths it may need to be a popover the researcher toggles.
- Open: is the transcription enough on its own, without the image, for most rows?

### 5. Connections

The Connect tool already writes a cited bridge. With an armed Citation, Connect needs no trip through the composer. Drag from one card to another, choose the term inline on the new bridge card (where the type has terms), and it is saved. Extra properties on a bridge (a date on a marriage) use the same inline form as a Subject card.

### 6. What the composer keeps and what goes

| Keeps (Citation editor) | Goes or moves |
| --- | --- |
| Artifact viewer and the locator (page, region) | The observations column (`CitationComposerSubjectGroups`, `CitationObservationRows`) |
| Transcription, Auto Transcribe, Paste from selection | The New observation dialog (`CitationComposerAuthoringBox`), replaced by the card form |
| Citation metadata (Spike 15's citation level) | The `addProperty` and `connect` entries |
| Depictions: drawing a face region needs the Artifact | Most of the edit-sheet path for a single Observation |
| Delete Citation, with its Impact | |

The composer might still show a read-only count or list of what the Citation supports ("12 Observations on 4 Subjects"), with each item linking back to its card on the graph.

## What this would make moot

- Most of [`citation-composer-followups.md`](citation-composer-followups.md): the bridge-mode subject filter, the cropped preview in the New observation dialog, saved lines rebuilding on each keystroke, the draft state on observation rows, and the composer's two remembered scroll positions.
- The handoff problem in [`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md): "the open problem is the Citation." With an armed Citation, a placed wedding cluster or a pasted copy is cited when it is created. That makes both shortcuts much smaller.
- A Property rename leaving the canvas on an old label ([`evidence-graph-followups.md`](evidence-graph-followups.md)) matters more, because the cards become the only place Observations are read.

## Data model

No schema change is expected. Every Observation already has exactly one Citation ([`interpretation-layer-data-model.md`](../interpretation-layer-data-model.md) §7), and the write RPCs already take a Citation ID. Arming is UI state. The change is in the macOS client and in which RPCs it calls from where.

One check: the composer's authoring path may depend on composer-only model state (vocabulary, duplicates, custom terms, new Subject). That logic should move into something the graph can use, not be copied. In the spirit of shared infrastructure, this could be one Observation entry model that both the card and anything later (a Person page "add a fact", Promote) can host.

## Open questions

1. **Value types inline.** Text, integer, term, boolean and subject fit in a card row. Do **name** (parts, form) and **date** (kind, qualifier, range) fit inline in the new card, or do they open a popover anchored on the row? The answer shapes the card's width (see [3a](#3a-the-cards-design-is-open)).
2. **Depiction values** need a region drawn on the Artifact. Do they stay a composer job, or can the docked viewer take the drawing?
3. **Negative Observations:** is polarity a toggle on the row, a modifier key, or a menu item?
4. **Changing a row's Citation.** Can a saved row be moved to the armed Citation, or is that delete and re-add?
5. **Many Citations on one card.** When a card has rows from three Citations, do rows from other Citations dim, or show a small mark naming their Citation?
6. **Census-scale graphs.** With many cards and one Citation, does arming still read well, or does the researcher want "only cards on this Citation"?
7. **Keyboard between cards.** After the last row on one Subject, is there a key that moves to the next card (reading order, or the next card by position)?
8. **VoiceOver.** The live card has to read as a form, and the painted cards as buttons, and the swap between the two must be clear when announced.
9. **What Hide means.** In the sidebar's context menu: hide the Citation from the sidebar only (a long list of old Citations), or also hide its rows on the cards? Is the hiding remembered, and where (per graph, per researcher)? A hidden Citation needs a way back, such as "Show hidden".
10. **A description on a Citation.** The user listed label and description for the composer form. Citations have a `label`, a `transcription` and a `transcription_note`, but no `description` column (`citations`, [`interpretation-layer-data-model.md`](../interpretation-layer-data-model.md) §3). Is the label enough, or is this a schema change? Researcher commentary already goes in `citation_notes`.
11. **Sidebar order.** By creation, by place in the Artifact (page, then region), or reorderable?

## Possible order of work

A rough cut for when this is pulled into a spike. It is not a PR map.

1. The one card brief ([3b](#3b-one-brief-for-the-whole-card)): every card change in the spike, drawn together, starting from entry rather than from today's card.
2. An AppKit spike: one live card with one hand-built field, proving key handling, Tab, focus, the swap from image to live and back, and edges that follow as the card grows. Do this before building anything on top of it.
3. A shared Observation entry model, pulled out of `CitationComposerModel+Authoring`, with tests.
4. The armed Citation on the graph: the Citations sidebar (expanded and collapsed, the highlight, the context menu, double-click), the default when there is one Citation, and remembering it on Back.
5. The new card and its live form, for text, integer, term and boolean, with Return-to-next-row.
6. Name and date inline, or in an anchored popover.
7. The docked viewer of the armed Citation.
8. Connect writing straight onto the armed Citation, with the term picked inline.
9. Shrinking the composer to the Citation editor, with Add and Save going to and from the sidebar, and removing the observations column, the authoring dialog and the `addProperty` / `connect` entries.
10. Then reconsider the structure shortcuts on top of the armed Citation.

Steps 5, 6 and 8 build cards from the step 1 brief and need no card brief of their own. Besides the card brief, the reduced composer needs a brief. The Citations sidebar needs one too, with the viewer of the armed Citation in it if the two become one.
