---
name: quick-pr
description: >-
  Ships one small Provenencia fix (a bug, a wrong value, a missing guard, a
  copy correction) as a light PR without a PR plan, a plan review, an
  implementer agent, or a ship log: check the change fits the quick limits,
  write the failing test, make the smallest fix, pass scripts/gate.sh, then
  one fresh reviewer through the quick lens, one round. Escalates to plan-pr
  the moment the change outgrows the limits. Use when the user asks for a
  quick fix, quick PR, light PR, small correction, or hotfix, or when a PR map
  row's Plan column says quick-pr. Not for features, schema, FFI, or chrome
  changes; those go through plan-pr and ship-pr.
---

# Ship a quick PR

The full loop ([`plan-pr`](../plan-pr/SKILL.md) →
[`review-plan`](../review-plan/SKILL.md) → [`ship-pr`](../ship-pr/SKILL.md))
exists so that a smaller model can build a large change without making a
decision. A ten-line fix has no decisions to hand over. Writing a 300-line plan,
reviewing it twice, and sending four reviewers over the result costs more than
the fix is worth.

This skill keeps the parts that catch bugs and drops the parts that hand work
between agents:

| Kept | Dropped |
| --- | --- |
| A failing test before the fix | The PR plan and its review log |
| `scripts/gate.sh`, full once before ready | The implementer agent: this session writes the fix |
| One fresh reviewer that never saw this session's reasoning | Lens routing, verifiers, and the second review round |
| CI on the ready PR | The ship log: the PR body is the record |

This session writes the code **and** decides what happens to each finding. The
reviewer is the only independent check, so it gets the diff and the PR body and
nothing else.

## Fits a quick PR

Every line must be true. Check them before you write code, and again before
you push.

```
- [ ] One behavior, stated in one sentence a researcher would recognize
      ("Copy Source keeps the date's qualifier"), with a reproducible wrong result,
      or a seeded vocabulary change a researcher would recognize ("A map has its
      own Source type"), or a test or tooling change that leaves the app as it
      was ("The fake has one scripting hook")
- [ ] Small in impact: a minimal change to a few functions or one component.
      One new or changed test proves it, two or three at most, and no broad
      QA pass is needed: after it lands, the user can open the app, look at
      one thing, and know it is right (for an engine-only fix, the test is
      that look)
- [ ] No migration, no catalog table or column, no catalogmodel change
- [ ] No new or changed FFI method, proto message, or engine.proto field
- [ ] No new package, registry, searchable kind, or workspace place. Seeded
      vocabulary is fine as rows added to, changed in or removed from an existing seed
      registry, following add-seeded-vocabulary (user, 2026-11-26); a new seed
      domain or Install is not
- [ ] No chrome change: every view looks the same before and after, except
      copy (a corrected string through add-localized-string is fine).
      A view that looks different needs a brief; the user can waive it, and the
      PR body says so
- [ ] No product call open, and no plan Decision or map working rule reversed
- [ ] The fix reuses existing code. It adds no private copy of a helper that already exists
```

**Size is judged by scope, not lines** (user, 2026-12-04). About 40 changed
lines of non-test code in about 3 non-test files is a signal: past it, ask
whether the change has grown a second behavior, a new mechanism or a wider QA
surface. If it has not, the PR still fits; say the size in the PR body. Never
trim working code or recount the diff to get under the number.

Two shapes fit even when the diff is wider than the signal (user, 2026-12-04):

- **A copy of an existing pattern.** The change gives one more case a shape
  the code already has, in the same layers, and the PR body names the case it
  copies ("`.metadataFieldsList` gets the row patch `.sourceTypesList` has").
  It may span Go and Swift. It still changes no FFI method or proto message,
  and it invents nothing the pattern does not already do. S18-09 was this.
- **A test or tooling change.** Test helpers, fakes, scripts and checks that
  leave the app as it was. The tests passing is the one look. When it changes
  a pattern a skill or rule teaches, the same PR updates that skill or rule.
  S18-39 was this.

Neither covers chrome, timing or concurrency (a close path, a held leave, a
wait), or a change that sets a cache key or another shape the plan would have
decided: those keep the full loop, where its reviewers caught the majors in
spikes 17 and 18.

