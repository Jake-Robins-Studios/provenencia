# S18-15 — Closing a project waits for its running call

**Status:** Draft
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
**Review:** — (not reviewed yet)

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
| AC-2.2 | A key's load is in flight (held) when the session closes; the hold is released | The handle gets no value from it |
| AC-2.3 | After close: `query`, `reread`, and `apply` of effects that report the `counts` list | No store call, no recount |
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
| `WorkspaceSession.close()`: cancel tasks, gate later loads and refreshes, then close the engine's session | STEP-2, AC-2.1 – AC-2.4 |
| `OnboardingModel` awaits the attached workspace's close in Close Project and Sign out; `WorkspaceView` attaches it and closes on disappear | STEP-3, AC-3.1 – AC-3.3 |
| `FakeStore.projectInfo` marks the session held; `closeCatalogSession` joins `FakeScript` | STEP-3, AC-3.1, AC-2.4 |
| Docs: `use-catalog-session` Lifecycle, `macos-client-patterns.md` § Catalog session, the map's Batch 4 rule | STEP-4 |

| Out | Home |
| --- | --- |
| The registry lock held through the open-time warm, and `getOrOpen`'s own close of other projects | not planned (map scope entry: not raised as an item) |
| A store call a feature makes directly (`session.store`, `model.store`: writes, Promote, the composer) after the workspace has closed | not planned — such a call is in flight, which `Close` now waits for, or reopens the same project, which the next open reuses |
| Cancelling Go calls already in flight | not planned — the FFI has no cancellation; `Close` waits for them |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Engine close | `core/catalogsession/session.go` `Close`, `CloseAll` | Delete from `reg.sessions` under `reg.mu`, then `closeSession(s)`: in between, `getOrOpen` misses and `database.Open` fails busy (M2) |
| Engine run | same file, `Do` | On `s.closed \|\| s.cat == nil` it unlocks and loops; it relies on the session having been forgotten already |
| Order to copy | same file, `runLocked`, `forget` | Close under `s.mu`, unlock, then `forget(dir, s)`, which deletes only when `dir` still holds `s` |
| Callers | `api/ffi/handlers/session.go` `CloseCatalogSession`, `closeActiveCatalogSession` (from `RemoveActiveProject`, `SignOut`); `api/ffi/handlers/onboarding.go` `OpenProject` (`CloseAll`) | Unchanged; they gain the order |
| Go tests | `core/catalogsession/session_test.go` `TestDo`, `TestCloseAll`, `TestHold`; helper `catalogsession/catalogsessiontest` `Project`, `Hold` | No test of a `Do` during a close |
| Cache | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `ensureQuery`, `trackWrite`, `refreshCached`, `loadNameFormat`, `inFlight`, `writeRefreshes` | No close: loads and refreshes keep calling the store after the leave (L5) |
| Loader entry | `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` `CatalogQueryDescriptor.make` `warm:` | Every registry loader runs inside `ensureQuery`'s task; none is called elsewhere |
| Workspace | `macos/App/Features/Workspace/WorkspaceView.swift` `onDisappear`, `.task`, doc comment | `onDisappear` starts an unawaited `Task` calling `store.closeCatalogSession`; `.task` runs `loadNameFormat()` then `catalogCounts.refreshAll()` with no check between |
| Leaves from home | `macos/App/Features/Onboarding/OnboardingModel.swift` `closeProject()`, `signOut()` | `closeProject` calls `removeActiveProject`, sets `.chooseFile`, then reads the folder (`selectMode(.open)`), racing the workspace's close (PRF-1); `signOut` resets with no workspace close. These are the only two paths out of `.home` |
| Fake | `macos/App/Platform/FakeStore.swift` `projectInfo`, `closeCatalogSession`, `script` `wired:`, `markCatalogSessionHeld` | `projectInfo` does not mark the session held (Go's `onboarding.ProjectInfo` reads through `Do`); `closeCatalogSession` is not wired to `FakeScript` |
| Swift tests | `macos/ProvenenciaTests/OnboardingModelTests.swift` `closeProjectKeepsTheIdentityAndSelectsTheProject` (expects `heldCatalogProjectDir == nil`), `closeProjectThatFailsStaysInTheProject`, `signOutClearsIdentityActiveAndReturnsUnlockedChooseFile`; `WorkspaceSessionTests.swift`; `CatalogSessionStoreTests.swift` | No test reads the held state after Close Project's read, or a close of the cache |
| Docs | `.agents/skills/use-catalog-session/SKILL.md` Lifecycle "Mac leave"; `docs/macos-client-patterns.md` § Catalog session "Leave" (line 63) | Say `WorkspaceView.onDisappear` calls `closeCatalogSession` and the close after Close Project is a no-op |

**Precedent.** `runLocked` in `session.go` already closes before it forgets; copy its order and `forget`'s identity check. For a hook from the workspace up to the model, `WorkspaceView.init` sets `session.onNavCountsMoved`, and `OnboardingView` sets `leaveCommands.closeProject.step`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Close`: look up `s` under `reg.mu`, release it, `closeSession(s)`, then `forget(dir, s)`. `CloseAll`: snapshot every `(dir, s)` under `reg.mu` without deleting, close each, then forget each; first error returned as today | Working rule "A session closes before it is forgotten"; `runLocked`'s order | Holding `reg.mu` while closing — blocks every other project's `Do` behind a running call |
| D-2 | `Do`, finding `s.closed \|\| s.cat == nil`, unlocks, calls `forget(dir, s)`, then loops | The closer may not have forgotten yet; the finder forgetting it makes the loop open at once instead of spinning | Spinning until the closer forgets |
| D-3 | `getOrOpen` is unchanged | It closes other projects with `reg.mu` held, so no `Do` can miss in between | — |
| D-4 | `WorkspaceSession.close() async` *(new)*: synchronously sets `isClosed`, bumps the generation of and cancels every `inFlight` task, cancels every `writeRefreshes` task, empties both; then awaits `store.closeCatalogSession(projectDir: projectKey.projectDir)` with today's DEBUG `assertionFailure` on error. A second call returns at once | The cache owns its tasks, its store and its project, so one call closes in order; the sync half runs before any await | `onDisappear` calling a cache close and then `closeCatalogSession` — two calls the model cannot await as one |
| D-5 | After close, `ensureQuery` returns the handle without starting a load; its task checks `isClosed` before calling `loader()`; `trackWrite` starts nothing; `refreshCached` and `loadNameFormat` return before reading | These are the cache's only paths to the store (§ 4 Loader entry) | Gating each registry loader — 20 sites |
| D-6 | `OnboardingModel` holds the attached workspace `weak` (`attachWorkspace(_:)` *(new)*). `closeProject()` awaits `workspace?.close()` after `removeActiveProject` succeeds and before `resetProjectChoice()`; `signOut()` awaits it after `store.signOut` succeeds and before its resets. Both then clear the reference | Orders the close before the read (PRF-1); a failed RPC leaves the workspace working (AC-3.2) | Closing before the RPC — a failure would leave a dead workspace on screen |
| D-7 | `WorkspaceView.onAppear` calls `model.attachWorkspace(session)`; `onDisappear` replaces its `Task` with `Task { await session.close() }` — this view's own session, a no-op after the model closed it | Any other leave still closes; closing its own session cannot close a newer workspace | `onDisappear` calling a model method — a late task could close the next workspace |
| D-8 | `WorkspaceView.task` checks `session.isClosed` after `loadNameFormat()` and returns before `catalogCounts.refreshAll()` | The one session-owned call outside the cache's gates | Routing the first recount through `trackWrite` — a second path for the same recount |
| D-9 | `FakeStore.projectInfo` calls `markCatalogSessionHeld` after a successful read; `closeCatalogSession` calls `script.enter` first and joins `wired:` | Go reads `ProjectInfo` through `Do`, which opens and holds (map scope entry); the hook is how the fake scripts a method now (S18-39) | A new counter var — the third convention M32 removes |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceSession.close()` *(new)* | func | `WorkspaceSession.release(_:)`, `evict(_:)` | Those drop one key and keep the session working; this ends the session |
| `WorkspaceSession.isClosed` *(new)*, `private(set)`, `@ObservationIgnored` | property | `QueryHandle.isStale` | Per key; the gate is per session |
| `OnboardingModel.attachWorkspace(_:)` *(new)*, `private weak var workspace: WorkspaceSession?` *(new)* | func, property | `WorkspaceSession.onNavCountsMoved` (a hook set by `WorkspaceView`) | That hook goes from the model-less session to the counts; this one goes up to the model, which owns the leaves |
| `TestClose` *(new)* | Go test | `TestCloseAll` | Extended into a table: `TestCloseAll`'s case becomes row 5 (`go-tests.mdc`) |

**Builds on.** `runLocked` and `forget` (D-1, D-2); `FakeScript` (D-9); the `catalogsessiontest` helpers `Project` and `Hold`.
**Deletes.** `TestCloseAll` (its case becomes row 5 of `TestClose`); `WorkspaceView.onDisappear`'s inline `closeCatalogSession` `Task`; the sentence in `WorkspaceView`'s doc comment that the close after Close Project is a no-op.
**Next adds.** None named.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A closed `WorkspaceSession` still referenced (a late view callback, a `trackWrite` task already running) | `WorkspaceSession` `apply`, `query`, `refreshCached` | Each reaches a D-5 gate; handles keep their values; `settleWrites` and `readyValue` return, since both lists are empty |
| A closed session found by `Do` | `session.go` `Do` loop | D-2 forgets it; `getOrOpen` opens a fresh one |
| `projectInfo` now marks the fake's session held | Swift tests that read `heldCatalogProjectDir` after onboarding reads | Only `closeProjectKeepsTheIdentityAndSelectsTheProject` reads it after a `projectInfo`; T-7 updates it |

### Scale

None — no list or loop grows with catalog size. `close()` walks `inFlight` and `writeRefreshes`, bounded by the warmed keys (`maxHiddenEntities` 50 per entity kind plus the lists).

### Edges

- **Assumptions.** `Do`'s loop assumes a closed session leaves the registry; D-2 makes the finder ensure it. `forget` deletes only when `dir` still maps to the same `s`, so a session another `Do` reopened under the same `dir` survives the closer's `forget` (T-1 row 4).
- **Neighbors.** A `Do` that took `s.mu` before `Close`: it runs on the open catalog, then `Close` closes (T-1 row 1 passes either order). `Close` of a dir with nothing held: `closeSession(nil)`, `forget` no-op, returns nil (T-1 row 3). A session closed by a panic in `Do`: `runLocked` already closed and forgot it; a later `Close` finds nothing.
- **Removed inputs.** A load in flight at close loses its result (generation bumped). A Go call already running finishes; `Close` waits for it.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no input read from data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/catalogsession` | `Close`, `CloseAll` per D-1; `Do` per D-2; doc comments of `Close`, `CloseAll` say they wait for a running call and a `Do` meanwhile waits then reopens |

Errors: unchanged.

### FFI

None — `CloseCatalogSession`, `RemoveActiveProject`, `SignOut` and `OpenProject` keep their code and gain the order.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Cache close | `WorkspaceSession.close()` | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` | D-4, D-5 |
| Leave order | `OnboardingModel.closeProject()`, `signOut()`, `attachWorkspace(_:)` | `macos/App/Features/Onboarding/OnboardingModel.swift` | D-6 |
| Attach and fallback | `WorkspaceView` `onAppear`, `onDisappear`, `.task` | `macos/App/Features/Workspace/WorkspaceView.swift` | D-7, D-8; doc comment: "Leaving closes the session (`WorkspaceSession.close()`); Close Project and Sign out await it before they read or reset" |

States: none new on screen. Accessibility: unchanged.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — The engine closes before it forgets**
Files: `core/catalogsession/session.go`, `core/catalogsession/session_test.go`. Skill: `use-catalog-session`.
Do: D-1, D-2, the doc comments. T-1 first, and see rows 1 and 2 fail on the old code.
Check: `CGO_ENABLED=1 go test -tags fts5 -count=3 ./core/catalogsession/ ./core/onboarding/ ./api/ffi/...` passes.

**STEP-2 — The workspace cache closes**
Files: `WorkspaceSession.swift`, `macos/ProvenenciaTests/WorkspaceSessionTests.swift`, `FakeStore.swift` (D-9's `closeCatalogSession` half). Skill: `add-swift-test`.
Do: D-4, D-5. T-2 to T-5.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/WorkspaceSessionTests -only-testing:ProvenenciaTests/CatalogSessionStoreTests` passes.

**STEP-3 — Close Project and Sign out wait for the workspace**
Files: `OnboardingModel.swift`, `WorkspaceView.swift`, `FakeStore.swift` (D-9's `projectInfo` half), `OnboardingModelTests.swift`, `CatalogSessionStoreTests.swift`.
Do: D-6, D-7, D-8, D-9. T-6 to T-9.
Check: `xcodebuild test … -only-testing:ProvenenciaTests/OnboardingModelTests -only-testing:ProvenenciaTests/CatalogSessionStoreTests -only-testing:ProvenenciaTests/LeaveCommandsTests` passes.

**STEP-4 — Docs**
Files: `.agents/skills/use-catalog-session/SKILL.md` (Lifecycle "Mac leave": `WorkspaceSession.close()` cancels the cache's tasks, gates its later calls, then calls `closeCatalogSession`; Close Project and Sign out await it after their RPC and before they read or reset; `onDisappear` closes its own session as the fallback. "Also close": `Close` and `CloseAll` close a session while registered, then forget it, and a `Do` meanwhile waits); `docs/macos-client-patterns.md` § Catalog session "Leave" (the same in one sentence); `docs/deployment-plan/spike-18/deployment-plan.md` (map row); `completed.md`; this plan; `VERSION`, `core/version.go`, `MARKETING_VERSION`.
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/catalogsession/session_test.go` `TestClose` *(new, table)* | Each row on `catalogsessiontest.Project(t)`. (1) "Do during Close waits": `Hold`; `Close` in a goroutine; 50 ms; `Do` reading `c.DB()` in a goroutine; wait up to 3 s for `Do` **after** `release()` → `Do` and `Close` return nil (the audit's `TestCloseDuringDoThenDoWaits`, with release before the wait). (2) Same with `CloseAll`. (3) "Close of nothing held" → nil, then `Do` → nil. (4) "Close leaves a reopened session": `Do`; `Close`; `Do` → nil, and `database.Open(dir)` → `ErrAlreadyOpen` (the new session is held). (5) the old `TestCloseAll` case: after `Do` and `CloseAll`, `database.Open` succeeds | AC-1.1, AC-1.2, AC-1.3, D-1, D-2 |
| T-2 | Swift | `WorkspaceSessionTests.swift` `closeBeforeALoadStartsCallsNoStore` *(new)* | `query(.metadataFieldsList)` then `close()` in the same turn; `await settleWrites()` → `script.calls(CoreMethod.listMetadataFields)` empty | AC-2.1, D-5 |
| T-3 | Swift | same, `closeDropsALoadInFlight` *(new)* | `script.hold(CoreMethod.listMetadataFields)` on; `query`; `untilSuspended(1)`; `close()`; `release()`; `settleWrites()` → handle `value == nil` | AC-2.2, D-4 |
| T-4 | Swift | same, `closedSessionStartsNoLoadOrRecount` *(new)* | Warm `.metadataFieldsList`; `onNavCountsMoved` counts; `close()`; `reread`, `query(.sourceTypesList)`, `apply(CatalogWriteEffects(lists: [.counts]))`, `settleWrites()` → list calls unchanged, recounts 0 | AC-2.3, D-5 |
| T-5 | Swift | same, `closeClosesTheEngineSessionOnce` *(new)* | `close()` twice → `script.calls(CoreMethod.closeCatalogSession).count == 1`, its argument the session's `projectDir` | AC-2.4, D-4 |
| T-6 | Swift | `OnboardingModelTests.swift` `closeProjectClosesTheWorkspaceBeforeTheRead` *(new)* | `homeOnRobins()`; a `WorkspaceSession` on the project and `model.store`, attached; `closeProject()` → `closeCatalogSession` called once, its index in `script.allCalls` before the last `getProjectInfo`'s; `heldCatalogProjectDir == project.path` | AC-3.1, D-6 |
| T-7 | Swift | same, `closeProjectKeepsTheIdentityAndSelectsTheProject` | Expect `heldCatalogProjectDir == project.path` (the read reopened it) in place of `nil` | AC-3.1, D-9 |
| T-8 | Swift | same, `closeProjectThatFailsStaysInTheProject` | With a workspace attached → `closeCatalogSession` not called, `workspace.isClosed == false` | AC-3.2, D-6 |
| T-9 | Swift | same, `signOutClosesTheWorkspace` *(new)*; `CatalogSessionStoreTests.swift` `projectInfoMarksSessionHeld` *(new)* | Home, attached; `askSignOut()`, `confirmSignOut()` → `isClosed`, `closeCatalogSession` once, `heldCatalogProjectDir == nil`. `projectInfo(projectDir:)` → held is that dir | AC-3.3, D-9 |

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
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/macos-client-patterns.md § Catalog session; use-catalog-session Lifecycle
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a few Sources. Open a Source page, then at once File ▸ Close Project. Choose-file shows the project selected; press Continue twice through: it opens with no "open in another app" message.
2. Repeat with a large Source page still loading (a Source with many Artifacts) when Close Project is pressed: same result.
3. Sign out from the workspace and confirm; then open the project from choose-file: it opens.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| T-1 row 1 depends on the 50 ms sleep for `Close` to be waiting | Run with `-count=3`; either order passes on the new code, so a slow runner can only make the test pass falsely on the old code, not fail on the new |
| A registry loader or `.run` refresh calls the store outside `ensureQuery` or `refreshCached` | Stop condition below |

**Stop and report if:**

- A registry loader, `CatalogQueryRefresh.Run` or derived value in `macos/App/Features/Workspace/Session/` calls the store by a path D-5 does not gate (`rg "store\." macos/App/Features/Workspace/Session`).
- `OnboardingModel` has a path into or out of `.home` other than `enterHome`, `closeProject` and `signOut`.
- T-1 row 1 or 2 passes on the old `Close`/`CloseAll`.
- A test outside §8 starts failing on `heldCatalogProjectDir` after D-9.

## 12. Open questions

None.

## 13. PR

**Title:** S18-15 — Closing a project waits for its running call
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-15-close-waits-for-running-call.md`.
