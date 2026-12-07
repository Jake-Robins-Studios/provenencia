# Review — S18-99 Close Spike 18 as a decisions note

**Verdict:** Fits with changes (maintainability) · Ready with changes (executability)
**Rounds:** 1, no blocker on the plan's shape, so no round 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **M-2, the close's order** — answered (user, 2026-12-07): the close lands after #1187, so its new `project-open-and-close.md` and `unsaved-work-followups.md` take the Close project and unsaved-work leftovers. #1187 merged 2026-12-07 (`df905a2`, with Spike 19's plan).

## Writer's own calls

- S18-36 is dropped, not planned (user, 2026-12-07, asked before planning); its brief S18-D2 was never written. The map row is Descoped.
- The follow-up triage in §6 Leftovers, against the code at `973812f`: six items re-homed (the canvas's first-open drop, Close project re-warming the catalog, a cancelled search running in Go, a once-failed Swift timing test, the board's stale refusal, Close project's busy state untested) and the composer's saves in flight; the rest dropped as nits or as the user's own drops. S18-10 UX-2 and S18-15 PRF-1 were left for the user at hand-off with no recorded answer; both are re-homed, not dropped.
- `unsaved-work.md` is deleted rather than kept; its refusals move into the note's Refused with their reasons (M-3).
- The stale "S18-42 brings it under budgetWarm" comment in `promotealign/perf_test.go` is recorded in the busy-place idea section, not fixed: the close stays docs-only (M-6).

## Refresh after #1187 (2026-12-07)

#1187 merged with Spike 19's plan, so the plan was refreshed against `df905a2` (plan-pr "Refresh an existing plan"), with no new review round: the changes are retargets and homes checked by `rg`, not new design.

- Spike 19's map and feature doc link `unsaved-work.md` four times (one to "The Citation composer"). They need the rules, which `macos-client-patterns.md` holds, the composer bridge included, so every `unsaved-work.md` link now targets that section; S20-10's too, in place of the note's `#refused`. Four Retarget rows added.
- Spike 19's S19-17 already takes the composer's saves in flight, so R-7 is gone and the note's Leftovers names S19-17.
- Spike 19 (S19-16) and Spike 20 (S20-11) pulled in three items the note had as "already in `evidence-graph-followups.md`"; the note names those PRs instead.
- § Current keeps the Spike 19 and Spike 20 paragraphs (D-5).

## Round 1

### M-1 · major · R-1 adds a second section for an existing canvas loading-sign gap
**Answer:** Fixed. R-1 replaces "## No reloading sign on a revisited canvas" with one section covering first open and revisit; the T-3 key and the README change follow.

### M-2 · major · Leftover homes ignore the theme files #1187 is adding
**Answer:** To user → answered: close after #1187. R-2 goes to `project-open-and-close.md`; R-6 and R-7 to `unsaved-work-followups.md`; the `evidence-entry-on-cards.md` edit is gone. #1187's three links into `spike-18/` are §6 Retarget rows. Depends on and Stop conditions name #1187.

### M-3 · major · D-1 drops the unsaved-work design reasoning that Spike 20's next PR cites
**Answer:** Fixed. The note's Refused lists each refused option with its one-clause reason; S20-10's link retargets to the note's `#refused`.

### M-4 · minor · "Live models" misses the docs that hold several Decisions
**Answer:** Fixed. Live models adds `promote-graph-alignment.md`, `citation-formats.md`, `add-catalog-query`, `add-searchable-kind`, the maintainability lens and `catalog-queries.mdc`.

### M-5 · minor · Facts stated twice in the note and the plan
**Answer:** Fixed. The invalid field stays under Refused only; the Out row restating D-1 is gone.

### M-6 · minor · A comment the close makes permanently false is dropped, not recorded
**Answer:** Fixed. A clause in `performance-possibilities.md`'s busy-place section (§6 Re-home row 4).

### M-7 · nit · The "Already homed" cell is a run-on of thirteen items
**Answer:** Fixed. One row per idea file, as Spike 16 and 17 do.

### X-1 · blocker · The plan is not on `main`, and D-7 depends on it
**Answer:** Fixed as process: this plan merges through its docs PR before the implementer starts; D-7 says the branch is cut from `origin/main`.

### X-2 · major · The review log does not exist
**Answer:** Fixed. This log.

### X-3 · major · STEP-2's check has no way to compare against the base
**Answer:** Fixed. STEP-2's check is T-3; link breaks are T-1's, at STEP-6.

### X-4 · major · STEP-5 gives no deletion command
**Answer:** Fixed. STEP-5 gives the `git ls-files … | grep -v … | xargs git rm` line.

### X-5 · minor · The plan count
**Answer:** Fixed. 28 other plans.

### X-6 · minor · The "fixed in code" stop condition has no check
**Answer:** Fixed. It now reads: a symbol a Re-home block quotes no longer exists (`rg` it).

### X-7 · minor · Placement choices left open
**Answer:** Fixed. R-4 is a new last paragraph of its section; D-7 makes `YYYY-MM-DD` one date everywhere.

### X-8 · nit · The T-3 README check depends on file wording
**Answer:** Logged.

## Cost

Plan: 4,514 words at round 1, 4,918 at the verdict (the #1187 retargets and re-homes; check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 158k |
| 1 | executability | sonnet | 119k |
