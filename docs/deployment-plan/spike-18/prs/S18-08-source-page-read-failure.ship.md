# Ship log — S18-08 A failed Source page read shows its error and Try again

**Plan:** [`S18-08-source-page-read-failure.md`](S18-08-source-page-read-failure.md) · **Branch:** `s18-08-source-page-read-failure` · **PR:** #1096
**State:** ready

## Round 0 — implement
Head `7e57a5538`. Gate PASS (orchestrator re-ran). Report deviations: `ConclusionPageSectionHost.staleNotice` beside `retryNotice` (D-7 forbids a caller-composed stale sentence); `SourcePageModel.workspaceKey` read-through; L10n/xcstrings edited textually; first six commits lack the Co-Authored-By trailer; T-4/T-5 wait with `waitUntil` on `failureRevision`/`reading`. All recorded in the plan's Landed note.

## Round 1 — review
Base `876fced46`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX on `macos/App/**` and strings; SEC+PRF on `SourcePageModel.swift`). SEC+PRF: clean. UX: clean, one Outside-my-lens note routed to MNT (MNT-5).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-2 | CON, MNT | minor | `add-workspace-place` row still says "a recipe outside Conclusions" uses the kit init | Fix now → F-1 | verified: SKILL.md:67 clause kept; Source page and Source type views call `readNotice` |
| CON-2 | CON | minor | AC-2.2 "rows stay while it reads" not asserted | Fix now → F-2 | verified: `aFailedReloadKeepsTheRows` asserts nothing between `readAgain()` and settle |
| MNT-1 | MNT | minor | RF-3 notice's width branch repeats `PVPageColumns` sizing | Fix now → F-3 | verified: `PVPageColumnsMetrics.columnWidths` gives primary ≤ `widthContentMax` at Regular and the split group at Wide with `fillSplitSideMax`, so `.infinity` matches both |
| MNT-5 (UX note) | MNT | minor | `readAgain()` doc says it "drops the handle's old state"; `reread` only marks stale | Fix now → F-4 | verified: `SourcePageModel.swift:115`; `WorkspaceSession.swift:154,545` |

Nits (logged): `MNT-3 · ConclusionPageSectionHost.swift:124-153 · retryNotice/staleNotice differ by one label; placed(readNotice(…)) at call sites` · `MNT-4, CON-3 · SourcePageModelTests aFailedFirstReadStaysAndTryAgainReads · `_ = session` only keeps it alive; bind or comment`

### Fix plan 1
**F-1 — Skill row names the right users of the kit init** (from CON-1, MNT-2)
Files: `.agents/skills/add-workspace-place/SKILL.md` (Stale-while-revalidate row).
Do: replace "a recipe outside Conclusions passes `isRetrying:` and `failureRevision:` to the kit init" with "a notice that does not retry a handle (Promote, Evidence graph, Source type formats) passes `isRetrying:` and `failureRevision:` to the kit init", matching `macos/App/DesignSystem/README.md`.
Check: `python3 scripts/check-guidance-names.py` OK; scripts/check-pr.sh PASS.

**F-2 — Pin AC-2.2's in-flight half** (from CON-2)
Files: `macos/ProvenenciaTests/SourcePageModelTests.swift` (`aFailedReloadKeepsTheRows`).
Do: right after the final `model.readAgain()`, before the settle wait, assert the presentation is still `.content` with the "Family album" workspace (and the refreshing flag only if `isFetching` is true synchronously after `reread`; otherwise assert `.content` alone). If it fails red, stop and report — do not change `readAgain`.
Check: test passes; scripts/check-pr.sh PASS.

**F-3 — Drop the duplicated width branch** (from MNT-1)
Files: `macos/App/Features/Sources/SourcePageView.swift` (`SourcePageContent`).
Do: change the RF-3 notice's frame to `.frame(maxWidth: .infinity, alignment: .leading)` and remove the `@Environment(\.pvWidthClass)` property added only for it; update the comment to say the column already sizes it.
Check: scripts/check-pr.sh PASS.

**F-4 — `readAgain()` comment says what `reread` does** (from MNT-5)
Files: `macos/App/Features/Sources/SourcePageModel.swift:115`.
Do: reword to say it reads again while the handle keeps its value and error, so the notice and rows stay up during the retry.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `99cf4456f`. Gate PASS (orchestrator re-ran). F-1 to F-4 done, one commit each; F-2's assertion passed on first run (no red step: it pins present behavior). All four minors read in the fix commits: **Resolved**. No round 2: no Fix-now blocker or major.

## Result
Gate PASS at `99cf4456f` · `origin/main` unmoved since branch cut · CI green (localizable, test) · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,478 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 174k |
| 1 | CON | opus | 99k |
| 1 | MNT | opus | 88k |
| 1 | UX | opus | 80k |
| 1 | SEC+PRF | opus | 60k |
| 1 | implementer (fix) | sonnet | 74k |
| | **Total** | | **575k** |
