# Ship log — S19-23 An Observation write patches its graph

**Plan:** [`S19-23-observation-write-patches-graph.md`](S19-23-observation-write-patches-graph.md) · **Branch:** `s19-23-observation-write-patches-graph` · **PR:** #1215
**State:** ready

## Round 0 — implement
Head `e15a64115`. Lint PASS. Report deviations: (1) `CatalogQueryRegistryTests.invalidationsComeFromRegistrySpecs` expected slots changed to `[.reloadedEvidenceGraphs, .anyOf([.patchedEvidenceGraphs, .touchedHandles])]` (not in §8; implementer judged it not the last stop condition); (2) `observations.Update` now returns `Observation`, so closure types changed in eight Go test packages; (3) T-1 `TestDeleteSubject` deletes a bridge Subject; (4) T-7–T-9 show the graph via `apply(location:)`, not `session.query`; (5) `observationstest.go` untouched; version 0.76.3. Swift suites other than CatalogQueryRegistryTests not re-run after deviation (1)'s fix; the gate covers them.

## Round 1 — review
Gate (beside review): PASS (no perf) at `e15a64115` (go-test 82s, go-verify 175s, xcode-test 103s). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). Verdicts: CON clean, UX clean, SEC+PRF clean (PRF-1 to decide), MNT changes needed.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `ListByCitation`/`ListBySubject` (the SQL `Listed` builder) have no production caller after `listedWritten` moved to the graph builder; ~20 test sites check a path production no longer serves | Fix now → F-1 | verified: `grep` finds only the two definitions outside tests; base had `listedWritten` at `api/ffi/handlers/observations.go:399`. Same-pass cleanup: this PR changed a caller of the second builder. Supersedes the plan's §6 Deletes line "`ListByCitation` and `ListBySubject` stay" |
| PRF-1 | PRF | minor | A member-handle write now runs a titles re-read (2 FFI reads) on every warmed hidden graph holding the handle; base marked them stale | Fix now → F-2 | verified: `WorkspaceSession.apply` `.run` loop has no visibility check; `mergedPart` `dependsOn` concerns any key with a value. Small, agreed (hidden keys go stale, `macos-client-patterns` rule 5), reversible. Call made in review |
| MNT-2 | MNT | minor | `applyPatches` doc and `awaiting` local still name only the first-load reason for `.needsReload` | Fix now → F-3 | verified `WorkspaceSession.swift:377,397,514-532` |
| UX-1 | MNT (routed) | minor | `refreshCached` doc says only `merged` and `mergedRows` call it; `mergedPart` does too | Fix now → F-3 | stale comment in a changed file |
| MNT-3 | MNT | nit → cleanup | `applyPatches` recomputes slot ids instead of reading through the new `reportedIDs(of:in:cache:)` | Fix now → F-3 | same-pass cleanup: third reader of the helper this PR adds |
| CON-1 | CON | nit → doc | T-12 shipped as new test `patchedGraphKeepsItsRowsAndCells`, not an extension of `evidenceGraphEffectsReloadOnlyThatGraph`; Landed note omits it | Fix now → F-4 | stale Landed note in a changed file |

Nits (logged): `MNT-4 · EvidenceGraphSnapshot.swift:455 · EvidenceGraphTitles holds memberships, not titles; rename or doc why`

### Fix plan 1

