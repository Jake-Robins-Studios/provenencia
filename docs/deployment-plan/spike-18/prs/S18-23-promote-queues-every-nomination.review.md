# Review — S18-23 Promote queues every nomination

**Verdict:** round 1: Reshape — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1: how should the page name the role of a via row once two-bridge rows appear? Recommended: the engine sends the nominating bridge. **Answered (user, 2026-12-04): the engine sends the role's bridge** → D-5, D-6.

## Writer's own calls
- One `TopK` per neighbour over all its links (D-2), as `matching-model.md` already states; a neighbour joined twice can get fewer candidates than today.
- The engine sends the bridge Subject id, not the role text (D-5): the page already words a term from the bridge's own observations.
- A held candidate is pushed in `seed` without re-scoring (D-4), kept only because the Batch 6 rule names it.
- 50 seeded shuffles per fixture, `math/rand` as the other matching layers.

## Round 1

### M-1 · blocker · The page names the via relationship from Swift's first bridge, not the key the engine chose
`PromoteModel.reasonText` takes `flow.bridge(between:and:)?.term`, the first bridge on the page between the two Subjects. Two-bridge via rows become reachable with this PR, so the role named can be wrong and order-dependent. Better shape: the engine sends the nominating link; Swift reads it; delete `bridge(between:and:)`.
**Answer:** To user → answered: Fixed — D-5, D-6, US-2, T-5–T-7, STEP-4, STEP-5. The engine sends the bridge Subject id (`via_bridge_subject_id = 26`); an implied-only link sends none, which keeps the "no phrase" rule in Go.

### M-2 · blocker · A third hand-rolled way to visit each layer neighbour once
`release` has a `done` map, `supports` filters a scan, and the plan added a gathered map in `place`. Better shape: group `layerAdj` by neighbour in `newState`, in a fixed order.
**Answer:** Fixed — D-1, STEP-1; `release`'s `done` and `supports`' filter go (Deletes). D-3's least-key rule falls out of the order.

### M-3 · minor · Invariant scaffolding departs from the model the skill names
**Answer:** Fixed — D-7 uses `invariantSeed`, `invariantCases` and `math/rand`, as `core/propertycompare`.

### M-4 · minor · Shuffle the whole Align input in one named helper
**Answer:** Fixed — `shuffledInputs` (D-7, Codebase fit).

### M-5 · minor · D-4 re-scores in `seed` for a state D-5 says cannot happen
**Answer:** Fixed — D-4 pushes the held candidate as it stands; Scale no longer counts extra scores.

### M-6 · minor · D-3's via-key rule is not in the domain doc
**Answer:** Fixed — STEP-7's sentence names the key order and the bridge the page shows.

### M-7 · minor · T-3 builds a fourth two-bridge fixture inline
**Answer:** Fixed — `twoBridgesTwoHandles` is a builder in the invariant table (D-8).

### M-8 · nit · Written once
**Answer:** Fixed — fixtures live once in §6 Fixtures; Deletes no longer lists a move.

### X-1 · blocker · `twoRolesAtOneEvent` is underspecified
**Answer:** Fixed — §6 Fixtures gives ids, refs, names, event type, bridge direction, associations and the one canon edge. The values were run against `main` and against a trial of D-2 to D-4: today P lands on PER-H2 (`agrees`, weak) with `witness` first; with the trial, on PER-H (`via`) in both orders.

### X-2 · major · Parent/spouse fixtures leave names, ids and direction open
**Answer:** Fixed — §6 Fixtures; "both orders" is defined there. `relationship·child·related_to` was the key observed in the trial.

### X-3 · major · STEP-2 and D-4 have no check that tells right from wrong
**Answer:** Fixed in part — D-4 is now a push with no re-score, so it costs nothing; it stays because the Batch 6 working rule names it, and T-4's shuffles of fixed rows and candidate lists run through it.

### X-4 · minor · STEP-3's check is ambiguous
**Answer:** Fixed — STEP-6 says `git stash` the `align.go` changes, run T-4, `git stash pop`.

### X-5 · minor · D-6 leaves shared-state handling open
**Answer:** Fixed — D-7 clones every list and the candidates map, in a fixed shuffle order.

### X-6 · minor · The Precedent is inexact
**Answer:** Fixed — §4 Precedent names `math/rand` `NewSource(invariantSeed)`.

### X-7 · minor · Status and review fields disagree
**Answer:** Fixed — the map row stays Scoped until the verdict.

## Cost
Plan: 3,127 words at round 1.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 146k |
| 1 | executability | sonnet | — |
