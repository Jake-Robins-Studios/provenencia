# Review — Spike 19 PR map

**Verdict:** Fits with changes
**Rounds:** 1. **Reviewers:** maintainability (map review)

## To user

- **The key that leaves the graph.** The graph keeps Tab for moving between cards, so another key has to leave it for the Citations control and the toolbar. The 2026-12-01 idea proposed Control-Tab, the macOS convention for leaving a view that keeps Tab (a text view). [`ideas/keyboard-regions.md`](../../ideas/keyboard-regions.md) (2026-12-05) lists Control-Tab as ruled out for a window-wide "next region" key, because it already leaves text areas. **Recommendation:** Control-Tab, for the graph only. Leaving the cards is the very case macOS gives that key to, so it agrees with the convention rather than changing it. A window-wide region key, if one is ever wanted, stays the regions idea's call (it leans to ⌃`). Binds S19-19.
- **Two PRs the review added.** S19-23 (an Observation write patches its graph, instead of reloading a 110-Subject graph on every row) is a preparatory PR ahead of the card work. S19-24Q (Citations oldest first) split from S19-06 as a quick fix. **Recommendation:** keep both.

## Writer's own calls

- The canvas kit lives in `macos/App/Features/GraphCanvas/Kit/`, and the cards' focus model is part of it.

## Round 1

### K-1 · blocker · "A save patches one card" has no mechanism behind it
Every Observation write reloads the whole graph today: the `observations` effect names the graph (`observationGraph`, `core/database/effects/registry.go`) and `.evidenceGraph` has no `CatalogQueryPatch`. Seven row PRs would each patch on their own or reload.
**Answer:** Fixed — new working rule "An Observation write patches its graph"; preparatory PR S19-23 declares one patch on `.evidenceGraph` and updates `add-workspace-place` and `docs/catalog-caches.md`; S19-08 depends on it. To user as a preparatory PR.

### K-2 · blocker · Keyboard regions duplicate an existing focus owner and ignore the regions idea
`EvidenceGraphPalette` already owns toolbar focus with `FocusState<EvidenceGraphFocus?>`; `ideas/keyboard-regions.md` plans `.focusSection()` regions window-wide and calls the canvas "one region whose stops are its own business".
**Answer:** Fixed — the working rule is now "The canvas's focus model owns the cards; the floats are SwiftUI focus sections". S19-19 links the regions idea. The Control-Tab choice is To user.

### K-3 · blocker · The canvas type-ahead picker re-solves `PVComboBox`'s rules
**Answer:** Fixed in part — S19-04 reuses the pure matching, highlight and speech rules where they fit. The user (2026-12-07) does not want the kit combo box's look or behavior to constrain the canvas picker, so its look, its key path and how its list presents are the card's; a rule it does not reuse is named in its plan.

### K-4 · blocker · S19-05 extracts only the property half
**Answer:** Fixed — S19-05 takes the bridge drafts and `connectRules` too; S19-12 first moves the depiction draft out of `CitationComposerModel+Depiction` into a model the sheet hosts. The working rule says no sheet hosts a `CitationComposerModel`.

### K-5 · major · The open row's draft must be a `PVInlineDraft`
**Answer:** Fixed — working rule "The open row's draft is a `PVInlineDraft`"; S19-08 names it.

### K-6 · major · S19-01's tool enum duplicates `EvidenceCanvasInputMode`
**Answer:** Fixed — S19-01 stores the armed tool as one enum and keeps `EvidenceCanvasInputMode` as the projection.

### K-7 · major · The Graph menu adds a second way to enable menu commands
**Answer:** Fixed — S19-22 records focused scene values in `docs/macos-client-patterns.md` as the pattern for page-scoped commands.

### K-8 · major · `WorkspaceRevisit` gains one field per feature
**Answer:** Fixed — working rule "What a place remembers on Back has one shape"; S19-06 settles it and updates `add-workspace-location` and `PVScrollMemory`; S19-17 uses it.

### K-9 · major · Spike 18 overlap: S18-36 changes the kit's invalid look
**Answer:** Moot — the user is descoping S18-36 (2026-12-07). The working rule "The canvas controls are bespoke where the card needs them" has S19-D3 draw a row's error with a mark that is not colour alone, and spoken; no dependency on Spike 18.

### K-10 · major · Docs each PR makes false are not named
**Answer:** Fixed — S19-12 names `add-depiction-value` and `docs/catalog-caches.md`; S19-03 names `GraphCanvas/README.md`'s item contract; S19-01 names the `docs/` EvidenceGraph names; S19-23 names `add-workspace-place` and `docs/catalog-caches.md`.

### K-11 · minor · S19-20 should reuse the drag-end write
**Answer:** Fixed — S19-20 names `persistPositions`, `PositionWrite`, `persistPositionOrRevert` and `bumpPositionGeneration` as the one path.

### K-12 · minor · S19-01's sheet enum should have room for the spike's sheets
**Answer:** Fixed — S19-01 says the later sheets become its cases.

### K-13 · minor · Oldest-first is a quick row
**Answer:** Fixed — S19-24Q, with a Changes line; S19-06 is Swift only.

### K-14 · minor · Canvas kit home is named two ways
**Answer:** Fixed — `macos/App/Features/GraphCanvas/Kit/`, holding the cards' focus model.

## Cost

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 180k |
