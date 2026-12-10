# Review — Spike 19 PR map

**Verdict:** Fits with changes
**Rounds:** 1. **Reviewers:** maintainability (map review)

## To user

- **The key that leaves the graph.** Answered 2026-12-07: the user took [keyboard regions](keyboard-regions.md) into the spike (S19-25 to S19-27). ⌃` moves between the window's regions everywhere; ⌃Tab leaves the graph's cards for the page's next section.
- **Two PRs the review added.** S19-23 and S19-24Q. Answered 2026-12-07: kept.

## Writer's own calls

- The canvas kit lives in `macos/App/Features/GraphCanvas/Kit/`, and the cards' focus model is part of it.

## Round 1

### K-1 · blocker · "A save patches one card" has no mechanism behind it
Every Observation write reloads the whole graph today: the `observations` effect names the graph (`observationGraph`, `core/database/effects/registry.go`) and `.evidenceGraph` has no `CatalogQueryPatch`. Seven row PRs would each patch on their own or reload.
**Answer:** Fixed — new working rule "An Observation write patches its graph"; preparatory PR S19-23 declares one patch on `.evidenceGraph` and updates `add-workspace-place` and `docs/catalog-caches.md`; S19-08 depends on it. To user as a preparatory PR.

### K-2 · blocker · Keyboard regions duplicate an existing focus owner and ignore the regions idea
`EvidenceGraphPalette` already owns toolbar focus with `FocusState<EvidenceGraphFocus?>`; the keyboard regions idea plans `.focusSection()` regions window-wide and calls the canvas "one region whose stops are its own business".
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

---

# Map review — the composer as a page of the graph (2026-12-10)

**Verdict:** Reshape, answered below. **Reviewers:** maintainability (map review), one round.

## To user

- **A preparatory PR the review added.** S19-30: the composer joins the window's one leave check before it becomes a page of the graph (K-4).

## Round 1

### K-1 · blocker · Keep `SourceSurface.citationComposer` as the page value
**Answer:** Fixed. The surface says which page of the graph's place shows; the existing `citationId` and `artifactId` carry the rest. The composer's registry Spec and entry type go; Go, proto and the FFI keep the value. Rule "The composer is a page of the Evidence graph" rewritten; S19-28 is Swift only.

### K-2 · blocker · The Subject in the graph's identity and graph locations built from scratch still remount
**Answer:** Fixed. The graph's identity is `sourceId#graphId`; the opening Subject is an intent the mounted graph applies. Two transforms on `WorkspaceLocation` build the composer's and the cards' locations. `add-workspace-place` gains "a place with pages". Rule "Opening, switching or closing the composer never remounts the graph".

### K-3 · major · S19-28 is too big
**Answer:** Fixed. Split into S19-30 (leave check, preparatory), S19-28 (the page) and S19-31Q (the graph form's link). With K-1 the Citation links need no change.

### K-4 · major · Switching Citation cannot go through the leave check as written; the bridge's removal had three owners
**Answer:** Fixed. S19-30 adds a held in-place move beside the unguarded `replaceCurrent`, makes the composer an asked entry and removes its own guard; S19-17 no longer owns it.

### K-5 · major · Dead location fields
**Answer:** Fixed. S19-16 removes `observationId` and the connect fields across Swift, Go, proto (numbers reserved), the FFI mapping, `GoStore`, `FakeStore` and the `PVDeleteImpact` preview; S19-28 removes `composerEntry` with the entry type.

### K-6 · major · One selected Citation needs one writer
**Answer:** Fixed. While the composer shows the location is the truth; one hook applies each committed composer location to `graphViews`; Save of a new Citation rewrites the entry to it, then pushes the graph through `goAfterSave`.

### K-7 · major · Auto Transcribe's names, failure path and cancellation
**Answer:** Fixed in the rule and S19-29: one asked entry, one constant for the limit and the wait, cancellation in the `OCREngine` adapter, the patterns doc and skill updated. Renaming `.saving` or rewording its docs is S19-29's plan's call.

### K-8 · minor · S19-07 needs one temporary entry
**Answer:** Fixed: only `newCitation`; Edit uses the Citation link's location.

### K-9 · minor · Reuse the graph-on-a-Subject builders
**Answer:** Fixed in S19-16 and the links rule.

### K-10 · minor · Page-scoped modifiers on the cards page
**Answer:** Fixed in the remount and keyboard rules; S20-09Q named in both maps.

### K-11 · minor · Code naming the composer that no PR lists
**Answer:** Fixed in S19-16's and S19-28's Context; the `L10n.CitationComposer` namespace logged in [`ideas/citation-composer-followups.md`](../../ideas/citation-composer-followups.md).