**F-1 — One Observation `Listed` builder: tests read the graph's rows** (from MNT-1)
Files: `core/database/observations/observations.go`, `core/database/observations/observationstest/`, and the test call sites: `core/database/observations/observations_test.go`, `api/ffi/handlers/citations_test.go`, `core/database/autoreconciler/autoreconciler_test.go`, `core/database/promotealign/memo_test.go`, `core/database/promotealign/promotealign_test.go`, `core/search/handles_test.go`, `core/database/deleteimpact/impact_test.go`, `core/database/promote/bridges_test.go`.
Failing test first: none (test-only move); the moved tests must pass unchanged in what they assert.
Do: add one test reader in `observationstest` built on `graphfill.EvidenceGraph` (the rows production serves, as `listedProtosFromGraph` in `api/ffi/handlers/source_read.go` reads them), filtered by Citation or Subject. Move every call site onto it. At `observations_test.go:374` check the `Observation` `Update` returns instead of reading back. Then delete `ListBySubject`, `ListByCitation`, `sqlListSelect`, `sqlListBySubject`, `sqlListByCitation`, `scanListed` and `hydrateNameValues` (and `Listed` itself if nothing else uses it). Record in the plan's Landed note that this supersedes the §6 Deletes line.
Stop if: a call site asserts something the graph rows do not carry, `observationstest` cannot import `graphfill` without a cycle, or a Subject's Observations span more than one graph. Report which, with path and line; do not keep a second builder.
Check: `rg -n "ListByCitation\(|ListBySubject\(|scanListed|hydrateNameValues|sqlListSelect" --glob '*.go'` prints nothing; the eight packages' tests pass via `scripts/test.sh go`; scripts/lint.sh PASS.

**F-2 — A hidden graph reached only by a member handle goes stale** (from PRF-1)
Files: `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` (`.evidenceGraph` refreshes), `WorkspaceSession.swift` or `CatalogQueryRefresh.swift` only if the mechanism needs it; `macos/ProvenenciaTests/WorkspaceSessionTests.swift` (`evidenceGraphRereadsTitlesForItsMemberHandles`) or `CatalogQueryRegistryTests.swift`.
Failing test first: a warmed **hidden** graph `g-1` with member `e-member`; `apply(handles: ["e-member"])` → `listSubjectMemberships` calls == 0 and the key is stale. Red today (1 call).
Do: the titles `mergedPart` runs for a visible graph, and for a hidden graph only when the write patched its own id; a hidden graph reached only through `.touchedHandles` takes its hidden policy (`.markStale`), as base did through `.followsInputHandles`. Reuse the existing hidden-policy path (`applyHiddenPolicy(to:)` / `applyHiddenPolicy(followsValue:)`); do not add a second visibility check beside it. Keep T-9's visible cases passing. Update `invalidationsComeFromRegistrySpecs` if the declared slots change.
Check: the new test passes; T-9 passes; scripts/lint.sh PASS.

