# Ship log — S19-32 Picture drawing leaves the composer

**Plan:** [`S19-32-picture-drawing-model.md`](S19-32-picture-drawing-model.md) · **Branch:** `s19-32-picture-drawing-model` · **PR:** #1257
**State:** ready

## Round 0 — implement
Head `3951a0536`. Lint PASS. Report: `depictionDrawingInput` internal, not private (STEP-3: `init` in another file attaches it); old names left in `spike-19/deployment-plan.md` lines 77 and 353 (plan history, outside the sweep); version 0.82.2 as its own commit. Recorded in the plan's Landed note.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | minor | Empty `ArtifactLocatorCapabilities` built by hand in `DepictionDrawing.unattachedInput` and `ObservationVocabulary.rowPropertyOptions`, beside `ArtifactViewerKind.unsupported` | Fix now → F-1 | same-pass cleanup: this PR adds a copy; verified `DepictionDrawing.swift:171` |
| MNT-2 | MNT | minor | Third private rectangle-region test helper beside `RegionFixtures` | Fix now → F-2 | same-pass cleanup: this PR adds the third copy |
| CON-1 | CON | minor | T-1/T-3 `canStartDrawing` / `drawBlocked` asserts pass without `needsPage` / the draft term (unloaded viewer, `canCut` false) | Fix now → F-3 | minor in a file this PR adds; traced `DepictionDrawing.swift:291` |
| CON-2 | CON | nit → minor | `canStartDrawing` lost the moved "one rule for setting a depiction region" doc line (STEP-2: move as is) | Fix now → F-4 | stale comment in a file this PR adds; base `CitationComposerModel+Depiction.swift:364` |
| CON-3 | CON | nit → minor | Binding working rule "One Observation entry model" (`deployment-plan.md:77`) still names the old members in `CitationComposerModel+Depiction`; S19-12's planner reads it | Fix now → F-5 | small, agreed doc fix; the rule binds S19-12 |
| MNT-6 | MNT | nit | `DepictionCaptionState` reads `L10n.CitationComposer.*` keys from a model the card sheet hosts | Later PR | written into S19-16's map scope entry (Ships) |

Nits (logged): `MNT-3 · CitationComposerModel+Depiction.swift:136 · double blank line before MARK` · `MNT-4 · DepictionDrawing.swift:197 · savedDraft != nil redundant beside isRedrawn` · `MNT-5 · DepictionDrawing.swift:121 · needsPage passes placeholder viewerPage: 0`

### Fix plan 1

**F-1 — One named empty locator capabilities** (from MNT-1)
Files: `macos/App/Features/ArtifactViewer/ArtifactViewerKind.swift`, `macos/App/Features/Catalog/ObservationEntry/DepictionDrawing.swift`, `macos/App/Features/Catalog/ObservationEntry/ObservationVocabulary.swift`.
Do: add `static let none` on `ArtifactLocatorCapabilities` (all four fields false); `ArtifactViewerKind.unsupported` returns it; `DepictionDrawing.unattachedInput` and `ObservationVocabulary.rowPropertyOptions` (`noCapabilities`) use it.
Check: `grep -rn "supportsPageLocator: false, supportsRegionLocator: false" macos/App` prints only the `none` definition (the multi-line form: `grep -rn -A1 "supportsPageLocator: false" macos/App` shows only `none` with every field false); scripts/lint.sh PASS.

**F-2 — `RegionFixtures.rectangle`** (from MNT-2)
Files: `macos/ProvenenciaTests/RegionFixtures.swift`, `DepictionDrawingTests.swift`, `CitationComposerDepictionTests.swift`, `ArtifactRegionCropTests.swift`.
Do: add `static func rectangle(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> ArtifactRegionDraft` wrapping `ArtifactRegionDraft(kind: .rectangle, points: ArtifactRegionGeometry.rectanglePoints(from:to:))`; delete the three private wrappers (`DepictionDrawingTests.rect`, `CitationComposerDepictionTests.rect`, `ArtifactRegionCropTests.rectangle`) and call the fixture.
Check: `grep -rn "rectanglePoints(" macos/ProvenenciaTests` prints only `RegionFixtures.swift`; the three suites pass; scripts/lint.sh PASS.

**F-3 — Model tests prove the rule they name** (from CON-1)
Files: `macos/ProvenenciaTests/DepictionDrawingTests.swift`.
Failing test first: the tests use an unloaded viewer, so `canCut` is false and hides the `needsPage` and draft terms. Add assertions that fail when either term is removed:
- `needsPage` in `drawBlocked`: use an input whose viewer state lets `canCut` be true (load the fixture viewer the composer tests load, or whatever `CitationComposerDepictionTests` uses for its loaded-PDF case), with `isBlocked: false` and `needsPage` true; expect `drawBlocked` true. If no loaded viewer is reachable from the model test, say so in the report and add a comment on `blockedAndStamped` naming the composer case (`CitationComposerDepictionTests`, the `startDepictionDrawing` with a loaded PDF) that covers it.
- the draft term in `canStartDrawing`: two inputs that differ only in `draft` (nil vs set), same viewer, `isBlocked: false`, `needsPage` false; expect `canStartDrawing` to differ (needs `canCut` true, as above; same fallback).
- D-9: an `isBlocked: true` input with a draft; `commit(rect)` returns an empty `DepictionCommit`.
Confirm red by deleting the term locally; restore before committing.
Check: `DepictionDrawingTests` passes; scripts/lint.sh PASS.

