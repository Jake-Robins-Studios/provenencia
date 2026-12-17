# Review — S20-42 A history row reads as layered crumbs

**Verdict:** Fits with changes — Ready with changes; every finding Fixed, none open. Planned once the board was agreed (2026-12-17)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- How the agreed board reaches the implementer: answered 2026-12-17, the board's link and frame names on the plan's **Board** line.

## Writer's own calls
- The crumb cell is a kit piece, `PVBreadcrumbLabel`, beside `PVBreadcrumbsLayout` (M-3 option a): S20-43 is its named second caller, and the brief's inventory marks both New.
- The layout is named `PVBreadcrumbsLayout`, after the kit's word (M-9).
- The section's icon stays the row's, not a crumb's (M-4), so the toolbar gets only the graph icon in S20-43.
- A graph location with no graph id now reads "Evidence graph" in the menu, as the toolbar reads it (X-5).
- A Source page's row reads the Source's live title (M-11), so a renamed Source's row reads its new title; the toolbar's leaf still reads the ref.
- A plain leaf with no title and no ref reads `…` as the toolbar's does, not the section alone (X-9).
- The maximum crumb width is the board's 280pt, with no lasting test pinning it; the leaf is semibold, as the board draws it (today's leaf is medium).

## Round 1

### M-1 · major · The crumb builder leaves `labels(for:)`'s graph branch dead, and three tests keep a second graph-layering rule alive
**Answer:** Fixed — D-11; §4 row "Graph labels"; Deletes; T-2 absorbs the three tests; D-2 takes the plain leaf's label from the `liveLabel` rule.

### M-2 · major · `pageSectionLeaf` has a second caller, so STEP-4's check cannot pass as written
**Answer:** Fixed — §4 Tests row names `composerAndPromoteLabelsCarryTheSurface`; Deletes; STEP-4's `rg` scoped to `macos .agents .cursor docs/*.md`.

### M-3 · major · The cell the layout depends on is private to the menu, so S20-43 rebuilds it
**Answer:** Fixed — option (a): `PVBreadcrumbLabel` in the kit (D-8, Codebase fit, STEP-2), a New row in the brief's inventory, the S20-43 scope entry updated. Writer's call, logged above.

### M-4 · major · Putting the section's glyph on the crumb forces S20-43 to filter it out
**Answer:** Fixed — D-10, D-3, T-1 glyphs `[nil, nil, .network, nil]`, STEP-4.

### M-5 · major · The brief carries a paragraph from another view's brief
**Answer:** Fixed — the S20-D5 sentence is deleted from the brief.

### M-6 · minor · The brief's inventory names a different icon view than the plan uses
**Answer:** Fixed — the inventory's graph icon row is `PVGlyphView` with `PVGlyph.symbol(.network)`; a crumb row is added.

### M-7 · minor · The layout gives S20-43 no way to keep the toolbar's section crumb from being cut
**Answer:** Fixed — D-3: the layout's header states the root-outside convention; S20-43's scope entry says so.

### M-8 · minor · The skill does not say where a new place's crumbs go
**Answer:** Fixed — STEP-5 adds the line to `add-workspace-location`.

### M-9 · nit · Two names for one concept
**Answer:** Fixed — `PVBreadcrumbsLayout`.

### X-1 · blocker · STEP-4's "prints nothing" check cannot pass
**Answer:** Fixed — as M-2.

### X-2 · major · The new component has no DesignSystem README row
**Answer:** Fixed — STEP-2 extends the README's Breadcrumbs row.

### X-3 · major · `widths` leaves cases to guess
**Answer:** Fixed — D-4 gives the signature and n−1 gaps; D-5 gives the clamp order; T-3 adds Exact, One, None, Last reduced, Minimum holds and Floor with numbers, and names the max for every row.

### X-4 · minor · Choices the plan does not make
**Answer:** Fixed — D-4 (init, spacing `PVSpacing.space3`), D-8 (cell spacing), D-3 (`crumbs.dropFirst()`), D-10 (no crumb glyph to unwrap), STEP-1 (`isDeep` and the section-alone branch move), D-6 and a Risks row (the width-at-0 measure, `min(ideal, measured)`). The `.combine` accessibility stays D-9: `PVContextMenuItem` sets only an identifier, no label.

### X-5 · minor · A behaviour change contradicts "What stays"
**Answer:** Fixed — T-2 covers a graph location with no graph id; Edges cites it.

### X-6 · minor · Current state details
**Answer:** Fixed — the line numbers and the second `pageSectionLeaf` call are in §4; the brief's stray sentence went with M-5. Open questions stays None: the board is a gate (status Blocked), not a question.

## Round 2

### X-7 · blocker · STEP-1 breaks its own check by removing the graph branch before its tests are replaced
**Answer:** Fixed — D-11's branch removal moved to STEP-4, with the deletes and T-2.

### X-8 · major · The layout's behaviour for an unspecified, infinite or zero proposed width is half stated
**Answer:** Fixed — D-6: nil or infinite lays out the targets uncut; a finite width, 0 included, is `available`.

### X-9 · minor · A crumb with no label has no stated fallback
**Answer:** Fixed — D-2 ends in `"…"`; T-1 case; Edges Neighbors.

### X-10 · nit · check-plan-docs warns on the brief's New rows
**Answer:** Logged — the checker warns on every New row; both Notes cells name S20-43 as the second caller.

### M-10 · blocker · D-8 colours the graph icon muted against the brief
**Answer:** Fixed — D-8: the glyph takes its style's text colour; only the separator is fixed.

### M-11 · blocker · D-2 writes `liveLabel(live: nil, …)` against Batch 5's live-name rule
**Answer:** Fixed — D-2 reads the live Source title through `sourceTitle(sourceID:carried:names:)`; T-1 and AC-1.6 updated. It follows the Batch 5 rule, so no rule is bent; logged as a writer's call.

Also fixed from round 2's notes: the section's name comes from the first crumb only, and `rootLabel` goes (D-3, STEP-4, Deletes).

## Cost
Plan: 3,589 words at round 1, 4,018 after the answers (12% growth; under the 4,500 budget, trimmed once).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 160k |
| 1 | executability | sonnet | 127k |
| 2 | maintainability | opus | 148k |
| 2 | executability | sonnet | 104k |

Steps renumbered after the board was agreed: the old STEP-3 (set the board's number) went, so the step numbers in the answers above read as the plan now has them.
