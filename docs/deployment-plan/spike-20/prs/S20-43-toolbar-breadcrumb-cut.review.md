# Review — S20-43 The toolbar's breadcrumb cuts each crumb on its own

**Verdict:** Fits — Ready with changes (all fixed; board agreed 2026-12-19, plan Planned)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet). Plan and brief reviewed together.

## To user
- Board S20-D9 agreed (user, 2026-12-19). Answered: the board's Wide frame lets a toolbar crumb grow to 640pt, against Batch 22's cap rule → accepted; the rule gains the exception in the map, the plan's **Rules this plan bends** names it (D-9). The board draws the names at 14pt (`bodySmall`), a step above today's 13pt caption → accepted as drawn (D-1's `.link` and new `.current` styles).

## Writer's own calls
- `PVBreadcrumbLabel.Style` gains `.ref` and `.link(action:)`, the closure in the case (D-1); the link's button wraps the glyph and text, not the `›` (D-2).
- `PVBreadcrumbItem` carries a `style` and a `glyph`, with `action` computed from the `.link` case; its unused `Equatable` goes (D-3).
- `PVBreadcrumbs` becomes the one trail view, and the Back menu row draws its trail through it, unchanged on screen (D-4, D-5).
- The toolbar's last crumb is `.muted` (or `.ref`), not the menu's bold `.leaf`; the toolbar keeps the layout's default 280pt maximum.
- `.lineLimit(1)` on the toolbar's trail goes (D-7).

## Round 1

### M-1 · blocker · `PVBreadcrumbs` becomes a second copy of the row's trail
The plan copied `HistoryJumpRowLabel`'s root-outside layout into `PVBreadcrumbs`, leaving two trails to keep in step.
**Answer:** Fixed — D-4 makes `PVBreadcrumbs` the one trail view; D-5 and STEP-3 move the menu row onto it, look unchanged; manual check 7 and a Stop condition guard the row; the brief's inventory row says its trail is drawn by the breadcrumb.

### M-2 · major · Let the item carry its style instead of `isRef` beside `action`
**Answer:** Fixed — D-3: `style` (with `.link(action:)`) and `glyph`, `action` computed; D-6 picks the style in `breadcrumbItems`; T-1 matches on the style.

### M-3 · major · Doc comments in the kit files would go stale
**Answer:** Fixed — D-1 (the label's header names the four styles), D-4 (`PVBreadcrumbs` and `PVBreadcrumbItem` headers).

### M-4 · minor · `.leaf` names a role the toolbar does not use
**Answer:** Declined — the rename touches only the menu's files for no behaviour; D-1's header line says `.leaf` is a menu row's last crumb.

### M-5 · minor · D-3 extends a hand-written `==` nothing reads
**Answer:** Fixed — D-3 drops `Equatable` and `==`; Deletes lists them.

### M-6 · minor · Facts written twice
**Answer:** Fixed — §4's precedent points at D-4; the Codebase fit row points at D-3; the cursor Out row points at D-2.

### X-1 · blocker · Status Blocked while the Board line cites frames
**Answer:** Declined — the board is not agreed; the Board line now says the frames are the brief's and not agreed. Blocked is the status `plan-pr` step 3 sets.

### X-2 · major · Checks that need the app or the preview
**Answer:** Fixed — STEP-1 and STEP-3 say to report a throwaway capture or "not run" with the reason. The implementer runs on macOS.

### X-3 · major · The version bump has no step
**Answer:** Fixed — STEP-4 names the files and the next patch (0.99.6 at the planning base).

### X-4 · major · Docs lines need choices
**Answer:** Fixed — STEP-4 gives full paths, where the paragraph goes and that `#N` comes from the draft PR.

### X-5 · minor · T-1 fixtures not named
**Answer:** Fixed — T-1 names the suite's `names` fixture and the tests whose locations it reuses.

### X-6 · minor · Small unstated choices
**Answer:** Fixed — no items draws nothing (D-4); the stale headers are D-1 and D-4; the baseline is checked in STEP-1's preview.

## Round 2

No new blockers; every round-1 answer checked against the code.

### M-7 · major · Two comments the change makes untrue
`PVBreadcrumbsLayout`'s header names both views as callers and tells each to drop its root; `HistoryJumpRowLabel`'s comment names the layout.
**Answer:** Fixed — both in Deletes.

### X-7 · minor · The `Button`'s minimum is checked in the preview only
**Answer:** Logged — STEP-1's capture and manual check 1 cover it; D-8 forbids a look test.

### X-8 · nit · The label's `.leaf` doc line
**Answer:** Logged — D-1 rewrites it.

## After the board

The agreed board changed the plan without a third review round (the loop's cap): D-1 (14pt link and `.current` styles), D-9 (640pt at Wide from `PVWidthClass(paneWidth: contentWidth)`, since the toolbar sits above `pvMeasuresWidthClass()`), AC-1.2, TB rows, manual check 3, the Width class edge. The stop condition on a board mismatch went, the board being agreed.

## Cost
Plan: 3,137 words at round 1, 3,537 at the round-2 verdict, 3,807 after the board (the Wide cap and the 14pt style).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 154k |
| 1 | executability | sonnet | 107k |
| 2 | maintainability | opus | — |
| 2 | executability | sonnet | 85k |
