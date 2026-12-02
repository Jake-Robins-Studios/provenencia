# Ship log — S17-17 App kind descriptors

**Plan:** [`S17-17-app-kind-descriptors.md`](S17-17-app-kind-descriptors.md) · **Branch:** `s17-17-app-kind-descriptors` · **PR:** #1094
**State:** stopped — CI budget test red, not caused by this PR; with the user

## Round 0 — implement
Head `035fc68ea`. Gate PASS (orchestrator run). Report deviations: version bumped 0.63.10 → 0.63.11 (main had moved past the plan's 0.63.7); `project.pbxproj` change sits in the descriptor commit, not the version commit; STEP-6 guidance edited at different line numbers than planned (same text); Landed note, `completed.md`, map row written as `Landed #1094`. STEP-5 mutations run red, overall FAIL only read.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | No test reaches `PromoteModel.sectionKinds` (AC-2.2) | Fix now → F-1 | verified: `rg sectionKinds macos/ProvenenciaTests` empty; seeded order equals `allCases`, so manual check 3 cannot catch a regression |
| MNT-2 | MNT | nit | `PrimaryKindCopy` doc says a new kind adds "one static and no other switch"; descriptor and `PVKindColorSet` still need arms | Fix now → F-2 | stale comment in a file this PR changes (`L10n.swift:102-104`) |
| MNT-3 | MNT | nit | `PrimaryKindDescriptor` doc omits the `PVKindColorSet` case | Fix now → F-2 | stale comment in a file this PR adds (`PrimaryKindDescriptor.swift:4-5`) |
| MNT-1 | MNT | nit | Unreachable `?? omnibarKindSource` fallback in the `.person, .event, .place` arm would mask a mismatched future kind | Fix now → F-3 | small, agreed, reversible; code this PR adds (`CatalogSearchHitPresentation.swift:12`) |

### Fix plan 1

**F-1 — Test that Promote's sections read the engine's palette order** (from CON-1)
Files: `macos/ProvenenciaTests/PromoteModelTests.swift`. Skill: `add-swift-test`.
Failing test first: temporarily make `sectionKinds` return `EvidencePrimaryKind.allCases`, see the new test fail, then revert.
Do: seed the fake's Properties snapshot with place, person, event at PaletteSort 0, 1, 2; load the `propertiesKey` handle as `PromoteView` does (`session.query(model.propertiesKey)`); expect `model.sectionKinds == [.place, .person, .event]`. A second case: with no loaded handle, `sectionKinds == EvidencePrimaryKind.allCases`. Reuse the existing `PromoteModelTests` setup and the `paletteKindsFollowTheEngine` seeding in `EvidenceGraphModelTests` as the pattern.
Check: both cases pass; scripts/check-pr.sh PASS.

**F-2 — Make the two "new kind needs" doc comments list every step** (from MNT-2, MNT-3)
Files: `macos/App/Platform/L10n.swift` (`PrimaryKindCopy` doc), `macos/App/Features/Workspace/Session/PrimaryKindDescriptor.swift` (type doc).
Do: both say a new kind is an `EvidencePrimaryKind` case, an `L10n.PrimaryKindCopy` static, a descriptor arm, and a `PVKindColorSet` case. Match the wording of the same list in `.agents/skills/add-seeded-vocabulary/SKILL.md` and `.cursor/rules/macos-client.mdc`.
Check: scripts/check-pr.sh PASS.

**F-3 — Drop the unreachable Source fallback in the primary-kind search arm** (from MNT-1)
Files: `macos/App/Features/Catalog/Search/CatalogSearchHitPresentation.swift`.
Do: in the `.person, .event, .place` arm, stop falling back to `L10n.Workspace.omnibarKindSource`, so a future kind whose raw value does not map fails loudly rather than reading "Source". E.g. bind the case (`case let k? where …` or switch on `kind?.primaryKind` first) so no optional fallback is needed; keep the behavior for person, event, place identical. If no form compiles without a fallback, keep it and add a one-line comment saying it cannot run.
Check: `CatalogSearchTests` pass; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `a76cbb455`. Gate PASS (orchestrator run). F-1, F-2, F-3 done. F-1: the test store needed `place` and `event` subject types for the fake to build presentations; mutation to `allCases` fails the test, reverted. F-3: early return on `kind?.primaryKind`; the `.person, .event, .place` arm is now `preconditionFailure`, reachable only if `CatalogSearchKind` and `EvidencePrimaryKind` raw values drift (code, not data). One extra commit restored the switch's `return`.
Round 2: not run. No Fix-now blocker or major in round 1; orchestrator read the fix commits. CON-1, MNT-1, MNT-2, MNT-3: **Resolved**.

## Finish
Merged `origin/main` (`f62461526`, docs only) at `38a7470e1`; conflict in the spike-17 map rows for S17-17 and S17-03, kept this PR's `Landed #1094` and main's S17-03 plan link and `Planned`.

## Result
Gate PASS at `38a7470e1` (merged with main) · CI red: `test` — `TestLargeSourceBudgets/births_at_one_place_warm` 3.51s over its 3s budget on the runner (run 46908149240); local 0.77s; package untouched by this PR (only `core/version.go` under `core/`) · open: none · follow-ups: none · to user: the CI budget failure

## Cost
Plan: 3,940 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 233k |
| 1 | CON | opus | 97k |
| 1 | MNT | opus | 96k |
| 1 | UX | opus | 83k |
| 1 | SEC+PRF | opus | 61k |
| 1 | implementer (fix) | sonnet | 88k |
| | **Total** | | **658k** |
