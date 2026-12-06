# Ship log — S17-11 Affiliations on the Person page

**Plan:** [`S17-11-person-affiliations.md`](S17-11-person-affiliations.md) · **Branch:** `s17-11-person-affiliations` · **PR:** #1167
**State:** ready

## Round 0 — implement
Head `ba1038bff`. Gate PASS (orchestrator re-run). Report deviations:
- Block gap is the page VStack's `PVSpacing.space9` (36pt), not the brief's `space10` (40pt); plan says the block takes no modifier of its own. Board not opened (claude-design connector 403). For the user's manual check against `af-1a`.
- `Canon.observe` value parameter widened from `[]byte` to `any` so `Canon.Text` can take a string column.
- `factsJoin` move shares the Swift commit with the Affiliations block (shared `Localizable.xcstrings`).
- Two docs links retargeted to the archived brief path; plan Step-8 path shortened.
- Not run by the implementer: AC-2.2 (Back puts keyboard on the row), af-1a spacing, AF-W1 wide column: manual check.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | blocker → major | `factsJoin` is a third " · " join beside `conclusions.line.join` (`lineJoin`) and `provenanceSheet.summaryJoin` (`joinSummary`) | Fix now → F-1 | Same-pass cleanup. Verified: `PVProvenanceSheetContent.swift:572-576` is the same drop-empty + pairwise reduce; `PVDatePlaceLine.text` is its two-part form by hand. Re-rated major: no researcher-visible defect, but the rule makes it Fix now either way. Other `%1$@ · %2$@` keys (`timestamp.stamp`, `dates.row.withPhrase`, `citationComposer.citationClosed` …) are named two-argument phrases with their own translator context, not a list join; they stay |
| UX-1 | UX | minor | Affiliations block has no named VoiceOver container | Fix now → F-2 | `ConclusionDetailRelationshipSection` (`PlaceRelationshipRow.swift:155-163`) and `ConclusionGallerySection.swift:93-94` both name theirs; this block does not |
| UX-2 | UX | minor | Long title or facts line truncates with no way to read it | Fix now → F-2 | Small choice: `.help(model.accessibilityLabel)` on the row, not a two-line title (a wrapped title is layout the board did not draw, and the board could not be opened). Calls made in review |
| MNT-2 | MNT | minor | Row hard-codes `.subjectOrganization` instead of `OrganizationsList.mark` | Fix now → F-2 | Verified `PersonAffiliationsSection.swift:39`; `ConclusionListPage.swift:72` |
| MNT-3 | MNT | minor | `PersonAffiliationRowModel` lives in `PersonDetailContent.swift`, not beside its row | Fix now → F-2 | Precedent `PlaceRelationshipRow.swift` holds row and model together |
| CON-1 | CON | minor | `OrganizationsOfMember` comment says role is off the association's identity; it is on it | Fix now → F-3 | Verified `core/hops/hops.go:71-72` vs organizations.md:37 and `connectrules/filing.go:55-59` |
| CON-2 | CON | minor | `Canon.Label` has no caller; no Go test files a label-titled, typed organization | Fix now → F-3 | Verified: no `.Label(` caller in core/api; T-1 inputs name it |
| UX-OUT-1 | SEC/CON (from UX) | minor | A malformed kept membership date fails the whole Person page read | Rejected | Only a crafted catalog stores an undecodable date (`keptDateAt` decode error); the result is an error page, not a crash or harm, and event datings and `PersonDerivedRows` in the same `prepare` already behave so (memory: crafted values, wrong text OK) |

Nits (logged): `CON-3 · persondetail/affiliations_test.go:96-101 · AC-1.4 case uses as-of datings, not ranges` · `MNT-4 · persondetail/affiliations.go:96 · Cached(l.Association) read twice` · `MNT-5 · graphcachetest.go:301-305 · Label appends pending, SetRef does not` · `MNT-6 · add-workspace-location/SKILL.md:118 · nested parentheses`

SEC+PRF: no findings. Its whole-package `conclusionsummaries` run hit go test's 600s timeout while the gate ran on the same machine; the gate's own `go-test` passed that package at `ba1038bff`. Not a finding.

### Fix plan 1
Supersedes the plan's Codebase fit row for `factsJoin` (which named only the three `joined(separator:)` copies) per the same-pass cleanup rule.

