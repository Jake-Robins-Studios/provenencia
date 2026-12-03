# Review — S17-07 Promote organizations

**Verdict:** round 1 Fits with changes / Ready with changes; round 2 pending
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet). The brief S17-D3 was reviewed with the plan.

## To user

None open. Answered during planning (user, 2026-12-03):

- S17-D3 is written; the plan waits on its board.
- Open on a promoted organization does nothing until S17-08: accepted.
- Organization summaries stay in S17-08: Promote shows a promoted organization by its ref (or research label).
- The household merge rule is the measured one (D-5): two shared members place it, one only offers it, a type conflict stops it. First put to the user as 0.75 a member, then corrected after the planning spike measured 1.375.

## Writer's own calls

- D-1: `organization_type` Conflict 3, not event type's 20; Agree 0.5 as event type.
- D-2: only `organization_name` is a shortlist key.
- D-6: households are built only for the new budget test.
- Find another record keeps its Find entry for organizations, which finds none until S17-10 (no hiding).

## Planning spike

A throwaway worktree with D-1 – D-3 applied and a test in `core/database/promotealign` (not committed) measured each AC-1 case on real Promote: one shared member 1.375 (1.875 with type; offered), two 2.75 (3.25 with type; placed), three 4.125, name alone 3, name agree with type conflict 0, "Smith household" against "Jones household" 1.55 (offered), two shared with a type conflict −0.25. §2 carries these numbers.

## Round 1

### M-1 · blocker · D-7 adds an empty-string "no title" rule beside the existing title helpers
`ConclusionSummaryDisplay.namedTitle` and `unsummarized` already give "ref shown alone"; `EvidenceSubjectCard.membershipTitle` and `PVDeleteImpact.handleName` use them. An empty title would regress when S17-08 sends a `.ref`-titled summary and hide S17-15's labels.
**Answer:** Fixed — D-7 now makes Promote's handle titles `PVTitleSource?` through `namedTitle` (gains `style:`) and `namedTitle(unsummarized:)` *(new)*; §6 macOS names the draw; T-6 covers a no-summary organization, a `.ref` person, a named person and a labelled anchor.

### M-2 · major · Docs that describe matching as three kinds stay false
**Answer:** Fixed — §6 Deletes lists `catalog-caches.md`, `promote-graph-alignment.md`, `matching.md`, the `use-catalog-session` skill and the code comments, reworded kind-agnostically.

### M-3 · major · Two more copies of the bridge helper in evidencelayertest
**Answer:** Fixed — Codebase fit: a private `bridge` helper; the four existing bridge helpers and the two new ones call it.

### M-4 · minor · A third positional fixture constructor
**Answer:** Fixed — `newLargeFixtureWith(t, persons, largeOptions{…})` replaces `newLargeFixtureAsOf`.

### M-5 · minor · Hand-kept three-kind lists in promotealign tests
**Answer:** Fixed — both read `vocabkey.PrimaryKinds()` (Deletes); the Out row is gone.

### M-6 · minor · Out row homed in this PR; D-6 restates Codebase fit
**Answer:** Fixed — the row moved to Deletes; D-6 states only the decision.

### M-7 · minor · Brief PO-4 worded for organizations
**Answer:** Fixed — PO-4 is the "titled by its ref" rule for every kind.

### Nit
`mapRestHint` lists the kinds by hand. Logged: PO-6's copy is the board's call.

### X-1 · blocker · The PR cannot start while the board is not agreed
**Answer:** Declined — intended: status stays `Blocked — on board S17-D3` until the user agrees the board, per `plan-pr` step 3. The brief's review-log link now resolves (this file).

### X-2 · blocker · An unnamed household may never reach the 1901 handle
**Answer:** Fixed — D-5 names the mechanism (`graphalign` `place` nominates canon neighbors through corresponding links), and the planning spike confirmed it on real Promote; §2 carries the measured scores.

### X-3 · major · The threshold is exact
**Answer:** Fixed — the measured scores (§2) are not on the bar; D-5 names `align.go:423`'s `score < AcceptBar` rule; T-3 asserts scores to 0.01.

### X-4 · major · T-4 and `bulkCanon` leave choices open
**Answer:** Fixed — Codebase fit gives the household rows (name, type, members); T-4 gives the graph, the proposal call and the two measurements.

### X-5 · major · T-3 specified at the AC level only
**Answer:** Fixed — T-3 names the fixture steps, the two Sources, the proposal and the assertions.

### X-6 · major · Empty-title rendering unspecified
**Answer:** Fixed — with M-1: §6 macOS gives each draw site and the option label.

### X-7 · minor · Loose paths
**Answer:** Fixed — `completed.md`'s full path; T-2 rows "as the place `toponym` rows". Line numbers are approximate by design (symbols are exact).

### X-8 · minor · Checks not runnable on Linux
**Answer:** Declined — the implementer runs on macOS, where `xcodebuild` and `scripts/check-pr.sh` run (`implement-pr`).

### X-9 · minor · Temptation and edges
**Answer:** Fixed in part — Deletes now lists the stale comments and lists the PR touches; `perf_test.go`'s other lists are not three-kind lists of what matching covers. The untested cases (no name and no members, a duplicate name) need no new behavior: an organization with neither has no candidate.

## Cost

Plan: 3,738 words at round 1, 4,171 after the answers (the measured ACs and the D-7 detail).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 154k |
| 1 | executability | sonnet | 120k |
