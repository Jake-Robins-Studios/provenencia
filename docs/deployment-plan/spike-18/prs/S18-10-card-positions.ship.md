# Ship log — S18-10 Card positions are their own cached value

**Plan:** [`S18-10-card-positions.md`](S18-10-card-positions.md) · **Branch:** `s18-10-card-positions` · **PR:** #1106
**State:** ready

## Round 0 — implement
Head `497a36bdc`. Gate PASS (orchestrator run). Report deviations: plan Status reads `Landed in #1106 (2026-12-02)`; T-2 builds its own deletable Source (fixture Source is in use); `groupModel()` made async and awaits `session.settleWrites()` (a place load in flight overwrote the moved cell), 10 callers async; `arrowRequestsMoveOfSelectedSubject` and `aMoveWaitsForTheLiveCells` seed extra state; Swift work landed as one commit, not one per behavior.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). Base `df46e8d10`, head `497a36bdc`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | blocker | A no-op confirming patch leaves a pre-write positions read in flight; it lands last and snaps the dropped card back | Fix now → F-1 | verified: `WorkspaceSession.swift` `replaceValue` returns at `guard install(handle)` before `inFlight[key]?.task.cancel()` / `revalidate`; `groupModel()` `settleWrites()` (db7121717) hides it. D-4's rationale ("cancels an older in-flight read") holds only when `change` returns true |
| UX-1 | UX | major | A failed positions read refuses every move with no callout or retry | Fix now → F-2 | verified: `allowsCardMoves` reads positions `hasValue`; `graphReadError`, `isRereadingGraph`, `graphReadFailureRevision`, `readGraphAgain` read `graphKey` only. Small, agreed (existing callout and Retry, no string) |
| UX-2 | UX | minor | A drop before the positions land snaps back silently | Fix now → F-2 | same surface: the positions first read counts in the canvas's loading state |
| MNT-1 | MNT | major | The four placed-graph keys are listed twice (`placedEvidenceGraphKeys`, `EvidenceGraphSnapshotKeys`); doc comment says "three reads" | Fix now → F-3 | same-pass cleanup; both lists added/changed by this PR |
| MNT-2 | MNT | major | "evidenceGraphSnapshot" names the content while `cachedEvidenceGraphSnapshot` returns the placed value | To user → Fix now → F-5 | the names are D-3's; user (2026-12-02): "Rename them" |
| MNT-3 | MNT | minor | Position-to-cell index built three times with two duplicate rules | Fix now → F-4 | small, in code this PR adds |
| SEC+PRF | — | — | No findings | — | — |

Nits (logged): `CON-2 · EvidenceGraphModelTests aDropRebuildsNoCardText · AC-1.2 "in order" not asserted (covered by moveSubjectsPatchesEachCellAndPersistsInOrder)`

### Fix plan 1
**F-1 — A confirming patch that changes nothing still restarts an in-flight read** (from CON-1)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift` (`replaceValue`), `macos/ProvenenciaTests/FakeStore*.swift` (a hold in `listSubjectPositions` after its state read), `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`. Skill: `add-swift-test`.
Failing test first: `EvidenceGraphModelTests` `aDropDuringAPositionsReloadKeepsTheMovedCell` — model prepared; positions load in flight; `commitDrag` moves s1 to (3,1); the restarted read takes the old cell and is held; await the write; release the hold; settle → `displaySnapshot` s1 is at (3,1) (today (0,0)).
Do: in `replaceValue`, when `install` returns false and `hadInFlight`, still `bumpGeneration`, cancel, and `revalidate(key)` without touching the value or the revision — what its doc comment already promises. Then remove the `settleWrites()` workaround from `groupModel()` (db7121717) and make its callers sync again if nothing else needs async; the group-move tests must pass without it. Note on the plan's Landed note that D-4's "cancels an older in-flight read" now holds for the no-op confirm too.
Check: the new test, `commitGroupDragSnapsEachCard`, `moveSubjectsPatchesEachCellAndPersistsInOrder`, `aDropRebuildsNoCardText` (counts unchanged) pass; scripts/check-pr.sh PASS.

**F-2 — The canvas's read-error and loading state cover the positions key** (from UX-1, UX-2)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift`, `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`.
Failing test first: `EvidenceGraphModelTests` `aFailedPositionsReadShowsTheCallout` — rows read succeeds, positions read fails → `graphReadError` non-nil; `readGraphAgain()` rereads the positions key and, once it succeeds, `allowsCardMoves` is true.
Do: `graphReadError` returns the rows handle's `noticeError`, else the positions handle's; `isRereadingGraph` and `graphReadFailureRevision` include the positions handle; `readGraphAgain` also rereads `positionsKey` when its handle failed; the positions first read counts as loading wherever the rows first read does. No new string.
Check: the test passes; scripts/check-pr.sh PASS.

