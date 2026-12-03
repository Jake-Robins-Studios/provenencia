# Ship log — S17-07 Promote organizations

**Plan:** [`S17-07-promote-organizations.md`](S17-07-promote-organizations.md) · **Branch:** `s17-07-promote-organizations` · **PR:** #1127
**State:** ready

## Round 0 — implement
Head `924693673`. Gate PASS (orchestrator run). Report: T-6 Swift test checks `title?.text` plus a `.name` case match instead of plain `==` (styled name); two existing PromoteFlowTests lines read `?.text`; `largeFixture` gained `names`; new `handlesOfType(key)` used by `placeRelationships()` and T-3; T-4 cold 37.6 ms / warm 9.5 ms. Manual check items 1–4 untested (user's).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Base `cf44dfed7`, head `924693673`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1, PRF note | CON, MNT, PRF | minor | `TestHouseholdBudgets` inserted under `TestLargeSourceBudgets`'s doc comment | Fix now → F-1 | verified: `perf_test.go:300-307` |
| PRF note (outside lens → MNT) | MNT | minor | Household budget comment says TieCap/TopK bound candidates *scored*; they bound what is *kept* | Fix now → F-1 | verified: `perf_test.go:306`; `seedHandles` returns every handle under the word |
| MNT-2 | MNT | minor | `TestHouseholdBudgets` reads the household name by hard-coded id with no property filter (property-id order) | Fix now → F-2 | verified: `perf_test.go:312-314` |
| PRF-1 | PRF | minor | No budget covers a large organization's Membership fan-out in `place` | Fix now → F-2 | small test-only addition in a file this PR adds to; reviewer's measurement covers household count only |
| CON-2 | CON | minor | AC-1.1, AC-1.6, AC-1.8 rows check less than their AC (New target, score of a not-placed row) | Fix now → F-3 | verified: table only reads score when `> 0` |
| MNT-3 | MNT | minor | `doneNew` copies `done`'s `RunChanges` write path | Fix now → F-3 | same-pass cleanup; both in `promotealign_test.go` |
| UX-1 | UX | minor | Promote error, already-member and delete-impact copy still names only people, events and places | Fix now → F-4 | verified: `L10n.swift:10115, 10120, 12071, 12081, 12091` (+ picker comment `:4213`); small, agreed, reversible |

Nits (logged): `MNT-4 · promotealign_test.go:1306 · inline placeRelationships() wrapper` · `MNT-5 · bench_test.go:304-326 · one idOf style in bulkCanon` · `MNT-6 · PromoteFlowTests aHandleTitledByItsRefHasNoTitle · rename james → john`

No blocker or major: round 2 is not needed; the orchestrator reads the fix commits.

### Fix plan 1

**F-1 — Doc comments on the budget tests** (from CON-1, MNT-1, PRF outside-lens notes)
Files: `core/database/promotealign/perf_test.go`.
Do: move the four `TestLargeSourceBudgets` comment lines back directly above `func TestLargeSourceBudgets`. Start the household comment with `// TestHouseholdBudgets …`, and say TieCap and TopK bound the candidates *kept* (every household handle is compared).
Check: `go vet`; scripts/check-pr.sh PASS.

**F-2 — Household budget reads its name from the fixture, and covers a large organization** (from MNT-2, PRF-1)
Files: `core/database/promotealign/perf_test.go`, `core/database/promotealign/bench_test.go`.
Do: keep the first household's surname (from `shape.Name(0)`, as `bulkCanon` writes it) on `largeFixture` beside `names`, and use it in `TestHouseholdBudgets` instead of the `auto_reconciler_values` query; drop the duplicated `BenchID(0xB0, 5000000)` base (if it is still needed, give it one named constant both files use). Then add a `largeOptions` knob that gives one fixture organization about 5,000 Memberships (as `largeShape`'s 6,000-event city does for places), and a subtest that proposes a graph whose household lands on that organization, cold and warm, under the same budgets as T-4. If it goes over budget, **stop and report the times**; do not change `graphalign`.
Check: `go test -tags fts5 ./core/database/promotealign/ -run TestHouseholdBudgets -v` passes and prints the new times; scripts/check-pr.sh PASS.

**F-3 — AC rows check what they state; one batch write helper** (from CON-2, MNT-3)
Files: `core/database/promotealign/promotealign_test.go`.
Do: in the AC-1.1 subtest assert `row.Target == graphalign.TargetNew`. For not-placed rows, assert the 1901 handle is either absent from `Alternatives` or present with a score within 0.01 of the row's planned score (AC-1.6: 0; AC-1.8: −0.25). Add a private `saveBatch(graphID []byte, rev int64, rows []promote.BatchRow)` holding the `writes.RunChanges(… "promote_batch" … promote.SaveBatch …)` call; `done` and `doneNew` build their rows and call it.
Check: `go test -tags fts5 ./core/database/promotealign/ -run TestOrganizationsPromote` passes; temporarily changing an AC-1.6 expected score to 1.9 fails it (do not commit that); scripts/check-pr.sh PASS.

