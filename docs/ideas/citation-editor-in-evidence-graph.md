# The Citation editor inside the Evidence graph

**Status:** idea, not scheduled. Raised during S19-06's review (user, 2026-12-10). The user plans it in its own thread once S19-06 merges. It reshapes Spike 19's S19-07, S19-16 and S19-17 (and the S19-D2, S19-D8 and S19-D9 boards), so plan it before S19-07 is planned.

**The idea.** Once S19-16 removes Observations from the Citation composer, what is left is a Citation editor: the Artifact viewer, the Citation's fields and its metadata board. It is opened only from a graph and edits a Citation of that graph. So it stops being its own workspace place, with its own history entries and identity, and becomes a section of the Evidence graph's page that opens over or beside the canvas. The graph model owns the shown Artifact and the selected Citation. The editor reads them directly, so nothing has to be shared between two views or kept in step through the location.

## Why

- **It already belongs to a graph.** Every composer location carries a `graphId`: the graph's Add property and Connect (`EvidenceGraphLocations`), the Sources graph form's "Open in citation composer" link (`SourceGraphFormModel.composerLocation`), and the delete-impact rows (`core/database/deleteimpact/projectors.go`). A Citation has a `graph_id` column, so it belongs to one graph. The only location without a graph is delete-impact's fallback for a Citation that no longer exists.
- **The state is the graph's.** S19-06 keeps the shown Artifact and the selected Citation per graph in `WorkspaceSession` (`graphViews`). The composer keeps its own copies in `CitationComposerModel` and writes the Artifact back through `WorkspaceNavigation.followArtifact`. Two copies can disagree, and S19-07's "Save returns with it selected" has to bridge them.
- **Identity bugs go away.** A composer place has an `identityKey`, and `WorkspaceDestinationHost` remounts it when the key changes. S19-06's review found one such remount (an Artifact switch after Add property on a Citation, fixed by keeping the Citation out of that entry's key). As a section of the graph, the editor has no identity key; the graph's identity is its graph id.

## What it would change

- **`SourceSurface.citationComposer`** goes, or stays only as a legacy decode that maps to the graph. It is also in Go: `workspacelocation.SurfaceCitationComposer`, the delete-impact projectors, and the proto comments on `source_surface` and `graph_id`.
- **`CitationComposerEntry`, `PlaceRegistry`'s composer place, its `CatalogQueryKey`s and `WorkspaceLocationLabels`' composer label.** The graph place names the editor's keys (the shown Artifact's Citations, the open Citation) as visible while the editor is open.
- **The graph's location** gains the open Citation (and maybe whether the editor is open), so a link can still open "this graph, with Citation X in the editor". Changing it rewrites the graph's entry in place; it does not push.
- **`CitationComposerModel`** shrinks to an editor model that the graph model holds, or that is created when the editor opens.
- **Spike 19's PRs.** S19-07's "composer entries for a new and an edited Citation" become "open the editor on a new or an existing Citation". S19-16 removes the remaining entries as planned. S19-17's two columns are laid out inside the graph's page, not a page of their own.

## Open questions

- **Back.** Today Back from the composer returns to the graph. If the editor is part of the graph, does Back close it (a history entry per open), or leave the graph (Done or Escape closes it)?
- **Where it opens.** A sheet, a panel beside the canvas, or a mode that replaces the canvas? The S19-D9 two columns (viewer, fields, metadata board) need most of the window's width.
- **The canvas while it is open.** Visible and usable (click a card, see its rows), dimmed, or hidden? Can the researcher switch Citation in the Citations control while editing one, and what happens to unsaved changes when they do?
- **Unsaved work.** The composer's leave guard (`unsaved-work-followups.md`) works on leaving a place. What guards closing the editor, switching Citation, or leaving the graph?
- **Relaunch.** Does the app reopen the graph with the editor open on the same Citation, or just the graph?
- **Links from elsewhere.** The delete-impact rows and the Sources graph form link to a Citation. Do they open the graph with the editor open, or the graph with the Citation selected in the control?
- **The Citation window idea.** [`citation-window.md`](citation-window.md) opens a read-only Citation in its own window. Does it reuse the editor's viewer as a section that can be popped out, or stay separate?
- **Keyboard regions.** S19-18 and S19-19 give the graph page focus regions (toolbar, Citations control, cards). The editor becomes another region of the same page, and its order in ⌃Tab needs deciding.
- **Width.** `macos-client-patterns.md` §9 sets the regular and wide widths. Does the editor fit beside the canvas at regular width, or does it cover the canvas there?
