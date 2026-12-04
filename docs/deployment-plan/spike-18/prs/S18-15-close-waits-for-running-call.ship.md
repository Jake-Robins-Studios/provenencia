# Ship log — S18-15 Closing a project waits for its running call

**Plan:** [`S18-15-close-waits-for-running-call.md`](S18-15-close-waits-for-running-call.md) · **Branch:** `s18-15-close-waits-for-running-call` · **PR:** #1137
**State:** ready

## Round 0 — implement
Head `8b7648f1c`. Gate PASS (orchestrator run; implementer's first gate failed swift-warnings on a `[weak session]` capture, fixed in its own commit). Report deviations: T-1 rows (a)/(b) sleep 300 ms before `release()` (100 ms busy timeout let old code pass; recorded in the Landed note); `WorkspaceView.onAppear` sets the hook through a local `let attached = session`; `trackWrite` returns its task (nil once closed) so `loadOpeningReads()` can await it; `TestCloseAll` became a `TestDo` row; `closeProjectKeepsTheIdentityAndSelectsTheProject` no longer pre-sets `heldCatalogProjectDir`; main moved `f1da959` → `1664da7c0`, §4 rows still held.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | T-3 passes even if `close()` stops waiting for an in-flight load | Fix now → F-1 | verified: test checks only end state; `FakeHold.wait()` uses a plain checked continuation with no cancellation handler, so a cancelled load stays suspended until `release()` and the order check works |
| CON-2 | CON | nit | `closeProject()` doc comment omits the workspace close | Fix now → F-4 | stale comment in a file this PR changes |
| MNT-1 | MNT | minor | `trackWrite`/`writeRefreshes`/`settleWrites`/`onNavCountsMoved` comments say writes only; opening reads now ride them | Fix now → F-2 | verified: `loadOpeningReads()` uses `trackWrite` at `WorkspaceSession.swift:107`; docs unchanged |
| MNT-2 | MNT | minor | `Close` and `CloseAll` each spell out close-then-forget | Fix now → F-3 | same-pass cleanup; both copies added by this PR; `forget` already misses on nil `s` |
| PRF-1 | PRF | minor | Loads started during the leave RPC can reopen and re-warm the catalog before the workspace closes | To user | fix moves the gate before the RPC, against D-7's order ("after `removeActiveProject` succeeds"); PR narrows the window vs. base, end state correct; minor, so it does not hold the loop — asked at hand-off |
| UX | UX | — | No findings | — | — |

Nits (logged): `MNT-3 · WorkspaceSession.swift:87-90 · comment why refreshes have no generation to bump (rides F-2)`

### Fix plan 1
**F-1 — T-3 proves `close()` waits for the in-flight load** (from CON-1)
Files: `macos/ProvenenciaTests/WorkspaceSessionTests.swift`. Skill: `add-swift-test`.
Failing test first: temporarily make `close()` call bare `cancelLoad(key)` and see T-3 fail with the new check; restore.
Do: in `closeWaitsForALoadInFlightAndDropsIt`, after starting `closing`, yield (`for _ in 0 ..< 20 { await Task.yield() }`) and `#expect(store.script.calls(CoreMethod.closeCatalogSession).isEmpty)` before `hold.release()`, as T-10 does.
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — Name and document the tracked tasks for what they hold** (from MNT-1, MNT-3)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift`.
Do: rename `trackWrite` → `track` and `writeRefreshes` → `trackedTasks` (private to the file). Reword the docs on `trackedTasks`, `settleWrites` and `onNavCountsMoved` to say the list holds every task the session started (refreshes, recounts and the opening reads) and that `onNavCountsMoved` also runs at open. Add one line in `close()` on why tracked tasks are cancelled directly (no generation to bump).
Check: `rg "trackWrite|writeRefreshes" macos docs .agents .cursor` prints nothing outside prs/ plan and ship-log files; scripts/check-pr.sh PASS.

**F-3 — One close-then-forget helper** (from MNT-2)
Files: `core/catalogsession/session.go`.
Do: add `func closeAndForget(dir string, s *session) error { err := closeSession(s); forget(dir, s); return err }`; call it from `Close` (drop the `if s != nil` guard) and the `CloseAll` loop. `runLocked` keeps its own form (it holds `s.mu`).
Check: `grep -n "forget(" core/catalogsession/session.go` shows `forget` called only from `closeAndForget`, `runLocked`/`Do` paths and its definition; `go test -race ./core/catalogsession/` passes; scripts/check-pr.sh PASS.

**F-4 — `closeProject()` doc names the workspace close** (from CON-2)
Files: `macos/App/Features/Onboarding/OnboardingModel.swift`.
Do: extend the doc comment on `closeProject()` (and `signOut()` if it has the same gap) to say the attached workspace is closed through `closeWorkspace` after the RPC succeeds and before the folder is read.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `8137129bf`. Gate PASS (orchestrator run). F-1 to F-4 done, one commit each. F-1's red-first mutation was not run by the implementer; read instead: with a bare `cancelLoad(key)`, `close()` reaches `closeCatalogSession` during the yields, so the new `isEmpty` check fails. F-4: `signOut()` is private with no doc comment, so only `closeProject()` changed.
Resolved (read by the orchestrator, no round 2 — no Fix-now blocker or major): CON-1 Resolved, CON-2 Resolved, MNT-1 Resolved (renames `track`/`trackedTasks`, docs reworded), MNT-2 Resolved (`closeAndForget`), MNT-3 Resolved.

## Finish
Merged `origin/main` (`658a007a8`, docs only). Gate PASS against `658a007a8`.

## Result
Gate PASS · open: none · follow-ups: — · to user: PRF-1 (move the workspace gate before the leave RPC, against D-7)

## Cost
Plan: 4,270 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 145k |
| 1 | CON | opus | 76k |
| 1 | MNT | opus | 71k |
| 1 | UX | opus | 47k |
| 1 | SEC+PRF | opus | 70k |
| 1 | implementer (fix) | sonnet | 71k |
| | **Total** | | **480k** |
