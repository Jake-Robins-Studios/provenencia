# Review — S15-40 Source page rows mark a missing citation field

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet). Reviewed the plan and its brief S15-D21 together.

## To user
- None. The board was agreed on 2026-11-29 (X-1).

## Writer's own calls
- One mark per row naming every flagged field, not one per field.
- The mark is the kit `PVButton` (ghost, sm, alert-circle icon in the danger colour), not the boards' `PVStatusDot`: the list has no legend.
- One line, truncated, with the whole text on hover and in the spoken label (the kit button has a fixed height).
- The column's `onMore` is renamed `onOpenDetails`.
- The map's Check rewritten: URL is used on a census, never needed, so the old Check could not come true.

## Round 1

### M-1 · blocker · The visible name list should go through `L10n.list`, not a widened `spokenJoin`
**Answer:** Fixed — D-6 joins with `L10n.list(…, locale: L10n.formattingLocale)` (`add-localized-string`); the `spokenJoin` comment change is gone; T-2 asserts against `L10n.list`; the brief's MM-2, § 2.1 and D21-4 read "joined as the language lists names" ("Jurisdiction, Election, and Repository").

### M-2 · minor · Keep the filter beside `citationMark`, not as `missing` on a view
**Answer:** Fixed — D-2 and Codebase fit: `[CatalogMetadataEntry].flaggedForCitation` in `GenealogyStore.swift`; T-1 moves to `MetadataRequirementMappingTests`; the Sources-list sentence left **Next adds**.

### M-3 · minor · **Next adds** should name S15-42
**Answer:** Fixed — **Next adds** names S15-42's extraction if S15-D23 draws the same button.

### M-4 · minor · Scale counts Artifacts but not graph rows
**Answer:** Fixed — § 6 Scale: 60 Artifacts and 60 graphs, about 3,600 checks.

### M-5 · nit · The user's answer written five times
**Answer:** Fixed — kept in D-1; the Out row, the risk row and **Rules this plan bends** point to it.

### X-1 · blocker · Board not drawn
**Answer:** Answered — the user agreed the board on 2026-11-29; see Board refresh.

### X-2 · major · Who joins the names, and nil
**Answer:** Fixed — D-6 computes `names` once in `body`; `L10n.list` returns a String, so there is no nil.

### X-3 · major · `content` restructure
**Answer:** Fixed — D-7 names `content(shown:more:flagged:)`, its order and where the contain element and identifier sit.

### X-4 · major · Modifiers on `PVButton`
**Answer:** Fixed — D-4 lists the order; STEP-3 says truncation is checked by manual check 4 only.

### X-5 · major · ACs no test reaches
**Answer:** Fixed — § 8 maps AC-1.2, AC-1.4, AC-1.5, AC-2.1 and AC-2.2 to manual checks and the existing `inherited_values` and opener tests; T-3 covers D-7.

### X-6 · major · Real data not reproducible
**Answer:** Fixed — Edges names the temporary test (helpers and calls) as planning evidence, not a step.

### X-7 · minor · `spokenJoin` comment text
**Answer:** Fixed by M-1 — no comment changes.

### X-8 · minor · Label and identifier wiring
**Answer:** Fixed — D-4's modifier order puts them on the one `PVButton`; STEP-3 names `ref`.

### X-9 · minor · STEP-4 sweeps
**Answer:** Fixed — STEP-4 lists the `git mv`, each link, the README row and an `rg` check.

### X-10 · minor · Temptations
**Answer:** Fixed — Out gains "A UI test of the mark; a different mark for Possibly required".

### X-11 · major · D21-4 may not truncate
**Answer:** Fixed — D21-4 adds a four-field row when three fit; AC-1.6 and manual check 4 narrow the window.

### X-12 · major · D21-5's sheet
**Answer:** Fixed — copy S15-D20's `d20-6` unchanged.

### X-13 · minor · States
**Answer:** Fixed — the kit Button's own hover and pressed; one look for Required and Possibly required.

### X-14 · minor · Regular-only frames
**Answer:** Fixed — the brief says so under the frames table.

**Current state.** The executability reviewer confirmed every § 4 row at `0325db6`; the Rows row now names the optional and its unwrapping caller.

## Board refresh (2026-11-29)

The agreed board moved the mark from the copy-details column to the foot of each row's text column, and gave the graph row the hint "Opens its metadata" (plan stop condition on the mark's place). The writer refreshed the plan from it:
- D-2: one Source page view, `SourcePageMissingMark`, that both rows place; `MetadataDetailsColumn` is unchanged, so the `onMore` rename, the `content` restructure and T-3 are gone.
- D-3: each row passes its own opener and hint; § 6 Strings gains `metadataMissingForCitationGraphHint`.
- D-7: where each row places it; the graph row's combined VoiceOver `VStack` is wrapped so the mark stays its own element.
- Brief: Board line, MM-1, MM-5 – MM-7, MM-W1, the Wide table, frames and inventory now match the board.
- The executability findings X-3 (the column's `content`) and X-8 (the column's identifier) are moot after the move; their answers now apply to `SourcePageMissingMark` (D-4's modifier order, its own identifier).

No second review round: the refresh changes where one view is placed, not its rule or data; every other finding stands as answered.

## Cost
Plan: 3,993 words at round 1, about 4,400 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 84k |
| 1 | executability | sonnet | 71k |