**F-4 — Restore the moved doc line** (from CON-2)
Files: `macos/App/Features/Catalog/ObservationEntry/DepictionDrawing.swift:282`.
Do: the doc comment on `canStartDrawing` says, as the base did, that it is the one rule for setting a depiction region: Draw, the two region buttons and the composer's `prepareDepictionRegion()` read it, and the Tab order reads `drawBlocked`. Name the members as they are now.
Check: scripts/lint.sh PASS.

**F-5 — The binding working rule names the moved members** (from CON-3)
Files: `docs/deployment-plan/spike-19/deployment-plan.md:77`.
Do: in "One Observation entry model, not a copy", replace "The depiction draft (`depictionPageCheck`, `depictionNeedsCut`, `viewerRegionTools`, `depictionImageBlocksSave` in `CitationComposerModel+Depiction`) leaves for a model the picture sheet hosts (S19-32)." with "The depiction rules (`DepictionDrawingInput.pageCheck`, the cut, `DepictionDrawing.regionTools`, `imageBlocksSave`) live in `DepictionDrawing` (`Features/Catalog/ObservationEntry/`, S19-32), which the picture sheet hosts." Leave the rest of the rule as is.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/deployment-plan.md` 0 errors; scripts/lint.sh PASS.


## Round 1 — fix
Head `77d3437a7`. Lint PASS; `DepictionDrawingTests`, `CitationComposerDepictionTests`, `ArtifactRegionCropTests` pass (69). F-1 to F-5 done. F-3 red-checked by removing the draft, `isBlocked` and `needsPage` terms (5 issues), via `eachTermAloneStopsDrawing` with a loaded PDF viewer and `blockedHostCommitsNothing`. F-4 landed in the F-1 commit.

## Round 2 — review
None: no Fix-now blocker or major in round 1. Orchestrator read the fix commits: MNT-1, MNT-2, CON-1, CON-2, CON-3 **Resolved** (the remaining `rectanglePoints(` calls in `CitationAutoTranscribeTests` and `ArtifactRegionGeometryTests` are inline geometry, not wrappers).

## Full gate 1
Head `77d3437a7`, `main` unmoved. FAIL xcode-test (perf SKIP: no Go change) → GATE-1.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `CatalogQueryRegistryTests.addingVocabularyLeavesCachedSourcePagesAlone` fails: `store.heldCatalogProjectDir == nil` is false | Fix now → F-6 | gate output; file untouched by this PR, passed in the round-1 gate on `3951a0536` |

### Fix plan 2

**F-6 — Make `addingVocabularyLeavesCachedSourcePagesAlone` deterministic** (from GATE-1)
Files: `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` (test at about line 1430); the fake or session test helpers only if the cause is there.
Failing output:
```
Test addingVocabularyLeavesCachedSourcePagesAlone() recorded an issue at CatalogQueryRegistryTests.swift:1471:9: Expectation failed: store.heldCatalogProjectDir == nil
  store.heldCatalogProjectDir → "/tmp/catalog-query-registry.provenencia"
```
Reproduce alone: `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests/addingVocabularyLeavesCachedSourcePagesAlone()` (passes alone most of the time; it failed in the full suite under load).
Do: find what opens the catalog between the last `store.heldCatalogProjectDir = nil` and the `#expect`: a load still in flight from the `session.apply(CatalogWriteEffects…)` or the location's visible keys (not `fieldsHandle`, which was awaited). Wait for that work deterministically before resetting `heldCatalogProjectDir` (e.g. `await session.settleWrites()` and await every handle or in-flight load the apply started, with an existing helper), so the final check sees only what the re-query does. Do not add retries, sleeps, or repeat runs; do not weaken the assertion. If the cause is a real product race (the re-query of a cached page does open the catalog), stop and report it.
Check: the test passes alone and in `scripts/test.sh swift`; explain the cause in the report; scripts/lint.sh PASS.

## Fix 2 — gate
Head `c0a3d01ea`. Lint PASS; `CatalogQueryRegistryTests` pass. Cause: after the `apply`, the test awaited only `fieldsHandle`; other loads the apply started opened the catalog after the reset, under load. Fix: `await session.settleWrites()` (awaits every tracked and in-flight task) before the reset; assertion unchanged. Not reproduced red locally (load-only). Test-only, read by the orchestrator: GATE-1 **Resolved**.

## Full gate 2
Head `c0a3d01ea`, `main` unmoved. Gate PASS (perf SKIP: no change under `api/`, `core/` beyond `version.go`, or the perf scripts).

## Result
Gate PASS · open: none · follow-ups: none · later PR: MNT-6 → S19-16 · to user: —

## Cost
Plan: 3,799 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 130k |
| 1 | CON | opus | 88k |
| 1 | MNT | opus | 85k |
| 1 | UX | opus | 60k |
| 1 | SEC+PRF | opus | 69k |
| 1F | implementer | sonnet | 93k |
| G1 | implementer | sonnet | 66k |
| | **Total** | | **691k** |
