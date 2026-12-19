# Deployment plan — Spike 19

This spike takes [evidence entry on the cards](evidence-entry-on-cards.md) (from `docs/ideas/`, dogfood 2026-12-01, reshaped with the user 2026-12-07), [the composer as a page of the graph](composer-in-graph.md) (from `docs/ideas/`, raised in S19-06's review, settled with the user 2026-12-10), [keyboard regions](keyboard-regions.md) (from `docs/ideas/`, 2026-12-05, taken in 2026-12-07 so the window and the graph share one keyboard model), what it settles in [`evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md) and in the composer follow-ups (`ideas/citation-composer-followups.md`, deleted 2026-12-11 once its last notes were placed), and Spike 18's audit item M15 (the canvas cannot be used from the keyboard). Feature PRs are vertical slices with something to see in the app; the exceptions are the foundation slice, whose refactors show nothing new and whose canvas kit is checked in a debug gallery (user, 2026-12-07).

**A brief covers one view, with one exception.** A PR that adds, changes or removes chrome waits on a brief for each view it touches; a removal is gated too. The card brief S19-D3 gates every PR that changes how a card looks ([working rule](#working-rules)). Briefs and PR plans are written just before the PR ([`add-design-brief`](../../../.agents/skills/add-design-brief/SKILL.md), [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)). Only a PR whose views look the same before and after is not gated.

## Status

**Open.** Per-PR status is the [PR map](#pr-map).

> **Goal of this spike:** a researcher records Observations straight onto the Subject cards, citing the Citation picked in a floating Citations control; the window's regions and the whole graph work from the keyboard; the Citation composer becomes a two-column Citation editor on a page of the Evidence graph.

## Goal (dogfood bar)

**By spike close**, each of these is true on a real project:

1. **The Citations control follows the Artifact.** On a Source with two Artifacts, switching Artifacts in the floating control lists that Artifact's Citations, oldest first and always in the same order, and selects the Citation last used there.
2. **A new Citation is ready to use.** New Citation → fill it in → Save returns to the graph with the new Citation selected; Add property on a card cites it with no other dialog.
3. **A property is typed in the card.** Add property → type "occ" → Enter on Occupation → type "Farmer" → Enter. The row saves and a fresh Add property row opens on the same card. Escape while typing the value goes back to the property name; clicking off the card turns the open row back into the Add property button.
4. **A name, date or picture opens a sheet.** The sheet opens with the cursor in its first field; saving it finishes the row and opens the next one.
5. **A saved row is edited on the card.** Double-click it, or choose Edit from its context menu; it opens inline. The pencil that went to the composer is gone. A row can be made negative with its Negative checkbox.
6. **A row's context menu fixes mistakes.** Right-click a row: Delete asks to confirm; Move to Citation… moves it, keeping its ref, its notes and any Identity Claim pinned to it.
7. **Connect writes onto the selected Citation.** Connecting a Person to an Event asks for the role in a small sheet; a bridge that needs nothing saves at once.
8. **The control gets out of the way.** Collapsed, it takes little room and every Citation is still one click.
9. **The graph works from the keyboard.** With macOS keyboard navigation on: Tab reaches the add-card toolbar and the Citations control before the cards, moves between cards and leaves them after the last; the Graph menu jumps to each (user, 2026-12-18); arrows move the focused card; Return enters a card and Escape leaves; a tool armed from the keyboard places a ghost card with arrows and Return; every command is in a Graph menu with its shortcut. VoiceOver reads the same regions.
10. **The composer is a Citation editor.** The Artifact viewer on the left, the Citation's fields and its metadata board in two columns to its right at every window width; the metadata board collapses; no Observations are listed or entered there.
11. **The window has regions.** On any page, Tab from the selected sidebar item stays in the sidebar and arrows move within it; ⌃` moves sidebar → toolbar → page and round, with a brief cue on the region reached, and is in the menu bar; VoiceOver names the three regions and reads page titles as headings.
12. **The composer is a page of the graph.** Edit on a Citation that is not selected selects it and opens the composer; the breadcrumb ends in "Citations"; Return to graph shows the graph with no reload and the Citation last open in the composer selected; Back from the graph reopens the composer; switching Citation with unsaved changes asks first. A provenance sheet's Citation link opens the composer; its Observation link opens the graph with the Subject's card selected.
13. **Auto Transcribe can be stopped.** While it runs, Back, Return to graph and switching Citation wait; Cancel stops it; after 30 seconds it stops on its own with "Auto Transcribe failed".

**Scale.** 110 Subjects on one graph (the dogfood Source) and about 5 Citations on one Artifact. A census page gets one graph per household. A row's write patches one card, not the graph; the control reads one Artifact's Citations.

## Where the notes went

| Dogfood note or idea | PR | Brief |
| --- | --- | --- |
| Evidence entry on the cards §1, §6 (composer splits; Citation editor) | S19-16, S19-17 | S19-D8, S19-D9 |
| The composer as a page of the graph (`ideas/citation-editor-in-evidence-graph.md`, now [composer-in-graph.md](composer-in-graph.md)) | S19-07, S19-16, S19-35, S19-30, S19-28, S19-31Q | S19-D2, S19-D13 |
| The composer as a page of the graph: Auto Transcribe's Cancel, limit and hold | S19-29 | S19-D12 |
| §2 The Citations control | S19-06, S19-07 | S19-D1, S19-D2 |
| §3 The row's key flow, polarity, sheets, pictures, editing | S19-08 to S19-12 | S19-D3, S19-D4, S19-D5 |
| Dogfood (user, 2026-12-17): Tab from the name sheet's Form field does nothing | S19-36Q | — |
| §3 The row's context menu: Delete, Move to Citation | S19-13, S19-14, S19-34Q | S19-D3, S19-D6 |
| §3a, §3b The card's design, one card brief | S19-08, -09, -10, -13, -15, -18, -20 | S19-D3 |
| §5 Connections | S19-15 | S19-D7, S19-D3 |
| Dogfood (user, 2026-12-17): Connect stays off after typing a New term in the Connect sheet (the typed word never reaches the draft) | S19-37Q | — |
| Dogfood (user, 2026-12-18): on a card, New term… for Languages spoken, type a language, press Return: the list comes back without it, and nothing is saved. Add term should add the term and save the row | S19-37Q | — |
| §7 Keyboard and VoiceOver; Spike 18 audit M15 | S19-18 to S19-22 | S19-D3 |
| Keyboard regions: focus sections and VoiceOver region names | S19-25 | — |
| Keyboard regions: the sidebar as one stop | S19-25 (S19-26 merged in, 2026-12-16) | — |
| Keyboard regions: the "next region" command and its cue | S19-27 | — (the cue is the system focus ring; S19-D11 descoped 2026-12-16) |
| §8 Canvas kit and the refactors first | S19-01 to S19-04 | — |
| One Observation entry model | S19-05 | — |
| Graph follow-ups: card shadows fall upward; card colors on wide-gamut screens | S19-08 | S19-D3 |
| Graph follow-ups: tool and sheet state are loose flags | S19-01 | — |
| Graph follow-ups: the rows still read positions | S19-28 | — |
| Graph follow-ups: drop the bridge edit sheet | S19-15 | S19-D3 |
| Composer follow-ups: the two scrolling columns remember their scroll | S19-17 | — |
| Composer follow-ups: the composer's strings, read by the cards (map review K-11) | S19-33Q | — |
| Composer follow-ups: bridge-mode subject filter, cropped preview, saved lines rebuilding, row draft state | Moot: removed with the dialog and the column in S19-16 | — |

**Back in the ideas folder** — [`ideas/citation-window.md`](../../ideas/citation-window.md): Open in new window, a read-only Citation window (user, 2026-12-07). [`ideas/evidence-graph-structure-shortcuts.md`](../../ideas/evidence-graph-structure-shortcuts.md): planned for Spike 21. [`ideas/evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md) keeps card image memory, keyboard add to a multi-selection, the reloading sign, the primary subject, the rename label, the deleted graph's cached Citation lists and the remembered camera. [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md): the board's own UI is hosted as it is, and the citation preview beside each metadata board waits there (moved 2026-12-11).

## Working rules

These are the calls for this spike. PR plans treat them as binding.

- **What a place remembers on Back has one shape.** `WorkspaceRevisit` holds `listSelection`, `scrollOffsets` (the y of each scroll view, keyed by a scroll id; a page with one uses `PVScrollMemory.pageID`) and `sectionAnchor`; S19-17 settled that shape for the composer's two scroll views and updated [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md) and `PVScrollMemory`'s "one scroll view per page". The selected Citation is not in it: it is session state (next rule; user, 2026-12-09). Binds S19-17.
- **Observations are entered on the cards; the composer edits only the Citation.** The composer loses its observations column, the New observation dialog, depiction drawing and the `addProperty`, `edit` (of an Observation) and `connect` entries ([feature §1](evidence-entry-on-cards.md#1-split-the-composers-two-jobs), [§6](evidence-entry-on-cards.md#6-the-citation-editor)). Until S19-16 both paths work. Binds S19-16.
- **The Citations control floats over the canvas and holds the Artifact switcher, Open, the Artifact's Citations and New Citation.** The switcher and Open move out of the top-right header. Edit Citation and Delete Citation… are only on a Citation's right-click menu, which acts on the Citation clicked (user, 2026-12-10); the control has no ⋯ menu. Collapsed, every Citation is still a button that can be clicked; collapsed is one choice for every graph, kept after quitting (user, 2026-12-09) ([feature §2](evidence-entry-on-cards.md#2-the-citations-control)). Binds S19-06, S19-07.
- **Citations are listed oldest first.** `sqlListByArtifact` in `core/database/citations` orders by `c.id` (UUIDv7) instead of `c.ref`, for every reader, the composer's pickers included. No new column. Binds S19-24Q.
- **An Observation write patches its graph; it does not reload it.** Today the `observations` effect names the graph (`observationGraph` in `core/database/effects/registry.go`) and `.evidenceGraph` has no `CatalogQueryPatch`, so every row write reloads all of a 110-Subject graph's lists. One declared patch on `.evidenceGraph` applies the rows a write returns and drops deleted ones; every row PR in slice 3 and the composer use it. No feature-side patch beside it (`EvidenceGraphPositionWriter` is the position precedent). Binds S19-23, and S19-08 to S19-15.
- **The selected Citation is UI state, remembered per Artifact.** Switching Artifact selects the Citation last selected on it, else the first listed; there is no unselected state while the Artifact has a Citation (user, 2026-12-10, replacing "else its only Citation, else none" of 2026-12-07; built in S19-08). A Citation made or saved in the composer is selected on return. The selection is kept per graph in `WorkspaceSession`, as the graph's camera is, so Back, the composer's Return to graph and any link back to the graph find it; a relaunch starts from the defaults (user, 2026-12-09). The composer edits this same selection: Edit opens the Citation right-clicked, which the composer's location then selects, switching Citation or Artifact in the composer changes it, and a composer location sets it on arrival: the location is the truth while the composer shows. The composer writes its open Citation into its entry in place; one hook in `WorkspaceNavigation.connect(to:)` applies each committed composer location naming an Artifact and a Citation to the session's Citation memory (a nil Citation leaves it); the session holds the only copy, observed (user, 2026-12-10: built in S19-07, not S19-28). It is not a tool: it changes no input mode, and Add property, Connect and placing a card cite it. It applies to new rows only; cards keep showing every Citation's rows unmarked. Editing a saved row selects that row's Citation, switching to its Artifact, and it stays selected after (user, 2026-12-11; S19-10). No schema change. Binds S19-06, S19-07, S19-08, S19-10, S19-28.
- **The open row's draft is a `PVInlineDraft`.** The card controller holds it, as `docs/macos-client-patterns.md` requires of every editor's draft; the row's own state holds only its step (property or value). Saving, the save error and joining the unsaved-work check come from the draft. Binds S19-08, S19-10.
- **The row's key flow is property, Enter, value, Enter, and a fresh row.** A yes-or-no value is picked like a term, from Yes and No, with nothing chosen until one is picked (user, 2026-12-10). Escape in the value step returns to the property step with the property kept; Escape in an empty property step closes the row; a click off the card closes an open row and discards what was typed, with no confirm. Leaving the graph with a typed value goes through Spike 18's unsaved-work check as an inline draft ([unsaved-work rules](../../macos-client-patterns.md#workspace-session--place-registry-spike-4)). Names, dates and other structured values open a sheet from the row; pictures open the picture sheet; a saved sheet finishes the row and opens the next ([feature §3](evidence-entry-on-cards.md#the-rows-key-flow)). Binds S19-08, S19-11, S19-12.
- **A row's context menu holds Edit, Delete and Move to Citation….** The menu is on a saved property row, a bridge's extra rows included; a bridge's sentence has a menu with Move to Citation… (user, 2026-12-12; S19-14), and, from S19-15, Edit first when the bridge type has a term, which opens the Connect sheet on the saved term, since the card's Edit button goes (user, 2026-12-12); the card's own Delete acts on the whole bridge (user, 2026-12-11). Edit opens the row (the composer's edit until S19-10, inline after); Delete goes through the Delete Impact recipe, then the existing `DeleteObservation` (S19-D3 board, 2026-12-10). Move is one new audited write and RPC that changes `citation_id` and keeps the Observation's ID and ref; it stays in the graph and checks a depiction's region against the new Citation, which must be on the same Artifact ([feature §3](evidence-entry-on-cards.md#the-rows-context-menu)). Each row moves on its own: a bridge's extra row moves alone, and the bridge's sentence gets a right-click menu with Move to Citation… alone, which moves the sentence's rows (its edges and type) as one; the sentence's menu has no Delete, which the card's own button does. After a move the Citations control keeps its selected Citation and a toast says what moved (user, 2026-12-12). Binds S19-13, S19-14.
- **Connect stays arm-and-click and writes onto the selected Citation.** A sheet asks for the bridge type's term (a role, a relationship type) only when the type has one, the only thing a connect rule asks for; otherwise the bridge saves at once. The sheet's term list ends in New term…, which shows a field in the same sheet, never a second sheet. After a save Connect disarms and the new card is selected; with no Citation selected the pick is refused with a toast (user, 2026-12-12). The bridge edit sheet, the bridge description, the card's Edit button and its citation pencil go; a connection's term is changed from its sentence's menu, Edit (user, 2026-12-12) ([feature §5](evidence-entry-on-cards.md#5-connections)). Binds S19-15.
- **The canvas form is hand-built AppKit, in a canvas kit in `macos/App/Features/GraphCanvas/Kit/`.** Two layers: a content-agnostic canvas kit (field, type-ahead picker, checkbox, focus ring, live-item host, and the cards' focus model) and the Evidence card that composes it. Each component is a pure layout, a pure state, a thin view and, at the card layer only, a controller. Each kit piece has hosted-window key tests and a state in a debug-only gallery window. The kit has a README; `add-ui-component` and `design-system-layers.md` say where AppKit canvas components go ([feature §8](evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas)). Binds S19-03, S19-04, and every card PR.
- **Refactor before building.** S19-01 and S19-02 change nothing a researcher sees; their tests show behavior held. The paint fixes (shadows downward, cached images in the live views' color space) ship with the new card in S19-08, not in the refactor. Binds S19-01, S19-02, S19-08.
- **One brief covers the whole card.** S19-D3 draws every card change in the spike at once and names, for each requirement, the PR that ships it; the map lists it against each of those PRs. This is a deliberate exception to "one brief, one PR" ([feature §3b](evidence-entry-on-cards.md#3b-one-brief-for-the-whole-card)). Every other view keeps its own brief. Binds S19-08, -09, -10, -13, -15, -18, -20.
- **One Observation entry model, not a copy.** The vocabulary, value and custom-term rules, the bridge rules (`connectRules`, the pair check, the edge Observations) and the Observation writes leave `CitationComposerModel+Authoring` and `CitationComposerVocabulary` for an entry model and value types the card hosts. The composer's dialog drafts (`CitationPropertyDraft`, `CitationBridgeDraft` with `beginBridgeDraft` and `swapBridgeEnds`) stay with the composer until S19-16 (user, 2026-12-08). The depiction rules (`DepictionDrawingInput.pageCheck`, the cut, `DepictionDrawing.regionTools`, `imageBlocksSave`) live in `DepictionDrawing` (`Features/Catalog/ObservationEntry/`, S19-32), which the picture sheet hosts. The composer uses both until S19-16 removes its authoring; no sheet hosts a `CitationComposerModel` ([feature](evidence-entry-on-cards.md#one-observation-entry-model)). Binds S19-05, S19-32, S19-12.
- **The Citation editor keeps two columns beside the viewer at every width.** The Citation's fields and the metadata board (S19-17: two 400 pt panels, both open at Wide; at Regular one open and the other a rail), which replaced `CitationMetadataSheet`. `CitationComposerColumnLayout.panel` goes in S19-16, which puts the fields column beside the viewer at every width (user, 2026-12-16). The S19-D9 board's small changes (buttons moved, column widths) are in S19-17's scope once agreed (user, 2026-12-07). The board's own UI is hosted as it is. Binds S19-16, S19-17.
- **The composer is a page of the Evidence graph, not a place of its own.** To the researcher it still fills the window and Back returns to the graph; under the hood the graph's place shows either its cards or the composer ([design](composer-in-graph.md#shape)). `sourceSurface` says which page shows: `.graph` the cards, `.citationComposer` the composer, with the existing `citationId` (nil for a new Citation) and `artifactId`. The composer's `PlaceRegistry` Spec goes; the `.sourceGraph` Spec matches both surfaces and adds the composer's keys (`sourceTypesList`, `metadataFieldsList`) when the surface is the composer. Go, proto and the FFI keep the surface value; only their comments change. `CitationComposerEntry` and `CitationComposerEntryKind` go. The name stays "Citation composer" (user, 2026-12-10). `add-workspace-place` (a place with pages), `add-workspace-location`, `macos-client-patterns.md` (the `Features/` table) and [feature §6](evidence-entry-on-cards.md#6-the-citation-editor) say so. Binds S19-28.
- **Opening, switching or closing the composer never remounts the graph.** The graph place's view identity is `sourceId#graphId` alone: the opening Subject leaves it and becomes an intent the mounted graph applies when the current location changes (select and centre). Two transforms on `WorkspaceLocation` (showing the composer on a Citation, showing the cards) keep every graph field, and Edit, New, Return to graph, Save and the links build their locations through them, so the composer's location carries the graph's title and the toolbar's `carriedTitle` split goes. The graph's model and data stay in memory while the composer shows, but the canvas is not drawn behind it: the composer takes its place in the page (user, 2026-12-10). The place root holds the model, its `prepare` and the gone notice; the cards page holds what is the cards' alone (focus sections, the Graph menu's focused scene values). The composer reads the graph's model, so `CitationComposerContext.waitForGraph` and `EvidenceGraphRows.positions` go. Binds S19-28.
- **Every move between the cards and the composer is a history entry; Back is plain Back.** Opening the composer pushes; Return to graph and Save push the graph through `goAfterSave(from:to:)`; switching Citation or Artifact inside the composer rewrites the current entry. Saving a new Citation first rewrites the current entry to the saved Citation, so Back reopens it and not a blank one. From a Person's provenance sheet, a Citation then Return to graph gives Person → composer → graph, and Back reopens the composer (user, 2026-12-10). Backing out of a new Citation that was never saved leaves the earlier selection. No legacy decode is written: an old composer entry reads as the composer page, and a removed key in an old entry is ignored; only an unreadable value drops the history, as an unreadable file is (user, 2026-12-16, S19-35). Binds S19-07, S19-28.
- **The composer's crumb reads "Citations".** The breadcrumb's last crumb and the composer's Back menu row read "Citations" and name no Citation (user, 2026-12-10); `L10n.CitationComposer.breadcrumbCitationFor` goes. No brief: it is a crumb's words. Binds S19-28.
- **Links land on the graph or the composer, never on an Observation in the composer.** An Observation link (the provenance sheet's Observation link, a Person gallery picture, a delete-impact Observation row from Go's `projectObservation`) opens the graph with the Subject's card selected, built with the existing graph-on-a-Subject builders (Go `projectSubject`'s, Swift `SourcesListNavigation.canvasLocation`): S19-35. A Citation link (the provenance sheet's Citation link, a delete-impact Citation row from `projectCitation`) already names the composer surface and keeps working through S19-28. The Sources graph form's link under a locked Artifact opens the graph with that Artifact shown in the Citations control, with words to match: S19-31Q ([design](composer-in-graph.md#links-from-elsewhere)). Binds S19-35, S19-28, S19-31Q.
- **The composer's unsaved work goes through the window's one leave check.** The composer is an asked entry (`.pvUnsavedWork(.asked(…))`, as Promote and the Source type page are), and its own guard goes: `WorkspaceLeaveGuard`, its install, `heldGuardReply`, `resume`/`cancelHeldNavigation`, `leaveGate`, `PendingLeave` and its own confirm and strings. Switching Citation or Artifact with unsaved changes asks "Discard changes?" (user, 2026-12-10) through a held in-place move, a new `PendingNavigation` case beside the unguarded `replaceCurrent` that `fallbackToSectionRoot` and `followArtifact` keep. Opening the composer from a card with a typed row asks as leaving the graph does. `macos-client-patterns.md` ("The Citation composer is an asked entry") and `add-workspace-location` say so. Binds S19-30.
- **Auto Transcribe holds every leave while it runs, and can be stopped.** It reports through the composer's one asked entry as work in flight (the entry is busy while a save or a transcription runs), so Back, Return to graph, switching Citation and the sidebar wait (user, 2026-12-10). It gains a Cancel button and a 30-second limit, after which it stops with the existing "Auto Transcribe failed" (user, 2026-12-10). The limit and the leave check's wait are one named constant, so the wait never ends before the transcription. Cancel stops the recognition itself: the model holds its task and the `OCREngine` adapter cancels Vision's request. The check's "saving" names and docs now cover a second kind of work; S19-29's plan renames them or rewords their docs, and says what a failed or stopped transcription reports. Binds S19-29.
- **The composer is a page to the keyboard and the Graph menu.** Tab order starts fresh on it; it is not a region of the graph page. Every Graph menu command is off while it shows, Next and Previous Citation included (user, 2026-12-10), because the cards page publishes the menu's focused values and the composer does not. Binds S19-22, S19-28.
- **The canvas's focus model owns the cards; the floats are SwiftUI focus sections.** A plain Swift type in `GraphCanvas`, beside `GraphCanvasSelection`, holds the cards region (cards, then each card's parts) with pure key rules; views draw the ring where it says; VoiceOver groups for the cards come from the same tree. The add-card toolbar (whose focus `EvidenceGraphPalette` already owns through `FocusState<EvidenceGraphFocus?>`) and the Citations control are `.focusSection()` regions, the mechanism [keyboard regions](keyboard-regions.md) uses for the whole window, so the app gets one region mechanism and the canvas is "one region whose stops are its own business". Keyboard navigation follows `NSApp.isFullKeyboardAccessEnabled`. Return goes down a level, Escape up ([feature §7](evidence-entry-on-cards.md#7-keyboard-and-voiceover)). The keyboard moves between the floats and the cards only by the window's key view loop and the Graph menu's Go to items: no ⌃Tab section move, and nothing hands the canvas the keys by clearing SwiftUI focus; ⌃Tab keeps its macOS meaning; ⌃` moves between the window's regions (user, 2026-12-18, after #1342). Binds S19-18 to S19-21.
- **Tab moves the focus ring, not the selection.** With keyboard navigation on, Tab and Shift-Tab move a focus ring between the cards in order of their top, then their left, and leave the cards after the last (Shift-Tab before the first) for the window's next or previous key view, as any macOS view does; the add-card toolbar and the Citations control come before the cards (user, 2026-12-18); Space selects the focused card, as a click does; Return enters it and selects it; Escape leaves it with the card still focused. Inside a card Tab visits the header's Edit, the rows, Add property, Delete, then Promote, or the open handle then Unpromote; inside a bridge, its sentence when its type has a term, its extra rows, Add property, Delete (user, 2026-12-17). A click moves the ring only once the keyboard has placed it. Binds S19-18, S19-20, S19-21, S19-22.
- **Every graph shortcut is a Graph menu item first.** The menu reads the graph's model through focused scene values (as `ConclusionSectionsFocusedKey` does), not a shared coordinator, and S19-19 records this in `docs/macos-client-patterns.md` as the pattern for page-scoped commands, beside the window-wide `WindowCoordinators` one; S19-19 opens the Graph menu with its Go to items, S19-22 adds the rest (user, 2026-12-18). Add-card items come from `EvidencePrimaryKind`, so a new kind adds its item. S19-22 checks the proposed keys against the app's menus and macOS's list. Binds S19-22.
- **The canvas controls are bespoke where the card needs them.** The card has its own visual style and its own key path, so the canvas field, picker and checkbox may look and behave differently from `PVInput`, `PVComboBox` and `PVCheckbox`; today's kit controls are not a constraint (user, 2026-12-07). They still use the kit's tokens and `PVPainter`, and they reuse the kit's pure rules where those fit (the combo box's matching and the popup list's speech), so a matching or speech fix reaches both. The S19-D3 board's flat field, drawer list, floating error panel (S19-08) and Negative checkbox (S19-09) are canvas kit pieces, their look passed in by the card, with no Evidence types (user, 2026-12-10). A row's error shows a mark that is not colour alone and is spoken; S19-D3 draws it. Binds S19-03, S19-04, S19-08, S19-09.
- **No Property is made from the card; a term is.** Properties are made on the Properties page only, as today (user, 2026-12-08). A term-valued row's term list ends with a New term… row: it opens a sheet, saving creates the term (`ObservationEntryModel.addTerm`, from S19-05) and saves the row with it, as a term picked with Return does (user, 2026-12-18, replacing "the row returns to its term field with the new term selected", 2026-12-08). S19-D3 draws the row and the sheet. Binds S19-08, S19-D3.
- **The canvas picker's list floats and opens on typing.** The type-ahead picker's list is a floating panel under its field, off the card, like the combo boxes in sheets; the card does not grow for it. With nothing typed no list shows; typing or an arrow opens it (user, 2026-12-08). S19-D3 draws its look. Binds S19-04, S19-08, S19-D3.
- **The window has three keyboard regions, moved between with ⌃`.** Sidebar, toolbar and page are focus sections; the kit's page layouts (`PVPageColumns`, `ConclusionDetailPage`, `PVListPage`) make their own slots sections, so every page gets them without asking. The sidebar is one Tab stop with arrows inside. Next Region (⌃`) and Previous Region (⌃⇧`) are menu items, sent through `WorkspaceRegionCoordinator` with a `WorkspaceRegion` enum. The cue on the region reached is the system focus ring on the stop the keyboard lands on, and VoiceOver announces the region's name; nothing is drawn around the region (user, 2026-12-16). ⌃Tab is not rebound anywhere ([keyboard regions](keyboard-regions.md#settled-for-spike-19)). Focus sections must not break `FocusKeeper` across a width change ([`macos-client-patterns.md` §9](../../macos-client-patterns.md#9-window-widths-regular-and-wide)). Binds S19-25, S19-27, S19-19.
- **No Citation window.** Open in new window is out (user, 2026-12-07) → [`ideas/citation-window.md`](../../ideas/citation-window.md).
- **No structure shortcuts.** Placing or pasting a cluster is Spike 21 (user, 2026-12-07).

## PR map

| PR | Title | Slice | Scope | Brief | Depends on | Plan | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S19-01 | The graph model and view split by concern | 1 | Swift refactor: `EvidenceGraphModel` and `EvidenceGraphView` split by job; one tool enum and one sheet enum replace the loose flags | — | — | [Plan](prs/S19-01-graph-model-split.md) | Landed #1193 |
| S19-02 | A card's layout apart from its paint | 1 | Swift refactor: one layout value per card kind owns its geometry; the painter reads it | — | S19-01 | [Plan](prs/S19-02-card-layout-split.md) | Landed #1196 |
| S19-03 | Canvas kit: live-item host, field and focus ring | 1 | Swift: the kit's first pieces, the gallery window and the README | — | S19-02 | [Plan](prs/S19-03-canvas-kit-live-field.md) | Landed #1200 |
| S19-04 | Canvas kit: type-ahead picker and toggle | 1 | Swift: two more kit pieces, in the gallery | — | S19-03 | [Plan](prs/S19-04-canvas-kit-picker-toggle.md) | Landed #1205 |
| S19-05 | One Observation entry model | 1 | Swift refactor: the composer's authoring logic moves to a model the card can host | — | — | [Plan](prs/S19-05-observation-entry-model.md) | Landed #1210 |
| S19-23 | An Observation write patches its graph | 1 | Go and Swift: the Observation effect stops reloading the graph; one declared patch on `.evidenceGraph` applies the written rows; the composer's saves use it | — | — | [Plan](prs/S19-23-observation-write-patches-graph.md) | Landed #1215 |
| S19-24Q | Citations listed oldest first | 2 | Go: `sqlListByArtifact` orders by `c.id`; the composer's pickers follow | — | — | `quick-pr` | Landed #1218 |
| S19-06 | The Citations control | 2 | Swift: floating control with Artifact switcher, Open, Citations, selection per Artifact, collapse; Add property opens the composer on the selected Citation | S19-D1 | S19-01, S19-24Q, S19-D1 | [Plan](prs/S19-06-citations-control.md) | Landed #1223 |
| S19-07 | New, Edit and Delete Citation from the control | 2 | Swift: New Citation and a Citation's right-click menu (Edit Citation, Delete Citation…); each Citation's Observation count; an Artifact-only composer location is a new Citation; the composer's open Citation is location state, selected on the graph; Save returns with it selected | S19-D2 | S19-06, S19-D2 | [Plan](prs/S19-07-new-edit-delete-citation.md) | Landed #1228 |
| S19-08 | Add property on the card | 3 | Swift: the new card and the live row for text, integer, term and boolean; Enter, Escape, click-off and the fresh row; a Citation always selected; the board's kit pieces (flat field, drawer list, error panel) | S19-D3 | S19-02, S19-04, S19-05, S19-06, S19-23, S19-D3 | [Plan](prs/S19-08-add-property-on-card.md) | Landed #1238 |
| S19-09 | A negative row | 3 | Swift: the Negative checkbox on the open row (the canvas kit's switch becomes it), and how a negative row reads | S19-D3 | S19-08 | [Plan](prs/S19-09-negative-row.md) | Landed #1242 |
| S19-10 | Edit a saved row on the card | 3 | Swift: a double-click or the menu's Edit opens the row inline; the row's click-to-composer path goes | S19-D3 | S19-08 | [Plan](prs/S19-10-edit-saved-row.md) | Landed #1246 |
| S19-11 | Name, date and structured values in a sheet | 3 | Swift: the row opens a sheet with the existing editor; saving finishes the row | S19-D4 | S19-08, S19-D4 | [Plan](prs/S19-11-value-sheet.md) | Landed #1252 |
| S19-32 | Picture drawing leaves the composer | 3 | Swift refactor: the depiction rules and the cut cache move to a picture-drawing model the composer hosts; the composer looks and works as before | — | — | [Plan](prs/S19-32-picture-drawing-model.md) | Landed #1257 |
| S19-12 | The picture sheet | 3 | Swift: a depiction value opens a sheet locked to the Citation's page, with pan, zoom and the rectangle tool, from the row; one viewer panel the composer's pane and the sheet share | S19-D5 | S19-08, S19-11, S19-32, S19-D5 | [Plan](prs/S19-12-picture-sheet.md) | Landed #1263 |
| S19-13 | Delete from a row's context menu | 3 | Swift: the row's context menu, Edit and Delete through Delete Impact | S19-D3 | S19-08 | [Plan](prs/S19-13-row-context-menu.md) | Landed #1268 |
| S19-14 | Move to Citation | 3 | Go and Swift: the move write, RPC and audit scope; the row menu's item, the bridge sentence's menu and the Move sheet | S19-D6 | S19-13, S19-D6 | [Plan](prs/S19-14-move-to-citation.md) | Landed #1275 |
| S19-34Q | A right-click on another row opens its menu | 3 | Swift: with a row's menu open, a right-click on another row only closes it and a second right-click opens the new one; one right-click closes the first and opens the second | — | S19-13 | `quick-pr` | Landed #1328 |
| S19-36Q | Tab from a name's Form field reaches its parts | 3 | Swift: the name form's Tab step: Tab from Form runs Split, then moves to the first part, with keyboard navigation on or off; Shift-Tab returns | — | S19-11 | `quick-pr` | Landed #1315 |
| S19-37Q | A typed New term is kept, and Connect opens | 3 | Swift: a word typed in the New term field reaches the sheet's draft, so Connect (and the card's New term sheet's Add) is on and saves it; the card's Add term also saves the row | — | S19-15 | `quick-pr` | Landed #1339 |
| S19-15 | Connect onto the selected Citation | 3 | Swift: Connect writes on the selected Citation, a term sheet when the type has a term, Edit on the sentence changes the term, bridge properties inline, the bridge edit sheet and citation pencil removed | S19-D7, S19-D3 | S19-08, S19-11, S19-D7 | [Plan](prs/S19-15-connect-onto-citation.md) | Landed #1282 |
| S19-16 | Observations leave the composer | 4 | Swift: the observations column, the dialogs, picture drawing and the `addProperty` and `connect` entries removed, with the code and Swift location fields only they read; the stacked layout goes; every Save returns to the graph | S19-D8 | S19-09 to S19-13, S19-15, S19-D8 | [plan](prs/S19-16-observations-leave-composer.md) | Landed #1291 |
| S19-35 | Observation links open the graph | 4 | Go and Swift: a provenance Observation link, a gallery picture and a delete-impact Observation row open the graph with the Subject's card selected; `observationId` and the Connect prefill fields leave the location, the proto and Go | — | S19-16 | [plan](prs/S19-35-observation-links-open-graph.md) | Landed #1295 |
| S19-30 | The composer joins the window's leave check | 4 | Swift: the composer becomes an asked unsaved-work entry; a held in-place move for switching Citation; its own guard and confirm go | — | S19-16 | [plan](prs/S19-30-composer-joins-leave-check.md) | Landed #1298 |
| S19-28 | The composer becomes a page of the graph | 4 | Swift: one graph place shows the cards or the composer by surface; identity is the graph; one selected Citation; history and the crumb "Citations"; no remount, no reload | S19-D13 | S19-07, S19-30, S19-D13 | [plan](prs/S19-28-composer-page-of-graph.md) | Landed #1302 |
| S19-31Q | The graph form's link opens the graph on its Artifact | 4 | The link under a locked Artifact opens the composer, which no longer stands apart from the graph; it opens the graph with that Artifact in the Citations control, with words to match | — | S19-28 | `quick-pr` | Landed [#1305](https://github.com/Jake-Robins-Studios/provenencia/pull/1305) |
| S19-33Q | The composer's strings, read by the cards | 4 | Swift: the `L10n.CitationComposer` keys the cards and the Citations control read move to `L10n.EvidenceGraph`; the app reads the same | — | S19-16, S19-28 | `quick-pr` | Landed [#1311](https://github.com/Jake-Robins-Studios/provenencia/pull/1311) |
| S19-17 | The composer's two columns | 4 | Swift: fields and metadata board beside the viewer at every width; the board collapses; the board's small changes | S19-D9 | S19-28, S19-D9 | [plan](prs/S19-17-composer-two-columns.md) | Landed #1307 |
| S19-29 | Auto Transcribe can be stopped | 4 | Swift: Cancel, a 30-second limit, and every leave waits while it runs | S19-D12 | S19-17, S19-D12 | [plan](prs/S19-29-auto-transcribe-cancel.md) | Landed [#1318](https://github.com/Jake-Robins-Studios/provenencia/pull/1318) |
| S19-18 | Tab between cards | 5 | Swift: the focus model in `GraphCanvas`; Tab between cards; Return into a card, Escape out | S19-D3 | S19-08 | [plan](prs/S19-18-tab-between-cards.md) | Landed #1327 |
| S19-25 | Tab stays in its region | 5 | Swift: sidebar, toolbar and page as focus sections, through the kit's page layouts; the sidebar is one Tab stop, arrows move, Return or Space opens; VoiceOver region names and heading traits | — | — | [Plan](prs/S19-25-tab-stays-in-region.md) | Landed #1324 |
| S19-26 | The sidebar as one stop | 5 | Merged into S19-25: bar 11's first clause needs both | — | — | — | Descoped (2026-12-16) |
| S19-27 | Next Region | 5 | Swift: Next and Previous Region menu items on ⌃` and ⌃⇧`; the system focus ring on the stop reached and a VoiceOver announcement of the region | — | S19-25 | [Plan](prs/S19-27-next-region.md) | Landed #1333 |
| S19-19 | Regions and VoiceOver groups | 5 | Swift: Tab leaves the cards at either end; the toolbar and Citations control before the cards, one stop each with arrows inside; a Graph menu with Go to items; VoiceOver groups from the model | — | S19-18, S19-06, S19-25, S19-27 | [Plan](prs/S19-19-regions-voiceover.md) | Blocked — on review-plan (re-planned 2026-12-18) |
| S19-20 | Arrows move a card | 5 | Swift: arrows and Shift-arrows move the focused card, written once per run | S19-D3 | S19-18 | [plan](prs/S19-20-arrows-move-a-card.md) | Planned |
| S19-21 | Place and connect from the keyboard | 5 | Swift: the placement preview placed with arrows and Return; the keyboard Connect picker on the kit's picker | — | S19-19, S19-15 | — | Scoped |
| S19-22 | The Graph menu | 5 | Swift: every command and its shortcut in the Graph menu S19-19 opens, off while the composer shows | — | S19-19, S19-07, S19-28 | — | Scoped |
| S19-99 | Spike close / docs | — | The ship logs' follow-ups triaged, [`archive-docs`](../../../.agents/skills/archive-docs/SKILL.md) | — | all | — | Scoped |

## Design track

| Brief | View | Gates | Notes |
| --- | --- | --- | --- |
| S19-D1 | The Citations control: expanded and collapsed, the Artifact switcher, Open, the selected Citation, no Citations | **S19-06** | Floats like the add-card toolbar |
| S19-D2 | The Citations control: New Citation, a Citation's context menu, each Citation's Observation count | **S19-07** | Iterates on S19-D1's board; draws the count expanded and collapsed; the composer still opens as a page |
| S19-D3 | The Subject and bridge card, every state the spike adds | **S19-08, -09, -10, -13, -15, -18, -20** | The one exception to one brief, one PR; each requirement names its PR; includes the term list's New term… row and its sheet (S19-08) |
| S19-D4 | The value sheet from a row (name, date, structured) | **S19-11** | Reuses today's editors |
| S19-D5 | The picture sheet | **S19-12** | The Citation's page, zoom, the rectangle tool and two region shortcuts; no preview, no Negative (user, 2026-12-11) |
| S19-D6 | The Move to Citation sheet | **S19-14** | Artifact and Citation selectors |
| S19-D7 | The Connect sheet | **S19-15** | The term (role, relationship type) and New term… in the sheet; Edit on the sentence's menu; the saved and no-Citation toasts |
| S19-D8 | The composer without Observations | **S19-16** | A removal; the layout itself is S19-D9 |
| S19-D9 | The composer's two columns | **S19-17** | Iterates on S19-D13's merged board; leaves room for the board's own small changes |
| S19-D12 | Auto Transcribe running: Cancel beside it | **S19-29** | Iterates on S19-D9's fields column |
| S19-D10 | The keyboard ghost card and the Connect picker | — | Descoped (2026-12-16): S19-21 reuses the mouse's placement preview (`GraphCanvasPreview`) and the kit's `GraphCanvasPicker`, so nothing looks new; S19-21's plan adds a brief if it finds a new look |
| S19-D11 | The cue on a region reached by Next Region | — | Descoped (2026-12-16): the cue is the system focus ring on the stop reached, with a VoiceOver announcement (user) |

S19-19, S19-21, S19-22, S19-25, S19-27 and S19-30 add no drawn chrome (S19-30 asks with the window's standard "Discard changes?" in place of the composer's own): focus sections, system focus rings on existing controls, menu bar menus, and the canvas's existing placement preview and kit picker. If a plan finds a drawn ring is needed, it adds a brief; the kit's `pvFocusRing` on an existing row or button is not one (the sidebar, S19-25; the toolbar and the Citations list, S19-19; user, 2026-12-17, 2026-12-18).

## Slices

**✎ = design brief**, just before the PR it gates. **Check** = what you can verify in the app when the slice lands.

```text
SLICE 1 — Foundations
  S19-01  The graph model and view split by concern
  S19-02  A card's layout apart from its paint
  S19-03  Canvas kit: live-item host, field and focus ring
  S19-04  Canvas kit: type-ahead picker and toggle
  S19-05  One Observation entry model
  S19-23  An Observation write patches its graph
  Check: the graph and composer behave as before, and a composer save no longer reloads the graph; the debug gallery shows each kit
         piece in each state, light and dark, and Tab and Return work in it.

SLICE 2 — The Citations control
               S19-24Q Citations listed oldest first
  ✎ S19-D1 ──▶ S19-06  The Citations control
  ✎ S19-D2 ──▶ S19-07  New, Edit and Delete Citation from the control
  Check: bar 1, 2 (through the composer for now), 8.

SLICE 3 — Entry on the cards
  ✎ S19-D3 ──▶ S19-08  Add property on the card
               S19-09  A negative row
               S19-10  Edit a saved row on the card
  ✎ S19-D4 ──▶ S19-11  Name, date and structured values in a sheet
               S19-32  Picture drawing leaves the composer
  ✎ S19-D5 ──▶ S19-12  The picture sheet
               S19-13  Delete from a row's context menu
  ✎ S19-D6 ──▶ S19-14  Move to Citation
               S19-34Q A right-click on another row opens its menu
               S19-36Q Tab from a name's Form field reaches its parts
               S19-37Q A typed New term is kept, and Connect opens
  ✎ S19-D7 ──▶ S19-15  Connect onto the selected Citation
  Check: bar 2, 3, 4, 5, 6, 7.

SLICE 4 — The Citation editor
  ✎ S19-D8 ──▶ S19-16  Observations leave the composer
               S19-35  Observation links open the graph
               S19-30  The composer joins the window's leave check
  ✎ S19-D13 ─▶ S19-28  The composer becomes a page of the graph
               S19-31Q The graph form's link opens the graph on its Artifact
               S19-33Q The composer's strings, read by the cards
  ✎ S19-D9 ──▶ S19-17  The composer's two columns
  ✎ S19-D12 ─▶ S19-29  Auto Transcribe can be stopped
  Check: bar 10, 12, 13.

SLICE 5 — Keyboard
               S19-25  Tab stays in its region
               S19-27  Next Region
               S19-18  Tab between cards
               S19-19  Regions and VoiceOver groups
               S19-20  Arrows move a card
               S19-21  Place and connect from the keyboard
               S19-22  The Graph menu
  Check: bar 9, 11.

S19-99 — Spike close / docs
```

Which PRs can run in parallel: S19-05, S19-23 and S19-24Q beside S19-01 to S19-04; S19-25 and S19-27 at any time, since they touch no graph code; slice 2 beside S19-02 to S19-05 once S19-01 lands; S19-33Q beside S19-17 and S19-29 once S19-28 lands; S19-35 beside S19-30 and S19-28 once S19-16 lands (it shares `WorkspaceLocation.swift` with S19-28: whichever lands second rebases); in slice 3, S19-09 to S19-13 beside each other once S19-08 lands, except S19-12, which waits for S19-11 and S19-32; S19-32 at any time, since it touches only the composer; slices 4 and 5 beside each other.

**Spike 20 is open beside this one.** Its map lists the files the two spikes share and which row rebases ([Spike 20's map](../spike-20/deployment-plan.md#slices)): S19-23 with S20-11 and S20-04, S19-01 with S20-09Q, S19-08 with S20-10, S19-25 with S20-07Q and S20-21Q, S19-14 with S20-19, S19-35 with S20-31 (`ConclusionDetailGallery.swift`), S19-28 with S20-21Q (the composer's Back menu row), S20-11 (`PlaceRegistry` keys and `graphViews`) and S20-09Q (`EvidenceGraphView.swift`, the gone notice on the place root). No PR here waits on one of its PRs.

### Dependencies at a glance

```text
S19-01 ──▶ S19-02 ──▶ S19-03 ──▶ S19-04 ──┐
S19-05 ───────────────────────────────────┤
S19-23 ───────────────────────────────────┤
S19-24Q ─▶ S19-06
S19-01 ──▶ S19-06 ──▶ S19-07              │
           S19-06 ────────────────────────┴──▶ S19-08
S19-08 ──▶ S19-09, S19-10, S19-11, S19-12, S19-13
S19-11 + S19-32 ──▶ S19-12
S19-13 ──▶ S19-14
S19-13 ──▶ S19-34Q
S19-11 ──▶ S19-36Q
S19-15 ──▶ S19-37Q
S19-08 + S19-11 ──▶ S19-15
S19-09..S19-13 + S19-15 ──▶ S19-16 ──▶ S19-30 ──▶ S19-28 ──▶ S19-17 ──▶ S19-29
S19-16 ──▶ S19-35
S19-07, S19-D13 ──▶ S19-28 ──▶ S19-31Q
S19-16 + S19-28 ──▶ S19-33Q
S19-08 ──▶ S19-18 ──▶ S19-19 ──▶ S19-21, S19-22
           S19-18 ──▶ S19-20
S19-06 ──▶ S19-19     S19-15 ──▶ S19-21     S19-07, S19-28 ──▶ S19-22
S19-25 ──▶ S19-27
S19-25 ──▶ S19-19
S19-27 ──▶ S19-19
S19-D# ──▶ the PR it gates (Design track)
```

---

## PR scopes

Input to [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md). Link, do not restate.

### Slice 1 — Foundations

#### S19-01 — The graph model and view split by concern

**Ships.** `EvidenceGraphModel` (about 1,400 lines) and `EvidenceGraphView` (about 1,200) split by job: the graph read, the files row, tools, card sheets, Promote and Unpromote, composer locations. The armed tool is stored as one enum, `EvidenceGraphTool`, the selection as one value, `GraphCanvasSelection`, and `EvidenceCanvasInputMode` stays the projection that adds Shift and sheet state (not a second near-identical enum). One sheet enum, `EvidenceGraphSheet`, replaces the create and edit flags and is where the spike's later sheets (value, picture, Move, Connect) become cases. Each new part leaves a clear home for the selected Citation (S19-06) and the focus model (S19-18). The `EvidenceGraph` names in `docs/` that move are updated.
**Not this PR.** Any behavior change; the card's layout (S19-02).
**Check.** The graph behaves as before: arm and place each kind, Connect, Select, open and save a card's sheet, Promote, Open a file, Back. Existing tests pass, and new ones cover the tool and sheet enums' moves.
**Context.** Working rule "Refactor before building"; [feature §8](evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas); `macos/App/Features/EvidenceGraph/`.

#### S19-02 — A card's layout apart from its paint

**Ships.** A pure layout value for the Subject card and the bridge card that computes every frame from content and width, owning today's fixed heights (row 46, header 28, footer 36). `EvidenceCardView` paints from it instead of measuring by running the paint code with an optional painter. `EvidenceSubjectCard.edgeFrame` reads it.
**Not this PR.** Any change to how a card looks; the paint fixes (S19-08).
**Check.** Cards look the same, pixel for pixel, on the 110-Subject Source. Layout unit tests cover each part.
**Context.** [Feature §8 "Existing code is in scope"](evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas); `EvidenceCardView.swift`, `EvidenceCardLayout.swift`, `EvidenceSubjectCard.swift`, `EvidenceBridgeCard.swift`.

#### S19-03 — Canvas kit: live-item host, field and focus ring

**Ships.** The canvas kit's first pieces in `GraphCanvas/Kit/`: the live-item host (a `GraphCanvasItemView` swaps its cached image for live subviews and back, and its edges follow a growing height), a text field split into layout, state and view, and a focus ring that is a layout with one paint method that painted cards and live fields share (planned 2026-12-07). A debug-only gallery window shows each piece in each state; the kit's README has a type table and a reuse contract; `add-ui-component` and `design-system-layers.md` get their line on AppKit canvas components, and `GraphCanvas/README.md`'s item contract ("Add no subviews") says how a live item may.
**Not this PR.** The type-ahead picker and toggle (S19-04); any change on the Evidence graph.
**Check.** In the gallery, a test item goes live, takes typing, Tab and Escape, grows, and goes back to its image; light and dark look right. Hosted-window tests send real key events and check first responder and Tab order.
**Context.** Working rule "The canvas form is hand-built AppKit"; [feature §8](evidence-entry-on-cards.md#8-an-appkit-component-library-for-the-canvas); [`GraphCanvas/README.md`](../../../macos/App/Features/GraphCanvas/README.md); `HostedWindow.swift`, `PVPopupTests`.

#### S19-04 — Canvas kit: type-ahead picker and toggle

**Ships.** A type-ahead picker (typing filters, arrows move, Enter picks, Escape clears then leaves) and a toggle, in the kit with layout, state, view and hosted-window tests, and in the gallery. Its look and its key path are the card's, not `PVComboBox`'s. It calls the kit's pure rules where they fit rather than re-solving them: `PVComboBoxMatch.filter`, `PVComboBoxHighlight`, and `PVPopupListHighlight` / `PVPopupListSpeech`. Where the card's path needs a different rule, the plan says which and why. Whether its list presents through `pvPopupList` is the plan's call.
**Not this PR.** Property lists or any Evidence type (S19-08).
**Check.** In the gallery, type to filter a list of 300 items, pick with Enter, clear with Escape, and flip the toggle with Space; the README lists both.
**Context.** Same as S19-03; `PVComboBox.swift`, `PVPopupList.swift`.

#### S19-05 — One Observation entry model

**Ships.** The authoring logic the card needs (the Subject type's properties with the unused first, the value checks, custom terms, the row-level save, update and delete, and the bridge drafts with their connect rules) moves out of `CitationComposerModel+Authoring` and `CitationComposerVocabulary` into one Observation entry model with no view in it. The composer's dialog uses it, so it behaves as before.
**Re-scoped (2026-12-08).** The map named duplicate checks and creating a property; neither exists in the composer's code (its Duplicate copies a saved line, and it creates Subjects, not Properties). Duplicate and New subject stay with the composer until S19-16; no Property is made from the card (user, 2026-12-08).
**Not this PR.** Any card UI (S19-08); removing the dialog (S19-16).
**Check.** The composer's New observation dialog and edit sheet behave as before. The model's unit tests cover each rule it took over.
**Context.** Working rule "One Observation entry model"; [feature](evidence-entry-on-cards.md#one-observation-entry-model); `CitationComposerModel+Authoring.swift`, `CitationComposerAuthoring.swift`, `CitationComposerVocabulary.swift`.

#### S19-23 — An Observation write patches its graph

**Ships.** The `observations` effect stops naming its graph for a reload when the write returns its rows; one declared `CatalogQueryPatch` on `.evidenceGraph` applies the returned rows (`updateObservation`, `addObservationsToCitation` already return `[CatalogObservation]`) and drops deleted ones. Today's composer saves use it.
**Planned (2026-12-08).** Go keeps naming the graph (its own caches drop it) and flags the Observation and value tables, so `WriteEffects.patched_evidence_graphs` lists the graphs only those moved; the app reloads the rest. A write also moves the cards' handle titles and Go's Event titles, so the graph re-reads those two lists instead of reloading whole on a member handle ([plan](prs/S19-23-observation-write-patches-graph.md) D-1, D-5).
**Not this PR.** Card entry (S19-08).
**Check.** On the 110-Subject Source, a composer save changes one card and the graph's lists are not read again; Promote and the Person page still follow the write.
**Context.** Working rule "An Observation write patches its graph"; `core/database/effects/registry.go` (`observationGraph`), `CatalogQueryRegistry.swift` (`.evidenceGraph`), `EvidenceGraphPositionWriter`; [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md) and `docs/catalog-caches.md` updated.

### Slice 2 — The Citations control

#### S19-24Q — Citations listed oldest first

**Ships.** `sqlListByArtifact` orders by `c.id` instead of `c.ref COLLATE NOCASE`, so every list of an Artifact's Citations is in the order they were made.
**Check.** Make CIT-B then CIT-A on one Artifact; the composer's Citation picker lists CIT-B first.
**Context.** Working rule "Citations are listed oldest first"; `sqlFirstOfSource` already relies on UUIDv7 order.
**Changes.** `sqlListByArtifact` in `core/database/citations/citations.go`; a Go test that two Citations made in order list in that order.


#### S19-06 — The Citations control

**Ships.** A floating control on the graph holds the Artifact switcher and Open (moved from the header), the Artifact's Citations (label and the start of the transcription) and the selection: per Artifact, the last one used, else its only Citation; remembered on Back. It collapses to a condensed row of buttons, still clickable. Until S19-08, a card's Add property opens the composer on the selected Citation. The control keeps the order the engine returns; the fake does not sort (`swift-tests.mdc`).
**Planned (2026-12-09).** The selection lives in the session per graph and Artifact, not in `WorkspaceRevisit`, so the composer's Done keeps it too; `WorkspaceRevisit`'s shape moves to S19-17. Collapse is kept app-wide after quitting. With no Citation selected, Add property opens the composer on a new Citation as today. The switcher lists every linked Artifact, a fileless one with Open disabled (user, 2026-12-09; [plan](prs/S19-06-citations-control.md) D-1, D-6, D-7).
**Not this PR.** New Citation and the context menu (S19-07); entry on the card (S19-08); the list's order (S19-24Q); `WorkspaceRevisit` (S19-17).
**Check.** Bar 1 and 8 on a two-Artifact Source; Back to the graph, and Done from the composer, keep the selection.
**Context.** Working rules "The Citations control floats", "The selected Citation is UI state", "What a place remembers on Back has one shape"; [feature §2](evidence-entry-on-cards.md#2-the-citations-control); `EvidenceGraphArtifacts.swift`, `core/database/citations/citations.go`, `WorkspaceRevisit`.

#### S19-07 — New, Edit and Delete Citation from the control

**Ships.** New Citation in the control, and a Citation's right-click menu with Edit Citation and Delete Citation… for the Citation clicked (its Impact, as the composer's Delete today). Each Citation in the control shows its Observation count, as the composer's Citation list does (`CatalogListedCitation.observationCount`, `L10n.CitationComposer.citationStepperCount`), where S19-D2 puts it expanded and collapsed (user, 2026-12-10). No query change: the control's list already follows an Observation write's `citations` read. Edit opens the composer on the clicked Citation as a Citation link does today (parsed as `.edit`). A composer location naming only an Artifact is a new Citation (no new persisted kind; the graph form's link then opens a blank Citation until S19-31Q, user 2026-12-10). The selection becomes location state here: the composer writes its open Citation into its entry, one commit hook selects it on the graph, and the session holds the only copy (selected-Citation rule). Save from the control's entries returns to the graph with that Citation selected; backing out of a new Citation leaves the earlier selection.
**Re-scoped (2026-12-10).** The composer becomes a page of the graph in S19-28; this PR keeps the composer a place, and builds the location-as-truth selection now (user, 2026-12-10).
**Not this PR.** The composer's layout (S19-17).
**Check.** Bar 2 through the composer: New Citation, Save, and the graph shows it selected; Edit from the menu opens it filled in; Delete removes it after its Impact; each Citation shows its Observation count, expanded and collapsed.
**Context.** Working rules as S19-06, and "Every move between the cards and the composer is a history entry"; `CitationComposerEntry.swift`, `CitationComposerContext.swift`; [the composer as a page of the graph](composer-in-graph.md).

### Slice 3 — Entry on the cards

#### S19-08 — Add property on the card

**Ships.** The card from S19-D3, painted from S19-02's layout, with shadows falling downward and cached images in the live views' color space. Add property makes the card live: the property picker, then the value field for text, integer, term and boolean, through the S19-05 model onto the selected Citation. Enter saves and opens a fresh row; Escape steps back; a click off the card closes the row. The open row's draft is a `PVInlineDraft` held by the card controller, so it joins the unsaved-work check. A save goes through S19-23's patch. A row's error shows S19-D3's mark, which is not colour alone, and is spoken.
**Re-scoped (2026-12-08).** A term value's list ends with New term…: a sheet creates the term and the row returns with it selected. No Property is made from the card (working rule "No Property is made from the card; a term is").
**Re-scoped (2026-12-10).** A Citation is always selected while the shown Artifact has one: the remembered one, else the first listed (working rule "The selected Citation is UI state…"). The card offers only Properties typed in the row; name, date and picture Properties join in S19-11 and S19-12. Kept as one PR over the size limit (user, 2026-12-10).
**Not this PR.** Polarity (S19-09), editing (S19-10), sheets (S19-11, S19-12), the context menu (S19-13).
**Check.** Bar 3 on the 110-Subject Source; with no Citation, Add property points at New Citation; a saved row raises the selected Citation's Observation count in the Citations control.
**Context.** Working rules "The row's key flow", "The canvas form is hand-built AppKit", "Refactor before building"; [feature §3, §3a](evidence-entry-on-cards.md#3-entry-on-the-subject-card); [unsaved-work rules](../../macos-client-patterns.md#workspace-session--place-registry-spike-4).

#### S19-09 — A negative row

**Ships.** The Negative checkbox on the open row, saved with the row, and the negative row's look from S19-D3. The checkbox is a new canvas kit piece. **Re-scoped (2026-12-10):** a checkbox, not a toggle (S19-D3 board). **Re-scoped (2026-12-11):** the kit's switch, which nothing uses, becomes the checkbox instead of sitting beside it, and the checkbox always takes Tab, whatever the Keyboard navigation setting (user, 2026-12-11).
**Not this PR.** Conflict marks beyond what S19-D3 redraws.
**Check.** Bar 5's second half: a negative row saves and reads as negative on the card and on Promote.
**Context.** [Feature §3](evidence-entry-on-cards.md#the-rows-key-flow).

#### S19-10 — Edit a saved row on the card

**Ships.** Double-clicking a saved row, or its menu's Edit, opens it inline with the same flow; Enter saves, Escape cancels. A single click selects the card. The row's click to the composer's `edit` goes from the card (S19-08 already removed the pencil). **Re-scoped (2026-12-10):** double-click, not a click on the value (S19-D3 board).
**Planned (2026-12-11).** Text, whole-number, term and yes-or-no rows open in place; a name, date or picture row, and a bridge's row, still open the composer's edit on a double-click until S19-11, S19-12 and S19-15. Return closes the row with no fresh row; Add property hides while a row is edited; the Citations control selects the edited row's Citation (user, 2026-12-11; [plan](prs/S19-10-edit-saved-row.md) D-3, D-7, D-9, D-11). The row menu's Edit is S19-13's and runs the same action.
**Not this PR.** Removing the composer's edit entry itself (S19-16).
**Check.** Bar 5. Edit a row from a Citation other than the selected one; the control selects that Citation.
**Context.** [Feature §3, the row's key flow](evidence-entry-on-cards.md#the-rows-key-flow) ("Editing a saved row").

#### S19-11 — Name, date and structured values in a sheet

**Ships.** Picking a property whose value is a name, a date or another structured value opens a sheet from the row with today's editor and the cursor in its first field; saving finishes the row and opens a fresh one.
**Not this PR.** Pictures (S19-12).
**Planned with S19-10 (2026-12-11).** A double-click on a saved name or date row opens its sheet (S19-10's `EvidenceCardEntryController.open(.edit)` returns false for them, so they open the composer's edit until this PR).
**Planned (2026-12-11).** The sheet edits the open row's own draft; a double-click on a saved name or date row opens it too, and Save closes the row with no fresh row. The name editor's ⌥↑ / ⌥↓ move only the part with the cursor, in the composer too (Spike 18's audit M27; user, 2026-12-11; [plan](prs/S19-11-value-sheet.md) D-1, D-4, D-12).
**Check.** Bar 4 for a name and a date. Escape closes the sheet back to the row's property step.
**Context.** [Feature §3](evidence-entry-on-cards.md#the-rows-key-flow); [`add-name-value`](../../../.agents/skills/add-name-value/SKILL.md), [`add-date-value`](../../../.agents/skills/add-date-value/SKILL.md); Spike 18's audit M27 (⌥↑ / ⌥↓ fire window-wide).

#### S19-32 — Picture drawing leaves the composer

**Ships.** The depiction rules (`depictionPageCheck`, `depictionNeedsCut`, `depictionImageBlocksSave`, the caption, the cut and preview, `withDepictionInput`) and the cut cache (`depictionPreviewMemo`) move out of `CitationComposerModel+Depiction` into a picture-drawing model that reads its draft and Citation through the host; the composer hosts it and keeps its dialog orchestration. `DepictionValueDraft` moves to `Features/Catalog/ObservationEntry/`. `add-depiction-value` (which names `viewerRegionTools`) and `docs/catalog-caches.md` (which names `depictionPreviewMemo`) follow the move. Split from S19-12 (user, 2026-12-11).
**Re-scoped (2026-12-11).** The shared viewer panel, the optional Set page and the load helper go to S19-12, their second caller (`add-ui-component`: no recipe with one caller). The composer's `goToPreviousPage` and `goToNextPage` have no caller, so no page keys are owed; this PR deletes them.
**Not this PR.** The picture sheet and the shared viewer panel (S19-12). Removing the composer's depiction drawing (S19-16).
**Check.** The composer draws, redraws and saves a likeness as before, wrong-page and no-page cases included; `CitationComposerDepictionTests` pass against the moved model; no sheet hosts a `CitationComposerModel`.
**Context.** Working rule "One Observation entry model, not a copy"; [`add-depiction-value`](../../../.agents/skills/add-depiction-value/SKILL.md); `CitationComposerModel+Depiction.swift`.

#### S19-12 — The picture sheet

**Ships.** A depiction-valued property opens a minimal sheet from the row, built on S19-32's picture-drawing model: the selected Citation's page and a draw tool for the region. `CitationComposerViewerPane`'s strip-band-canvas shell becomes one viewer panel the pane and the sheet share; `ArtifactViewerToolChrome`'s page controls and Set page become optional; one helper builds a Citation's `ArtifactViewerSource`; the viewer can hold one page. Saving writes the depiction value and finishes the row. S19-11's slots fill in (below).
**Not this PR.** Moving the drawing rules (S19-32). Removing the composer's depiction drawing (S19-16).
**Planned with S19-10 (2026-12-11).** A double-click on a saved picture row opens this sheet on it (until this PR it opens the composer's edit).
**Re-scoped (2026-12-11).** The sheet is locked to the selected Citation's page: it opens there with pan and zoom and the rectangle tool, and offers no page change, since a picture's region must lie on its Citation's page (`locator.ValidateDepictionRegion`). The sheet reuses the Artifact viewer (`ArtifactViewerModel`, `ArtifactViewer`, `ArtifactViewerToolChrome`), not a cut-down composer. A PDF Citation saved with no page cannot take a picture: the row refuses with a reason (set the page in the composer) and the sheet never changes the Citation (user, 2026-12-11).
**Planned with S19-11 (2026-12-11).** `ObservationValueSheet.depiction` and `ObservationValueEditor.offeredOnCard` (false only for it) become offered; `ObservationValueInput.Written` gains the depiction id (superseded: `Written.depictionLocator`, S19-12 D-9); `EvidenceGraphSheet.rowValue`'s form gains a picture body; `EvidenceCardOpening.sheet` and the composer arm of `performCardAction` go.
**Planned (2026-12-11).** The S19-D5 board is drawn: the sheet is 720 wide at Regular and 1120 at Wide, with a plain "Page 23 of 40" label on a PDF. The sheet has no preview thumbnail and no Negative checkbox; the rectangle tool is off when it opens; "Use the whole page" (or photo) and "Use the citation's region" stay (user, 2026-12-11). An edit whose Citation has since lost its page opens the sheet with the refusal in it, since the row's Citation is read after the double-click. `CitationLocatorDraft` moves to `Features/ArtifactViewer/` ([plan](prs/S19-12-picture-sheet.md) D-6, D-10, D-11, D-16).
**Check.** Bar 4 for a likeness: draw a region, save, and the person's gallery shows it.
**Context.** [`add-depiction-value`](../../../.agents/skills/add-depiction-value/SKILL.md); S19-32's picture-drawing model; `CitationComposerViewerPane.swift`, `Features/ArtifactViewer/` (reused, not copied); [S19-11's plan](prs/S19-11-value-sheet.md) "Next adds".

#### S19-13 — Delete from a row's context menu

**Ships.** Right-click a saved row for its context menu: Edit (today's edit until S19-10) and Delete, which goes through the Delete Impact recipe, then `DeleteObservation`; an edge row is refused with its reason; a failed delete shows its error (Spike 18's audit M11 was the composer's silent failure). **Re-scoped (2026-12-10):** the menu gains Edit, and Delete uses Delete Impact (S19-D3 board).
**Not this PR.** Move to Citation (S19-14).
**Planned (2026-12-11).** The menu opens on a right-click or Control-click of a saved property row, a bridge's extra rows included; a bridge's sentence, the header, the footer and the empty canvas open none, so no edge row reaches Delete from the card (user, 2026-12-11; [plan](prs/S19-13-row-context-menu.md) D-2). A confirmed delete posts a toast naming the ref, as Subject and Citation deletes do. Opening the menu from the keyboard is S19-18's and S19-22's; a row's VoiceOver actions are S19-19's.
**Check.** Bar 6's first half; the card patches without reloading the graph.
**Context.** Working rule "A row's context menu"; [feature §3](evidence-entry-on-cards.md#the-rows-context-menu).

#### S19-14 — Move to Citation

**Ships.** A `MoveObservation` write and RPC that changes `citation_id` in one audited transaction with its audit scope and effects, keeping ID and ref; it refuses another graph, moves a bridge's rows together and checks a depiction's region. The row menu's Move to Citation… opens a sheet with Artifact and Citation selectors.
**Not this PR.** Moving between graphs.
**Planned (2026-12-12).** Each row moves on its own: a bridge's extra row alone, and the bridge's sentence, through its own right-click menu with Move to Citation… alone, moves its edge and type rows as one (user, 2026-12-12; the sentence had no menu in S19-13). A picture row moves only to a Citation on its own Artifact, its Artifact selector off in the sheet. After a move a toast says what moved and the Citations control keeps its selection ([plan](prs/S19-14-move-to-citation.md)). The S19-D6 board is drawn: the sheet is 480 pt wide at both widths, the Artifact selector is the Citations control's switcher, and an empty Artifact shows the control's line in a dashed box.
**Check.** Bar 6's second half: a row with a note and an Identity Claim pin moves and keeps both; a picture row moved to a Citation on another page is refused with a reason.
**Context.** [Feature §3](evidence-entry-on-cards.md#the-rows-context-menu); [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-audit-scope`](../../../.agents/skills/add-audit-scope/SKILL.md); `core/database/observations/update.go`.

#### S19-34Q — A right-click on another row opens its menu

**Ships.** The wrong result: with a saved row's context menu open, a right-click on another row (or a bridge's sentence) closes the open menu and opens nothing; a second right-click opens the new row's menu (user, 2026-12-12, S19-14 manual check, USR-2). One right-click closes the first menu and opens the second, as a native context menu does. Likely cause, unconfirmed: the kit's popup passes the outside right-click through and closes the old menu (`closeRowMenu`), the canvas then sets `rowMenu` to the new row, and the menu's panel host sees `isPresented` go false and back to true in one turn and stays closed. Confirm the cause with a failing test first; the fix may belong in `PVContextMenu`'s panel host, so check every other `PVActionMenu` caller keeps its behavior.
**Not this PR.** A new menu look or new menu items.
**Check.** Right-click a row, then right-click another row: the second row's menu opens in one click; the same from a row to a bridge sentence and back; Escape and a left click outside still close the menu.
**Context.** [`quick-pr`](../../../.agents/skills/quick-pr/SKILL.md); `PVContextMenu.swift` (`PVContextMenuPopupWindow`, `wantsPresented`), `PVPopup.swift` (`PVPopupDecision.decide`, a right `mouseDown` outside), `EvidenceGraphView.swift` (`rowMenuState`), `EvidenceGraphModel+CardActions.swift` (`openRowMenu`, `closeRowMenu`).

#### S19-36Q — Tab from a name's Form field reaches its parts

**Ships.** The name form's own Tab step (user, 2026-12-17): Tab from Form should reach the first part's value whether keyboard navigation is on or off, but the parts are not on the page until something makes them. So the form catches Tab on Form and runs the Split button's own action (`splitFromForm`), which makes the parts and puts the cursor in the first part's value (`claimFirstPart`). Shift-Tab from the first part's value returns to Form. It belongs to `NameValueEditorForm`, so it holds in every host of the form, not only the value sheet. The wrong result: with keyboard navigation off, in the value sheet from a Subject card, Tab from Form does nothing (user, 2026-12-17; with it on, Tab stops on Split, Form's blur fills the parts, and a second Tab reaches them). Cause: the form has no code for this step; parts fill only on Form's blur (`fillEmptyPartsFromForm`) or on Split, and the macOS key loop picks its next stop before the parts exist. In the sheet, everything after Form is a button, so with keyboard navigation off Tab has no stop and Form never loses focus.
**Hand-edited parts.** Tab asks exactly as Split does (user, 2026-12-17): where Split would ask before replacing hand-edited parts (`.needsConfirm`), Tab opens the same confirm; confirming replaces the parts and puts the cursor in the first part's value (`applyPendingSplit`), and cancelling keeps the parts and leaves the cursor in Form. Where Split has nothing to make (Form empty, `.none`) and there are no parts, Tab is left to the key loop.
**Changes.** `NameValueEditorForm` only: a Tab and Shift-Tab handler on the Form field and on the first part's value field, reusing `splitFromForm` and `claimFirstPart` (the claim lands on the next turn, once the part is rendered); Shift-Tab claims the host's `formFocus`. No kit change: Tab order stays the form's, and `PVInput` keeps leaving Tab to the key loop. Prove first, in the failing test or a one-look check, that a key handler on the Form field receives Tab before macOS moves focus; if it does not, stop and escalate. Tests: Tab from a typed Form splits and lands on the first part; Tab after editing Form re-splits parts that were not hand-edited; Tab with hand-edited parts opens Split's confirm, and cancelling keeps them with the cursor in Form; Shift-Tab returns.
**Re-scoped (2026-12-17).** Tab fills the parts once and never asks (user, 2026-12-17, the quick review's QCK-2): with no parts it fills them from Form, as Form's blur does; with parts (filled before, typed or loaded from a saved name) it goes to the first part's value. Replacing parts is the Split button's, with its confirm. This replaces the Hand-edited parts paragraph above. `PVFieldTabClaim` now always attaches its key handler (QCK-1), since Form's handle gains its neighbour as you type.
**Not this PR.** Parts filling as you type in Form (a different look, and a product call); Tab between the other part rows and their type menus (already in the key loop); the window and graph keyboard regions (S19-25, S19-27, S19-18, S19-19).
**Check.** With keyboard navigation off, then on: open a name Property on a card, type "John Smith" in Form, press Tab once: two parts appear and the cursor is in the first part's value. Shift-Tab returns to Form. The same on a double-clicked saved name.
**Context.** [`quick-pr`](../../../.agents/skills/quick-pr/SKILL.md); [`add-name-value`](../../../.agents/skills/add-name-value/SKILL.md); `NameValueEditorForm.swift` (`formSection`, `partRow`, `splitFromForm`, `applyPendingSplit`, `claimFirstPart`), `NameValueDraft.swift` (`splitFromForm`, `partsHandEdited`), `EvidenceGraphRowValueForm.swift` (the host's `formFocus`); `PVFieldFocus.swift` for why the kit's Tab neighbours are not used here.

#### S19-15 — Connect onto the selected Citation

**Ships.** Connect writes the bridge onto the selected Citation with no composer trip; a sheet asks for a role, term or required property only when the type needs one. A bridge card takes extra properties through the inline row. The bridge edit sheet, its Edit action, `EvidenceGraphSheet.CardKind.bridge` and `L10n.BridgeKindCopy.editTitle` go.
**Planned with S19-10 (2026-12-11).** A bridge's saved rows open in place on a double-click, as a Subject card's do (until this PR they open the composer's edit).
**Planned (2026-12-12).** The sheet asks for the type's term alone (no rule asks for more); its term list ends in New term…, typed in the same sheet, never a second sheet. After a save Connect disarms and selects the new card; with no Citation selected the pick is refused with a toast. The card's Edit button and citation pencil go (S19-D3 CD-23); the sentence's right-click menu gains Edit, which reopens the sheet to change the term, when the type has one. Kept as one PR over the size limit (user, 2026-12-12; [plan](prs/S19-15-connect-onto-citation.md) D-1, D-3 – D-5, D-7, D-9).
**Not this PR.** The keyboard Connect picker (S19-21).
**Check.** Bar 7: a Person–Event connection asks for the role; a bridge needing nothing saves at once; a marriage takes a date in its row.
**Context.** Working rule "Connect stays arm-and-click"; [feature §5](evidence-entry-on-cards.md#5-connections); `CitationConnections.swift`, `BridgeComposerWording.swift`.

#### S19-37Q — A typed New term is kept, and Connect opens

**Ships.** The wrong result (user, 2026-12-17, with a screenshot): connecting a Person to an Organization opens the Connect sheet, which asks for the Membership role. The Role needed is not in the list, so the researcher chooses New term… with nothing typed in the Role; the New term field shows, they type "Radar Officer", and Connect stays off. The sheet's sentence still reads "John Keith "Jack" Robins belonged to RCAF", not "… belonged to RCAF as Radar Officer", so the typed word never reached the sheet's draft: only the text field shows it. Likely cause, read from the code: `ObservationNewTermField`'s text binding writes the draft twice per keystroke (`draft.label = $0`, then `draft.error = nil`). Each write goes through the host's binding, whose getter reads the `shown` sheet captured when the view last drew; the second write reads that old draft, with the old label, and writes it back, so the label never changes. A word typed in the Role before choosing New term… is seeded by `beginConnectNewTerm(typed:)` and survives, which is why `aNewTermIsAddedThenConnected` passes. The card's New term sheet (`EvidenceGraphNewTermForm`) hosts the same field through the same kind of binding, so it is likely broken the same way when opened with nothing typed. The fix: the field writes the draft once per keystroke (label and cleared error together). Confirm the cause with a failing test first.
**Changes.** `ObservationNewTermField.swift` (one write per keystroke). Tests: a host binding that reads a captured draft, as the sheets do, keeps each typed label; with nothing seeded, typing a word opens Connect (`EvidenceConnectDraft.canConfirm`) and the New term sheet's Add.
**Re-scoped (2026-12-18).** The card's half, from dogfood (user, 2026-12-18): New term… for Languages spoken, type a language, press Return, and the list comes back without it and nothing is saved. The same one-write fix keeps the word; and Add term now also saves the row with the new term, as a term picked with Return does, so the researcher lands on a fresh row (working rule "No Property is made from the card; a term is", changed by the user). `EvidenceGraphModel.confirmNewTerm` submits the open row after `finishNewTerm`; a row the save refuses stays open with its error and the term chosen. Merged into this PR rather than a second one (user, 2026-12-18).
**Not this PR.** A new look for either sheet; other fields that write a draft twice through a captured binding, unless the failing test finds one in these two sheets.
**Check.** Connect a Person to an Organization, choose New term… with the Role empty, type a Role: the sentence under the title gains "as Radar Officer" and Connect is on; press it: the connection reads with the new Role, and the Role is in the list the next time. On a card, choose New term… for a term Property with nothing typed, type a word, press Return: the term is added, the row saves with it on the selected Citation, and a fresh row opens; the term is in the list the next time.
**Context.** [`quick-pr`](../../../.agents/skills/quick-pr/SKILL.md); `ObservationNewTermField.swift`, `ObservationNewTermDraft.swift`, `EvidenceGraphConnectForm.swift` and `EvidenceGraphNewTermForm.swift` (the host bindings over `shown`), `EvidenceConnectDraft.swift` (`canConfirm`), `EvidenceGraphModel+Connect.swift` (`beginConnectNewTerm`, `connectSubtitle`); `EvidenceGraphModelTests.swift` (`aNewTermIsAddedThenConnected`).

### Slice 4 — The Citation editor

#### S19-16 — Observations leave the composer

**Ships.** The composer's observations column, the New observation dialog, the edit sheet, the Add term and New subject dialogs, depiction drawing and the `addProperty`, `edit` (of an Observation) and `connect` entries go, with the code only they used and the moot follow-ups: the composer opens on a Citation or a new Citation, and every Save returns to the graph with the Citation selected (user, 2026-12-16). Done moves out of the gone column into the Citation column's pinned header, and the stacked Regular layout goes: the viewer sits beside the Citation column at every width (user, 2026-12-16). The Swift location fields only the removed entries read go (`composerEntry` with `CitationComposerEntryKind`, `connectFromSubjectId`, `connectToSubjectId`, `connectBridgeTypeKey`, `isConnectPrefill`) with `GoStore`'s mapping; the card's Edit no longer falls back to the composer. The composer stops waiting on the graph (`waitForGraph`). `DepictionCaptionState.text` and `isWarning` go with the composer's caption, needs-page and region-hidden keys; the keys the picture sheet reads (`depictionCaptionCannotCut`, `depictionCaptionCutFailed`, `depictionUseWholePage`, `depictionUseWholePhoto`, `depictionUseCitationRegion`, `depictionRenderFailed`) move out of `L10n.CitationComposer` into `L10n.Depiction`, which S19-12 adds (S19-32 ship log, MNT-6). `docs/catalog-caches.md`'s `DepictionDrawing.previewMemo` row stays while the picture sheet hosts the memo. With the composer's picture dialog gone, no screen authors a negative picture, though Go still allows one (S19-12 D-10).
**Re-scoped (2026-12-10).** The positions wait moves to S19-28, where it goes with the composer's own graph wait; the Observation links join this PR because it removes the entry they open.
**Re-scoped (2026-12-16).** Split in two (user, 2026-12-16): this PR is the Swift removal the brief gates; the Observation links, the Go and proto location fields and CON-1's check move to S19-35, which follows it. Until S19-35 an Observation link opens the composer on its Citation. `waitForGraph`, `savesBackToGraph` and `CitationComposerEntryKind` go here, not in S19-28, since nothing reads them once the entries go.
**Not this PR.** The Observation links (S19-35); the new two-column layout (S19-17); the composer as a page of the graph and the Citation links (S19-28).
**Check.** The composer shows the viewer and the Citation's fields only, at both widths, with Done in reach; every Observation task is done on the cards; no caller names a removed entry; Save from a provenance Citation link returns to the graph.
**Context.** Working rule "Observations are entered on the cards"; [feature §6](evidence-entry-on-cards.md#6-the-citation-editor).

#### S19-35 — Observation links open the graph

**Ships.** Every Observation link opens the graph with the Subject's card selected: the provenance sheet's Observation link and a Person gallery picture (`WorkspaceLocation.composer(for:)`, `ConclusionDetailGallery`, its tooltip "Open in Evidence graph", user 2026-12-16), and a delete-impact Observation row (Go `projectObservation` in `core/database/deleteimpact/projectors.go`, through `projectSubject`, its gone-row branch included; Swift through `SourcesListNavigation.canvasLocation`; `FakeStore`), and `composer(for:)` loses `focusingObservation:`. The location fields nothing reads go: `observationId` in Swift, and `observation_id`, `connect_from_subject_id`, `connect_to_subject_id`, `connect_bridge_type_key` in the proto (numbers reserved), the Go `workspacelocation.Location` fields and `api/ffi/handlers/search_catalog.go`'s mapping. The `PVDeleteImpact` preview builds a plain graph location. No brief: a tooltip's words change and no view looks different.
**Planned (2026-12-16).** The gallery picture that opens a location is an Event's or Place's tile (`ConclusionDetailPicture.location`); a Person's likeness opens the viewer, whose Observation link is the provenance sheet's ([plan](prs/S19-35-observation-links-open-graph.md)).
**Not this PR.** The Citation links (S19-28); the graph form's link (S19-31Q).
**Check.** A provenance sheet's Observation link, a Person gallery picture and a delete-impact Observation row open the graph with the card selected. Closes S19-07's known deficiency CON-1 ([ship log](prs/S19-07-new-edit-delete-citation.ship.md)): in the composer, Delete Citation… then a click on an Observation row in the sheet opens the graph with its card selected.
**Context.** Working rule "Links land on the graph or the composer"; [links](composer-in-graph.md#links-from-elsewhere); `PVProvenanceRecordRow.swift`, `L10n.Conclusions.pictureOpenTip`; `core/database/deleteimpact/impact_test.go`; [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md), [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md). Shares `ConclusionDetailGallery.swift` with S20-31 (Spike 20): whichever lands second rebases.

#### S19-30 — The composer joins the window's leave check

**Ships.** The composer's unsaved fields, its saves and its Auto Transcribe join the window's one leave check as an asked entry, as Promote's do; switching Citation or Artifact in the composer with unsaved changes asks the window's "Discard changes?" through a held in-place move. The composer's own guard goes (rule "The composer's unsaved work goes through the window's one leave check"). Nothing new to see beyond the standard confirm in place of the composer's own.
**Not this PR.** The composer as a page of the graph (S19-28); Auto Transcribe's Cancel and limit (S19-29).
**Check.** Change a Citation's label, then Back: the window's "Discard changes?"; change it, then switch Citation in the composer: the same; Keep editing keeps the text; a save in flight holds Back until it ends.
**Context.** That rule; `WorkspaceNavigation.replaceCurrent`, `PendingNavigation`, `WorkspaceLeaveCheck`, `CitationComposerModel` (`requestStep`, `selectCitation`, `shouldHoldLeave`), `WorkspaceLeaveGuard`; Promote's and the Source type page's `unsavedEntry`; [unsaved work](../../macos-client-patterns.md#workspace-session--place-registry-spike-4); [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md), which this PR updates with `macos-client-patterns.md`.

#### S19-28 — The composer becomes a page of the graph

**Ships.** The Evidence graph's place shows its cards or the composer by `sourceSurface`; the composer's own `PlaceRegistry` Spec and `CitationComposerEntry` go (S19-07 built the selection hook and the new-Citation location; S19-16 removed `savesBackToGraph`). The graph's identity is its graph: the opening Subject is applied by the mounted graph. Opening the composer pushes, Done and Save push the graph, switching Citation or Artifact rewrites in place; nothing remounts or reloads the graph, and the canvas is not drawn while the composer shows. The composer edits the graph's selected Citation, which the location sets (S19-07's hook). The crumb and the Back menu row read "Citations". `EvidenceGraphRows.positions` goes (S19-16 removed `waitForGraph`). Swift only: Go and proto change comments.
**Board.** S19-D13 merges the composer's design board into the Evidence graph board, so the boards match the app from this PR on; S19-D9 and S19-D12 iterate on it (user, 2026-12-10).
**Added (2026-12-16, from S19-35's plan review).** Composer locations stop carrying `subjectId` (`WorkspaceLocation.composer(for:)` passes it), and Go `projectCitation` drops the scope Subject from its location.
**Planned (2026-12-16).** `projectCitation` keeps its Subject query for the listed row's title only, so a Citation with no transcription is still listed by its Subject (user, 2026-12-16). `EvidenceGraphRows.positions` is not kept only for the composer: it decides which cards exist and their fallback cell, and Promote, Unpromote and card entry read the content built from it; it goes here all the same, and the positions key alone decides which cards are on the canvas (user, 2026-12-16). The two boards are one project: the composer's page was copied onto the Evidence graph board (2026-12-16) ([plan](prs/S19-28-composer-page-of-graph.md)).
**Not this PR.** The two-column layout (S19-17); Auto Transcribe (S19-29); the Graph menu (S19-22); the graph form's link (S19-31Q).
**Check.** Bar 12's composer half: from the control, Edit a Citation that is not selected; switch Citation; Done shows the graph at once with the Citation selected, at the same pan and zoom; Back reopens the composer; the crumb reads "Citations"; a provenance Citation link, Done, then two Backs reach the Person page; an Observation link to a graph, Edit, Done, Back does not rebuild the graph.
**Context.** Working rules "The composer is a page of the Evidence graph", "Opening, switching or closing the composer never remounts the graph", "Every move … is a history entry", "The composer's crumb reads 'Citations'", "The composer is a page to the keyboard and the Graph menu", and the selected Citation rule; [design](composer-in-graph.md); `PlaceRegistry.swift` (`.sourceCitationComposer`, `.sourceGraph` view identity), `WorkspaceDestinationHost`, `EvidenceGraphView` (`openingSubjectID`), `WorkspaceLocation.swift` (`graphSurfaceID`), `WorkspaceLocationLabels.swift`, `WorkspaceToolbar.breadcrumbItems` (the `composer-` crumb id, `carriedTitle`), `WorkspaceNavigation.followArtifact` and `goAfterSave`, `CitationComposerEntry.swift`, `CitationComposerContext.swift`, `CitationComposerModel.graphLocation()`; [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md) (a place with pages; an opening intent applied on arrival), which this PR updates with `macos-client-patterns.md`. At 110 Subjects the graph stays in memory and is not drawn; a Source of 500 Artifacts keeps one Citation list per Artifact opened, as today. Shares files with S20-21Q, S20-11 and S20-09Q (Spike 20): whichever lands second rebases.

#### S19-31Q — The graph form's link opens the graph on its Artifact

**Ships.** The wrong result: under an Artifact that Citations keep checked, the Sources graph form's "Open in citation composer" link opens the composer with no Citation, a page that is now only reached from the graph. It opens the graph with that Artifact shown in the Citations control, and its words say so.
**Check.** On a Source's graph form, the link under a locked Artifact shows the graph with that Artifact's Citations in the control.
**Context.** Rule "Links land on the graph or the composer"; `SourceGraphFormModel.composerLocation(artifactID:)`, `composerLinkArtifactIDs`; `L10n.Sources.graphFormOpenInComposer`, `graphFormOpenInComposerLabel`; [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md).
**Changes.** `SourceGraphFormModel.composerLocation(artifactID:)` (renamed for the graph) and its view's link; two strings; one model test.

#### S19-33Q — The composer's strings, read by the cards

**Ships.** The wrong result: once the composer is a page of the graph (S19-28), the cards, their sheets and the Citations control still read their copy from `L10n.CitationComposer`, the namespace of the page they no longer share code with (map review K-11). The keys only they read move to `L10n.EvidenceGraph` (`artifactCitationCount`, `artifactKind*`, `observationSaveFailed`, `untitledCitation`, the entry refusals and value-input errors, `bridgeEndsReading`, `bridgeKindOther`, and the Connect refusal titles and bodies), with their `Localizable.xcstrings` keys renamed to the `evidenceGraph.` prefix. Text and translations stay as they are. A key the composer still reads as well stays where it is.
**Not this PR.** `noTranscriptionLine`, `menuRegion` and `citationClosed`, which S19-14 moved to `L10n.CitationMenuRow` for `PVCitationMenuRow`; the depiction keys, which S19-16 moves to `L10n.Depiction`; the crumb keys (`breadcrumbCitations`, `breadcrumbCitationFor`), which S19-28 reworks; `citationStepperCount`, which the composer reads.
**Check.** The app reads the same: a card's refusal, a value error, the Citations control's counts and an Artifact's kind show their old words; `L10nResolutionTests` passes with no key left unresolved.
**Context.** [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md); `L10n.swift` (`enum CitationComposer`, `enum EvidenceGraph`); `EvidenceGraphCitationsControl.swift`, `EvidenceGraphArtifacts.swift`, `EvidenceCardEntryController.swift`, `EvidenceGraphModel+CardActions.swift`, `ObservationEntryRefusal.swift`, `ObservationValueInput.swift`, `BridgeKindDescriptor.swift`, `ConnectRefusalCopy.swift`.
**Changes.** About twenty keys moved between the two enums and renamed in the string catalog; the callers above and their tests (`BridgeKindDescriptorTests`, `EvidenceCardEntryControllerTests`, `EvidenceGraphModelTests`, `L10nResolutionTests`) follow. Marked quick on the rule that a doubt about size alone stays quick: no view looks different and no layer but strings changes; `quick-pr` checks the fit again before any code.

#### S19-17 — The composer's two columns

**Ships.** The viewer with two columns to its right at every width: the Citation's fields and the metadata board, which replaces `CitationMetadataSheet`. The board column collapses, or the columns are an accordion, as S19-D9 says. (S19-16 removed `CitationComposerColumnLayout.panel`.) Each column remembers its scroll on Back: this PR settles `WorkspaceRevisit`'s shape (scroll offsets keyed by a scroll id) and updates `add-workspace-location` and `PVScrollMemory` (moved here from S19-06, 2026-12-09). The board's small changes are included. The composer's Artifact menu and the Citations control share one Artifact menu row (`EvidenceGraphArtifactMenuRow`, S19-06). Its saves in flight already hold a leave (S19-30).
**Planned (2026-12-17).** Board [S19-D9](design/archive/S19-D9-composer-two-columns.md) agreed: two 400pt panels beside the viewer, both open at Wide; at Regular one open and the other a rail with its count and an unsaved dot, Citation to start, the open panel kept after quitting. Done becomes Return to graph at the foot of the right-most open panel. The Metadata panel is the Source page's live board, each value saving when confirmed; a new Citation's board is a draft that Save citation saves with it (user, 2026-12-17; [plan](prs/S19-17-composer-two-columns.md) D-2, D-4, D-5, D-7, D-14).
**Not this PR.** The metadata board's own redesign ([idea](../../ideas/metadata-board-redesign.md)).
**Check.** Bar 10 at the narrowest window and a wide one; a researcher on one screen collapses the board and reads the Artifact; Back from the graph to the composer keeps each column's scroll.
**Context.** Working rules "The Citation editor keeps two columns", "What a place remembers on Back has one shape"; [feature §6](evidence-entry-on-cards.md#6-the-citation-editor); `CitationComposerView.swift`, `CitationMetadataSheet.swift`; [the composer bridge](../../macos-client-patterns.md#workspace-session--place-registry-spike-4). After S19-28 the composer's scroll memory is its history entry's, on the graph's place.

#### S19-29 — Auto Transcribe can be stopped

**Ships.** While Auto Transcribe runs it reports itself to the window's leave check as work in flight, so Back, Return to graph, switching Citation and the sidebar wait (S19-30 builds this report into the composer's asked entry; this PR keeps it). A Cancel button beside it stops it; after 30 seconds it stops on its own with "Auto Transcribe failed". Recognition is on-device (`CitationTranscriptionModel.startAutoTranscribe`) and nothing stops it today. Until this PR, a transcription longer than the leave check's 30-second wait drops the leave with nothing shown (accepted in S19-30, user 2026-12-16); this PR's limit closes it.
**Planned (2026-12-17).** Brief [S19-D12](design/archive/S19-D12-auto-transcribe-cancel.md) written and its board agreed (frames `at-1`, `at-2a`, `at-2b`). Cancel stops the reading, writes nothing and shows no callout; a Back pressed while it ran is dropped, so the composer stays (user, 2026-12-17). The 30-second limit lets a waiting leave go on. The check's "saving" names stay ([plan](prs/S19-29-auto-transcribe-cancel.md) D-5, D-7, D-8).
**Not this PR.** A faster or remote transcriber.
**Check.** Bar 13: start Auto Transcribe on a large page, press Back, and the composer stays until it ends; Cancel stops it and leaves the transcription as it was.
**Context.** Working rule "Auto Transcribe holds every leave while it runs"; [design](composer-in-graph.md#leaving-unsaved-work-and-auto-transcribe); S19-30's asked entry; `WorkspaceLeaveCheck.waitLimit`, `PVUnsavedState.saving`, `Kind.isSaving`; `CitationTranscriptionModel.swift` (`startAutoTranscribe`), `confirmAutoTranscribe`, `VisionOCREngine.recognizeText`. Updates `macos-client-patterns.md` ("A save in flight holds a leave") and `add-workspace-location` for the second kind of work in flight.

### Slice 5 — Keyboard

#### S19-25 — Tab stays in its region

**Ships.** `.focusSection()` on `WorkspaceSidebar`, `WorkspaceToolbar` and the destination host; the kit's page layouts (`PVPageColumns`, `ConclusionDetailPage`, `PVListPage`) make their own slots sections. The sidebar takes one Tab stop; Up and Down move within it, Return or Space opens, and today's selection and collapsed mode are kept. The plan decides whether this is `PVSidebarNav` as it is or a native `List`. Each region is a named accessibility group ("Navigation", "Toolbar", "Page"), and page and section titles carry the header trait.
**Merged (2026-12-16).** S19-26 (the sidebar as one stop) is folded in: bar 11's first clause needs both, and a reviewer checks them together.
**Not this PR.** Next Region (S19-27); the graph's sections (S19-19); other long lists.
**Check.** Bar 11's first clause: with keyboard navigation on, Tab from the selected sidebar item stays in the sidebar and arrows move within it, then Tab goes on to the toolbar; on the Person page Tab finishes the header before the section body. With keyboard navigation off, the sidebar behaves as today. VoiceOver lists the three regions. A width change keeps the keyboard where it was.
**Context.** Working rule "The window has three keyboard regions"; [keyboard regions](keyboard-regions.md); `PVSidebarNav`; [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md); [`macos-client-patterns.md` §9](../../macos-client-patterns.md#9-window-widths-regular-and-wide) (`FocusKeeper`); `docs/macos-client-patterns.md` gets the region rule. Shares files with S20-07Q and S20-21Q (Spike 20): whichever lands second rebases.

#### S19-26 — The sidebar as one stop

**Descoped (2026-12-16).** Merged into S19-25.

#### S19-27 — Next Region

**Ships.** Next Region (⌃`) and Previous Region (⌃⇧`) in the menu bar move the keyboard sidebar → toolbar → page and round, through a `WorkspaceRegion` enum and `WorkspaceRegionCoordinator`, landing on each region's marked entry stop; nothing is remembered, and a region that cannot take the keyboard (the sidebar with keyboard navigation off) is passed over (user, 2026-12-18). The cue is the system focus ring on the stop reached, and VoiceOver announces the region's name; nothing is drawn (user, 2026-12-16; S19-D11 descoped). The plan checks on a Mac that macOS doesn't take ⌃`.
**Planned (2026-12-18).** The window regions compose a kit `pvFocusRegion(_:)` that S19-19's sections reuse; the region holding the keyboard is SwiftUI's focused value, an AppKit stop (a text area, the cards) counting as the page; landing writes the navigator's `@FocusState` to the region's marked entry stops (`pvRegionEntry(rank:)`) through `FocusClaim`, which reports whether it landed so the walk passes over a region that did not take the keyboard ([plan](prs/S19-27-next-region.md) D-1 to D-3, D-9).
**Not this PR.** The graph page's inner sections (S19-19).
**Check.** Bar 11's second clause on the Sources list, a Person page and the Evidence graph.
**Context.** Working rule "The window has three keyboard regions"; [keyboard regions](keyboard-regions.md#settled-for-spike-19); `WorkspaceRegionCoordinator`; the Graph menu's pattern note (S19-22) for page-scoped vs window-wide commands.

#### S19-18 — Tab between cards

**Ships.** The focus model in `GraphCanvas` (regions, items, parts; pure key rules with unit tests). The canvas accepts first responder when keyboard navigation is on. Tab and Shift-Tab move between cards in reading order; Return enters a card and Tab cycles its rows and buttons; Escape leaves, card still focused. The card's focus look is S19-D3's.
**Not this PR.** Regions and the Graph menu's Go to items (S19-19); moving cards (S19-20).
**Check.** With keyboard navigation on, Tab through the 110-Subject graph, enter a card, add a row, Escape out.
**Context.** Working rule "One focus model in `GraphCanvas`"; [feature §7](evidence-entry-on-cards.md#7-keyboard-and-voiceover); `GraphCanvasDocumentView.swift`.

#### S19-19 — Regions and VoiceOver groups

**Ships.** Tab past the last card leaves the cards for the window's next key view, and Shift-Tab before the first for the previous one; the add-card toolbar and the Citations control come before the cards in Tab order, each one stop with arrows inside (the kit's `pvKeyboardCursor`, which the sidebar moves onto), each remembering its last item; a Graph menu with Go to Add Cards, Go to Citations and Go to Cards; VoiceOver groups and labels, a card's parts as its children from the focus model, with the existing rotors kept; each saved row's VoiceOver actions are its context menu's items (S19-13's `EvidenceRowMenu.items`); Shift engages Select only for its own drag.
**Not this PR.** Placing by keyboard (S19-21); the Graph menu's other commands (S19-22).
**Re-planned (2026-12-18).** #1342 built a ⌃Tab section move over a wrapping Tab; each round broke at the hand-off between SwiftUI focus and the canvas, and it closed unmerged. The user dropped the wrap: Tab leaves the cards as in any macOS view, ⌃Tab keeps its macOS meaning, and the Graph menu jumps to each float and the cards (user, 2026-12-18; [plan](prs/S19-19-regions-voiceover.md) D-1, D-3 to D-7). The reviewed floats, kit cursor and VoiceOver work on branch `s19-19-regions-voiceover` carry over.
**Check.** Bar 9's first part: Tab from the header reaches the toolbar, the Citations and the cards, and leaves after the last card; ⌥⌘1–⌥⌘3 jump; VoiceOver steps into and out of each region.
**Context.** As S19-18; [keyboard regions](keyboard-regions.md) (S19-25's window regions, which this nests inside).

#### S19-20 — Arrows move a card

**Ships.** Arrows move the focused card one grid cell, Shift-arrows one card's width; edges follow; a run of presses is one position write when keys stop or focus leaves, through the drag's own path (`EvidenceGraphPositionWriter.patchAndPersist`) with only the batching new.
**Stays planned (user, 2026-12-16).** The code change is small (arrows already move the selection; Shift-arrows and the batched write are new), but S19-D3's CD-26 draws the card lifted while it moves, so it is gated and not `quick-pr`.
**Planned (2026-12-18).** The move is modeless: no Return to drop or Escape to cancel, against the board's VoiceOver line. With a card focused the arrows move it alone; with none, the selection as today, both written once per run. Shift steps by the card's own width or height. A mouse drag takes the board's lifted look too (user, 2026-12-18; [plan](prs/S19-20-arrows-move-a-card.md) D-1, D-3, D-4, D-8).
**Not this PR.** Moving the rest of the selection with the focused card (not planned, user 2026-12-18); a keyboard way to add a card to a multi-selection ([idea](../../ideas/evidence-graph-followups.md)).
**Check.** Ten presses write once, and Back and Forward show one move.
**Context.** As S19-18; S18-10's position key. Since S19-08 the canvas takes its own keys as first responder (`GraphCanvasKey` from `GraphCanvasDocumentView.doCommand(by:)`); a Shift-arrow arrives as `moveLeftAndModifySelection:` and the like, which `GraphCanvasKey(selector:)` does not map yet, so Shift-arrows do nothing today.

#### S19-21 — Place and connect from the keyboard

**Ships.** A tool armed from the keyboard shows the placement preview the mouse already shows (`GraphCanvasPreview`) beside the focused card or mid-view; arrows move it, Return places it on the selected Citation, Escape cancels. Connect armed from the keyboard opens a picker of cards the focused card can connect to, on the kit's `GraphCanvasPicker`, then S19-15's sheet when needed. Nothing looks new, so no brief (S19-D10 descoped 2026-12-16); if the plan finds a new look, it adds one.
**Not this PR.** Structure shortcuts (Spike 21).
**Check.** Bar 9's placing part, and connecting two cards without the mouse.
**Context.** [Feature §7](evidence-entry-on-cards.md#7-keyboard-and-voiceover); the canvas placement preview; the connect matrix.

#### S19-22 — The Graph menu

**Ships.** Every graph command and its shortcut in the Graph menu S19-19 opens with its Go to items (add each kind, Connect, New Citation, Next and Previous Citation, Show / Hide Citations, Delete, Select All), enabled only while a graph's cards are on screen (off while the composer shows, Next and Previous Citation included), through the focused scene value S19-19 publishes (the page's model); tooltips show the same keys. ⌥⌘1–⌥⌘3 are taken by the Go to items (user, 2026-12-18).
**Not this PR.** New commands not in the feature's table.
**Check.** Bar 9's last part: every item works from the menu and its key, and is off on other pages.
**Context.** Working rule "Every graph shortcut is a Graph menu item first"; [feature §7 table](evidence-entry-on-cards.md#7-keyboard-and-voiceover); `ProvenenciaApp` (the Back / Forward enabled-state note); [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md).