**F-3 — One declaration of a placed graph's keys** (from MNT-1)
Files: `CatalogQueryKey.swift`, `WorkspaceSession+EvidenceGraphs.swift`, `PlaceRegistry.swift`.
Do: move `EvidenceGraphSnapshotKeys` (non-private) beside the key factories in `CatalogQueryKey.swift`, add `var all: [CatalogQueryKey] { [rows, positions, properties, rules] }`; `placedEvidenceGraphKeys` returns `EvidenceGraphSnapshotKeys(…).all`; delete `evidenceGraphSnapshotKeys(graphID:)`'s second construction (it calls the one constructor). Fix the doc comment: the content's inputs read rows, properties and rules; the placed snapshot adds positions.
Check: `grep -rn "evidenceGraphPositions(" macos/App` prints only the key's factory/case and the `EvidenceGraphSnapshotKeys` constructor (plus `EvidenceGraphModel.positionsKey` if it builds its own — make it read the struct too); `PlaceRegistryTests` pass; scripts/check-pr.sh PASS.

**F-4 — One Subject-position-to-cell index** (from MNT-3)
Files: `CatalogQueryRegistry.swift`, `EvidenceGraphSnapshot.swift`, `EvidenceGraphModelTests.swift` (`groupModel()` seed).
Do: add `cellsBySubject` on `[CatalogSubjectPosition]` → `[String: CatalogGridCell]` (first wins on a duplicate) beside `CatalogGridCell`; use it in the positions load, `build`'s lookup and the test seed.
Check: `grep -rn "uniqueKeysWithValues\|uniquingKeysWith" macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` prints no position index; scripts/check-pr.sh PASS.

**F-5 — One name per value: content and placed snapshot** (from MNT-2; user, 2026-12-02: "Rename them")
Files: `WorkspaceSession+Derived.swift`, `WorkspaceSession+EvidenceGraphs.swift`, `EvidenceGraphModel.swift`, `CitationComposerContext.swift`, any other app caller; their tests; `docs/macos-client-patterns.md` rule 5; `docs/catalog-caches.md` "Derived values" row; the plan's Landed note.
Do: content → `DerivedValueID.evidenceGraphContent(graphID:)`, sync reader `evidenceGraphContent(graphID:)`, async reader `evidenceGraphContent(graphID:) async` (Promote, Unpromote). Placed → `DerivedValueID.placedEvidenceGraphSnapshot(graphID:)` and its reader `placedEvidenceGraphSnapshot(graphID:)` (replacing `cachedEvidenceGraphSnapshot`). No behavior change. Record in the plan's Landed note that this supersedes D-3's names (user call in review).
Check: `grep -rnE "\bevidenceGraphSnapshot\(|cachedEvidenceGraphSnapshot" macos docs/*.md .agents` prints nothing; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `d64d717cb`. Gate PASS (orchestrator run). F-1 to F-5 done (commits `1c73ec68e`, `182e4683f`, `313aa89bd`, `455527029`, `d64d717cb`); F-1 and F-2 red first. Deviations: F-1 `replaceValue` restarts an in-flight read on an unchanged patch without touching value/revision, `settleWrites()` workaround reverted, new `FakeStore.listSubjectPositionsHold`; F-2 `graphReadFailureRevision` sums both handles, new `FakeStore.listSubjectPositionsError`; F-4 `cellsBySubject` in `GenealogyStore.swift`; F-5 sync and async readers share `evidenceGraphContent(graphID:)`, the async one picks the sync overload through a typed reference; `catalog-caches.md` named neither, unchanged.
MNT-3 (minor): **Resolved** — orchestrator read `455527029`: `cellsBySubject` is the one index, used by the positions load, `build` and the `groupModel()` seed.

## Round 2 — review
Reviewers: CON, MNT, UX (each had a Fix-now blocker or major). Scope `497a36bdc...d64d717cb`. SEC+PRF not sent (no round-1 finding).

