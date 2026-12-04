# Ship log — S17-08 Organization page

**Plan:** [`S17-08-organization-page.md`](S17-08-organization-page.md) · **Branch:** `s17-08-organization-page` · **PR:** #1134
**State:** ready

## Round 0 — implement
Head `5954fabae`. Gate PASS (orchestrator run). Report deviations: base moved, version 0.69.0 not 0.68.0; T-9 asserts empty inputs (a row never holds its own values); Names/Type row ids keep the property id when recorded; `isListRoot` keeps an exhaustive switch naming the four Conclude cases; `conclusionCounts` gained a fourth argument; `organizations` section root has no list place until S17-09 (draws Sources, noted in the PR body). AC-1.5 has manual-check evidence only (shared `leavesForSectionRoot`).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | Conclude lists restate title and mark beside the kind descriptor this PR made their owner | Fix now → F-1 (same-pass cleanup) | verified: `WorkspaceSection.label`/`glyph` read `PrimaryKindCopy.sectionTitle`/`markKey`; `PersonsList`, `EventsList`, `PlacesList` still declare `title` and `mark`; S17-09 plan row "List" adds a fifth copy |
| MNT-3 | MNT | minor | Kept-names title expression repeated at three call sites | Fix now → F-2 (same-pass cleanup) | verified: `PlaceTitleDisplay.swift:12,16` and `ConclusionSummaryDisplay` organization arm repeat `titleSource(_, entity:, name: KeptNames.first(…).map { .name($0) })` |
| MNT-2 | MNT | minor | `primaryKind` doc says a new kind adds a case "here and nowhere else" | Fix now → F-3 | verified: `label`, `glyph`, `isListRoot` name the four cases |
| MNT-4 | MNT | minor | Guidance still describes a Conclude section as its own label/icon arms | Fix now → F-4 | verified: `add-workspace-location/SKILL.md:66,117`, `macos-client.mdc:20` |
| UX-1 | UX | minor | Spoken label "No image recorded" on a kind that never has an image | Fix now → F-5 (call made in review) | verified: `OrganizationDetailContent.swift:33`; D-6 names the key, the Strings table's wording is a copy choice, easy to reverse |
| CON-1 | CON | minor | No Go test that a promoted organization's membership carries its summary (AC-2.4) | Fix now → F-6 | verified: `TestListSubjectMembershipsCarrySummaries` has person, event, place subtests only |

SEC+PRF: clean (`TestHouseholdBudgets` passes at head; cold 38/69 ms, warm 10/36 ms).

Nits (logged): `MNT-5 · core/database/conclusionsummaries/order.go:175-177 · name the closure organizationListKey beside placeListKey (S17-09's list fill will need it)` · `MNT-6 · core/database/conclusionsummaries/conclusionsummaries_test.go:2088 · inline firstOr or name it titleText` · `UX-2 · OrganizationDetailContent.swift:146 · "No type recorded" shows twice on AC-1.3 (agreed on the board); note for the S17-09 row`

Later PR (after this fix round lands): S17-09's plan design row "List" → `OrganizationsList` declares only `primaryKind = .organization` (F-1) and its `titleSource` goes through F-2's helper; MNT-5's `organizationListKey`; UX-2 note on the row's type line.

### Fix plan 1

**F-1 — A Conclude list reads its title and mark from its kind** (from MNT-1)
Files: `macos/App/Features/Conclusions/ConclusionListPage.swift`, `PersonsListView.swift`, `EventsListView.swift`, `PlacesListView.swift`. Skill: `add-ui-component`.
Failing test first: none reaches it by behavior; existing list and sidebar tests stay green.
Do: add `static var primaryKind: EvidencePrimaryKind { get }` to `ConclusionListKind`; in a protocol extension, default `title` to `primaryKind.descriptor.copy.sectionTitle` and `mark` to `primaryKind.markKey` (the same reads `WorkspaceSection.label`/`glyph` use). Each conformer declares `primaryKind` and drops its own `title` and `mark`. Remove the protocol requirements' own `title`/`mark` if nothing else needs to override them.
Check: `grep -nE "static var (title|mark)" macos/App/Features/Conclusions/*ListView.swift` prints nothing; scripts/check-pr.sh PASS.

