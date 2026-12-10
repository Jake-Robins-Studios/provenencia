# Review — S20-05 A shared member counts once, whatever their roles

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1 (no blocker, no reshape). **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None. The one product question was asked while planning: whether the "looks the same" warning between two rows set to New gets the same rule. Answer (2026-12-10): "Fix both". It is in the plan (D-4) and in the map's Batch 3 rule.

## Writer's own calls

- **The bug needs both records to hold both roles.** The role is part of the link key, so "Head" on the 1911 side alone corresponds to nothing and scores 1.875 already. The test, the manual check and the map's bar 6 now say "each recording that person as both member and head". A throwaway prototype at `41fb977` reproduced the audit's 3.250 and the fix's 1.875.
- **D-3:** a neighbour whose links both support and conflict adds its best, so the conflict drops. The working rule says "best", and the case needs a person in two roles at their own birth or death.
- **D-4:** the look-alike check groups by the pair of neighbours (both rows'), not by one row's neighbour, so the two rows cannot disagree on the warning.
- **D-6:** `evidencelayertest` gains `Records.UserTerm`, and `Records.Term` falls back to a researcher's term. The map review dropped a membership helper, not a term helper.
- **Out lines:**
  - Weighing an organization's size is "not planned": L5 asks only that the document say so.
  - `core/recordlinks`, which counts two roles as two facts on the Person page, is "not planned".

## Round 1

### X-1 · major · D-4 does not say how to sum the per-pair bests deterministically
A map summed by range order varies float addition from run to run.
**Answer:** Fixed. D-4 and the `rows.go` row now say: pairs in first-seen order (a slice and an index map), summed in that order.

### X-2 · major · The Step 4 mapping from role to label is unmade, and the helper's signature is missing
**Answer:** Fixed. The row holds labels (`{"Head"}`), and the loop turns each into a key with `f.UserTerm("membership_role", label).Key`. The keys are passed to the `files1901` closure and to the 1911 `household` call. `UserTerm`'s signature and its `writes.Run` call are in Codebase fit, which also gained M-2.

### X-3 · major · T-1(a) does not say how to build the one-bridge comparison fixtures
**Answer:** Fixed. T-1 copies `twoBridgesTwoEdges` twice, each copy keeping one entry of `layer.Bridges`, with the canon unchanged.

### X-4 · major · T-2's fixtures are underspecified
**Answer:** Fixed. T-2 names how it is built (as `twoRolesAtOneEvent`: `termProp`, `mergeMetas(nameMetas(), eventMetas())`), its refs, no fixed rows, and that only the two event rows are asserted. AC-2.2 was computed, not measured: §4 now says so, and a stop condition covers it.

### X-5 · minor · The `linkSegment` boundary
**Answer:** Fixed. The Codebase fit row says each `continue` becomes a `false` return; D-1 compares `Result.Evidence`.

### X-6 · minor · The D-6 helper's edge cases
**Answer:** Fixed. The `evidencelayertest` row now covers `errors.Is(err, sql.ErrNoRows)`, a miss failing through `Must`, and the new doc comment.

### X-7 · minor · The revert check, and edges not covered
**Answer:** Fixed in part:
- STEP-4's check reverts locally and does not commit.
- D-4 says the pair keeps "its highest value", and the `rows.go` row says a key with no pair still returns `0, true`.

### X-8 · nit · AC-1.1 wording
**Answer:** Fixed. AC-1.1 says the 1911 graph holds the same four persons.

### M-1 · major · `segments` becomes the third copy of the neighbour-loop opening
`place` (`:387`) and `release` (`:455`) open with the same nil and held checks.
**Answer:** Fixed. A new `liveNeighbors` iterator beside `links` is ranged over by `segments`, `place` and `release` (D-1, Codebase fit).

### M-2 · major · A private term helper while the lookup fallback goes into the shared fixture
**Answer:** Fixed. `researcherRole` is gone and `Records.UserTerm(propKey, label)` sits beside the `Term` fallback. D-6 no longer cites the map review for something it did not refuse. The inline `propertyterms.Create` blocks mostly test refusals and stay, as the reviewer suggested.

### M-3 · major · T-1 case (b) repeats `TestTwoRolesAtOneEventPlace`
**Answer:** Fixed. Case (b) is now T-1b, a score check added to `TestTwoRolesAtOneEventPlace`.

### M-4 · minor · The rule does not reach `add-match-rule`
**Answer:** Fixed. STEP-5 adds one clause to the skill's layer 6 bullet.

### M-5 · minor · "Counts once" already names a different rule
**Answer:** Fixed. STEP-5's sentence now reads "A neighbour adds its best link once" and tells it apart from a kinship fact recorded two ways.

### M-6 · minor · Written once
**Answer:** Fixed:
- D-1 points to Codebase fit.
- `place` is cited as the precedent once.
- The measurement paragraph no longer repeats §2's numbers.
- D-7 is dropped; STEP-5 holds it.

## Cost

Plan: 3,611 words at round 1, 3,835 at the verdict (+6%).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 133k |
| 1 | executability | sonnet | 115k |