Round-1 status: CON-1 snap-back fixed but see CON-3 · UX-1 Resolved · MNT-1 Resolved · MNT-2 Resolved · MNT-3 Resolved · UX-2 **Not resolved**: `isRereadingGraph` drives only the read-error callout's spinner (`EvidenceGraphView.swift:301`); the canvas's loading state does not count the positions first read.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-3 | CON | blocker | An unchanged patch cancels an in-flight reload and never restarts it; the handle reads forever | Fix now → F-6 | verified: `replaceValue` skips `markStale()` when `!changed`; `beginLoading(keepingValue:)` already cleared `isStale`, so `ensureQuery`'s first guard returns the ready handle and starts no read. Hits every `patchCached` caller |
| UX-2 | UX | minor | A drop before the positions land snaps back silently (not resolved by F-2) | Follow-up | a loading state for the gap needs a call D-2 did not make (cards draw from the rows' cells before positions land); ask the user |

Nits (logged): `MNT-4 · WorkspaceSession+EvidenceGraphs.swift:166 · evidenceGraphSnapshotKeys(graphID:) only forwards; inline it` · `MNT-5 · WorkspaceSession+EvidenceGraphs.swift:215 · sync and async readers share a name, so the async one calls the sync through a typed reference`

### Fix plan 2
**F-6 — Any patch with a read in flight restarts it** (from CON-3)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift` (`replaceValue`), `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`.
Failing test first: `EvidenceGraphModelTests` `aPatchThatChangesNothingRestartsTheReadInFlight` — positions read held after taking s1 at (0,0); the store moves s1 to (5,5); a `patchCached` whose change returns false; release → `waitUntil { !handle.isFetching }` and the value is (5,5). (Test body is in the CON-3 finding; the orchestrator will not paste it here — write it from this description with the PR's `listSubjectPositionsHold`.)
Do: in `replaceValue`, when `hadInFlight`, call `handle.markStale()` then `revalidate(key)` whether or not the patch changed anything (`markStale` touches neither value nor revision; `beginLoading` clears it). Keep `if changed, clearStale { handle.clearStale() }` before it. Fix the doc comment to match.
Check: the new test, `aDropDuringAPositionsReloadKeepsTheMovedCell`, the group-move tests, `aDropRebuildsNoCardText` (counts unchanged) and `setQueryValueRestartsInFlightLoad` pass; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `21948b1ad`. F-6 done, red first (`aPatchThatChangesNothingRestartsTheReadInFlight`). Merged `origin/main` (`2f93ada09`; map-row conflict on S18-09/S18-10 resolved: main's S18-09 row, this PR's S18-10 row).
Gate **FAIL** at `2f93ada09` (code identical to `21948b1ad`): xcode-test, `SourcePageModelTests` `aFailedFirstReadStaysAndTryAgainReads`, `noPageDropBeforeTheRead`, `aFailedReloadKeepsTheRows` (each a `waitUntil` timeout). The suite passes run alone. Gates at `497a36bdc` and `d64d717cb` passed, so F-6 (every patch with a read in flight restarts it) is the suspect: a restart may consume a one-shot scripted failure or hold.

### Gate fix 1
**G-1 — SourcePageModelTests fail in the full run after F-6**
Find the cause (read the tests and what F-6 changes for them; no repeat runs). If F-6 restarts a read the test scripted to fail or hold, decide whether the app behavior is right (a read that began before a write must not land last) and make the test deterministic around it; if the app behavior is wrong, fix `replaceValue`. Report which.
Check: the full `scripts/check-pr.sh` PASS.

## Round 2 — gate fix
Head `2786a0e59`. Gate PASS (orchestrator run, against `72c3a5bd7`). G-1: not F-6 — the three tests patch nothing; each `waitUntil` (2s deadline) timed out while the full parallel run starved the main actor (every test in the batch ~10.1s). Their 5 waits now use `waitForEvent` (no deadline, as `QueryHandleWaiting.swift` documents for events the code always reaches). Test-only change; `replaceValue` untouched.

## Result
Gate PASS at `2786a0e59` · open: none · follow-ups: UX-2 (a drop before the positions land snaps back with no loading sign) · to user: MNT-2 (answered: rename)

## Cost
Plan: 4,361 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 237k |
| 1 | CON | opus | 100k |
| 1 | MNT | opus | 103k |
| 1 | UX | opus | 57k |
| 1 | SEC+PRF | opus | 71k |
| 1 | implementer (fix) | sonnet | 143k |
| 2 | CON | opus | 68k |
| 2 | MNT | opus | 43k |
| 2 | UX | opus | 36k |
| 2 | implementer (fix) | sonnet | 83k |
| 2 | implementer (gate fix) | sonnet | 84k |
| | **Total** | | **1,025k** |
