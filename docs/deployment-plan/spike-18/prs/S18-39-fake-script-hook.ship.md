# Ship log — S18-39 One scripting hook for the fake

**Plan:** [`S18-39-fake-script-hook.md`](S18-39-fake-script-hook.md) · **Branch:** `s18-39-fake-script-hook` · **PR:** #1103
**State:** ready

## Round 0 — implement
Head `fb8b963f0`. Gate PASS (orchestrator run, xcode-test 89s). Report deviations: plan Status uses the `Landed in #1103 (2026-12-02)` form because check-plan-docs rejects `Landed #N`; no Landed note (code matches plan); `FakeCall` gets an explicit memberwise `init` (its `payload` is private); main was at `bb8f36b61`, not the Planned `32225fb`, with §4 rows still true.

## Round 1 — review
Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code). UX ran on the script's `macos/App/**` match; the code is DEBUG-only. The first CON reviewer could not read its files and returned no review; a fresh CON reviewer re-ran round 1.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 | MNT, CON | major | STEP-3's sentences spliced mid-sentence into `swift-tests.mdc`'s last bullet | Fix now → F-1 | verified: the diff's `+` line reads "…none of those rules; A newly scripted … hold go. leftover synthesizers…" |
| MNT-2 | MNT | minor | `enter` repeats `hold(_:)`'s get-or-create of a method's hold | Fix now → F-2 | verified: `FakeScript.swift` 51–58 and 77–83 hold the same three lines; minor in a file this PR adds |
| CON-2 | CON | minor | No Landed note though `FakeCall` gains an explicit init the plan's sketch lacks | Fix now → F-3 | verified: only Status changed in the plan; DoD asks for a Landed note listing differences |
| UX | UX | — | No findings (Clean) | — | — |

Nits (logged): `CON-3 · macos/ProvenenciaTests/FakeScriptTests.swift:35 · AC-1.4 checks allCalls' methods only; map the arguments too` (rides F-4, one line in a file this PR adds) · `MNT-3 · macos/App/Platform/FakeStore.swift:248 · recordedCalls' doc comment could say new methods record through script`

### Fix plan 1
**F-1 — Restore the swift-tests rule's sentence and append the hook text** (from MNT-1, CON-1)
Files: `.cursor/rules/swift-tests.mdc`.
Do: put back "…add none of those rules; leftover synthesizers, vocabulary `CoreInvokeError`s, and local sorts outside that set are not the pattern to copy. Test engine rules in Go." exactly as on `bb8f36b61`, then append STEP-3's two sentences ("A newly scripted fake method calls … An existing method moves to the hook when a PR next touches it, and its old var, calls and hold go.") at the end of the bullet. Check `.agents/skills/add-swift-test/SKILL.md`'s copy of the same text reads as whole sentences too.
Check: `git diff bb8f36b61 -- .cursor/rules/swift-tests.mdc` shows only the first sentence's `…Error` hooks change and the appended text; scripts/check-pr.sh PASS.

**F-2 — One locked get-or-create for a method's hold** (from MNT-2)
Files: `macos/App/Platform/FakeScript.swift`.
Do: add a private `holdLocked(_ method: Int32) -> FakeHold` documented "Call with `lock` held" (the style of `FakeHold.takeDueWatchers`). `hold(_:)` returns `lock.withLock { holdLocked(method) }`; `enter` does `log.append(...); return holdLocked(method)` inside its one `withLock`.
Check: `FakeScriptTests` pass unchanged; scripts/check-pr.sh PASS.

**F-3 — Landed note** (from CON-2)
Files: the plan.
Do: add a `**Landed:**` line under Status, in the shape of `S18-01-unsaved-work-list.md:16`, naming the explicit `FakeCall.init(method:payload:)` (needed because `payload` is private) and the MNT-2 helper. Built on `bb8f36b61`, §4 rows still true.
Check: scripts/check-plan-docs.py PASS.

**F-4 — AC-1.4 checks the arguments' order** (from CON-3 nit)
Files: `macos/ProvenenciaTests/FakeScriptTests.swift`.
Do: at line 35 also assert the `allCalls` arguments are "/a" then "/b", as line 38 does for `calls(_:)`.
Check: the test passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `2c3ce8d8d`. Gate PASS (orchestrator run). F-1 to F-4 done, one commit each. CON-1, CON-2 and CON-3 read by the orchestrator in the fix commits: Resolved. F-1's diff against base also keeps round 0's edit of the bullet's first sentence (`…Error` hooks → errors, holds and calls through `FakeStore.script`), which STEP-3 asked for.

## Round 2 — review
Reviewers: MNT (had the round-1 major). MNT-1 Resolved; MNT-2 fixed. No new findings. Verdict Clean.

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 3,166 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 94k |
| 1 | CON (could not read files; no review) | opus | 14k |
| 1 | CON (re-run) | opus | 46k |
| 1 | MNT | opus | 48k |
| 1 | UX | opus | 21k |
| 1 | implementer (fix) | sonnet | 73k |
| 2 | MNT | opus | 33k |
| | **Total** | | **329k** |