**F-1 — One " · " list join: `factsJoin`** (from MNT-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/App/DesignSystem/Components/DatePlaceLine/PVDatePlaceLine.swift`, `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceSheetContent.swift`. Skill: `add-localized-string`.
Failing test first: none new needed beyond keeping T-8 and the existing `PVDatePlaceLine` and provenance-summary tests green; if no test pins `PVDatePlaceLine.text(date:place:)` with one half empty, add one (`"3 May 1790", nil` → `"3 May 1790"`; both → `"3 May 1790 · Bremen"`).
Do: `PVDatePlaceLine.text` becomes `L10n.DesignSystem.factsJoin([date ?? "", place ?? ""])`. `joinSummary` becomes `let s = L10n.DesignSystem.factsJoin(parts.compactMap { $0 }); return s.isEmpty ? nil : s`. Delete `L10n.Conclusions.lineJoin`, `L10n.ProvenanceSheet.summaryJoin` and their `Localizable.xcstrings` entries (`conclusions.line.join`, `provenanceSheet.summaryJoin`). Widen `designSystem.factsJoin`'s comment to cover the moved uses (date · place, provenance summary parts).
Check: `grep -rnE "lineJoin|summaryJoin|conclusions\.line\.join|provenanceSheet\.summaryJoin" macos` prints nothing; `grep -rn "dropFirst().reduce(first)" macos/App` prints only `L10n.swift` `factsJoin` and `spokenJoin`; scripts/check-pr.sh PASS.

**F-2 — Affiliation row: VoiceOver group, help text, mark, model home** (from UX-1, UX-2, MNT-2, MNT-3)
Files: `macos/App/Features/Conclusions/PersonAffiliationsSection.swift`, `macos/App/Features/Conclusions/PersonDetailContent.swift`.
Failing test first: none (view modifiers and a file move; existing `PersonDetailTests` cover the model).
Do: on the section's `VStack` add `.accessibilityElement(children: .contain)` and `.accessibilityLabel(L10n.Conclusions.affiliationsSection)` as `ConclusionDetailRelationshipSection` does. Add `.help(model.accessibilityLabel)` to the row's button. Replace `.subjectOrganization` with `OrganizationsList.mark`. Move `PersonAffiliationRowModel` from `PersonDetailContent.swift` into `PersonAffiliationsSection.swift` unchanged.
Check: `grep -n subjectOrganization macos/App/Features/Conclusions/PersonAffiliationsSection.swift` prints nothing; scripts/check-pr.sh PASS.

**F-3 — Hop comment and the label/type Go test** (from CON-1, CON-2)
Files: `core/hops/hops.go`, `core/database/persondetail/affiliations_test.go`.
Failing test first: `TestAffiliations/label-titled typed organization` (new) — `w.k.Label(org, "the Smith household")`, `w.k.Term(org, "organization_type", "household")`; assert the row's `Organization.TitleSource` is the label source and `Organization.Type.Term.Key == "household"`. It exercises `Canon.Label` for the first time; if it fails because `Label` does not reach the graph, fix the helper.
Do: reword the `OrganizationsOfMember` comment: a membership; its role (`membership_role`) is on the association's key, so two roles in one organization are two memberships, and walks read it off the link.
Check: the new subtest passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `cb32bca05`. Gate PASS (orchestrator re-run). F-1 `2e17ee4db`, F-2 `171dc07d4`, F-3 `cb32bca05`. F-1 needed no new test (`PersonDetailTests.datePlaceLineTextJoinsWhatIsRecorded` already pins every case). F-3's new subtest passed on first run: `Canon.Label` already reached the graph; kept as coverage (CON-2 resolved by the added test).
Minors read by the orchestrator: UX-1 Resolved (`.accessibilityElement(children: .contain)` + `affiliationsSection` label), UX-2 Resolved (`.help(model.accessibilityLabel)`), MNT-2 Resolved (`OrganizationsList.mark`), MNT-3 Resolved (model moved unchanged), CON-1 Resolved (hop comment reworded), CON-2 Resolved (`TestAffiliations/label-titled typed organization`).
Plan Landed note updated by the orchestrator with the join fold and the row-model move.

## Round 2 — review
Reviewers: MNT only (the one Fix-now major). Scope `ba1038bff...cb32bca05`. MNT-1 Resolved; no new findings. No Fix plan 2.

## Result
Gate PASS at `cb32bca05` · `origin/main` unmoved since the branch was cut · open: none · follow-ups: none · to user: the 36pt vs 40pt block gap (plan said no modifier; brief says `space10`). The user accepted 36pt (2026-12-05).

## After hand-off
Three subagent wait loops (`while pgrep -f "scripts/check-pr.sh"; do sleep 5; done`) never ended: `pgrep -f` matched each loop's own shell. Killed; the user asked for the rule on this PR: `implement-pr`, `review-pr` and both agent definitions now say to run the gate and tests in the foreground or wait for the completion notice, never a `pgrep`/sleep loop, and reviewers run `-run` targeted Go tests only.

## Cost
Plan: 4,674 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 250k |
| 1 | CON | opus | 91k |
| 1 | MNT | opus | 101k |
| 1 | UX | opus | 63k |
| 1 | SEC+PRF | opus | 72k |
| 1 fix | implementer | sonnet | 95k |
| 2 | MNT | opus | 39k |
| | **Total** | | **711k** |
