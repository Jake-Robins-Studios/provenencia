# S18-15 — Closing a project waits for its running call

**Status:** Landed in #1137 (2026-12-04)
**Landed:** T-1 rows (a) and (b) sleep 300 ms after starting the second `Do` before the release, not release at once: `database.Open` waits 100 ms for the lock, so a shorter hold lets the old code pass. `WorkspaceView` sets `closeWorkspace` through a local `attached` constant (a `[weak session]` capture of the `@State` warns). `trackWrite` returns its task so `loadOpeningReads()` can await it. The version is 0.70.1. Built on `1664da7c0`; the §4 rows still held.
**Spike / slice:** Spike 18 · Batch 4 — Opening and closing a project
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the engine's close order and the workspace cache's teardown draw nothing)
**Board:** —
**Depends on:** S18-14 (landed [#1129](https://github.com/Jake-Robins-Studios/provenencia/pull/1129))
**Blocks:** —
**Branch:** `s18-15-close-waits-for-running-call`
**Version bump:** patch — a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** audit [M2 and L5](../app-audit.md#m2--closing-a-project-while-a-call-runs-makes-the-next-open-fail); working rules "(Batch 4) A session closes before it is forgotten", "(Batch 11) The fake holds data, not rules"; the map's scope entry for S18-15, with "From S18-14 review (PRF-1)"; S18-14's [plan](S18-14-close-project-and-sign-out-asks.md) D-4 and its [ship log](S18-14-close-project-and-sign-out-asks.ship.md) PRF-1
**Planned:** 2026-12-03 against `main` @ `f1da959`
**Review:** [`S18-15-close-waits-for-running-call.review.md`](S18-15-close-waits-for-running-call.review.md) — Fits — Ready with changes; two rounds; no blocker open

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

Leaving a project and opening it again at once never says it is already open, and a project left behind is not reopened by the workspace's own late loads. The engine closes a held catalog before it forgets it, so a call that arrives meanwhile waits and then reopens. The workspace's cache closes when the researcher leaves: it cancels its loads and refreshes and starts no store call afterwards. Close Project and Sign out wait for that close before they read the chosen folder or reset, so the session Close Project's read opens stays open for Continue.

**Why now.** Bar 8's last sentence. Audit M2: `Close` forgets a session before it closes it, so a `Do` in between opens a second catalog and fails with `catalog.already_open`. Audit L5: `WorkspaceSession` has no close. S18-14's review (PRF-1): the workspace's `onDisappear` close is unordered against Close Project's read and can drop the session that read warmed.

**What stays.** `Do`'s contract (overlapping calls queue; a call after a close reopens). Close Project's and Sign out's effect and copy. Feature code that calls the store directly.

## 2. User stories

**US-1.** As a researcher, when I close a project while a call is running and open it again at once, it opens.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A `Do` holds project P; `Close(P)` is called; a second `Do(P)` starts while the first still runs | The second `Do` waits, then succeeds once the first returns; no `catalog.already_open` |
| AC-1.2 | Same, with `CloseAll()` in place of `Close(P)` | Same |
| AC-1.3 | `Close(P)` has returned | P is not in the registry; the next `Do(P)` opens a new catalog and succeeds |

**US-2.** As a researcher, when I leave the workspace, it stops reading the project.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A key's load is queued and the session closes in the same main-actor turn | The load never calls the store |
| AC-2.2 | A key's load is in flight (held) when the session closes; the hold is released | `close()` returns only after that load ends; the handle gets no value from it |
| AC-2.3 | After close: `query`, `reread`, `apply` of effects that report the `counts` list, and `loadOpeningReads()` | No store call, no recount |
| AC-2.4 | `close()` called twice | `closeCatalogSession` is called once, for the session's project |

**US-3.** As a researcher, after Close Project, the project I closed stays open for Continue.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Home on *Robins Family*, workspace attached; File ▸ Close Project | The workspace closes (one `closeCatalogSession`) before the folder is read; afterwards the engine holds *Robins Family* (`heldCatalogProjectDir`) |
| AC-3.2 | `removeActiveProject` fails | The workspace is not closed; still home |
| AC-3.3 | Home, workspace attached; Sign out confirmed | The workspace closes after the engine's sign-out succeeds; nothing is held afterwards |

## 3. Scope

| In | Covered by |
| --- | --- |
| `Close` and `CloseAll` close while registered, then forget; `Do` forgets a closed session it finds | STEP-1, AC-1.1 – AC-1.3 |
| `WorkspaceSession.close()`: cancel tasks, gate later loads and refreshes, then close the engine's session; `loadOpeningReads()` | STEP-2, AC-2.1 – AC-2.4 |
| `OnboardingModel` awaits the attached workspace's close in Close Project and Sign out; `WorkspaceView` attaches it and closes on disappear | STEP-3, AC-3.1 – AC-3.3 |
| `FakeStore.projectInfo` marks the session held; `closeCatalogSession` joins `FakeScript` and `lastClosedCatalogProjectDir` goes | STEP-2, STEP-3, AC-3.1, AC-2.4 |
| Docs: `use-catalog-session` Lifecycle and Tests, `macos-client-patterns.md` § Catalog session, `.cursor/rules/catalog-session.mdc` | STEP-4 |

| Out | Home |
| --- | --- |
| The registry lock held through the open-time warm | not planned (map scope entry: not raised as an item) |
| The model creating the workspace session in `enterHome` | not planned — `WorkspaceView.init` owns it; moving it costs previews and tests for no behavior |
| A store call a feature makes directly (`session.store`, `model.store`: writes, Promote, the composer) after the workspace has closed | not planned — such a call is in flight, which `Close` now waits for, or reopens the same project, which the next open reuses |
| Cancelling Go calls already in flight | not planned — the FFI has no cancellation; `Close` waits for them |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Engine close | `core/catalogsession/session.go` `Close`, `CloseAll` | Delete from `reg.sessions` under `reg.mu`, then `closeSession(s)`: in between, `getOrOpen` misses and `database.Open` fails busy (M2) |
| Engine run | same file, `Do`, `getOrOpen` | `Do`, on `s.closed \|\| s.cat == nil`, unlocks and loops, relying on the session having been forgotten already; `getOrOpen` deletes other projects' sessions, then closes them, under `reg.mu` |
| Order to copy | same file, `runLocked`, `forget` | Close under `s.mu`, unlock, then `forget(dir, s)`, which deletes only when `dir` still holds `s` |
| Callers | `api/ffi/handlers/session.go` `CloseCatalogSession`, `closeActiveCatalogSession` (from `RemoveActiveProject`, `SignOut`); `api/ffi/handlers/onboarding.go` `OpenProject` (`CloseAll`) | Unchanged; they gain the order |
| Go tests | `core/catalogsession/session_test.go` `TestDo` (table; row "Close then Do reopens"), `TestCloseAll`, `TestHold`; helper `catalogsession/catalogsessiontest` `Project`, `Hold` | No test of a `Do` during a close |
| Cache | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `apply(_:_:)`, `ensureQuery`, `trackWrite`, `refreshCached`, `loadNameFormat`, `settleWrites`, `inFlight`, `writeRefreshes` | No close: loads and refreshes keep calling the store after the leave (L5) |
| Loader entry | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `CatalogQueryDescriptor.make` `warm:`; `.merged` / `.mergedRows` `read:` closures | Every registry loader runs inside `ensureQuery`'s task; every refresh `read:` (`session.store.listSources`, …) runs inside `refreshCached` |
| Workspace | `macos/App/Features/Workspace/WorkspaceView.swift` `onDisappear`, `.task`, doc comment | `onDisappear` starts an unawaited `Task` calling `store.closeCatalogSession`; `.task` runs `loadNameFormat()` then `catalogCounts.refreshAll()` (the same recount `session.onNavCountsMoved` holds) outside the session |
| Leaves from home | `macos/App/Features/Onboarding/OnboardingModel.swift` `closeProject()`, `signOut()` | `closeProject` calls `removeActiveProject`, sets `.chooseFile`, then reads the folder (`selectMode(.open)`), racing the workspace's close (PRF-1); `signOut` resets with no workspace close. These are the only two paths out of `.home`: `load()` runs only from `OnboardingView.task` at mount, `goBack()` only from `OnboardingIdentifyView` |
| Fake | `macos/App/Platform/FakeStore.swift` `projectInfo`, `closeCatalogSession`, `lastClosedCatalogProjectDir`, `script` `wired:`, `markCatalogSessionHeld` | `projectInfo` does not mark the session held (Go's `onboarding.ProjectInfo` reads through `Do`); `closeCatalogSession` records its call in a hand-kept var, not `FakeScript` |
| Swift tests | `macos/ProvenenciaTests/OnboardingModelTests.swift` `closeProjectKeepsTheIdentityAndSelectsTheProject` (expects `heldCatalogProjectDir == nil`), `closeProjectThatFailsStaysInTheProject`, `signOutClearsIdentityActiveAndReturnsUnlockedChooseFile`; `WorkspaceSessionTests.swift`; `CatalogSessionStoreTests.swift` (lines 53, 61, 113) and `SubjectStoreTests.swift` (line 79) read `lastClosedCatalogProjectDir` | No test reads the held state after Close Project's read, or a close of the cache |
| Docs | `.agents/skills/use-catalog-session/SKILL.md` Lifecycle "Mac leave", Tests (line 86); `docs/macos-client-patterns.md` § Catalog session "Leave" (line 63); `.cursor/rules/catalog-session.mdc` line 13 | Say `WorkspaceView.onDisappear` (or "leave") calls `closeCatalogSession`; name `lastClosedCatalogProjectDir` |

**Precedent.** `runLocked` in `session.go` already closes before it forgets; copy its order and `forget`'s identity check. For a closure hook set by a view, `WorkspaceView.init` sets `session.onNavCountsMoved`, and `WindowCoordinators` builds `leaveCommands.closeProject`'s step over the window's `OnboardingModel` (S18-18 F-5 moved the model there; `OnboardingView` no longer sets it). For moving a fake method to the hook, S18-14 moved `removeActiveProject` (`add-swift-test`).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Close`: look up `s` under `reg.mu`, release it, `closeSession(s)`, then `forget(dir, s)`, also on a close error. `CloseAll`: snapshot every `(dir, s)` under `reg.mu` without deleting, then for each: close, then forget; first error returned as today | Working rule "A session closes before it is forgotten"; `runLocked`'s order | Holding `reg.mu` while closing — blocks every other project's `Do` behind a running call |
| D-2 | `Do`, finding `s.closed \|\| s.cat == nil`, unlocks, calls `forget(dir, s)`, then loops | The closer may not have forgotten yet; the finder forgetting it makes the loop open at once instead of spinning | Spinning until the closer forgets |
| D-3 | `getOrOpen` closes each other session, then deletes it, still under `reg.mu`, and deletes it on a close error too before returning the error | One close order in the file | — |
| D-4 | `WorkspaceSession.close() async` *(new)*. Synchronously: return if `isClosed`; set it; for each `inFlight` key call `cancelLoad(_:)` *(new, private)* and keep the task it returns; cancel every `writeRefreshes` task, keeping them; empty both lists. Then await each kept task, then `store.closeCatalogSession(projectDir: projectKey.projectDir)` with today's DEBUG `assertionFailure` on error. Handles keep their value and status | The cache owns its tasks, store and project, so one call closes in order; awaiting its tasks first means a call already in Go is done before the engine closes | `onDisappear` calling a cache close and then `closeCatalogSession` — two calls the model cannot await as one |
| D-5 | When `isClosed`: `apply(_:_:)` returns first thing (so no `beginRefresh` and no recount); `ensureQuery` returns the handle without starting a load, and its task checks before `loader()`; `trackWrite` starts nothing; `refreshCached` returns before `read` and drops the part after it. Each check is `isClosed` alone | These are the cache's only paths to the store (§ 4 Loader entry); `refreshCached` re-checks because its `read` awaits | Gating each registry loader — 20 sites |
| D-6 | `WorkspaceSession.loadOpeningReads() async` *(new)* replaces `loadNameFormat()` (renamed into it): returns when closed; otherwise runs its body as one `trackWrite` task and awaits it, so `close()` awaits it too. The body reads the name format, dropping the result if closed meanwhile, then, if still open, awaits `onNavCountsMoved`. `WorkspaceView.task` calls it alone | Every session-driven store call is gated in the session; the view's recount was the same hook's work | A closed check in `WorkspaceView.task` — a gate outside the session |
| D-7 | `OnboardingModel.closeWorkspace: (@MainActor () async -> Void)?` *(new)*. `closeProject()` takes it, sets it nil and awaits it after `removeActiveProject` succeeds and before `resetProjectChoice()`; `signOut()` does the same after `store.signOut` succeeds and before its resets | Orders the close before the read (PRF-1); a failed RPC leaves the workspace working (AC-3.2); a closure keeps Onboarding free of the Workspace type, as `LeaveCommand.step` does | A `weak var workspace: WorkspaceSession?` — Onboarding holding Workspace's cache |
| D-8 | `WorkspaceView.onAppear` sets `model.closeWorkspace = { [weak session] in await session?.close() }` after its existing lines; `onDisappear` replaces its `Task` with `Task { await session.close() }` — its own session, a no-op after the model closed it | Any other leave still closes; closing its own session cannot close a newer workspace | `onDisappear` calling the model's hook — a late task could close the next workspace |
| D-9 | `FakeStore.projectInfo` calls `markCatalogSessionHeld` after a successful read. `closeCatalogSession` calls `script.enter(CoreMethod.closeCatalogSession, projectDir)` first and joins `wired:`; `lastClosedCatalogProjectDir` goes, and its readers read `script.calls(CoreMethod.closeCatalogSession).last?.arguments(as: String.self)` | Go reads `ProjectInfo` through `Do`, which opens and holds (map scope entry); `add-swift-test`: a method moves to the hook when next touched, and its old var goes | Keeping the var beside the hook — two records of one call |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceSession.close()` *(new)* | func | `WorkspaceSession.release(_:)`, `evict(_:)` | Those drop one key and keep the session working; this ends the session |
| `WorkspaceSession.cancelLoad(_:) -> Task<Void, Never>?` *(new, private)* | func | the bump-cancel-clear lines in `replaceValue`, `ensureQuery`, `invalidate`, `evict(_:)` | It is those lines named; all five sites call it |
| `WorkspaceSession.loadOpeningReads()` *(new, replaces `loadNameFormat()`)* | func | `loadNameFormat()`, `onNavCountsMoved` | It is `loadNameFormat()` renamed, with the recount the view called beside it |
| `WorkspaceSession.isClosed` *(new)*, `private(set)`, `@ObservationIgnored` | property | `QueryHandle.isStale` | Per key; the gate is per session |
| `OnboardingModel.closeWorkspace` *(new)* | closure hook | `LeaveCommand.step`, `WorkspaceSession.onNavCountsMoved` | Same shape; a new hook because those carry other steps |
| `TestDo` rows *(new)* | Go test | `TestDo` | Extended: its table already holds "Close then Do reopens" |

**Builds on.** `FakeScript` (D-9); the `catalogsessiontest` helpers `Project` and `Hold`.
**Deletes.** `TestCloseAll` (its case becomes a `TestDo` row); `WorkspaceSession.loadNameFormat()` (renamed); `FakeStore.lastClosedCatalogProjectDir`; `WorkspaceView.onDisappear`'s inline `closeCatalogSession` `Task` and its `.task`'s direct `catalogCounts.refreshAll()`; the sentence in `WorkspaceView`'s doc comment that the close after Close Project is a no-op.
**Next adds.** None named.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A `WorkspaceView` appearing again after `onDisappear` | its own closed session | Does not occur: `OnboardingView` builds a new `WorkspaceView` (and session) for each `.home` entry; Stop condition below |
| A closed `WorkspaceSession` still referenced (a late view callback, a `trackWrite` task already running) | `WorkspaceSession` `apply`, `query`, `refreshCached` | Each reaches a D-5 gate; handles keep their value and status (a cancelled first load stays `.loading`; no view is up to read it); `settleWrites` and `readyValue` return, since both lists are empty |
| A closed session found by `Do` | `session.go` `Do` loop | D-2 forgets it; `getOrOpen` opens a fresh one |
| `projectInfo` now marks the fake's session held | Swift tests that read `heldCatalogProjectDir` after onboarding reads | Only `closeProjectKeepsTheIdentityAndSelectsTheProject` reads it after a `projectInfo`; T-7 updates it |

### Scale

None — no list or loop grows with catalog size. `close()` walks `inFlight` and `writeRefreshes`, bounded by the warmed keys (`maxHiddenEntities` 50 per entity kind plus the lists).

### Edges

- **Assumptions.** `Do`'s loop assumes a closed session leaves the registry; D-2 makes the finder ensure it. `forget` deletes only when `dir` still maps to the same `s`, so a session another `Do` reopened under the same `dir` survives the closer's `forget`.
- **Neighbors.** A `Do` that took `s.mu` before `Close`: it runs on the open catalog, then `Close` closes (T-1 row (a) passes either order). A close error still forgets (D-1, D-3), so the registry never keeps a closed session past the next `Do`. `Close` of a dir with nothing held: `closeSession(nil)`, `forget` no-op, returns nil (T-1 row (c)). A session closed by a panic in `Do`: `runLocked` already closed and forgot it; a later `Close` finds nothing.
- **Removed inputs.** A load in flight at close loses its result (generation bumped). A Go call already running finishes; `Close` waits for it.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no input read from data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/catalogsession` | `Close`, `CloseAll` per D-1; `Do` per D-2; `getOrOpen` per D-3; doc comments of `Close`, `CloseAll` say they wait for a running call and a `Do` meanwhile waits then reopens |

Errors: unchanged.

### FFI

None — `CloseCatalogSession`, `RemoveActiveProject`, `SignOut` and `OpenProject` keep their code and gain the order.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Cache close | `WorkspaceSession.close()`, `loadOpeningReads()` | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` | D-4, D-5, D-6 |
| Leave order | `OnboardingModel.closeProject()`, `signOut()`, `closeWorkspace` | `macos/App/Features/Onboarding/OnboardingModel.swift` | D-7 |
| Attach and fallback | `WorkspaceView` `onAppear`, `onDisappear`, `.task` | `macos/App/Features/Workspace/WorkspaceView.swift` | D-6, D-8; doc comment: "Leaving closes the session (`WorkspaceSession.close()`); Close Project and Sign out await it before they read or reset" |

States: none new on screen. Accessibility: unchanged.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — The engine closes before it forgets**
Files: `core/catalogsession/session.go`, `core/catalogsession/session_test.go`. Skill: `use-catalog-session`.
Do: D-1, D-2, D-3, the doc comments. T-1 first, and see rows (a) and (b) fail on the old code.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 -count=3 ./core/catalogsession/ ./core/onboarding/ ./api/ffi/...` passes.

**STEP-2 — The workspace cache closes**
Files: `WorkspaceSession.swift`, `WorkspaceView.swift` (`.task` only), `macos/ProvenenciaTests/WorkspaceSessionTests.swift`, `FakeStore.swift` (D-9's `closeCatalogSession` half), `CatalogSessionStoreTests.swift`, `SubjectStoreTests.swift`. Skill: `add-swift-test`.
Do: `cancelLoad(_:)` first, used by the four existing sites; then D-4, D-5, D-6, D-9's `closeCatalogSession` half with its four readers. T-2 to T-5 and T-10.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/CatalogSessionStoreTests` passes.

**STEP-3 — Close Project and Sign out wait for the workspace**
Files: `OnboardingModel.swift`, `WorkspaceView.swift`, `FakeStore.swift` (D-9's `projectInfo` half), `OnboardingModelTests.swift`, `CatalogSessionStoreTests.swift`.
Do: D-7, D-8, D-9's `projectInfo` half. T-6 to T-9.
Check: `xcodebuild test … -only-testing:ProvenenciaTests/OnboardingModelTests -only-testing:ProvenenciaTests/CatalogSessionStoreTests -only-testing:ProvenenciaTests/LeaveCommandsTests` passes.

**STEP-4 — Docs**
Files: `.cursor/rules/catalog-session.mdc` line 13 ("leave calls `WorkspaceSession.close()`, which Close Project and Sign out await"); `.agents/skills/use-catalog-session/SKILL.md` (Tests line 86: `FakeStore` tracks `heldCatalogProjectDir`, and the close in `script.calls(CoreMethod.closeCatalogSession)`; Lifecycle "Mac leave": `WorkspaceSession.close()` cancels the cache's tasks, gates its later calls, then calls `closeCatalogSession`; Close Project and Sign out await it after their RPC and before they read or reset; `onDisappear` closes its own session as the fallback. "Also close": `Close` and `CloseAll` close a session while registered, then forget it, and a `Do` meanwhile waits); `docs/macos-client-patterns.md` § Catalog session "Leave" (the same in one sentence) and line 64 (no `lastClosedCatalogProjectDir`); `docs/ideas/multiple-windows-and-sync.md` item 2 (`WorkspaceSession.close()` closes the catalog session); `docs/deployment-plan/spike-18/deployment-plan.md` (map row status `Landed #N`); `docs/deployment-plan/spike-18/completed.md`; this plan; `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj` (the next patch of `main`'s `VERSION` at the time).
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/catalogsession/session_test.go` `TestDo` rows *(new)* | Each on the row's project. (a) "Do during Close waits": `Hold`; `Close` in a goroutine; 50 ms; `Do` reading `c.DB()` in a goroutine; `release()`; wait up to 3 s for each → `Do` and `Close` return nil (audit M2's test, with release before the wait). (b) Same with `CloseAll`. (c) "Close of nothing held" → nil, then `Do` → nil. (d) "Do after Close holds again" (a sanity row): `Do`; `Close`; `Do` → nil, and `database.Open(dir)` → `ErrAlreadyOpen`. (e) `TestCloseAll`'s case: after `Do` and `CloseAll`, `database.Open` succeeds | AC-1.1, AC-1.2, AC-1.3, D-1, D-2 |
| T-2 | Swift | `WorkspaceSessionTests.swift` `closeBeforeALoadStartsCallsNoStore` *(new)* | Key throughout T-2 – T-4: `CatalogQueryKey.metadataFieldsList(project: session.projectKey)`. `query(key)` then `await close()` with no await between → `script.calls(CoreMethod.listMetadataFields)` empty. Without D-5's check in the task the cancelled task still calls the loader, so this fails | AC-2.1, D-5 |
| T-3 | Swift | same, `closeWaitsForALoadInFlightAndDropsIt` *(new)* | `let hold = store.script.hold(CoreMethod.listMetadataFields)`; `hold.isOn = true`; `query(key)`; `await hold.untilSuspended(1)`; `let closing = Task { await session.close() }`; `hold.release()`; `await closing.value` → handle `value == nil`; then `closeCatalogSession` recorded | AC-2.2, D-4 |
| T-4 | Swift | same, `closedSessionStartsNoLoadOrRecount` *(new)* | `query(key)`, `await settleWrites()`; `onNavCountsMoved` increments a count; `await close()`; baseline = `listMetadataFields` calls now; `reread`, `query` of the same key, `apply(CatalogWriteEffects(lists: [.counts]))`, `await loadOpeningReads()`, `await settleWrites()` → calls equal the baseline, count 0 | AC-2.3, D-5, D-6 |
| T-10 | Swift | same, `closeWaitsForTheOpeningReads` *(new)* | `onNavCountsMoved` suspends on a test `CheckedContinuation`; `let opening = Task { await session.loadOpeningReads() }`; once the continuation is stored, `let closing = Task { await session.close() }`; yield → no `closeCatalogSession` call yet; resume the continuation; `await closing.value` → one call | AC-2.2, D-6 |
| T-5 | Swift | same, `closeClosesTheEngineSessionOnce` *(new)* | `await close()` twice → `script.calls(CoreMethod.closeCatalogSession).count == 1`, `.last?.arguments(as: String.self)` the session's `projectDir` | AC-2.4, D-4 |
| T-6 | Swift | `OnboardingModelTests.swift` `closeProjectClosesTheWorkspaceBeforeTheRead` *(new)* | `homeOnRobins()`; the test keeps a `WorkspaceSession(projectKey: ProjectKey(projectDir: project.path), store: store)` and sets `model.closeWorkspace` to close it; `closeProject()` → `session.isClosed`, `closeCatalogSession` called once, its index in `script.allCalls` below the last `getProjectInfo`'s; `heldCatalogProjectDir == project.path`; `model.closeWorkspace == nil` | AC-3.1, D-7 |
| T-7 | Swift | same, `closeProjectKeepsTheIdentityAndSelectsTheProject` | Expect `heldCatalogProjectDir == project.path` (the read reopened it) in place of `nil` | AC-3.1, D-9 |
| T-8 | Swift | same, `closeProjectThatFailsStaysInTheProject` | With a session attached as in T-6 → `!session.isClosed`, no `closeCatalogSession` call, `model.closeWorkspace != nil` | AC-3.2, D-7 |
| T-9 | Swift | same, `signOutClosesTheWorkspace` *(new)*; `CatalogSessionStoreTests.swift` `projectInfoMarksSessionHeld` *(new)* | Home, attached as in T-6; `askSignOut()`, `confirmSignOut()` → `session.isClosed`, `closeCatalogSession` once, `heldCatalogProjectDir == nil`. `projectInfo(projectDir:)` → held is that dir | AC-3.3, D-9 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `OnboardingModelTests`, `CatalogQueryRegistryTests` (held-state expectations), `WorkspaceNavigationTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/macos-client-patterns.md § Catalog session; use-catalog-session Lifecycle and Tests; .cursor/rules/catalog-session.mdc
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a few Sources. Open a Source page, then at once File ▸ Close Project. Choose-file shows the project selected; press Continue twice through: it opens with no "open in another app" message.
2. Repeat with a large Source page still loading (a Source with many Artifacts) when Close Project is pressed: same result.
3. Sign out from the workspace and confirm; then open the project from choose-file: it opens.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| T-1 row (a) depends on the 50 ms sleep for `Close` to be waiting | Run with `-count=3`; either order passes on the new code, so a slow runner can only make the test pass falsely on the old code, not fail on the new |
| A registry loader or `.run` refresh calls the store outside `ensureQuery` or `refreshCached` | Stop condition below |

**Stop and report if:**

- `WorkspaceView`'s `onAppear` can run again on a view whose `onDisappear` has run (one `WorkspaceView` identity across two `.home` entries).

- A store call in `macos/App/Features/Workspace/Session/` (`rg "store\." macos/App/Features/Workspace/Session`) runs outside `ensureQuery`'s task, `refreshCached`'s `read`, `loadOpeningReads()` and `close()`.
- `OnboardingModel` can leave `.home` by a path other than `closeProject` and `signOut` (`load()` called after mount, or `goBack()` reachable from home).
- T-1 row (a) or (b) passes on the old `Close`/`CloseAll`.
- A test outside §8 starts failing on `heldCatalogProjectDir` after D-9.

## 12. Open questions

None.

## 13. PR

**Title:** S18-15 — Closing a project waits for its running call
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-15-close-waits-for-running-call.md`.
