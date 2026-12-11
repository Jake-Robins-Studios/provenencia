# Ship log — S20-11 Hidden Source pages count toward the cache cap

**Plan:** [`S20-11-source-pages-cache-cap.md`](S20-11-source-pages-cache-cap.md) · **Branch:** `s20-11-source-pages-cache-cap` · **PR:** #1259
**State:** ready

## Round 0 — implement
Head `11527c1d6`. Fast PASS (lint). Report: version bumped 0.82.2 → 0.82.3 (main was already at 0.82.2, the plan's bump was stale; Landed note records it); `SourceMoveModelTests.makeModel` gained `origin` per T-4; `invalidateAllMatching` test deleted with `invalidateAll(matching:)`.

## Round 1 — review
Gate (beside review): FAIL xcode-test → GATE-1. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN). CON's first dispatch ended before it read the repo (CON-1 "review not completed"); re-dispatched fresh, findings below are the second run's. UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `EvidenceGraphKeyRoutingHostedTests.theCanvasKeysMoveAndOpenTheSelectedCard` fails: `Expectation failed: ready` (line 105), after 12.0 s, first test of its suite, four reviewers running | Fix now → F-1 | gate output. Same failure as S20-26 GATE-4, dropped there as "not reproduced"; second time, so the cause is fixed now, not re-run |
| MNT-1 | MNT | major | `evict(_:ids:)` and `evictHiddenEntities(_:)` are one loop written twice | Fix now → F-2 | verified at `WorkspaceSession.swift:717-734`: bodies differ only by `keyEntity == entity`. D-4's substance (one scan; delete passes one entity, cap passes every entity; both clear `shownOrder`) holds with one function and an optional entity; Call made in review |
| MNT-2, CON-1 | MNT, CON | minor | T-5 tests a copy of `previewSources`' filter, not `previewSources`; AC-3.2 unguarded | Fix now → F-3 | verified: `sourcesOfTypeKeepsOneEntry` calls `session.derived` itself |
| MNT-3 | MNT | minor | `shownOrder` comment lists entity kinds by hand, and "(D-5)" points at an older plan | Fix now → F-4 | verified `WorkspaceSession.swift:33`; stale comment in a file this PR changes |
| CON-2 | CON | nit | Landed note omits the one-commit code landing and `makeModel`'s optional `origin` | Fix now → F-5 | stale doc in a file this PR changes; rides along |

Nits (logged): `MNT-4 · CatalogQueryRegistry.swift:35,79 · default { $0.ownId } written in the property and in make` · `MNT-5 · SourceMoveModelTests oneTargetMemoForEveryOrigin · derivedEntries count == 1 cannot fail for a payload-free case`

### Fix plan 1

**F-1 — `theCanvasKeysMoveAndOpenTheSelectedCard` never gets `ready` on a loaded Mac** (from GATE-1)
Files: `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift:78-112` (`rig()`), `macos/ProvenenciaTests/HostedWindow.swift` only if the cause is there. Skill: `add-swift-test`.
Failing output: `Test theCanvasKeysMoveAndOpenTheSelectedCard() recorded an issue at EvidenceGraphKeyRoutingHostedTests.swift:105:9: Expectation failed: ready` · `failed after 12.042 seconds with 1 issue`. The other eight tests on the same `rig()` passed in the same run; it is the suite's first test. Reproduce alone: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests`.
Do: one try at the cause, no re-runs to "see if it passes" (working rule: no repeat runs for flakes). Find what `ready` (a card view for `personID` in `GraphCanvasDocumentView.items`) waits on between `apply(location:)` and the first layout: which load (the graph's queries through the FakeStore, the model's tasks) must finish before the card exists, and whether `rig()` awaits it or only polls layout for 10 s. Make `rig()` await that work explicitly (settle the session's or model's loads, as `c0a3d01ea` did for the Source page test) so the card's appearance no longer depends on how busy the Mac is; then `eventually` only covers layout. Do not raise the timeout. If the cause is in app code, not the test, stop and report it.
Check: the suite passes alone; report the cause in one line; scripts/lint.sh PASS.