**F-4 — Copy that names the promotable kinds includes organizations** (from UX-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: change these, in both files together, keys unchanged:
- `error.identityclaims.already_member` → "This subject already belongs to a person, event, place or organization."
- `error.canonicalentities.invalid` → "Invalid person, event, place or organization record."
- `error.promote.unsupported_type` → "Only people, events, places and organizations can be promoted."
- `deleteImpact.via.canonicalEntitiesSubjectTypeId` → "%lld people, events, places or organizations have this type"
- `deleteImpact.via.canonicalEntitiesMergedIntoId` → "%lld people, events, places or organizations were merged into this one"
- the picker comment at `L10n.swift:4213` → "argument is person, event, place or organization".
Check: `grep -nE "event, or place|events, and places|events, or places" macos/App/Platform/L10n.swift` prints nothing; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `6e1d83314`. Gate PASS (implementer). F-1, F-3, F-4 done. F-3 deviation accepted: an unplaced row has an empty `Target` (`TargetNew` is only a held decision, `core/graphalign/types.go:131`), so AC-1.1 asserts `Target == ""`. F-4 also updated the `one` plural variants and `PVDeleteImpactTests.knownViaHeadingsMatchEngineEdges` (it pinned the old copy). F-2: the surname half is done; the large-organization case **stopped on budget** at 5,000 Memberships: cold 271 ms (budget 2.5 s), warm **241.6 ms (budget 150 ms)**. Not committed.

Re-measure at the map's Scale (skill: "a deferral is not a measurement"): the map's largest organization is **500 members** ("the Air Force case; rare"), so 5,000 is 10× Scale. Fix plan 1b adds the case at Scale. The 5,000-member overrun is a Follow-up candidate (cut on similarity before `pair` in `graphalign.place`, as `Candidates` does), for the user.

### Fix plan 1b
**F-5 — Large-organization budget at the map's Scale** (from PRF-1)
Files: `core/database/promotealign/perf_test.go`, `core/database/promotealign/bench_test.go`.
Do: re-apply the `HouseholdMembers` knob from `/private/tmp/claude-501/s/577263435348/scratchpad/f2-full.patch` onto the current head (the patch's surname part is already in), and add the subtest with household 0 holding **500** Memberships (the map's Scale: one organization with 500 members). Name it for the Scale case. Reuse the one id base for household 0 rather than a second hard-coded `BenchID(0xB0, 5000000)` if the knob needs it in both files. If it goes over budget, stop and report the times; do not change `graphalign`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ -run TestHouseholdBudgets -v` passes and prints the times; scripts/check-pr.sh PASS.

## Round 1b — fix
Head `8101dabf2`. Gate PASS. F-5 done: `TestHouseholdBudgets` holds the 2,000-household case (cold 35.2 ms, warm 9.4 ms) and a 500-member organization at the map's Scale (cold 64.8 ms, warm 32.4 ms). PRF-1 is resolved at Scale. Above Scale, 5,000 members ran warm 241.6 ms (budget 150 ms): Follow-up, for the user. `bulkCanon` writes Memberships through one `member` closure; `householdOrgBase` names the id base.

Merged `origin/main` (`163f9bcd7`, S18-18 plan docs only). Gate PASS (orchestrator).

UX-1 missed one copy: `deleteImpact.kind.canonical_entity` (`Localizable.xcstrings:2471-2477`, `L10n.swift:9848`) still says "person, event, or place" / "people, events, or places", and it now counts `ORG-` handles too. Same decision as UX-1: Fix now → F-6. Left alone: `GenealogyStore.swift:310` (search hits; organizations are not searchable until S17-10) and the generated `engine.pb.swift` comment.

### Fix plan 1c
**F-6 — The delete-impact noun for a promoted record names organizations** (from UX-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`; any Swift test that pins the old text. Skill: `add-localized-string`.
Do: `deleteImpact.kind.canonical_entity` → one: "person, event, place or organization"; other: "people, events, places or organizations". Update its comment to "(PER-…, EVT-…, PLC-…, ORG-…)" in both files.
Check: `grep -nE "event, or place|events, or places|events, and places" macos/App/Platform/L10n.swift macos/App/Resources/Localizable.xcstrings` prints nothing; scripts/check-pr.sh PASS.

## Round 1c — fix
Head `fab8fb33e`. Gate PASS (orchestrator). F-6 done; no Swift test pinned the old noun.

## Round 2 — review
Not run: round 1 had no blocker or major. Orchestrator read every fix commit: F-1 to F-6 **Resolved**.

## Result
Gate PASS · open: none · follow-ups: none (PRF-1 above Scale, a 5,000-member organization at warm 241.6 ms, dropped by the user 2026-12-03) · to user: —

CI: `TestSameGraphBudgets/persons=4000` (S18-22's ratio budget) went 0.4% over on the runner. The user chose to rerun it, and asked for [`docs/ideas/performance-tests.md`](../../../ideas/performance-tests.md) on shared timing-test utilities (2026-12-03).

## Cost
Plan: 4,419 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 231k |
| 1 | CON | opus | 93k |
| 1 | MNT | opus | 99k |
| 1 | UX | opus | 68k |
| 1 | SEC+PRF | opus | 74k |
| 1 | implementer (fix) | sonnet | 98k |
| 1b | implementer (fix) | sonnet | 79k |
| 1c | implementer (fix) | sonnet | 67k |
| | **Total** | | **815k** |