When one line is false, it is not a quick PR. Tell the user which line and
recommend [`plan-pr`](../plan-pr/SKILL.md): a one-off PR goes to the open
even-numbered spike as a new batch ([odd and even
spikes](../../../docs/deployment-plan/README.md#odd-and-even-spikes)). Keep the
failing test you wrote; it goes into that plan's Current state. When a map row
named this PR, drop its `Q` and add the scope entry's `Re-sized planned
(date):` line, saying what the map missed
([`plan-spike`](../plan-spike/SKILL.md#re-plan)).

Security-sensitive or hot paths do not disqualify a fix. They make the
reviewer read more (step 5).

## Checklist

```
- [ ] 1. Fit: the list above; read the code the fix lands in and its callers
- [ ] 2. Branch from an up-to-date main
- [ ] 3. Red: a test that fails for the reported reason
- [ ] 4. Fix: the smallest change at the layer that owns the behavior; green; gate
- [ ] 5. Review: one pr-reviewer, quick lens, fresh
- [ ] 6. Triage and fix in place; gate again
- [ ] 7. Finish: PR body, ready, CI, report
```

### 1. Fit

Find the code: the function that computes the wrong result, its callers
(`rg -n "<FuncName>\("`), and its tests. Read them. Find the **root cause**, not
the line where the symptom shows: a fix in one caller that leaves the others
wrong is a patch, and the reviewer will rate it a major.

Load the skill for the layer you touch when the table in
[`plan-pr`](../plan-pr/SKILL.md) §4 names one. A quick PR follows the same
rules a planned one does (`add-localized-string` for copy, `go-tests.mdc` for
table-driven Go tests, `add-swift-test` for Swift tests).

### 2. Branch

`git fetch origin main`, then `git switch -c quick/<slug> origin/main`. When the
session names a branch, use that one instead. If a map row named this PR, the
slug is the row's, `Q` included (`s17-01q-<slug>`).

### 3. Red

Write the test that shows the reported wrong result, and run it. It **fails**,
for the reason the report gives. Keep the output: the PR body quotes it.

- Go: `scripts/test.sh go ./core/<pkg>/ -run '<TestName>'`.
- Swift: the test under `macos/ProvenenciaTests`, run through
  `scripts/test.sh swift -only-testing:ProvenenciaTests/<Suite>`.

No test is possible only for a copy-only change, or a fix in code that has no
test seam today. Say which in the PR body, and give the manual check instead.
"Hard to test" is not "no seam": if the behavior has a unit-test layer, use it.

If the test passes before any fix, the bug is not where you thought. Go back to
step 1. Do not fix code you cannot show is wrong.

### 4. Fix

Make the smallest change, at the layer that owns the behavior, that turns the
test green. Then run the package's tests (`scripts/test.sh go ./core/<pkg>`), then the gate without perf, in the
background, and wait for its completion notice (one gate at a time, as in
[`ship-pr`](../ship-pr/SKILL.md#2-gate)):

```bash
scripts/gate.sh --no-perf
```

`gate: PASS (no perf)` is the bar before review. `--no-perf` skips only
`scripts/perf.sh`; the full gate runs once, in step 7, before the PR goes ready.
Never skip, disable, or weaken a test or a check.

**Off a Mac** the gate's `xcode-test` check fails by design, and so does `go-perf` on a full run that would run it. Run the checks that
can run: `scripts/lint.sh` and `scripts/test.sh go`.
**CI does not run the Xcode tests, the Swift-warning check or `go-perf` (the
time budgets).** Nothing tests the Swift side, or times a budget, until the user runs `scripts/gate.sh` on their Mac, and it
must print `gate: PASS` there before the PR merges. Say so in the PR body's
**Gate** line and at the top of the report (step 7), every time, whether or not
the fix touches `macos/`: the Go engine is linked into the app, so a Go change
can still break a Swift test.

**Version.** A fix that ships product code bumps PATCH in `VERSION`,
`core/version.go` and `MARKETING_VERSION` together ([`docs/versioning.md`](../../../docs/versioning.md)).
A docs-only or test-only fix does not bump.

**Sweep.** When you renamed or deleted a symbol, `rg` its old name across
`.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift`, as `implement-pr`
step 6 does.

Commit per behavior: usually one commit for the test and the fix together, one
for the version bump. The subject is one full imperative sentence ending in a
period that says what changed for the researcher, like the rest of `git log`.

Re-check the fit list, with `git diff --stat origin/main...HEAD` as the size
signal. Grown past the scope now → stop and escalate (above).

Push and open a **draft** PR (`gh pr create --draft --base main`, or the GitHub
tools where `gh` is not available) with the body below, so the reviewer reads
the same text the user will.

### 5. Review

Dispatch **one** `pr-reviewer`:

```text
Review a Provenencia quick PR through the Quick lens. Follow
.agents/skills/review-pr/SKILL.md and .agents/skills/review-pr/lenses/quick.md.
PR body: <path to the body file, or the PR number>. Base: <merge-base sha>.
Head: <head sha>. Read-only. Return findings in the review-pr format, then the verdict.
```

Do not send it this session's reasoning, the user's conversation, or your view
of what might be wrong. The PR body is its only context beyond the code.

The quick lens covers correctness, regression, test proof, scope, and reuse,
and pulls in the security, performance and UX checks that the diff's paths call
for (`python3 scripts/route-reviewers.py`, the routing table
[`ship-pr`](../ship-pr/SKILL.md) §3 uses). There is one reviewer even when
several of those apply: name the lenses the script routes in its prompt.

The user can ask for the full reviewer set on any quick PR. Then route and
dispatch as `ship-pr` §3 does, with the PR body standing in for the plan.

### 6. Triage

Each finding gets one decision. Write the table in the PR body.

| Decision | When |
| --- | --- |
| **Fix now** | A blocker or major in code this PR adds or changes, confirmed by reading the code. A minor in a line this PR already touches. A finding that the fix adds a private copy of existing code: switch to the existing code |
| **Follow-up** | The big stuff only: a product decision, a new feature, or a fix that would take the PR past the fit list. A small, agreed, reversible fix ([`ship-pr`](../ship-pr/SKILL.md#4-triage)) that keeps the PR inside the fit list is fixed now instead. Listed in the PR body; ask the user where each goes before you finish |
| **Rejected** | Refuted by the code or a test. One line of evidence |
| **To user** | A product call, or a finding that contradicts a working rule but looks right |
| **Escalate** | The right fix breaks the fit list: a shared helper across packages, a migration, an FFI change, a second view. Stop; take the finding and the failing test to the user and recommend `plan-pr`. A map row that escalates drops its `Q` (`S17-01Q` becomes `S17-01`) |

Nits are listed in one line each and not fixed.

Fix every **Fix now** item here, test first when it is a behavior, and push.
The next gate is step 7's full one: a `--no-perf` gate before it would run the
same checks on the same head. There is **no second review round**. When a fixed item was a
**blocker**, dispatch one `pr-reviewer` to verify that item alone:

```text
Try to disprove that this finding is fixed, against the code at <head sha>. Read-only.
<finding>
Answer: Fixed / Not fixed / Unclear, with the evidence.
```

Not fixed after one more try → stop and take it to the user. That reviewer
returns before step 7's full gate starts: the gate never runs beside a
reviewer, whose targeted tests would load the Mac during the timing tests.

### 7. Finish

1. `git fetch origin`; if `origin/main` moved, merge it. Then run the full
   gate, `scripts/gate.sh` with no flag, once: it runs `go-perf` only when
   the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`).
   Never mark the PR ready on a `PASS (no perf)`. When perf stops on a busy
   Mac (`the Mac is busy`, after waiting a minute for CPU use to drop to half),
   stop and ask the user before running it again: something of theirs may be
   running.
2. Update the PR body (template below). Push.
3. If a map row named this PR, set its Status to `Landed #N` and add the
   `completed.md` paragraph in one commit, "Record S#-NNQ as landed in pull
   request N.", as `implement-pr` step 8 does. An ad-hoc quick PR (no map row)
   changes no planning docs.
4. Mark the PR ready (`gh pr ready <n>`), so CI runs, and start
   `gh pr checks <n> --watch` with `run_in_background: true`. Do not hold the
   report for it ([`ship-pr`](../ship-pr/SKILL.md#8-finish) step 3); when the
   watch ends, tell the user in one line: green, or which check is red. A red
   check is fixed once here; red again → back to the user. Green CI covers Go
   and the strings lint only; off a Mac, the PR is still not mergeable until
   the user's Mac gate passes.
5. Report (below), with CI still running. The user reviews and merges. Never merge.

## PR body

```markdown
**Quick PR** ([`quick-pr`](.agents/skills/quick-pr/SKILL.md))

**Problem.** What the researcher saw, with the input and the wrong result.
**Cause.** `path/to/file.go:42` `FuncName`: why it computed that.
**Fix.** What changed, at which layer, and the existing code it reuses.
**Test.** `TestName/case`: failed before the fix (quote the line), passes after.
Or: no test, and why; the manual check.
**Gate.** gate: PASS (paste the PASS/FAIL lines). Off a Mac: which checks ran, then
"⚠️ **Not run: `xcode-test`, `swift-warnings`, `go-perf`.** CI does not run them. Run `scripts/gate.sh` on a Mac and get `gate: PASS` before merging."
**Version.** 0.9.0 → 0.9.1, or none and why.
**Not in this PR.** What the fix left alone on purpose.

### Review (quick lens)
| ID | Severity | Title | Decision | Evidence |
| --- | --- | --- | --- | --- |
Nits: …
**Follow-ups:** one line each, with a suggested home.
```

## Report to the user

```markdown
**Quick PR ready for review:** <PR link>
- ⚠️ Off a Mac only: **Run `scripts/gate.sh` on your Mac before merging.** CI does not run the Xcode tests, so they have not run on this PR.
- Fixed: one plain sentence on what the researcher sees now. No IDs.
- Manual check: one or two bullets, plain language; the build command when the fix touches `macos/`.
- Needs you: only when there is something (To user items, follow-ups with a suggested home).

The test, the review's findings and the verdict are in the PR body; leave them out of the report.
```

## Never

- Start a quick PR for a change that fails the fit list, or keep going once it does.
- Fix without a red test, except the two cases step 3 names.
- Send the reviewer this session's reasoning.
- Run a second review round, mark the PR ready with a blocker open, or merge.
- Report a PR whose gate ran off a Mac without the Mac-gate warning, or call green CI proof that the Swift tests pass.
- Choose a follow-up's home without asking the user, or put it in `docs/dogfood/`.
