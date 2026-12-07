# Ship log — S17-21 Affiliations by organization; Households block

**Plan:** [`S17-21-affiliations-by-organization.md`](S17-21-affiliations-by-organization.md) · **Branch:** `s17-21-affiliations-by-organization` · **PR:** #1180
**State:** ready

## Round 0 — implement
Head `115b3745f`. Gate PASS (orchestrator run). Report deviations: `main` was 0.74.2, so the minor bump went 0.74.2 → 0.75.0; `PersonAffiliationRowModel` gains a computed `textLines` (type line when present, then `lines`). Both in the plan's Landed note.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). MNT, UX, SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-2 | CON | minor | `TestByOrganization` does not pin AC-1.2's order within one organization | Fix now → F-1 | verified: the test's only order check is `Memberships[0].Dating.Kind`; A's two memberships are indistinguishable |
| UX-1, MNT-5 | UX, MNT | minor (stale comment) | `affiliationsSection` translator comment still says "memberships in organizations" | Fix now → F-2 | verified: `L10n.swift:11463`; the block now holds one row per organization other than households. Stale comment in a changed file |
| CON-1 | CON | minor | PR body Deviations omits `textLines` | Fix now (orchestrator) | PR body is the orchestrator's; rewritten at finish (step 8) |

Nits (logged): `MNT-1 / CON-3 · core/database/persondetail/timeline.go:244 · rewrap orgEvents doc comment` · `CON-4 · PersonAffiliationsSection.swift:58 · rewrap PersonAffiliationRow doc comment` · `MNT-2 · GenealogyStore.swift:1164 · CatalogAffiliationBlock raw String type unused` · `MNT-3 · GoStore.swift:3143 · CatalogAffiliationBlock.wire only used by a test (plan asks for it)` · `MNT-4 · organizationtypes_test.go:47 · TestByOrganization sits in the registry's test file` · `UX-2 · PersonAffiliationsSection.swift:129 · spoken label uses one comma for role/dates and between memberships (plan T-7 wording)`

No blocker or major: round 2 is not needed; the orchestrator reads the fix commit and marks each F Resolved.

### Fix plan 1
**F-1 — Pin AC-1.2 order inside one organization** (from CON-2)
Files: `core/database/persondetail/organizationtypes_test.go`.
Failing test first: not applicable (strengthens a test of shipped behavior; it should pass once written).
Do: in `TestByOrganization`, give the four entries distinct association ids (or distinct years, AC-1.2's A 1899, B 1901, A 1911, C undated) and assert A's `Memberships` are exactly [first, third] by that id, B's and C's their one each. Keep the existing row-order and nil checks.
Check: `go test ./core/database/persondetail -run TestByOrganization`; scripts/check-pr.sh PASS.

**F-2 — Reword the Affiliations heading's translator comment** (from UX-1, MNT-5)
Files: `macos/App/Platform/L10n.swift` (and the matching comment in `macos/App/Resources/Localizable.xcstrings` if it carries one). Skill: `add-localized-string`.
Do: change the `affiliationsSection` comment to "Section heading over the organizations a Person belongs to, other than households".
Check: scripts/check-pr.sh PASS (localizable checks).

## Round 1 — fix
Head `61f1a79f6`. Gate PASS (orchestrator run). F-1 done (`4061fa4e4`): membership ids A [1,3], B [2], C [4] asserted — **Resolved** (CON-2). F-2 done (`61f1a79f6`): comment reworded in `L10n.swift` and `Localizable.xcstrings` — **Resolved** (UX-1, MNT-5). CON-1 resolved in the PR body. No round 2: round 1 had no blocker or major.

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 5,225 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 215k |
| 1 | CON | opus | 88k |
| 1 | MNT | opus | 84k |
| 1 | UX | opus | 57k |
| 1 | SEC+PRF | opus | 70k |
| F1 | implementer | sonnet | 74k |
| | **Total** | | **588k** |
