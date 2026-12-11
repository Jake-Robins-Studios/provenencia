# Ship log — S20-13 A kind's list summary is one entry

**Plan:** [`S20-13-list-summary-one-entry.md`](S20-13-list-summary-one-entry.md) · **Branch:** `s20-13-list-summary-one-entry` · **PR:** #1261
**State:** ready

## Round 0 — implement
Head `b76f5bc11`. Lint PASS. Report deviations:
- STEP-2's 21 composite literals naming `Entity:`, `Updated:`, `ListKey:` were not rewritten to `RowHead: RowHead{...}`: the implementer reports the toolchain accepts promoted fields in composite literals, so they compile unchanged. `RowHead` is still exported (D-3).
- Version bump 0.82.3 → 0.82.4 (the plan named 0.81.0 as base; `main` had moved).
- Plan Status written `Landed in #1261 (2026-12-11)` to satisfy check-plan-docs.
- AC-2.4 `person-ms` at 16,000 persons: base median 82.53, branch median 87.70 (+6.3%, inside 10%); one branch outlier at 157.1, not re-run.

Orchestrator commit `d674979bb`: corrects the S20-11 ship log's cost total (731k → 552k, the sum of its rows), left uncommitted after S20-11 merged.

## Round 1 — review
Gate (beside review): PASS (no perf) at `d674979bb`. Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes). SEC+PRF: no findings (same steps per read, no input path, no catalog-sized growth).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 | MNT, CON | minor | `TestOwnTitleSource` inserted under `TestRowsReportTitleSource`'s doc comment; that test is left with none | Fix now → F-1 | verified: `conclusionsummaries_test.go:1950-1954` at head; minor in a file this PR changes |
| MNT-2 | MNT | nit → minor | `Plan.OwnTitleSource` says it is "the shared rule's first step alone" but re-derives it with its own switch over `Rule` | Fix now → F-2 | verified: `eventtitle.go:64-78` vs `Choose` line 155; a second copy of the rule's first step in code this PR adds; small, agreed, reversible |
| CON-2 | CON | nit | Commit `d674979bb` edits S20-11's ship log, which no step names | Rejected | orchestrator doc fix riding on the open PR branch (working rule: doc edits ride on the open PR); sum verified |

### Fix plan 1

**F-1 — Put each test's comment back on its own test** (from MNT-1, CON-1)
Files: `core/database/conclusionsummaries/conclusionsummaries_test.go`.
Do: move the two-line comment "A handle's row reports where its title comes from, by the one rule, for each kind: a value of the kind's title Property, else a label, else the ref." from above `TestOwnTitleSource` (line ~1950) back directly above `func TestRowsReportTitleSource`. `TestOwnTitleSource` keeps only its own comment.
Check: `scripts/test.sh` on `./core/database/conclusionsummaries` passes; scripts/lint.sh PASS.

**F-2 — `Plan.OwnTitleSource` calls the shared rule's first step** (from MNT-2)
Files: `core/eventtitle/eventtitle.go`.
Do: replace the body's switch with `return conclusiontitle.Choose(p.Parts.RecordedName != "", p.Parts.ResearchLabel)`, the call `Choose` (line ~155) already makes on the same trimmed parts, so the doc comment's "the shared rule's first step alone" is literally true. Keep the doc comment.
Check: `TestPlanOwnTitleSource` and `TestTitledByRefRowsEvent` pass (`scripts/test.sh` on `./core/eventtitle` and `./core/database/promotealign`); scripts/lint.sh PASS.

## Round 1 — fix
Head `e8da3b85b`. Lint PASS. F-1, F-2 done. Read by the orchestrator: both **Resolved** (F-2's `conclusiontitle.Choose` call gives the old switch's answers, since `Plan.Rule` comes from the same call on the same trimmed parts). No round 2: no Fix-now blocker or major.

## Gate — full
`main` not moved since the branch was cut (`1e8e9beb0`). Full gate at `e8da3b85b`: go-perf PASS (463s), go-test, go-verify PASS; **FAIL xcode-test** → GATE-1.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `PromoteModelTests.doneAppliesItsEffects` fails at lines 266–267 | Fix now → F-3 | gate output; passed in round 1's gate at `d674979bb`, and only Go changed since (no Swift, FakeStore test), so a timing race in the test or `PromoteModel`'s Done path |

### Fix plan 2

**F-3 — Make `doneAppliesItsEffects` deterministic** (from GATE-1)
Files: `macos/ProvenenciaTests/PromoteModelTests.swift` (line 250), and `PromoteModel` / `WorkspaceSession` only if the cause is there.
Failing output (full gate, `e8da3b85b`):
```
Test doneAppliesItsEffects() recorded an issue at PromoteModelTests.swift:266:9: Expectation failed: store.listSubjectsGraphIDs.count == loadsBefore + 1
Test doneAppliesItsEffects() recorded an issue at PromoteModelTests.swift:267:9: Expectation failed: recounts == 1
Test doneAppliesItsEffects() failed after 0.094 seconds with 2 issues.
```
It passed in the previous gate on Go-only differences, so it is a race: the test waits for `store.lastPromoteBatch != nil`, then `settleWrites()`, and the effects' reload/recount had not happened yet. Find why `settleWrites()` does not cover the Done write's effects at that point (e.g. the write is not yet registered with the session when `lastPromoteBatch` is set, or the effect application is a later hop), and fix the cause so the test waits on the thing it asserts. Do not re-run it repeatedly to show it passes, and do not add sleeps or longer timeouts. If the cause is in app code and the fix is more than a small local change, stop and report.
Check: `PromoteModelTests` passes (`scripts/test.sh` Swift filter or `xcodebuild test -only-testing:ProvenenciaTests/PromoteModelTests`); scripts/lint.sh PASS.

## Round 2 — fix
Head `63be423d4`. Lint PASS; `PromoteModelTests` PASS (47). F-3 done: cause was in the test. `FakeStore` records `lastPromoteBatch` inside the store call, but `PromoteModel.promote()` applies the effects after `session.saving` returns, in the untracked `Task` `done()` starts, so `settleWrites()` had nothing to wait on yet. The test now waits for `!model.flow.saving` (set in `done()` before the task, cleared after `session.apply(effects)`). Read by the orchestrator: **Resolved**. No review round: test-only gate fix.

## Gate — full (2)
Full gate at `63be423d4`: **PASS** (go-perf 391s, xcode-test PASS). `main` then moved by docs only (#1260, Spike 19 plan files); merged at `f78ff9670`, `scripts/lint.sh` PASS on the merged head.

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,104 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 164k |
| 1 | CON | opus | 86k |
| 1 | MNT | opus | 75k |
| 1 | SEC+PRF | opus | 71k |
| 1 | implementer (fix) | sonnet | 67k |
| 2 | implementer (fix, GATE-1) | sonnet | 74k |
| | **Total** | | **537k** |