**F-3 — `needsReload` names and refresh docs** (from MNT-2, UX-1, MNT-3)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift`.
Do: rename `applyPatches`'s `awaiting` local and its use in `apply` to `needsReload`; doc: "Returns the keys a patch answered `.needsReload` for (first load in flight, or a write the mutation does not cover)". Fix `refreshCached`'s doc to name `mergedPart` among its callers. Have `applyPatches` read slot ids through `reportedIDs(of:in:cache:)` like the `.run` loop and `revalidatedKeys`.
Check: `grep -n "awaiting" macos/App/Features/Workspace/Session/WorkspaceSession.swift` prints nothing; scripts/lint.sh PASS.

**F-4 — Landed note** (from CON-1)
Files: `docs/deployment-plan/spike-19/prs/S19-23-observation-write-patches-graph.md`.
Do: add to the Landed note that T-12 is the new test `patchedGraphKeepsItsRowsAndCells`, not an extension of `evidenceGraphEffectsReloadOnlyThatGraph`; and the F-1 and F-2 changes.
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `cb0208cd0`. Lint PASS; targeted Go packages and `CatalogQueryRegistryTests` + `WorkspaceSessionTests` pass. F-1 to F-4 done. Deviations: (1) the graph-row → `Listed` projection moved from `api/ffi/handlers/source_read.go` (`listedFromSource`) to `graphfill.ListedRows`, shared by the handlers and the new `observationstest.ListByCitation`/`ListBySubject`; (2) `core/database/citations/citations_test.go` (internal package; `graphfill` and `observationstest` import `citations`) reads raw rows through a test helper over `observationrow.Scan`, no `Listed` builder kept; (3) F-2 adds `hiddenRunsFor` to `CatalogQueryRefresh`/`mergedPart`; a hidden graph runs titles only for its own id, else falls into the existing fallback → `applyHiddenPolicy(to:)`. Failing test `hiddenEvidenceGraphGoesStaleForItsMemberHandles` red then green.

Read by orchestrator: PRF-1 **Resolved** (`WorkspaceSession.apply` `runsNow` gate, one fallback path); MNT-2, UX-1, MNT-3 **Resolved** (rename, both docs, `reportedIDs`); CON-1 **Resolved** (Landed note). Deviation (2) accepted: a test-only raw-row read, not a second `Listed` builder.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1 major), scope `e15a64115...cb0208cd0`.

MNT-1 **Resolved** (reviewer: one projection, `graphfill.ListedRows`; no production caller of the deleted SQL path).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-R2-1 | MNT | minor | F-2 made guidance false: `add-workspace-place/SKILL.md:63` and `docs/macos-client-patterns.md:90` say a `.run` runs on a hidden key "on screen or not"; the skill's `mergedPart` signature lacks `hiddenRunsFor` | Fix now → F-5 | stale guidance this PR made false; small, agreed |
| MNT-R2-2 | MNT | minor | `source_read.go` `listedRows` and `observationstest.go` `listWhere` both filter `eg.Observations` by `keep` then call `graphfill.ListedRows` | Fix now → F-6 | same-pass cleanup of a copy this PR adds |

### Fix plan 2

**F-5 — Guidance names `hiddenRunsFor`** (from MNT-R2-1)
Files: `.agents/skills/add-workspace-place/SKILL.md`, `docs/macos-client-patterns.md`.
Do: in both, say a `.run` runs on a hidden key unless it declares `hiddenRunsFor`; then a hidden key runs only for the ids it names and otherwise takes its hidden policy. Add `hiddenRunsFor:` to the skill's `mergedPart` signature.
Check: scripts/lint.sh PASS (guidance-names).

**F-6 — One keep-then-project helper in `graphfill`** (from MNT-R2-2)
Files: `core/database/graphfill/listed.go`, `api/ffi/handlers/source_read.go`, `core/database/observations/observationstest/observationstest.go`.
Do: give `graphfill` the keep form (e.g. `ListedRowsOf(g *graphcache.Graph, eg graphcache.EvidenceGraph, keep func(...) bool)`) that filters `eg.Observations` and projects with `graphcache.SubjectLabels(eg.Subjects)`. Move `listedRows` callers and `listWhere` onto it; delete the handlers' one-caller wrapper if nothing else needs it.
Check: `grep -rn "SubjectLabels(eg.Subjects)" api core` prints only `graphfill/listed.go`; `scripts/test.sh go ./api/ffi/handlers ./core/database/observations/... ./core/database/graphfill`; scripts/lint.sh PASS.

## Round 2 — fix
Head `5c10497fd`. Lint PASS; handlers, observations, graphfill tests pass. F-5 (`a83802037`), F-6 (`5c10497fd`, `graphfill.ListedRowsOf`) done. Read by orchestrator: MNT-R2-1, MNT-R2-2 **Resolved**.

## Finish
Merged `origin/main` (`927e3d87f`, S20-04 plan docs only) → `6f4172f5f`. Full gate: lint and test PASS (go-verify 173s, xcode-test 101s); go-perf did not run: "the Mac is busy (CPU 53% after waiting 62s)". Not a gate failure; asked the user. The Mac read 18–31% at idle afterward: the busy reading was the Xcode suite winding down. At the user's request, `3f3372ba5` makes `scripts/gate.sh` run perf right after lint, before test.sh.
Full gate at `3f3372ba5`: **PASS** (go-perf 415s after a short busy wait at 58%; xcode-test 92s).

## Result
Gate PASS · open: none · follow-ups: none · to user: — · calls made in review: hidden graph goes stale on a member-handle write (`hiddenRunsFor`); SQL `Listed` builder deleted, superseding the plan's Deletes line.

## Cost
Plan: 5,137 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 283k |
| 1 | CON | opus | 111k |
| 1 | MNT | opus | 92k |
| 1 | UX | opus | 71k |
| 1 | SEC+PRF | opus | 89k |
| 1 | implementer (fix) | sonnet | 141k |
| 2 | MNT | opus | 70k |
| 2 | implementer (fix) | sonnet | 83k |
