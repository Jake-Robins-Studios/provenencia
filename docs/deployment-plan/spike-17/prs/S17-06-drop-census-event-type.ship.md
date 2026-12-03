# Ship log — S17-06 Drop the census event type; reword occupation

**Plan:** [`S17-06-drop-census-event-type.md`](S17-06-drop-census-event-type.md) · **Branch:** `s17-06-drop-census-event-type` · **PR:** #1115
**State:** ready

## Round 0 — implement
Head `304f09de9`. Gate PASS (orchestrator run). Report deviations: version 0.65.1 → 0.65.2 (main had moved past the plan's 0.64.x), four `MARKETING_VERSION` entries bumped; `PersonTimelinePlacementTests.swift` census local and comment moved to `residence` per D-4. Dogfood script run on catalogs built from `491ee7e`: AC-2.1–2.3 outputs in the PR body.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. (route-reviewers RUN for all four; SEC+PRF matched test fixtures and the registry copy only.)

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | minor | `.cursor/rules/seeded-vocabulary.mdc:12` says "Install only in `onboarding.createCatalog`" without the dogfood-script exception the skill now carries | Fix now → F-1 | verified: rule line 12 vs SKILL.md:93; small, agreed (D-7), reversible |

CON, UX, SEC+PRF: no findings.

Nits (logged): `MNT-2 · .agents/skills/add-seeded-vocabulary/SKILL.md:83 · retirement paragraph could name the §3.4 doc edit and fixture moves` · `MNT-3 · macos/ProvenenciaTests/ConnectionSentenceRegistryTests.swift:120,154, EventTitleDisplayTests.swift:69, EvidenceBridgeEdgeSummaryTests.swift:566 · tests still use "census" as an arbitrary event-type key`

### Fix plan 1
**F-1 — Name the dogfood-script exception in the Cursor seeded-vocabulary rule** (from MNT-1)
Files: `.cursor/rules/seeded-vocabulary.mdc`. Skill: `add-seeded-vocabulary`.
Failing test first: none (rule text).
Do: on line 12, keep "Install only in `onboarding.createCatalog`" for committed code and add that the uncommitted `/bin/` dogfood script is the one exception, pointing at the skill's "Install semantics (pinned)" section.
Check: `rg -n createCatalog .cursor` shows the exception; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `62c1e41c6`. Gate PASS (orchestrator run). F-1 done; MNT-1 **Resolved** (orchestrator read the one-line rule diff). No Fix-now blocker or major, so no round 2.

## Result
Gate PASS at `62c1e41c6` · open: none · follow-ups: none · to user: —

## Cost
Plan: 3,477 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 100k |
| 1 | CON | opus | 62k |
| 1 | MNT | opus | 60k |
| 1 | UX | opus | 45k |
| 1 | SEC+PRF | opus | 36k |
| 1 | implementer (fix) | sonnet | 63k |
| | **Total** | | **366k** |
