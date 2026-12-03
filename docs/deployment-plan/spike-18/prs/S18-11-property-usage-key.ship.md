# Ship log — S18-11 Property usage counts are their own key

**Plan:** [`S18-11-property-usage-key.md`](S18-11-property-usage-key.md) · **Branch:** `s18-11-property-usage-key` · **PR:** #1111
**State:** ready

## Round 0 — implement
Head `6311cfaeb`. Gate PASS (orchestrator run). Report deviations: version 0.65.0 not 0.64.0 (S17-04 took 0.64.0; four `MARKETING_VERSION` lines); `CatalogProperty.usedBy` and `GoStore.mapProperty` read moved STEP-5 → STEP-3 (proto regen); T-3 uses the Toponym-on-Place `citationFixture`; `TestResolveLists` and `TestVocabularyWritesReturnEffects` updated (term write reports `[property_vocabulary, property_usage]`); `PropertiesModelTests.warm` waits on the used-by handle; `applySavedCitationInvalidatesPropertiesUsedBy` renamed `propertyUsageReloadsTheUsedByKey`; big-effects assertion in `propertiesWorkspaceFollowsListsAndStructure` now `.isEmpty`.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). Base `491ee7e0a`, head `6311cfaeb`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | No test applies `property_usage` while the Properties page is shown (AC-2.1) | Fix now → F-1 | verified: `propertyUsageReloadsTheUsedByKey` reaches its 2nd call via `apply(location:)` on a stale key, never a write while shown; no `getPropertiesWorkspaceCalls` check |
| MNT-1, CON-2 | MNT, CON | major | FakeStore `propertyDeleteImpact` keeps an unreachable `observations.isEmpty` arm | Fix now → F-2 | verified: `observationTotal = observations.count` then `if observationTotal > 0 { if observations.isEmpty …` (FakeStore.swift:3361) |
| CON-3 | CON | minor | `UsedByAll` never asserted 0 for a bound-only Property (AC-2.5) | Fix now → F-3 | file this PR adds to |
| MNT-2 | MNT | minor | `TestSwiftUsedByKindsAreVocabKinds` re-derives `UsedByAll`'s kind rule | Fix now → F-4 | verified: test loops `catalogmodel.Tables` with `tableByKind`'s filter; small, agreed |
| MNT-3 | MNT | minor | `trashIsOfferedWhenUsedBySeededOrPlugin` "in use" Property has no usage now | Fix now → F-5 | test file this PR changes |
| MNT-4 | MNT | minor | Used-by key id parsed back to a kind twice; no typed accessor | Fix now → F-6 | `CatalogQueryKey.citationGraphId` is the existing slot; small, reversible |
| UX-1 | UX | minor | Failed first counts read leaves "Used on" blank and silent | Follow-up | D-6 and Out line drop loading and error states on purpose; reversing it is a product call. Ask the user where it goes at finish |
| SEC+PRF | SEC, PRF | — | No findings | — | — |

Nits (logged): `CON-4 · CatalogQueryFollows.swift:61 · precondition message names applyHiddenPolicyOnAny(follows:) not (follows:where:)` · `UX-2 · PropertiesView.swift:469 · combine the "Used on" row into one accessibility element` · `MNT-5 · registry_completeness_test.go:140-166 · wantUsage column always equals want; drop it`

### Fix plan 1

**F-1 — Test a `property_usage` write while the Properties page is shown** (from CON-1)
Files: `macos/ProvenenciaTests/WorkspaceSessionTests.swift`. Skill: `add-swift-test`.
Failing test first: `propertyUsageWhileShownReloadsTheUsedByKeyOnce` — show `.sectionRoot(.properties)`, warm `.propertiesWorkspace` and `.usedBy(.property)`, record `getPropertiesWorkspaceCalls`, change `usedByByKind`, apply `CatalogWriteEffects(evidenceGraphs: ["g-1"], lists: [.propertyUsage])`, settle; expect the new counts, `getUsedByCalls == [.property, .property]`, workspace calls unchanged. (CON-1 carries a sketch.) It may pass on first run: it is a missing test, not a known bug; say so if it does.
Do: add the test beside `propertyUsageReloadsTheUsedByKey`; fix its doc comment so it says the shown half is the new test.
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — Drop FakeStore's unreachable Observation branch** (from MNT-1, CON-2)
Files: `macos/App/Platform/FakeStore.swift` (`propertyDeleteImpact`).
Do: remove `observationTotal` and the `observations.isEmpty` arm; leave `if !observations.isEmpty { groups.append(observationImpactGroup(via: "observations.property_id", observations: observations)) }`.
Check: existing Properties delete tests pass.

