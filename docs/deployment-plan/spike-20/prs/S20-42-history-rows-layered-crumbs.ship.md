# Ship log — S20-42 A history row reads as layered crumbs

**Plan:** [`S20-42-history-rows-layered-crumbs.md`](S20-42-history-rows-layered-crumbs.md) · **Branch:** `s20-42-history-rows-layered-crumbs` · **PR:** #1332
**State:** ready

## Round 0 — implement
Head `2bc157c8e`. lint PASS; `WorkspaceToolbarBreadcrumbTests` and `PVBreadcrumbsLayoutTests` pass. Report: T-2's "graph surface, no graph id" case dropped (`WorkspaceLocation` normalizes that shape to the Source page, so it cannot be built); the version bump rides the menu commit; `PVBreadcrumbLabel`'s glyph baseline offset (−3pt) is a guess for the manual check.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code; the layout's arithmetic runs on view widths, not stored data).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | `PVBreadcrumbsLayout.widths` returns widths past `available` when one pass settles a crumb at its target and others at their minimums | Fix now → F-1 | verified by hand: ideals [30, 200, 200, 50], minimums [0, 40, 40, 20], available 140 → pass 1 share 30 settles 30 + 40 + 40 from 90 left, `left` = −20, sum 160. Breaks the plan's own Edges invariant. D-5 gives no order within a pass; settling the floored crumbs first keeps D-5's rules and the invariant (Call made in review) |
| CON-2, UX-1 | CON, UX | minor | The row's section glyph sits on the baseline while the graph crumb's glyph sits 3pt below it; the comment says they match | Fix now → F-2 | read: only `PVBreadcrumbLabel.swift:43` sets the guide; the row's `PVGlyphView` has none under the new `.firstTextBaseline` HStack |
| MNT-1 | MNT | minor | The row's section `Text` restates `PVBreadcrumbLabel`'s `.muted` style | Fix now → F-3 | read: same font and colour at `WorkspaceToolbar.swift:394-400` and `PVBreadcrumbLabel.swift:36-45`; file this PR adds |
| CON-4 (UX outside-lens) | CON | minor | A Source page with no ref now shows the live title in the toolbar; not in the Landed note | Fix now → F-4 | read: `WorkspaceLocationLabels.swift:161-166`; D-2 implies it; record it in the Landed note and PR body |
| CON outside-lens (UX) | UX | — | Each crumb's `.help` inside a combined row may make VoiceOver read the text twice | Logged → manual check step 4 | no code path decides it; VoiceOver check |

Nits (logged): `MNT-2 · PVBreadcrumbsLayout.swift:76-77 · sizeThatFits(.unspecified) twice per subview` · `MNT-3 · PVBreadcrumbsLayout.swift:45-47 · short minimums array read as zeros` · `MNT-4 · WorkspaceLocationLabels.swift:47 · LocationCrumb's Identifiable and Equatable unused` · `MNT-5 · WorkspaceToolbarBreadcrumbTests.swift:354 · helper labels(_:names:) shadows WorkspaceLocationLabels.labels` · `MNT-6 · WorkspaceToolbarBreadcrumbTests.swift:390 · graphHistoryRowsNameTheirSource tests more than graphs` · `CON-3 · WorkspaceLocationLabels.swift:146-147 · graph-surface-no-graph-id branch unreachable`

### Fix plan 1

**F-1 — Settle the floored crumbs first in each water-fill pass** (from CON-1)
Files: `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbsLayout.swift`, `macos/ProvenenciaTests/PVBreadcrumbsLayoutTests.swift`.
Failing test first: add to `PVBreadcrumbsLayoutTests.cases` `Case(name: "short and floored in one pass", ideals: [30, 200, 200, 50], minimums: [0, 40, 40, 20], available: 140, expected: [10, 40, 40, 50])` — today the sum invariant and `expected` fail. Then add a deterministic seeded probe (a fixed-seed generator in the test, no `SystemRandomNumberGenerator`; a few thousand cases of 1–4 crumbs, spacing 0 and 8) that asserts the Edges invariants: one width per crumb, each ≥ its minimum and, when the minimums fit, sum + spacing ≤ `available` + 0.001.
Do: in the others' water-fill, each pass first settles every unsettled crumb whose minimum ≥ share at its minimum; if it settled any, recompute the share and start the next pass. Only in a pass that floored none, settle every crumb whose target ≤ share at its target. Stop when a pass settles none; the rest get the share. Do not edit D-5's text: add one line to the plan's Landed note that within a pass the floored crumbs settle first (CON-1), so the Edges invariant holds.
Check: both new tests and every existing `PVBreadcrumbsLayoutTests` case pass; scripts/lint.sh PASS.

