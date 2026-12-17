# The Citation composer as a page of the Evidence graph

**Status:** design, pulled into Spike 19 (user, 2026-12-10). Raised during S19-06's review as an idea (`docs/ideas/citation-editor-in-evidence-graph.md`, now this file). Settled with the user 2026-12-10. The map's working rules hold the decisions; this file explains the shape.

## Problem

Once S19-16 removes Observations from the Citation composer, what is left edits one Citation of one graph: the Artifact viewer, the Citation's fields and its metadata board. Every way in names a graph: Add property and Connect on a card (`EvidenceGraphLocations`), the Sources graph form's "Open in citation composer" link (`SourceGraphFormModel.composerLocation`), the provenance sheet's links (`WorkspaceLocation.composer(for:)`) and the delete-impact rows (`core/database/deleteimpact/projectors.go`). A Citation has a `graph_id`.

The composer is still its own workspace place, with its own registry entry, view identity and model. That causes three problems:

- **Two copies of one state.** S19-06 keeps the shown Artifact and the selected Citation per graph in `WorkspaceSession` (`graphViews`). The composer keeps its own copies in `CitationComposerModel` and writes the Artifact back through `WorkspaceNavigation.followArtifact`. The two can disagree, and S19-07's "Save returns with it selected" has to bridge them.
- **Remounts.** A composer place has an `identityKey`, and `WorkspaceDestinationHost` remounts the composer when the key changes. S19-06's review found one such remount (an Artifact switch after Add property).
- **Reloads on the way back.** The composer waits for the graph's positions key and reads its own handles (`CitationComposerContext.waitForGraph`, `warmCatalogHandles`), although the researcher came from that graph and nearly always goes back to it.

## Shape

**To the researcher nothing changes.** The composer still fills the window as a page of its own. The Back button returns to the graph. The breadcrumb's last crumb reads **Citations**. The name stays Citation composer.

**Under the hood it is one place with two pages.** The Evidence graph's place shows either its cards or the composer.

- **The surface says which page shows.** `sourceSurface` is `.graph` for the cards and `.citationComposer` for the composer, with the existing `citationId` (none for a new Citation) and `artifactId`. The surface value stays in Swift, Go and proto; the composer's own registry place and `CitationComposerEntry` go.
- **One view identity.** The graph's view identity is its Source and graph alone; the Subject a location opens on is applied by the mounted graph. Opening, switching or closing the composer never remounts the graph. Locations are built by two transforms that keep every graph field (show the composer on a Citation, show the cards).
- **Query keys follow the location.** The place names the composer's query keys only while its location shows the composer: the source types, the metadata fields, and the shown Artifact's Citations.
- **The model stays; the drawing goes.** The graph's model and data stay in memory while the composer shows. The canvas is not drawn behind the composer: the composer takes its place in the page. Going back reuses the graph's model and does not reload it.
- **The composer model lives with the page.** `CitationComposerModel` shrinks to the editor's model. It lives while the composer shows and reads the shown Artifact and selected Citation from the graph's session memory.

**One selected Citation.** The composer edits the graph's selected Citation.

- Edit Citation, on a Citation's right-click menu, opens the composer on that Citation; the composer's location then selects it.
- The composer writes its open Citation into its history entry, and one commit hook selects it on the graph; the session holds the only copy (built in S19-07).
- Switching Citation or Artifact in the composer changes the graph's selection.
- Arriving at a composer location selects its Citation and Artifact in the graph's memory.
- Whether the composer is open, and on which Citation, is location state: Back and relaunch reopen it. Plain selection on the cards stays session state, as S19-06 set.

**History.** Every move between the cards and the composer is an ordinary history entry.

- Opening the composer pushes.
- Done and Save push the graph.
- Back is plain Back.
  - From the graph you go to the composer, then click Done: history is graph → composer → graph.
  - From a Person's provenance sheet you open a Citation, then click Done: history is Person → composer → graph. Back reopens the composer; a second Back goes to the Person.
- Switching Citation or Artifact inside the composer rewrites the current entry. It does not push.
- Back out of a new Citation that was never saved leaves the Citation that was selected before.

## Links from elsewhere

| Link | Today | After |
| --- | --- | --- |
| Provenance sheet: Observation | Composer, Observation in focus | The graph with the Subject's card selected (S19-35) |
| Person gallery picture | Composer, Observation in focus | The graph with the Subject's card selected (S19-35) |
| Delete impact: Observation row (Go `projectObservation`) | Composer, Observation in focus | The graph with the Subject's card selected (S19-35) |
| Provenance sheet: Citation | Composer on the Citation | The composer on the Citation, unchanged (the location already names it) |
| Delete impact: Citation row (Go `projectCitation`) | Composer on the Citation | The composer on the Citation, unchanged |
| Sources graph form: "Open in citation composer" under a locked Artifact | Composer on the Artifact | The graph with that Artifact shown in the Citations control; the link's words change (S19-31Q) |

A row for a record that no longer exists keeps leaving with a notice. The rule is Spike 20's "A gone record leaves with a notice": a deleted graph's notice covers its composer, which is the same page.

## Leaving, unsaved work and Auto Transcribe

- **Switching Citation with unsaved changes asks.** It uses the window's one leave check (`WorkspaceLeaveCheck`) and its "Discard changes?", through a held in-place move. The composer joins the check as an asked entry, as Promote does, and its own guard goes (S19-30).
- **Opening the composer leaves the cards.** A card row with a typed value goes through the same check as leaving the graph for any page.
- **Auto Transcribe holds every leave while it runs.** The leave check already waits while an entry reports work in flight. Auto Transcribe reports itself that way through the composer's one entry, so Back, Done, switching Citation and the sidebar all wait. It gains a Cancel button and a 30-second limit, after which it stops with the existing "Auto Transcribe failed" message. Recognition is on-device (`CitationTranscriptionModel.startAutoTranscribe`); today nothing stops it.

## Keyboard and menus

The composer is a page to the keyboard: Tab order starts fresh on it, and it is not a region of the graph page (S19-19 is unchanged). Every Graph menu command is off while the composer shows, Next and Previous Citation included: the composer has its own Citation picker.

## What stays later

- **The Citation window** ([`ideas/citation-window.md`](../../ideas/citation-window.md)) stays parked. It builds on the composer's viewer pane, which this keeps as its own view.
- **No legacy decode.** No code is written for old history (user, 2026-12-10: one dogfood project, not in production). An old composer entry reads as the composer page; one the app cannot read resets the history through `NavigationHistoryStore`'s unreadable path.