**F-2 — One eviction loop** (from MNT-1)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift`.
Do: replace `evict(_:ids:)` and `evictHiddenEntities(_:)` with one `evictHiddenEntities(_ ids: Set<String>, of entity: CatalogDeletedEntity? = nil)` filtering `entity == nil || keyEntity == entity`; `evictDeleted(by:)` passes its entity, `trimHiddenEntities` passes none. Update the comments that name `evict(_:ids:)` (`release(_:)` says "as in `evict(_:ids:)`"), and any doc line this PR wrote that names the two (`docs/catalog-caches.md`, `docs/macos-client-patterns.md`, `add-workspace-place`, the plan's Landed note). Check: `rg -n "evict\(_:ids:\)|evict\(entity" macos docs .agents` prints nothing outside the plan's Decisions table.
Check: `WorkspaceSessionTests` pass; scripts/lint.sh PASS.

**F-3 — T-5 reads `previewSources`** (from MNT-2, CON-1)
Files: `macos/ProvenenciaTests/WorkspaceSessionTests.swift` (remove `sourcesOfTypeKeepsOneEntry`), `macos/ProvenenciaTests/SourceTypeFormatsModelTests.swift`.
Failing test first: `SourceTypeFormatsModelTests/previewSourcesKeepOneEntryPerType` — two `SourceTypeFormatsModel`s (`t1`, `t2`) on one session, built as that file already builds them (lines ~56, ~255), Sources s1 (t1) and s2 (t2) in the Sources list; `first.previewSources` ids == ["s1"], `second.previewSources` ids == ["s2"], then `first` again == ["s1"]. Prove it red by removing `extra: typeID` from `previewSources` temporarily, then restore.
Check: the test passes; scripts/lint.sh PASS.

**F-4 — `shownOrder` comment** (from MNT-3)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift:33`.
Do: "The entities a shown page's keys are deleted with (`deletedWith`, read by `entityId`), least recently shown first." Drop "(D-5)".
Check: scripts/lint.sh PASS.

**F-5 — Landed note** (from CON-2)
Files: `docs/deployment-plan/spike-20/prs/S20-11-source-pages-cache-cap.md` Landed note.
Do: add that the code landed as one commit and that `makeModel`'s `origin` is optional, defaulting to nil; and F-2's merge of the two eviction functions (supersedes D-4's two names).
Check: scripts/lint.sh PASS (plan-docs).

## Round 1 — fix
Head `9a382d767`. Fast PASS (lint). F-1 to F-5 done. F-1 cause: `rig()` polled layout for 10 s while the graph's queries (started in the view's `.task`, `model.prepare()`) were unawaited; now `mainQueueTurn()` + `session.settleWrites()` (awaits in-flight loads) before `eventually`. Test-only, not shown red (no repeat runs); the full gate confirms. F-3 shown red with `extra: typeID` removed. F-2 sweep: old names left only in the plan's Decisions/Changes tables, the review log and the map scope entry (historical, unchanged).

Read by the orchestrator: GATE-1/F-1 **Resolved** (test-only); MNT-2/CON-1/F-3 **Resolved**; MNT-3/F-4 **Resolved**; CON-2/F-5 **Resolved**.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (Fix-now major MNT-1).

MNT-1 **Resolved** (one `evictHiddenEntities(_:of:)` at `WorkspaceSession.swift:721`; delete passes its entity, cap passes none). No new findings. No Fix plan 2.

## Result
Full gate PASS at `9a382d767` (perf SKIP: only `core/version.go` changed in Go) · open: none · follow-ups: none · to user: none · calls made in review: MNT-1's merged eviction function.

## Cost
Plan: 3,910 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 135k |
| 1 | CON (ended before reading) | opus | 16k |
| 1 | CON | opus | 70k |
| 1 | MNT | opus | 68k |
| 1 | UX | opus | 51k |
| 1 | SEC+PRF | opus | 79k |
| 1 | implementer (fix) | sonnet | 94k |
| 2 | MNT | opus | 39k |
| | **Total** | | **731k** |
