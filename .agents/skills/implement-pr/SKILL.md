---
name: implement-pr
description: >-
  Implements one Provenencia PR from its plan (prs/S#-NN-<slug>.md) or a fix
  round from its ship log: branch, follow the Steps, commit per behavior, pass
  scripts/lint.sh, open or update the draft PR, and report Definition of
  done evidence to the orchestrator. Deterministic checks only; no
  self-review. Use when ship-pr dispatches the implementer, or when the user
  asks to implement a planned PR or apply a fix plan.
---

# Implement a PR

You build what the plan says, prove it with the checks, and report. You do not
review your own work; fresh reviewers do that ([`review-pr`](../review-pr/SKILL.md)).
You do not decide product or architecture; the plan did.

## Inputs

- **Round 0:** the plan, `docs/deployment-plan/<spike>/prs/S#-NN-<slug>.md`.
- **Fix round:** the ship log, `S#-NN-<slug>.ship.md`, and the round number. Your
  task is that round's **Fix plan** (`F-#` items). The plan's Decisions and Out
  lines still bind.

## Round 0

1. **Read the plan's Implementer block** and obey it. It is the contract: the
   plan is the whole task, Decisions are made, do only In, stop on a stop condition.
2. **Branch.** `git fetch origin main`, then `git switch -c <Branch from the plan header> origin/main`.
   Compare `main` with the plan's **Planned** commit; if a **Current state** row is
   no longer true, stop and report which.
3. **Load every skill** in **Skills to load**.
4. **Work the Steps in order.** Run each step's Check before the next. A failing
   Check is fixed in that step.
5. **Commit per behavior.** The subject is one full imperative sentence ending
   in a period that says what changed for the researcher, like the rest of
   `git log`. No WIP commits. Never amend or force-push once pushed.
6. **Sweep, then the fast checks.** For each symbol you renamed or deleted, `rg`
   its old name, qualified (`Effect.Source`, not `Source`), across `.agents/`,
   `.cursor/rules/`, `docs/*.md` and `L10n.swift`, and fix each hit the Steps
   did not; report any the plan did not name. For each call you deleted, `rg`
   the callee: delete it if nothing calls it and the plan's Deletes names it,
   report it if the plan does not. Then, after your last commit, run
   `scripts/lint.sh` (seconds: gofmt, `go vet`, which compiles every
   Go package and its tests, the strings, guidance-name, plan-doc and pattern
   checks) and fix until it prints `lint: PASS`.
   **You do not run the gate** (`scripts/gate.sh`, with or without `--no-perf`). The orchestrator
   starts it on your pushed head beside the reviewers, and a failure comes back
   to you in the next fix plan with the review findings. The tests are yours to
   keep green as you go: while you work a Step, run the tests it names, and
   before you report, the whole Go package of each Go file you changed. Run every
   test through `scripts/test.sh`: `scripts/test.sh go ./core/<pkg> -run …`
   for Go, `scripts/test.sh swift -only-testing:ProvenenciaTests/<Suite>` for
   Swift, which builds the app and its tests. It sets the tags and the
   environment; a bare `go test` misses `PROVENENCIA_NO_SYNC=1`, and a package
   run then takes many minutes (`.cursor/rules/go-tests.mdc`).
   **One Swift run per check, not one per suite.** Each `scripts/test.sh swift`
   run rebuilds the app before it tests, and the build is most of its minute
   or two. When a check names several suites, pass them all to one run
   (`scripts/test.sh swift -only-testing:ProvenenciaTests/A -only-testing:ProvenenciaTests/B`).
   Before the first run of a Step, read back what you wrote for the compile
   errors you can see (a missing conformance, a renamed call left behind): a
   run that fails to compile costs a whole build.
   Run tests in the foreground. Never wait on a process with `pgrep -f`,
   `pgrep`, or a sleep loop: `pgrep -f` matches the waiting shell's own
   command line, so the loop never ends.
   Never skip, disable, or weaken a test or a check to get there.
7. **Push and open a draft PR:**
   `git push -u origin <branch>` then
   `gh pr create --draft --base main --title "<plan §13 title>" --body-file <file>`.
   Body: plan §13 — objective, each user story with its AC evidence, deviations,
   manual check, and `Plan: <plan path>`.
8. **Docs lines of the DoD**, now that the PR has a number, the way the repo
   already records a landing before merge: the `completed.md` paragraph, the map
   row and the plan **Status** set to `Landed #N`, the plan's **Landed** note
   (only where the code differs from the plan), the brief moved to
   `spike-N/design/archive/` if gated. One commit, "Record S#-NN as landed in pull
   request N.", then push. A commit that touches only docs needs no new fast run. A spike close (S#-99) skips this step: its plan and completed.md are deleted by the PR ([`archive-docs`](../archive-docs/SKILL.md)).
9. **Report** (below).

## Fix round

1. Pull the branch. Read the ship log: the round's **Fix plan** and the findings
   each item cites.
2. Work the `F-#` items in order. For an item that carries a **failing test**:
   add the test first, run it, and confirm it **fails**. If it passes before
   any fix, do not change code for that item; report `F-# not reproduced` with
   the output. Then fix, and confirm it passes.
   **Batch the Swift runs** (round 0 step 6). Add the failing tests of every
   Swift item first and run them red in one `scripts/test.sh swift` run. Then
   make the fixes, committing each item as you go, and run every item's tests
   and suites green in one run.
3. New commits only, one per item or per behavior. Never amend or force-push.
4. If a fix changed what shipped, update the `completed.md` paragraph and the
   plan's **Landed** note in the same round.
5. Run each item's tests and the package tests (step 6 of round 0), then
   `scripts/lint.sh` until `lint: PASS`. Push. A `GATE-#`
   item is done when the check it names passes when you run it alone: a
   failing test through `scripts/test.sh go|swift` with `-run` or
   `-only-testing:`, a failing lint step through `scripts/lint.sh`, or another
   step through the script whose `run` line names it (`scripts/test.sh`,
   `scripts/perf.sh`). The orchestrator's gate confirms it.
6. Report.

## Never

- Review or second-guess your own diff for other lenses. That is the reviewers' job.
- Implement an Out line, refactor code no Step or `F-#` names, or "tidy while here".
- Reopen a Decision. If one cannot work, stop and report the ID and the evidence.
- Skip, disable, mark flaky, or delete a test. Change a check to pass.
- Edit the plan's Decisions, Scope, or ACs. Report instead.
- Comment on GitHub, mark the PR ready, or merge. The orchestrator and the user do that.

## Report

Return this to the orchestrator, and nothing longer. No narrative of what you
read or did: the commits and the orchestrator's gate show that.

```markdown
## Implementer report — S#-NN, round <n>

**Branch / PR:** `<branch>` · #<n> (draft) · head `<sha>`
**Lint:** lint: PASS (paste the PASS/FAIL lines)

**Done:** every AC and F-# not listed below (their tests pass when run as step 6 says).

| Item | Status | Evidence |
| --- | --- | --- |
| F-3 | Not reproduced | failing test passed before the fix: <output> |
| AC-2.3 | Not done | <why> |

List only items that are not plainly Done. With none, write "None." in place of the table.

**Deviations:** where the code differs from the plan or fix plan, and why. "None."
**Stopped on:** the stop condition or Decision and the evidence, or "—".
```
