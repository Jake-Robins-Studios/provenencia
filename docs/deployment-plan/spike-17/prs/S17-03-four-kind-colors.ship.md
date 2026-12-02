# Ship log — S17-03 Four kind colors

**Plan:** [`S17-03-four-kind-colors.md`](S17-03-four-kind-colors.md) · **Branch:** `s17-03-four-kind-colors` · **PR:** #1098
**State:** ready

## Round 0 — implement
Head `745c2e351`. Gate PASS (orchestrator run). Report deviations: version bump 0.63.12 → 0.63.13 (main had moved past 0.63.9); STEP-3 docs and bump ride the "Record S17-03 as landed" commit; each kind's `…Chip` is the board's shared `subjectChip`. Not done: AC-1.4 and §10 manual check (user); board KC-7 tables not compared (claude-design MCP 403; token values match `tokens.json` exactly).

## Round 1 — review
Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code; the diff is color token values only).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | Board KC-7 tables not compared; AC-1.1 hex-by-token list missing from the PR body | Fix now → orchestrator (PR body, step 8) | Verified. Orchestrator read the board's kc-2 and kc-3 tables from the Evidence graph canvas (`project/Kind colors.dc.html`, VTZV29…): all 192 ΔE00 values and 24 contrast ratios equal STEP-2's. Board `colors.css` `subject-*` (21 tokens incl. `subject-chip`) vs `PVColor.swift`: 0 differ. Both tables go in the PR body |
| CON-5 (CON outside-lens → UX) | UX | major | Unpromoted footer's "Promote" label and icon in `textSecondary` on the new band drop below 4.5:1 | Fix now → F-1 | Verified: `EvidenceCardView.paintFooter` fills `style.band` for every footer and draws Promote in `PVColor.textSecondary`. Light ratios: person 4.31 (was 4.62 on old band), organization 3.03 once S17-04 draws it; event 4.91, place 5.55. Board draws it in `text-muted` on tint (3.03 person), so the board does not settle it. Kind ink is ≥ 4.5:1 on band and chip by KC-3 (kc-3 table). Small, agreed (plain correctness, AA), reversible; no AC or Decision covers this label's color → Calls made in review |
| CON-2 / UX outside-lens | CON | minor | `PVKindColors.band` doc comment says the dark band is the chip | Fix now → F-2 | Verified `PVColor.swift:203`; no dark band equals `subjectChip` dark |
| MNT-1 / CON-3 | MNT | minor | `#432038` and `#5D2D10` are `plum900` and `copper900` written as literals | Fix now → F-3 | Verified against `PVPalette`. Board CSS writes literals; D-2 allows either; naming the step is clearer. Older `surfaceInset` dark `#2C2721` = `paper800` rides along (small, same file) |
| MNT-3 | MNT | nit | Archived brief's Review link text still reads `../prs/…` | Fix now → F-4 | Stale text in a file this PR changes |

Nits (logged): `MNT-2 · PVColor.swift · "Footer band of a promoted card" comment repeated per kind; say it once in the MARK block` · `CON-4 · PR body · Manual check should say it is pending for the user (orchestrator, step 8)`

### Fix plan 1

**F-1 — Draw the unpromoted footer's Promote icon and label in the kind's ink** (from CON-5)
Files: `macos/App/Features/**/EvidenceCardView.swift` (`EvidenceSubjectCard.paintFooter`, the `else` branch). Skill: `add-ui-component` (kit roles only).
Failing test first: only if an existing painter-recording test reaches the footer's colors; otherwise none (a color role, checked by the manual check).
Do: replace `PVColor.textSecondary` with `style.ink` for both the `PVSymbol.promote` symbol and the Promote text. Nothing else changes (hover fill, accent bar, layout, copy).
Check: scripts/check-pr.sh PASS.

**F-2 — Fix the `PVKindColors.band` doc comment** (from CON-2)
Files: `macos/App/DesignSystem/Tokens/PVColor.swift:203`.
Do: say the band is the kind's footer band (S17-D1): a mid-tone of its pigment, deeper than the wash; drop "the chip in dark".
Check: `rg "chip in dark" macos/App` prints nothing.

**F-3 — Name the ramp steps the hex literals copy** (from MNT-1, CON-3)
Files: `macos/App/DesignSystem/Tokens/PVColor.swift`.
Do: `subjectOrganizationInk` light → `PVPalette.plum900`; `subjectEventTint` dark → `PVPalette.copper900`; `surfaceInset` dark → `PVPalette.paper800`. No value changes.
Check: `grep -nE 'hex\("#(432038|5D2D10|2C2721)"\)' macos/App/DesignSystem/Tokens/PVColor.swift` prints only the three `static let plum900/copper900/paper800 = hex(…)` lines.

**F-4 — Fix the archived brief's Review link text** (from MNT-3)
Files: `docs/deployment-plan/spike-17/design/archive/S17-D1-four-kind-colors.md:8`.
Do: make the link text match its `../../prs/…` target.
Check: `python3 scripts/check-plan-docs.py` on the brief: no new warning.

## Round 1 — fix
Head `89ac98723`. Gate PASS (orchestrator run). F-1 to F-4 done, one commit each; F-1 has no test (no painter-recording test reaches footer colors). Orchestrator read the fix commits: CON-2 **Resolved** (comment reworded, `rg "chip in dark"` empty), MNT-1/CON-3 **Resolved** (three steps named, values unchanged), MNT-3 **Resolved**. CON-1 is PR-body work for step 8, so CON gets no round 2.

## Round 2 — review
Reviewers: UX (CON-5 major). Scope `745c2e351...89ac98723`.

CON-5 **Resolved** (kind ink on band ≥ 4.62:1 light, ≥ 5.19:1 dark; on hover chip ≥ 6.18:1). No findings.

## Result
Merged `origin/main` (S18-39 plan docs only); gate PASS. Open: none · follow-ups: none · to user: none. Calls made in review: CON-5 (Promote label and icon in kind ink). Plan Landed note updated for CON-5 and the board-table comparison.

## Cost
Plan: 2,411 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 147k |
| 1 | CON | opus | 68k |
| 1 | MNT | opus | 48k |
| 1 | UX | opus | 46k |
| 1 | implementer (fix) | sonnet | 71k |
| 2 | UX | opus | 30k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **410k** |

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-02). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | No visible divider between a cited card's last property and Add property; the board draws one | Fixed in `776f46599`: the line fill now runs to the footer (kind cards) and to Add property (bridge cards). Tests `hairlinesSeparateRowsAddAndFooter` and `bridgeHairlineSeparatesRowsAndAdd` were red before the fix. Cause: `EvidenceCardView` fills `style.line` behind the property rows only (`first.minY - 1` to `last.maxY`), so the 1pt gap after the last row and after Add property shows the shell's `style.tint`, the same as the rows. The board stacks rows, Add property and footer in one column on `--subject-*-line` with a 1px gap. Present since the AppKit port (`c6b2ef925`), not from S17-03. The bridge card has the same shape with `borderSubtle` |

Gate PASS at `776f46599`.
