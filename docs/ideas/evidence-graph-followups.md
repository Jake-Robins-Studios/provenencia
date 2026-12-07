# Evidence graph follow-ups

**Status:** idea only — not roadmapped. Spike 19 took the paint fixes, the tool and sheet enums, the rows' positions and the bridge edit sheet ([map](../deployment-plan/spike-19/deployment-plan.md#where-the-notes-went)). Memory, selection and cache leftovers from the Evidence graph / GraphCanvas. A family-tree second host is separate ([`graph-canvas-second-host.md`](graph-canvas-second-host.md)); placing common card clusters is separate ([`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md)).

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

## No keyboard way to add one card to a multi-selection

Deferred from S10-57; dogfood 2026-10-17. Shift-click adds or removes one card, but keyboard and VoiceOver users have no way to do the same. Wanted: a keyboard (and VoiceOver) path that toggles the focused card in the selection the way Shift-click does. When GraphCanvas grows a shared selection type ([`graph-canvas-second-host.md`](graph-canvas-second-host.md)), put the additive key there so every host gets it.

## No loading sign on a canvas's first open or revisit

`isRereadingGraph` is drawn only in the error callout (`EvidenceGraphCanvasNotices.swift`), so a revisited stale canvas shows its old cards with no sign that it is rereading. A drop before the positions load snaps back the same way: on a canvas's first open the cards draw from the rows' cells, and a card dropped before the `.evidenceGraphPositions` key's first read lands returns to where it was with no loading sign (S18-10 review). Needs a brief, for both cases.

## Primary subject

Raised in Spike 15 (2026-11-09). A toggle on a Subject card marking it as the Evidence graph's principal: the person or event the graph is about. Spike 15 chose a graph-level metadata field, `item`, typed once, for the citation's "what in the record" part ([Spike 15's decisions](../deployment-plan/archive/spike-15/README.md#decisions)). A primary subject could later prefill `item` (a person's recorded name; an event's type, date and principal participant) and serve other features that need to know what a graph is about. Open: a column on `evidence_graphs` or a flag on the Subject; how a household, a marriage or a deed (two parties) is expressed; card chrome on the canvas (a brief).

## A Property rename leaves a visited canvas on the old label

A Property rename leaves a visited Evidence graph canvas and its citations by Artifact on the old label: `evidenceGraph` and `citationsByArtifact` rows carry `propertyLabel` and follow no vocabulary list, because following `property_vocabulary` would reload the on-screen graph on every composer custom term (S14-17). (S14-17 plan)

## A deleted graph's notice names no graph, and leaves to the Sources list

Spike 20's S20-09Q (scoped, not landed yet) gives a deleted graph's page and its Promote page a notice and leaves to the section root, the Sources list, as every gone record does. Two things would make it better once it has landed ([2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md), M5):

- **A notice that names the graph.** The notice says an Evidence graph was deleted and not which. A page reached by Back is built new, the graph's name is read from the session and is gone with the graph, and the stored location carries the Source's label, not the graph's. Naming it needs the graph's name on the stored location.
- **Leaving to the graph's Source page.** It is where the graph was deleted from, and it lists the Source's other graphs. It needs the Source's id on the gone path (the graph's cached value is already dropped) and a second kind of leave beside `leavesForSectionRoot`.

## Bridge cards paint their extra rows with default name orders

Found in S19-02. `EvidenceGraphModel.canvasCard` passes the session's name format to a Subject card's rows but none to a bridge card's, so a bridge's extra property rows format name values with the default orders, not the researcher's profile. This is how `cards` has always built them, and S19-02 kept it so no card changed. Open: whether a bridge's rows should follow the profile as a Subject's do, and if so, where the bridge's summary sentence (built from the snapshot, with its own orders) should read it from.
