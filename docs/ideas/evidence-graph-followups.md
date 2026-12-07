# Evidence graph follow-ups

**Status:** idea only — not roadmapped. Paint, memory, selection, cache and chrome leftovers from the Evidence graph / GraphCanvas. A family-tree second host is separate ([`graph-canvas-second-host.md`](graph-canvas-second-host.md)); placing common card clusters is separate ([`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md)).

## Card image memory

Parked from S11-21 (2026-10-24). Pull it in if memory becomes a problem on a large Source.

Since S11-21, every Evidence graph card is a [`GraphCanvasItemView`](../../macos/App/Features/GraphCanvas/GraphCanvasItemView.swift). It paints once into an image its layer shows, and reuses that image until its pixel size or appearance changes. That is what made panning and zooming smooth: a 10 s pan went from 9,970 card paints to 2.

The cost is that every card keeps its image, including cards far off screen. Memory grows with the cards on a Source times the render scale squared.

Measured on the 110-Subject dogfood Source (`phys_footprint`, Apple M1, user driving):

| Display | 1× zoom | 1.25× zoom | Zoomed out |
| --- | --- | --- | --- |
| 1× external | 231 MB | 287 MB | — |
| Built-in Retina (2×) | about 585 MB | about 774 MB | 338 MB |

Peaks while zooming reached about 1.3 GB. On Retina that is about 5 MB per card at 1×. One card's image at 2.5× should be about 2.4 MB, but each card costs about 6.5 MB. That suggests each card's pixels may be held twice.

**Options:**

- **Check for a second copy first.** `updateLayer` stores the `CGImage` from an `NSBitmapImageRep` as `layer.contents`, and Core Animation may keep its own uploaded copy. If so, an `IOSurface` as the layer's contents, or drawing straight into a layer-owned surface, could halve memory without changing behavior.
- **Drop the images of cards far off screen.** Clear `layer.contents` and the cached image for cards outside the visible rect plus a margin, and repaint them as they come near. That bounds memory by the window, not by the Source. It costs the occasional repaint as a card scrolls into view. This keeps every card's view mounted (S11-21 refused mount-only-near-window).
- **Render zoomed-out cards at a lower scale.** The item scale is `backingScale × min(max(1, zoom), 1.25)`, so cards zoomed out to 0.25× still render at the full backing scale. Letting the scale follow the zoom below 1×, down to about 0.5×, would cut zoomed-out memory 4×.

**Open questions:** Which number is a problem — steady footprint or zoom peak? Does the second-copy theory hold?

It does not share a budget with S11-31, which caps the Go engine's loaded Evidence graphs: that is engine rows, this is app card images.

## Card shadows fall upward

S11-21 ship log; dogfood 2026-10-29. `PVPainter` passes a positive shadow offset straight to `NSShadow` in a flipped view, so card shadows cast up instead of down. Shadows should cast downward in the flipped graph canvas coordinate space.

## Card colors may shift on wide-gamut screens

S11-21 ship log; dogfood 2026-10-29. Check by eye before fixing. Cached card images are drawn in untagged device RGB (`GraphCanvasItemView`), so colors may differ from the live views on a P3 display. Cached paints should use a color space that matches the live views.

## No keyboard way to add one card to a multi-selection

Deferred from S10-57; dogfood 2026-10-17. Shift-click adds or removes one card, but keyboard and VoiceOver users have no way to do the same. Wanted: a keyboard (and VoiceOver) path that toggles the focused card in the selection the way Shift-click does. When GraphCanvas grows a shared selection type ([`graph-canvas-second-host.md`](graph-canvas-second-host.md)), put the additive key there so every host gets it.

## No reloading sign on a revisited canvas

`isRereadingGraph` is drawn only in the error callout (`EvidenceGraphView.swift`), so a revisited stale canvas shows its old cards with no sign that it is rereading. Needs a brief.

## Primary subject

Raised in Spike 15 (2026-11-09). A toggle on a Subject card marking it as the Evidence graph's principal: the person or event the graph is about. Spike 15 chose a graph-level metadata field, `item`, typed once, for the citation's "what in the record" part ([Spike 15's decisions](../deployment-plan/archive/spike-15/README.md#decisions)). A primary subject could later prefill `item` (a person's recorded name; an event's type, date and principal participant) and serve other features that need to know what a graph is about. Open: a column on `evidence_graphs` or a flag on the Subject; how a household, a marriage or a deed (two parties) is expressed; card chrome on the canvas (a brief).

## Canvas tool and sheet state are loose flags

The Evidence graph canvas keeps its tool and sheet state as loose flags; one tool enum and one sheet enum would replace them. Touch it with the next canvas tool. (A-32, S12-37)

## A Property rename leaves a visited canvas on the old label

A Property rename leaves a visited Evidence graph canvas and its citations by Artifact on the old label: `evidenceGraph` and `citationsByArtifact` rows carry `propertyLabel` and follow no vocabulary list, because following `property_vocabulary` would reload the on-screen graph on every composer custom term (S14-17). (S14-17 plan)

## A deleted graph's citation lists stay cached

`.citationsByArtifact` keys carry a graph id and an Artifact id, so they have no `ownId` and declare no `deletedWith`: a deleted graph's hidden citation lists stay until the window closes. S18-10 evicts the graph's one-id keys only. Evicting these needs `deletedWith` to name which id of a two-id key is the entity's. (S18-10 plan)

## The rows still read positions

S18-10 keeps `EvidenceGraphRows.positions` as the cells read with the content, a fallback beside the `.evidenceGraphPositions` key, because the composer awaits only the rows key (`CitationComposerContext.waitForGraph`, `CitationComposerModel.warmCatalogHandles`). So each graph reload reads positions twice. In the composer redesign: the composer awaits the positions key and the rows stop reading positions. (S18-10 plan)

## A deleted graph's camera stays

`WorkspaceSession.graphCameras` is keyed by graph id and dropped only at quit, so a deleted graph's pan and zoom stay for the window. It is view state of a few bytes per graph. (S18-10 review)

## Drop the bridge edit sheet

Raised at the S17-D2 board review (user, 2026-12-02). A bridge card's Edit opens the shared sheet with only a Description field. The user has never used a bridge's description and sees no reason for it. A bridge needs no edit button at all: its Observations are edited on the card and the card can be deleted, and that is enough. Dropping it removes the Description field for bridges, the Edit action on bridge cards, `EvidenceGraphModel.editingBridgeKind` and each bridge's edit title (`L10n.BridgeKindCopy.editTitle`). The S17-D2 board drew a richer sheet (a subtitle, a required Label defaulting to the card's phrase); that sheet is not wanted either.

## A deleted graph's notice names no graph, and leaves to the Sources list

Spike 20's S20-09Q (scoped, not landed yet) gives a deleted graph's page and its Promote page a notice and leaves to the section root, the Sources list, as every gone record does. Two things would make it better once it has landed ([2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md), M5):

- **A notice that names the graph.** The notice says an Evidence graph was deleted and not which. A page reached by Back is built new, the graph's name is read from the session and is gone with the graph, and the stored location carries the Source's label, not the graph's. Naming it needs the graph's name on the stored location.
- **Leaving to the graph's Source page.** It is where the graph was deleted from, and it lists the Source's other graphs. It needs the Source's id on the gone path (the graph's cached value is already dropped) and a second kind of leave beside `leavesForSectionRoot`.
