---
name: ship-pr
description: >-
  Orchestrates one Provenencia PR from a Planned plan to a ready-for-review PR:
  dispatches the implementer, runs scripts/gate.sh itself (without perf in the
  loop, beside the reviewers; full once before hand-off), fans out fresh
  reviewers routed by the diff's paths (conformance and regression and
  maintainability always; user experience, and one combined security and
  performance reviewer, when their paths are touched), dedupes and verifies
  their findings,
  writes one fix plan, and loops at most two review rounds before handing the
  PR to the user. After hand-off, batches the user's manual-check notes and
  asks before each fix whether to fix them directly or through the agents.
  Keeps the ship log. Use when the user asks to ship,
  implement, build, or run the implementation workflow for a planned PR
  (S#-NN), to resume one, or when the user reports manual-check findings on
  a PR it handed over.
---

# Ship a PR

This session is the **orchestrator**. It owns the loop, the ship log, and every
call that is not code. It does not write product code, and it does not review
code itself: the implementer builds, fresh reviewers judge, and this session
decides what happens to each finding. The one exception is a **quick fix** the
user chooses after hand-off ([9. After hand-off](#9-after-hand-off-the-users-manual-check)).

```
orchestrator ──plan──▶ implementer ──report──▶ orchestrator ─┬─ runs scripts/gate.sh --no-perf (background)
     ▲               (scripts/lint.sh)                       └─ 2–4 reviewers in parallel, routed by path (fresh, read-only)
     │                                                              │
     └──────────── fix plan ◀── triage (gate result + findings) ◀───┘
```

Skills the other roles load: [`implement-pr`](../implement-pr/SKILL.md),
[`review-pr`](../review-pr/SKILL.md). Plans come from [`plan-pr`](../plan-pr/SKILL.md).

## Roles and agents (Claude Code)

| Role | Agent | Model | Context |
| --- | --- | --- | --- |
| Orchestrator | This session | The session's model | The plan, the ship log, reports, findings |
| Implementer | `pr-implementer` (`.claude/agents/pr-implementer.md`) | Smaller | The plan or the round's fix plan. Nothing else |
| Reviewer | `pr-reviewer` (`.claude/agents/pr-reviewer.md`), once per routed reviewer | Strongest | The lens, the plan, base and head. Never the implementer's reasoning |
| Verifier | `pr-reviewer`, with a verify prompt | Strongest | One finding and the code |

Start each implementer and reviewer as a new agent. Do not continue an earlier
reviewer into round 2; a reviewer that saw round 1 defends it.

## Quiet in chat

The user does not read the loop as it runs; they read the hand-off report. So
the details go in the ship log, not the chat:

- **Between steps, one line in chat**, e.g. "Round 1 review: 4 reviewers, 7
  findings, 5 to fix." No findings, triage tables, fix plans or reports pasted
  into the chat; they are written once, in the ship log.
- **Write the ship log in few edits**: one per round entry, not one per row.
  Every edit shows in the chat.
- **Keep dispatch messages to pointers.** An agent gets the paths and the
  round (as the steps below give them), not a restatement of the plan or the
  findings: it reads those from the files.
- The chat carries more only when you stop or need the user's answer.

## Before you start

- The change is not a quick fix. A map row whose **Plan** column says
  `quick-pr`, or a request for a small fix with no plan, goes to
  [`quick-pr`](../quick-pr/SKILL.md) instead: one reviewer, no plan, no ship log.
- The plan's **Status** is `Planned`, its **Review:** log exists, and its
  **Open questions** is `None.` Otherwise stop and tell the user; the plan goes
  back to [`plan-pr`](../plan-pr/SKILL.md).
- The branch in the plan header does not exist yet (or you are resuming: read
  the ship log and continue from its last entry).
- You are on the user's Mac: `scripts/gate.sh` needs `xcodebuild`. On
  another machine the gate cannot pass; stop and say so. CI runs no Xcode
  tests, so this gate is the only place the Swift tests and the Swift-warning
  check run: never hand over a PR whose gate did not pass on the Mac.

## Loop

```
- [ ] 0. Ship log: create prs/S#-NN-<slug>.ship.md from the template below
- [ ] 1. Implement: dispatch pr-implementer with the plan (round 0)
- [ ] 2. Gate: read the report; start scripts/gate.sh --no-perf in the background, in the same message as step 3
- [ ] 3. Review round 1: route by path; pr-reviewers in parallel with the gate, full diff
- [ ] 4. Triage: the gate's result and every finding; dedupe, verify, decide; write Fix plan 1
- [ ] 5. Implement Fix plan 1
- [ ] 6. Review round 2, no gate beside it: reviewers with a Fix-now blocker or major, fix commits only
- [ ] 7. Triage round 2; Fix plan 2 for blockers and small fixes; implement
- [ ] 8. Finish: merge main, one full gate, PR body, ready for review, CI, report
- [ ] 9. After hand-off: collect the user's notes; ask quick fix or agents; one batch per answer
```

### 1. Implement

Dispatch `pr-implementer`:

```text
Implement the Provenencia PR planned in <plan path>. Follow
.agents/skills/implement-pr/SKILL.md, round 0. Return the report it defines.
```

If the report says **Stopped on**, stop the loop. Record it in the ship log and
take it to the user: a stop means the plan was wrong, and the plan is fixed
with `plan-pr`, not around it.

### 2. Gate

The implementer runs only `scripts/lint.sh` (gofmt, `go vet`, and
the strings, guidance-name, plan-doc and pattern checks: seconds) and the
tests its Steps name. The gate is yours. Start `scripts/gate.sh --no-perf`
on the pushed head with `run_in_background: true`, **in the same message**
that dispatches step 3's reviewers, so the gate and the review run together
and a failure reaches triage with the findings, in one fix plan. Run it as a
background command, not through an agent: it answers yes or no, and its
output goes into the fix plan as it is.

Before you start it, make sure the implementer has returned (stop the agent
first if it has reported but not exited): its test runs share the Mac with
the gate. **One gate at a time.** Wait for the completion notice; a gate the
shell moved to the background is still running, so never start it again while
one runs. Never wait on a process with `pgrep -f`, `pgrep`, or a sleep loop:
`pgrep -f "scripts/gate.sh"` matches the waiting shell's own command line,
so the loop never ends.

`--no-perf` skips only `scripts/perf.sh`, the full-size timing tests, Go and Swift (about 7 minutes).
The **full** gate runs once per PR, in [8. Finish](#8-finish), on the head
merged with `main`. A Fix plan's `Check:` line names `scripts/lint.sh`; the next gate
confirms it. That is the full gate after the last fix round (below).

Triage waits for both the gate and the reviewers.

- **PASS** → triage the findings.
- **FAIL** → each failing check is a finding, `GATE-#`, **blocker**, Fix now:
  the output is its evidence, so it needs no verifier. Its fix-plan item pastes
  the failing lines (the test and its message, or the check's output) and the
  command that reproduces it alone. A FAIL with no other finding is a fix
  round of its own.
- **After the last fix round, the gate is the full one.** Only round 1 has a
  `--no-perf` gate beside it. After Fix plan 1, round 2's reviewers (if any go
  back) run alone; after their triage, and Fix plan 2 if there is one, go
  straight to [8. Finish](#8-finish). Its full gate runs every check a
  `--no-perf` gate would, on the same head, so a `--no-perf` gate before it
  only repeats them (S20-03: 5 minutes). It never runs beside a reviewer: a
  reviewer's targeted test would load the Mac during the timing tests. A FAIL
  there goes back to the implementer as a fix round of one item, ended by
  another full gate. Those rounds are not review rounds.
- **Three failed gates in a row** stop the loop, whether each ran beside a
  review or alone: take the log to the user. A perf run that stopped on a busy
  Mac ([8. Finish](#8-finish)) is not a failed gate.

### 3. Review

Five lenses, up to four reviewers. Conformance and maintainability run on every
PR. User experience runs when the diff touches its paths. Security and
performance share **one** reviewer, which runs when the diff touches either
lens's paths. Both lenses look for the same thing: an input or a count with no
bound. That reviewer reads both rubrics, and its findings keep their own `SEC-`
and `PRF-` IDs.

| Reviewer | Rubric | Runs when the diff touches |
| --- | --- | --- |
| Conformance and regression | `review-pr/lenses/conformance.md` | Always |
| Maintainability | `review-pr/lenses/maintainability.md` | Always |
| User experience | `review-pr/lenses/ux.md` | `macos/App/**`, `Localizable.xcstrings`, `core/apperr` |
| Security and performance | `review-pr/lenses/security.md` and `review-pr/lenses/performance.md` | A path in either lens's list, or added code that builds SQL or opens a URL |

The path lists live in one place, `scripts/route-reviewers.py`. Route with it:

```bash
python3 scripts/route-reviewers.py --base <base sha> --head <head sha>
```

It prints RUN or SKIP for each reviewer with the files that matched, and a
`Ship log:` line to paste into the round's entry. Then read the diff too: a
path list cannot see "loads a stored weight". Code that loops over, keys,
joins or derives from data the app did not write gets the security and
performance reviewer wherever its package is, and a PR that adds such a
package adds it to the script's `SECURITY_PATHS`. The table routes by folder
where a concern lives in one: a folder a lens should read that no entry
matches is a finding against the table, fixed in the script in this PR, not a
skip. For Go, `lint.sh` holds it: a new folder under `core/` or `api/` is
routed or in the script's `EXEMPT_FOLDERS` with its reason. When you are unsure,
dispatch the reviewer. A skipped reviewer is cheap to add and a missed
blocker is not. A reviewer you add by reading the diff goes in the ship-log
line with its reason. The user can ask for every reviewer on a PR.

The implementer's `lint.sh` already ran `scripts/check-patterns.py`, so the trap shapes it
checks (SQL built from a value, a bare `Text("…")`, a hand-built IN list) are
settled before any reviewer starts.

**Models.** Every reviewer and the verifier run on the agent's default (Opus).
Conformance ran on Sonnet from 2026-10-18; the user moved it back on 2026-11-06
after four misses across PRs.

Dispatch one `pr-reviewer` per routed reviewer, **in parallel**:

```text
Review a Provenencia PR through the <Lens> lens. Follow
.agents/skills/review-pr/SKILL.md and its rubric for this lens.
Plan: <plan path>. Base: <base sha>. Head: <head sha>. Round: 1.
Read-only. Return findings in the review-pr format, then the verdict.
```

The combined reviewer's first two lines are:

```text
Review a Provenencia PR through the Security and Performance lenses together.
Follow .agents/skills/review-pr/SKILL.md and both rubrics.
```

Round 2 adds: `Round: 2. Ship log: <path>. Scope: <round-1 head>...<head>.`
Round 2 goes only to reviewers that had a Fix-now **blocker or major**. The
combined reviewer goes when either lens did. A minor or nit fixed in the round
does not send its reviewer back. Read its part of the fix commits yourself and
mark it **Resolved** in the ship log, or **Not resolved** with what is missing.
Round 2 can only add blockers, so a re-review for a minor buys nothing.

A `GATE-#` fix belongs to no lens, and no reviewer read it in round 1. When it
changes non-test code beyond a mechanical fix (gofmt, a vet complaint), the
conformance reviewer goes to round 2, scoped to those commits, even if it had
no Fix-now finding of its own. A mechanical or test-only gate fix you read
yourself and mark **Resolved**, as for a minor.

### 4. Triage

Every finding gets exactly one decision, written in the ship log.

1. **Route.** Move each **Outside my lens** note to the lens it belongs to and
   treat it as a finding at the severity it deserves.
2. **Dedupe.** Same place and same problem from two lenses → one finding; keep
   the higher severity; list both IDs.
3. **Verify.** Read the code each finding names. Confirm it yourself when it is
   plain. For a **blocker** or **major** that is low confidence, surprising, or
   disputed by another lens, dispatch a verifier:

   ```text
   Try to disprove this finding against the code at <head sha>. Read-only.
   <finding>
   Answer: Confirmed / Refuted / Unclear, with the evidence.
   ```

   A conformance finding that carries a failing test is verified by the fix
   round itself (the implementer runs it red first); mark it Fix now.
4. **Decide.**

| Decision | When |
| --- | --- |
| **Fix now** | Verified blocker or major whose Fit is this PR. A defect in code this PR adds or changes, whatever later PR would first reach it. A **same-pass cleanup** (below), whatever its severity and whatever Fit the reviewer wrote. A minor or a stale comment in a file this PR adds or changes. Any finding that is a **small, agreed, reversible fix** (below), whatever Fit the reviewer wrote |
| **Later PR** | The finding belongs to a PR already on the map (copy for a code that S#-NN surfaces, a check S#-NN's DoD needs). Write it into that PR's plan now (its Scope, Strings or DoD), or into its map scope entry when it has no plan yet, and name where in the ship log. No user approval needed |
| **Follow-up** | Only the big stuff: a significant product decision, a new feature, work past the small-fix limits (below), a change that needs its own brief or a schema change, or a Reshape. Goes to the PR body's follow-up list and the ship log's. Ask the user where each one goes before you finish (step 8); nothing lands in `docs/ideas/` or the map until they say. Recommend a map row or dropping it, never an idea file: a file in `docs/ideas/` is created or added to only when the user asks for an idea file for that item, in their own words (user, 2026-12-16: too much was landing there). A yes to a question that offered an idea file beside other homes is not that permission; ask which home. Never `docs/dogfood/`, which holds feedback from people using the app. Spike close (S#-99) triages every ship log's list, so none is lost with the logs |
| **Rejected** | Refuted, out of the plan's scope with no harm, or contradicted by a Decision or working rule. One line of evidence. A rejection that rests on a premise (how users will behave, how rare a case is, "inside budget") needs evidence for the premise: a test, a count, or a measurement at the map's **Scale**. Without it the finding is **To user**, not Rejected |
| **To user** | Contradicts a plan Decision, an AC, or a working rule but looks right; a product call; two lenses that disagree and the code cannot settle it. Pauses the loop |
| **Logged** | Nits. Copy each reviewer's one-line **Nits** list into the ship log under the round's table, as is: no row each, no evidence |

**Small, agreed, reversible fixes are done, not handed off.** A follow-up is
work the user has to schedule, so it is kept for the big stuff. A finding is
**Fix now** when all of these hold, even in code this PR does not otherwise
touch, as long as it is in the views or packages this PR works on:

- **Small:** small in impact, as the
  [`quick-pr`](../quick-pr/SKILL.md#fits-a-quick-pr) fit list judges it: by
  scope, with about 40 changed lines of non-test code as a signal, not a rule.
- **Agreed:** the right result is already settled by the plan, a working
  rule, a skill, the board, or plain correctness. No product decision is open.
- **Reversible:** easy to undo in a later commit. No migration, catalog
  table or column, FFI or proto change, no change to stored data, and no
  layout the board did not draw.

A choice between two reasonable small options that is easy to undo (a copy
wording, which of two kit controls) is not a product decision: take the
better one, Fix now, and list it in the PR body under **Calls made in
review**, so the user can reverse it. It goes **To user** only when it
contradicts a Decision, an AC or a working rule.

These ride whichever fix plan is open: round 1's, or round 2's. A small fix
raised in round 2 goes into Fix plan 2 beside its blockers, or makes one if
there are none; it needs no third review round.

**Same-pass cleanups.** A maintainability finding of the shape "extract the
shared helper, registry, or fixture and move the copies onto it" is **Fix now**
when this PR adds, changes, or copies again any one of those copies, or adds an
entry to the hand-rolled list. Do it on this PR, across every package that
holds a copy, even ones the PR did not otherwise touch, and even when the
plan's Out line or a Decision deferred it to "a preparatory PR" or an idea
file: those lines recorded the debt, they do not ask for a second PR. The
review exists to catch these and close them in the same pass. Note the Out
line or Decision it supersedes in the fix plan and the plan's Landed note. Take
it **To user** only when the refactor changes behavior a researcher can see or
needs a product call. A cleanup whose copies this PR does not touch at all is
a Follow-up, unless it passes the small-fix rule above.

Find the copies by **body, not name**. A reviewer names the copies it saw;
others hide under different names (`nullStr`, `nullJSON`, `emptyAsNil` were
one function). The fix plan's Check gives a grep over the signature and body
shape (for example `grep -rnE "^func \w+\((s|b) (string|\[\]byte)\) any \{" core api`)
and the exact lines it may still print, so the implementer and the next
reviewer can prove none are left.

A finding that contradicts the plan is never fixed by quietly changing the
plan. The plan's Decisions bind the orchestrator too, except where the
same-pass cleanup rule above supersedes a deferral.

**A deferral is not a measurement.** A cost an earlier ship log or plan
deferred (a Follow-up, an idea file, "inside budget") that this PR makes
larger is measured again at the map's **Scale** before it is deferred a second
time. If the gate's budget fixture is smaller than the Scale, say so in the
ship log; a budget met there does not settle a performance finding.

**Re-rate before you decide.** A reviewer's severity is a floor to check, not
a ceiling. Raise it when the finding is rated down for a reason
[`review-pr`](../review-pr/SKILL.md) "Rate the code as merged" rules out:
"nothing calls it yet", "the plan said so", "it is small". A finding whose
`Fit:` names a later PR, in code this PR adds, is **Fix now** (or **To user**
when it contradicts a Decision), never Follow-up.

5. **Write the fix plan** in the ship log, in the plan's Step shape:

   ```markdown
   **F-1 — One line** (from CON-2, MNT-4)
   Files: `path`. Skill: `add-…` if any.
   Failing test first: `TestX/case` — <code from the finding>
   Do: what to change, naming the existing code to reuse.
   Check: the test passes; scripts/lint.sh PASS.
   ```

   Order: blockers first, then majors, then the small fixes and minors riding
   along. Keep it to what the findings need; this is not a second plan.

### 5–7. Fix rounds

Dispatch `pr-implementer` with `Ship log: <path>. Round: <n>. Follow
.agents/skills/implement-pr/SKILL.md, fix round.` Then round 2's reviewers,
when the round sends any back, with no gate beside them. The next gate is
step 8's full one ([2. Gate](#2-gate)).

An `F-#` reported **Not reproduced** drops its finding as Rejected, with the
test output as evidence.

**Caps.** Two review rounds. Round 2 can only add **blockers**. After round 2,
the PR goes to the user with whatever is open; there is no round 3 without the
user. A Fix plan 2 exists only for round-2 blockers and small, agreed,
reversible fixes ([Triage](#4-triage)), and for round 2's `GATE-#` failures;
it is gated by step 8's full gate, not reviewed again.

### 8. Finish

The loop is done when the gate passes and no **blocker** or **major** is open
(every one is fixed, deferred by an explicit Follow-up decision, or answered by
the user).

0. Bring the branch up to date, then run the one **full** gate. `git fetch
   origin`; if `origin/main` moved since the branch was cut, merge it (in an
   app-made worktree, the `sync_with_base_branch` tool). Then run
   `scripts/gate.sh` with no flag, in the background, and wait for
   `gate: PASS`. It runs `swift-build`, `go-perf` and `swift-perf` by what the
   branch changes (`scripts/perf.sh --help`), and prints a SKIP line for each
   it leaves out. This is the run the PR is handed over on: never mark a PR
   ready on a `PASS (no perf)`. CI tests the Go side of the PR merged with
   `main`, but only this run tests the Swift side and the time budgets, and a
   field this PR removed can still be used by code that landed there
   meanwhile. A FAIL goes back to the implementer as a fix round of one
   item ([2. Gate](#2-gate)), and its fix ends with another full run. Commits
   after a PASS that touch only the ship log and the PR body need no new run.
   **A busy Mac.** `perf.sh` waits up to a minute for CPU use to drop to half
   before each timing step. If it is still busy, that step (`go-perf` or
   `swift-perf`) does not run and the gate prints `the Mac is busy`: something
   of the user's may be running. A go-perf or swift-perf FAIL that prints the same line (the Mac got busy during the
   run) is the same case. Stop and ask the user; run the full gate again only
   when they say. It is not a gate failure and goes to no implementer.
1. Update the PR body: what shipped against each user story, AC evidence,
   review summary by lens, **Calls made in review** (each small choice made
   for the user, one line, easy to reverse), follow-ups, deviations, the plan's **Manual check**,
   and links to the plan, its review log, and the ship log (for a spike close, S#-99, the plan path and "deleted in this PR").
2. Commit the final ship log on the branch ("Record the S#-NN ship log.") and push. A spike close (S#-99) removes the spike folder in that same commit, `git rm -r docs/deployment-plan/spike-N`, subject "Record the S#-99 ship log and remove the Spike N folder." ([`archive-docs`](../archive-docs/SKILL.md)). Then run the link comparison in `archive-docs` "Retarget"; a new broken link is fixed in its own commit before step 3.
3. `gh pr ready <n>`. CI runs on non-draft PRs. Start
   `gh pr checks <n> --watch` with `run_in_background: true`, then report
   straight away: do not hold the report for CI. CI runs a subset of the full
   gate that just passed (Go and the strings lint), so it rarely changes the
   answer, and the user's manual check takes longer than CI does (S19-05: CI
   was 6 of 36 minutes). When the watch ends, tell the user in one line: green,
   or which check is red. A red CI check is a gate failure: one fix round, then
   back to the user if it stays red. The PR's checks are the CI record: do not
   write CI results into the ship log, and push nothing after `gh pr ready`
   except the fix for a red check. Any push re-runs the whole pipeline, since
   the workflows' path filters match the PR's full diff against `main`, not the
   last commit.
4. Report to the user (below), with CI still running. The user does the
   manual check, reviews, and merges.

### 9. After hand-off: the user's manual check

Once the PR is handed over, the user tests it by hand and sends what they find.
Across Spikes 15–16 this stage was about a quarter of every ship log's tokens:
each note started its own implementer (80–100k, mostly re-reading the plan and
the diff) and often a reviewer after it. S15-39 ran five such rounds in one day.

**Agents are opt-in here.** No implementer or reviewer runs after hand-off
unless the user picks it for that batch.

1. **Collect.** When a note arrives, log it as `USR-#` and say what you have
   so far ("USR-1, USR-2 logged"). Do not fix anything yet. Ask whether there is
   more, unless the user said that is everything.
2. **Ask, every batch.** Once the user says the batch is complete, list the
   notes, give your recommendation, and ask:
   - **Quick fix.** You fix the batch yourself in this session, with no
     implementer or reviewer.
   - **Implementer + review.** One Fix plan for the whole batch, one
     `pr-implementer` round, then one review through the quick lens
     ([`review-pr`](../review-pr/SKILL.md)), or the lenses the user names.

   Recommend quick fix when every note is a small local change (the
   [`quick-pr`](../quick-pr/SKILL.md#fits-a-quick-pr) fit list). Recommend the
   agents when a note needs schema, FFI, a new package, a second view, or a
   diagnosis you cannot see the end of. Recommendation only: the user decides,
   and with no answer, nothing runs.
3. **Quick fix: the `quick-pr` discipline.** A failing test first where a test
   reaches the behavior, the smallest change, `scripts/gate.sh --no-perf`,
   one commit per note, then one full `scripts/gate.sh` before the batch's
   last push. If a note turns out bigger than the fit list, stop on that
   note and ask again; do not switch to the agents on your own.
4. **Implementer + review: one round per batch.** One Fix plan holding every
   note, one implementer, then one gate beside one review (step 2). A finding that review raises
   goes back to the user under step 2, not straight into another round.
5. **A test that fails only sometimes** (passes on re-run, or fails only in a
   fresh process) gets one try at its cause. If it is still flaky, take it to
   the user with what you saw; do not start fix agent after fix agent. The same
   holds for a red CI check after hand-off.

Log each batch in the ship log as `## User round N` (template below), with the
path the user chose, and add its rows to **Cost**.

## Ship log

Path: beside the plan, `prs/S#-NN-<slug>.ship.md`. Committed on the PR branch.
It is how the loop resumes, how the user audits it, and what the next planner
reads when something went wrong.

```markdown
# Ship log — S#-NN Title

**Plan:** [`S#-NN-<slug>.md`](S#-NN-<slug>.md) · **Branch:** `<branch>` · **PR:** #<n>
**State:** implementing | review 1 | fixing 1 | review 2 | fixing 2 | gate | ready | stopped — <why>

## Round 0 — implement
Head `<sha>`. Fast PASS. Report: <deviations, or "none">.

## Round 1 — review
Gate (beside review): FAIL go-test → GATE-1. Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `TestX/case` fails: <message> | Fix now → F-1 | gate output |
| CON-1 | CON | blocker | … | Fix now → F-2 | verified: <how> |
| MNT-3 | MNT | major | … | Follow-up | copies untouched by this PR; home asked at step 8 |
| SEC-2 | SEC | major | … | Rejected | `objectpath.Validate` already guards this, line 31 |

Nits (logged): `MNT-5 · core/x/y.go:42 · rename …` · `CON-4 · …`

### Fix plan 1
**F-1 — …**

## Round 1 — fix
Head `<sha>`. Fast PASS. F-1 done; F-3 not reproduced (dropped CON-3).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON.
…

## Result
Gate PASS · open: none · follow-ups: MNT-3, UX-5 · to user: —

## User round 1 — quick fix | implementer + review
Batch: USR-1, USR-2 (user, <date>). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | … | Fixed in `<sha>` |
| USR-2 | … | Fixed in `<sha>` |

Gate PASS at `<sha>`.

## Cost
Plan: 6,912 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 182k |
| 1 | CON | opus | 96k |
| 1 | verifier SEC-2 | opus | 31k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **…** |
```

**Cost.** After each agent returns, add its row: the token count the Agent
tool's result reports for it (Claude Code prints it with the agent's tool
uses and time). Where the client shows no count, write `—`. Copy the plan's
word count from `python3 scripts/check-plan-docs.py <plan>`. The table is
how the workflow's cost is measured: which stage to trim next is read from
these rows across PRs, not guessed.

## Report to the user

Short and plain. The user wants three things: what it does, how to check it,
and the link. Review rounds, findings, cost and requirement IDs are in the ship
log and the PR body; leave them out.

````markdown
**S#-NN is ready for review:** [#<n>](<PR URL>)

Full gate passed. CI is running; I'll tell you when it finishes.

**What it does**
- 2–5 bullets in plain language: what the researcher can now do or see, and what changed in behavior. No AC, D, F or finding IDs, and no type or file names unless the user would recognize them.

**Manual check**
- Open the project and run it (⌘R):
  ```bash
  open /absolute/path/to/checkout/macos/Provenencia.xcodeproj
  ```
- The plan's §10 steps, one bullet each, in plain language: what to do, and what you should see.
- Send me everything you find. Once you say that's all, I'll ask whether to quick-fix it here or run an implementer and a review.

**Needs you** (only when there is something)
- A To user item, or a follow-up needing a home, one line each with your recommendation.
````

Use the path of the checkout the branch is in (a worktree's own path when you
worked in one). Ask where each follow-up goes: a row on the map, or dropped, with
your recommendation; never `docs/dogfood/`. Offer an idea file only when the
user has asked for one, and write to `docs/ideas/` only on their explicit
answer for that item ([Triage](#4-triage), Follow-up). Write the follow-up
anywhere only once the user answers.

If the loop stopped early, say where, why, and what you need.

## Never

- Write or edit product code. The implementer does; you write the ship log and the PR body. The exception is a quick fix the user chose after hand-off (step 9).
- Start an implementer or a reviewer after hand-off without the user choosing it for that batch.
- Let a reviewer see the implementer's report or reasoning.
- Fix a finding by changing the plan's Decisions, Scope, or ACs.
- Run a third review round, mark the PR ready with a blocker open, or merge.
- Put a follow-up, review finding or Out line in `docs/dogfood/`, or choose a follow-up's home without asking the user.
- Create or add to a file in `docs/ideas/` without the user's explicit permission for that item.
