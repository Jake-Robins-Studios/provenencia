# Review — S19-02 A card's layout apart from its paint

**Verdict:** Fits with changes — Ready with changes; every finding fixed in round 1
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- No fallback geometry: a card with no recorded layout gets no hit target or edge until `pushItems` records it, which happens in the same push (D-7). The opening scroll centres on the painted card, a few points from today's estimate.
- Header edit and delete hits move into the header layout; `EvidenceCardHeaderActionHits` goes (D-2).
- Part layouts are part-local and stacked, with `restacked(rows:)` for S19-08 (D-1).
- The pixel-for-pixel check is an uncommitted one-off capture (D-10), per the standing preference against lasting tests for fixed output.
- Bridge cards keep painting extra rows with default name orders; logged to `ideas/evidence-graph-followups.md` instead of fixed here, since fixing it changes pixels.
- Patch version bump, as S19-01.

## Round 1

### M-1 · blocker · The no-layout fallback lays out from inputs that differ from the painted card
Fallback used default name orders and re-measured per edge redraw; the subject/bridge dispatch was written three times.
**Answer:** Fixed — D-6 adds `EvidenceCardShape(card:)` as the one entry point and `EvidenceGraphModel.canvasCard` as the one card builder; D-7 removes the fallback (callers skip a card with no recorded layout); Scale rewritten.

### M-2 · blocker · Header icon rects in two places
**Answer:** Fixed — `EvidenceCardHeaderLayout` owns icon and 28pt hit rects; `hitMap` records `edit` and `delete`; `EvidenceCardHeaderActionHits` and `headerActionHitHeight` in Deletes.

### M-3 · blocker · Parts placed by one running y, so a row cannot be laid out alone
**Answer:** Fixed — D-1: part-local part layouts with `height`, `EvidenceCardPlaced<Part>`, `restacked(rows:)`; AC-2.5, T-5.

### M-4 · major · Shared stack metrics split across kinds
**Answer:** Fixed — D-8: hairline and row minimum on the row layout, Add heights on the Add layout; bridge reads no subject type.

### M-5 · major · Fourth and fifth copy of test builders
**Answer:** Fixed — builders move to `EvidenceGraphFixtures.swift` in STEP-1; touched suites use them.

### M-6 · minor · Micro-caps font copied
**Answer:** Fixed — D-9, `PVMicroCaps.nsFont`.

### M-7 · minor · Footer not a part layout
**Answer:** Fixed — `EvidenceCardFooterLayout`.

### M-8 · minor · "Layout" means two things
**Answer:** Declined rename (27 references for a name); the doc comment says it is the hit map (STEP-8, Out row).

### M-9 · minor · Dead code and stale comments
**Answer:** Fixed — `regionIDs(withPrefix:)` in Deletes; doc comments listed in STEP-8.

### M-10 · minor · Written once
**Answer:** Fixed — metric lists live in the sketch and Deletes only; D-8 states the rule.

### X-1 · blocker · Bridge uncited Add height name does not exist
**Answer:** Fixed — `EvidenceCardAddRowLayout` quiet height 26 serves both kinds (D-8).

### X-2 · blocker · `completed.md` path ambiguous
**Answer:** Fixed — full paths in STEP-8 and the DoD.

### X-3 · blocker · Header-hit metrics home; bridge fallback's summary input
**Answer:** Fixed — by M-2 and M-1: header hits from the layout; no fallback, summary from `card.text.summary`.

### X-4 · major · STEP-1 fixtures leave choices
**Answer:** Fixed — builders shared first; each state names its `State` field; negated, likeness and bracket fixtures named; appearance set before rendering, light and dark must differ.

### X-5 · major · New files and the Xcode project
**Answer:** Fixed — the project uses synchronized folders (`PBXFileSystemSynchronizedRootGroup`); Steps say no project edit.

### X-6 · major · STEP-6 grep misses `promotedFooterParts`
**Answer:** Fixed — added with the other deleted names.

### X-7 · major · Steps would not compile in order
**Answer:** Fixed — rule at the head of §7: a step that moves a name updates every reader, tests included.

### X-8 · minor · Remaining choices
**Answer:** Fixed — font members, paint hook names, header and Add fields, AC-2.3 height, T-3/T-1 fixture named.

### X-9 · minor · Kept helpers unnamed
**Answer:** Fixed — §4 "Kept paint helpers" row; D-4 allows fixed insets.

## Cost
Plan: 4,191 words at round 1; see check-plan-docs at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 176k |
| 1 | executability | sonnet | 92k |