**F-2 — One helper titles a kind by its kept names** (from MNT-3)
Files: `macos/App/Platform/ConclusionSummaryDisplay.swift`, `PlaceTitleDisplay.swift`.
Do: add `ConclusionSummaryDisplay.titleSource(_ source: CatalogTitleSource, entity: CatalogCanonicalEntity, names: [String]) -> PVTitleSource` that wraps `titleSource(_:entity:name: KeptNames.first(names).map { .name($0) })`; point the two `PlaceTitleDisplay` callers and the organization arm at it.
Check: `grep -rn "KeptNames.first(" macos/App` prints only the new helper; scripts/check-pr.sh PASS.

**F-3 — `primaryKind`'s comment says what it is** (from MNT-2)
Files: `macos/App/Features/Workspace/WorkspaceSection.swift`.
Do: reword to "the one map from section to kind; the Conclude arms of `label`, `glyph` and `isListRoot` name each case and read the kind".

**F-4 — Guidance names `WorkspaceSection.primaryKind`** (from MNT-4)
Files: `.agents/skills/add-workspace-location/SKILL.md` (lines ~66, ~117), `.cursor/rules/macos-client.mdc` (~20).
Do: skill line 66: a Conclude section adds one `primaryKind` arm, and its label and glyph come from the kind's descriptor (and, after F-1, its list's title and mark). Line 117: the `offered` sentence matches the current `primaryKind == .person` expression. Rule line 20: name `WorkspaceSection.primaryKind` as the one map from section to kind.
Check: `rg -n "label/icon" .agents/skills/add-workspace-location/SKILL.md` prints nothing.

**F-5 — The organization mark's spoken label names the kind** (from UX-1)
Files: `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`, `OrganizationDetailContent.swift`, `macos/ProvenenciaTests/OrganizationDetailTests.swift`. Skill: `add-localized-string`.
Do: rename the key to `conclusions.organization.mark` / `L10n.Conclusions.organizationMark`, value "Organization", comment "Spoken label of the organization mark in an Organization page's header; an organization has no pictures". Update the test's expectation.
Check: no `organizationNoImage` left (`rg -n organizationNoImage macos`); scripts/check-pr.sh PASS.

**F-6 — A promoted organization's membership carries its summary** (from CON-1)
Files: `api/ffi/handlers/conclusion_summaries_test.go`.
Failing test first: add an `organization` subtest to `TestListSubjectMembershipsCarrySummaries` using `citedOrganization`: one membership, `GetSummary().GetOrganization().GetNames()[0] == "Smith"`, title source NAME, `wantLocation(t, got[0], workspacelocation.Organizations)` (or the section constant the PR added). It should pass on first run (the path is generic); say so in the report.
Check: the subtest passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `761fa4365`. Gate PASS (orchestrator run). F-1 – F-6 done; F-6's subtest passed first run (the generic path already carried the summary).

## Round 2 — review
Reviewers: MNT (had the round-1 major). MNT-1 **Resolved** (`ConclusionListPage.swift:46,72-73`; conformers declare only `primaryKind`). No new findings.
Orchestrator read the minors' fix commits: MNT-2 Resolved (`WorkspaceSection.swift:48-50`), MNT-3 Resolved (`KeptNames.first(` only in the helper), MNT-4 Resolved (skill lines 66, 119; rule bullet names `WorkspaceSection.primaryKind`), UX-1 Resolved (`organizationMark` "Organization"), CON-1 Resolved (`organization` subtest). MNT's outside-lens note: the plan's D-6 and Strings row still name `organizationNoImage`; recorded in the plan's Landed note.
Later PR written: S17-09 plan, macOS "List" row (`primaryKind` only; F-2's helper) and D-1 (`organizationListKey`, MNT-5).

## Result
Gate PASS at `761fa4365` · open: none · follow-ups: none · to user: — · calls made in review: UX-1 spoken label "Organization".

## Cost
Plan: 5,359 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 314k |
| 1 | CON | opus | 131k |
| 1 | MNT | opus | 122k |
| 1 | UX | opus | 79k |
| 1 | SEC+PRF | opus | 90k |
| 1 | implementer | sonnet | 88k |
| 2 | MNT | opus | 43k |
| | **Total** | | **867k** |