**F-3 — Assert `UsedByAll` reads 0 for a bound-only Property** (from CON-3)
Files: `core/database/properties/properties_delete_test.go` (`TestUsedByCountsObservationsNotBindings`).
Do: before inserting the Observation, call `UsedByAll` and assert the bound Property's key is present with 0.
Check: `go test` for the package passes.

**F-4 — One owner for the used-by kind rule** (from MNT-2)
Files: `core/database/deleteimpact/impact.go`, `api/ffi/swift_vocabulary_test.go`.
Do: export `func UsedByKind(k catalogmodel.Kind) bool` in `deleteimpact` (`tableByKind` + `BucketVocab`); `UsedByAll`'s guard calls it; the test calls it after `ParseKind` and drops its `catalogmodel.Tables` loop.
Check: `TestUsedByAll`, `TestSwiftUsedByKindsAreVocabKinds` pass.

**F-5 — Give the "in use" Property a count in the trash test** (from MNT-3)
Files: `macos/ProvenenciaTests/PropertiesModelTests.swift` (`trashIsOfferedWhenUsedBySeededOrPlugin`).
Do: seed `store.usedByByKind[.property] = ["prop-used": 2]`, build the model with that store, and assert `usedBy(propertyID: "prop-used") == 2` while `canDeleteSelected` stays true.
Check: the test passes.

**F-6 — Typed accessor for the used-by key's kind** (from MNT-4)
Files: `macos/App/Features/Workspace/Session/CatalogQueryKey.swift`, `CatalogQueryRegistry.swift`.
Do: add `var usedByKind: CatalogUsedByKind` beside `citationGraphId`, with the kind precondition there; `.usedBy`'s `load` passes `key.usedByKind`, and its refresh filter compares `$0.usedByKind == kind` (after checking `$0.kind == .usedBy`). Drop the descriptor's own `preconditionFailure`.
Check: `CatalogQueryRegistryTests` and `WorkspaceSessionTests` pass; scripts/check-pr.sh PASS.

Nits ride along if trivial in the same files (CON-4 message text); otherwise leave.

## Round 1 — fix
Head `e2a7aeb64`. Gate PASS (orchestrator run). F-1..F-6 done, one commit each; F-1 passed on first run (missing test, not a bug). CON-4 nit rode along. Deviations: F-6 filter is `$0.kind == .usedBy && $0.usedByKind == kind`; F-4 `UsedByAll` calls `UsedByKind` then discards `tableByKind`'s `ok`.

## Round 2 — review
Reviewers: CON (CON-1 major), MNT (MNT-1 major). Scope `6311cfaeb...e2a7aeb64`. UX and SEC+PRF had no Fix-now blocker or major.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | (round 1) shown-page write test | Resolved | `propertyUsageWhileShownReloadsTheUsedByKeyOnce` |
| MNT-1, CON-2 | MNT, CON | major | (round 1) unreachable FakeStore branch | Resolved | ccc021d3a |
| CON-3, MNT-2, MNT-3, MNT-4 | — | minor | (round 1) minors | Resolved | F-3 d359e0c0a, F-4 374fa710a, F-5 13bf3590a (read by orchestrator), F-6 e2a7aeb64 |

No new findings. Nits (logged): `MNT-6 · impact.go:231-234 · UsedByAll looks up the table twice` · `MNT-7 · CatalogQueryRegistry.swift:391 · comment why the .usedBy kind check guards the accessor`

## Result
Gate PASS at `e2a7aeb64` · `origin/main` unchanged since branch cut · open: none · follow-ups: UX-1 → `docs/ideas/properties-and-terms.md` "A failed \"Used on\" read is silent" (user, 2026-12-02) · to user: —

## Cost
Plan: 3,916 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 224k |
| 1 | CON | opus | 84k |
| 1 | MNT | opus | 98k |
| 1 | UX | opus | 51k |
| 1 | SEC+PRF | opus | 63k |
| 1 fix | implementer | sonnet | 80k |
| 2 | CON | opus | 45k |
| 2 | MNT | opus | 37k |
| | **Total** | | **~682k** |