**F-2 — One baseline offset for the row's two glyphs** (from CON-2, UX-1)
Files: `macos/App/Features/Workspace/WorkspaceToolbar.swift` (`HistoryJumpRowLabel`), `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbLabel.swift`.
Do: give the row's section `PVGlyphView` the same first-baseline guide as the crumb glyph. Name the offset once (a `static let` on `PVBreadcrumbLabel`, e.g. `glyphBaselineDrop = 3`) and use it in both places; keep the comment true.
Check: builds; scripts/lint.sh PASS. Visual: manual check step 1.

**F-3 — Draw the row's section name with `PVBreadcrumbLabel`** (from MNT-1)
Files: `macos/App/Features/Workspace/WorkspaceToolbar.swift`.
Do: replace the section `Text(verbatim:)…` with `PVBreadcrumbLabel(text: section.label)` (default `.muted`, no glyph, no separator) and `.fixedSize(horizontal: true, vertical: false)`, so it is still never cut (D-3).
Check: `grep -n "PVTypeScale.caption" macos/App/Features/Workspace/WorkspaceToolbar.swift` no longer prints the row's section line; scripts/lint.sh PASS.

**F-4 — Record the toolbar's live Source title** (from CON-4)
Files: the plan's Landed note; the PR body's deviations.
Do: one line each: on a Source page with no ref, the toolbar's crumb now reads the live title (D-2), where it read the carried one.
Check: scripts/lint.sh PASS (plan-docs).

## Round 1 — fix
Head `572b553fd`. lint PASS; `PVBreadcrumbsLayoutTests` (with the new case and the seeded probe, both red before the fix) and `WorkspaceToolbarBreadcrumbTests` pass. F-1 to F-4 done. F-2 Resolved, F-3 Resolved, F-4 Resolved (read by the orchestrator: one `glyphBaselineDrop` used by both glyphs; the section drawn by `PVBreadcrumbLabel` with `fixedSize`; the live-title line in the Landed note and PR body).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1 was a major). Scope `2bc157c8e...572b553fd`.
CON-1 Resolved: the reviewer traced the plan's case to [10, 40, 40, 50] and argued the invariant for all inputs whose minimums fit. No new findings. Outside-lens: the section crumb now carries a `.help` too, so manual check step 4's VoiceOver question covers it.

## Gate — full (step 8)
Head `572b553fd` (main had not moved). perf PASS; FAIL swift-warnings → GATE-1.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | Swift warning: main actor-isolated `glyphBaselineDrop` referenced from a Sendable closure | Fix now → F-5 | gate output |

### Fix plan 3 (gate)
**F-5 — Make `glyphBaselineDrop` nonisolated** (from GATE-1)
Files: `macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbLabel.swift`.
Failing check: `scripts/gate.sh` swift-warnings:
```
macos/App/DesignSystem/Components/Breadcrumbs/PVBreadcrumbLabel.swift:47:82: warning: main actor-isolated static property 'glyphBaselineDrop' can not be referenced from a Sendable closure
macos/App/Features/Workspace/WorkspaceToolbar.swift:391:87: warning: main actor-isolated static property 'glyphBaselineDrop' can not be referenced from a Sendable closure
```
Do: declare it `nonisolated static let glyphBaselineDrop: CGFloat = 3` (a constant, safe from any isolation). Nothing else.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVBreadcrumbsLayoutTests` builds with no warning on those lines; scripts/lint.sh PASS. The orchestrator reruns the full gate.

## Gate fix — round 3
Head `bdb39b77c`. F-5 done (`nonisolated static let`); GATE-1 Resolved (mechanical, read by the orchestrator). Full gate PASS at `bdb39b77c` (perf PASS, swift-warnings PASS); main had not moved.

## Result
Gate PASS (full) at `bdb39b77c` · open: none · follow-ups: none · to user: none · calls made in review: floored crumbs settle first within a water-fill pass (CON-1).

## Cost
Plan: 4,125 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 149k |
| 1 | CON | opus | 91k |
| 1 | MNT | opus | 78k |
| 1 | UX | opus | 68k |
| 1 | implementer (fix) | sonnet | 80k |
| 2 | CON | opus | 36k |
| 3 | implementer (gate fix) | sonnet | 63k |
| | **Total** | | **565k** |
