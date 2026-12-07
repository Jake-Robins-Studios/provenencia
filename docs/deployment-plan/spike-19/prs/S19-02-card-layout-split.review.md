# Review — S19-02 A card's layout apart from its paint

**Verdict:** Fits with changes — Ready with changes; every round-1 and round-2 finding fixed
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- No fallback geometry: a card with no recorded layout gets no hit target or edge until `pushItems` records it, which happens in the same push (D-7). The opening scroll centres on the painted card, a few points from today's estimate.
- Header edit and delete hits move into the header layout; `EvidenceCardHeaderActionHits` goes (D-2).
- Part layouts are part-local and stacked through one private `stack` step per kind, with `restacked(rows:add:)` for S19-08, S19-10 and S19-15 (D-1).
- Old metrics stay beside the new ones until STEP-6 deletes them with the fallback, so each step builds.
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

## Round 2

Round 2 maintainability (Fits with changes) confirmed every round-1 answer; executability (Not ready) raised gaps left by the new text.

### M-11 · blocker · `restacked(rows:)` gave S19-08 no slot and was a second stacking path
**Answer:** Fixed — D-1: one private `stack` step per kind called by `init` and `restacked(rows:add:)`; Next adds says S19-08 grows the Add row; AC-2.5 and T-5 check identity on unchanged parts.

### M-12 · blocker · T-2 "centred on the icons" contradicted today's header hits
**Answer:** Fixed — T-2 and the sketch state today's rule: 28 wide centred on the icon's midX, top at the header's minY, 28 high.

### X-10 · blocker · `canvasCard` had no signature
**Answer:** Fixed — full signature and body in Codebase fit; D-6 names what each caller passes.

### X-11 · blocker · STEP-5 moved metrics the fallback still read; new names missing
**Answer:** Fixed — metric-homes table in §6; old metrics stay until STEP-6; STEP-5 leaves the card enums untouched.

### X-12 · major · Builder signatures
**Answer:** Fixed — signatures in Codebase fit.

### X-13 · major · The capture's env var would not reach the test host
**Answer:** Fixed — `TEST_RUNNER_S1902_PHASE`; output under the host's temporary directory, path printed.

### X-14 · major · Skip shape and extraction left open
**Answer:** Fixed — STEP-6 names `primaryFrame`/`bridgeFrame` statics returning `CGRect?`, `EvidenceGraphDocumentBody.hitTargets(...)`, and the rubber band's early return; T-8 tests them.

### X-15 · major · No-layout test calls not named
**Answer:** Fixed — STEP-6: every such call passes `restingHitMap(…)`; §4 names `EvidenceGraphModelTests` near line 2476.

### X-16 · minor · Stack origins and fills
**Answer:** Fixed — §6 states part origins and where `stackFill` ends per kind.

### X-17 · minor · Nothing pins D-5's filter
**Answer:** Fixed — §8 names `bridgeOmitsCitationEditWhenCannotCite`.

## Cost
Plan: 4,191 words at round 1, 4,652 at the verdict (11% growth after trimming; the round-2 additions are signatures and a metric table the implementer needs).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 176k |
| 1 | executability | sonnet | 92k |
| 2 | maintainability | opus | 157k |
| 2 | executability | sonnet | 136k |
