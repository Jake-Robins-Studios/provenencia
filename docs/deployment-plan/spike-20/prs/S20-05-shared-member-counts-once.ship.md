# Ship log — S20-05 A shared member counts once, whatever their roles

**Plan:** [`S20-05-shared-member-counts-once.md`](S20-05-shared-member-counts-once.md) · **Branch:** `s20-05-shared-member-counts-once` · **PR:** #1231
**State:** ready

## Round 0 — implement
Head `96f701a88`. lint PASS. Report: no deviations; no Landed note written (no differences seen).

## Round 1 — review
Gate (beside review): FAIL go-test, go-verify → GATE-1 (xcode-test, swift-warnings PASS). Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `TestLayerPackages/core/graphalign/numbers`: `core/graphalign/rows.go:167 2: a number belongs in core/matchregistry` | Fix now → F-0 | gate output |
| CON-1 | CON | blocker | `newPairSegments` tie-break keeps the first pair in a's link order, so `alikeNew(a,b)` and `alikeNew(b,a)` can dedupe different pairs: one row flagged, the other not | Fix now → F-1 | Read `rows.go:178-213`: `res.Evidence > best` keeps the first of equal pairs in the outer row's order. Carries a failing test (`TestNewDuplicateIsSymmetricOnATie`); the fix round runs it red. D-4 claims symmetry. The reviewer's side note (EVT-A "should" be flagged on two distinct pairs) is not taken: with a direction-free tie-break both rows agree, and greedy per-key choice is what D-4 and the Batch 3 rule say |
| CON-2 | CON | major → minor | Plan has no Landed note | Fix now → F-2 | DoD: "a Landed note lists every difference from the plan"; F-1's tie-break is a difference. Re-rated minor: docs line |
| CON-3 | CON | nit | T-1 never asserts the 3.875 AC-1.3 names | Fix now → F-3 (rides along) | one assert in a test this PR adds |
| MNT-1 | MNT | nit | New doc and skill lines spell "neighbour"; code and docs say "neighbor" | Fix now → F-3 (rides along) | `matching-model.md:37`, `promote-graph-alignment.md:141`, `add-match-rule/SKILL.md:35`; grep for `neighbor` misses the rule |

SEC+PRF: no findings.

Nits (logged): `MNT-2 · core/graphalign/align.go:637 · segments doc says "best" twice; move the unplaced-canon clause to linkSegment` · `MNT-3 · core/graphalign/align.go:558 · liveNeighbors takes sk string, sibling links takes []byte`

### Fix plan 1

**F-0 — No number literal in `rows.go`** (from GATE-1)
Files: `core/graphalign/rows.go`.
Failing test first: the gate's own failure, reproduced alone by `scripts/test.sh go ./core/matchregistry -run 'TestLayerPackages/core/graphalign/numbers'`:
```
--- FAIL: TestLayerPackages/core/graphalign/numbers (0.00s)
    guard_test.go:200: core/graphalign/rows.go:167 2: a number belongs in core/matchregistry
```
Do: replace `type pair [2]string` with a two-field struct (for example `type pair struct{ a, b string }`) and update its uses; F-1 builds on that type. No new registry knob: the 2 is a shape, not a weight.
Check: the command above passes; scripts/lint.sh PASS.

**F-1 — The look-alike check picks the same pair in both directions on a tie** (from CON-1)
Files: `core/graphalign/rows.go`, `core/graphalign/align_test.go`, `core/graphalign/invariants_test.go`. Skill: `add-match-rule`.
Failing test first: `TestNewDuplicateIsSymmetricOnATie` — the test in CON-1 verbatim (EVT-A/EVT-B, John/Bob subjects in opposite ref orders, John witness of both). Red at head: `EVT-A flagged=false; EVT-B flagged=true`.
Do: in `newPairSegments`, when `res.Evidence == best`, keep the pair whose direction-free form (its two neighbor ids sorted) sorts first, so a→b and b→a choose the same neighbors. Leave `byPair` keyed by `(a's, b's)`; the dedupe is per call. Update the doc comment to say ties go to the lower pair of ids. Then add that fixture as a named builder in `TestAlignInvariants`' fixture list (so the shuffle check covers it), and assert in the new test that both rows agree (`PossibleDuplicate` equal; when flagged, each `DuplicateOf` the other).
Check: the new test passes; `scripts/test.sh go ./core/graphalign/` passes; scripts/lint.sh PASS.

**F-2 — Landed note** (from CON-2)
Files: `docs/deployment-plan/spike-20/prs/S20-05-shared-member-counts-once.md`.
Do: add a `**Landed:**` line under Status: T-1 checks equality and 3.875 (after F-3); D-4's tie-break goes to the lower sorted pair of neighbor ids, which the plan did not state (found in review, CON-1).
Check: scripts/lint.sh PASS (check-plan-docs).

**F-3 — Small riders** (from CON-3, MNT-1)
Files: `core/graphalign/align_test.go`, `docs/matching-model.md`, `docs/promote-graph-alignment.md`, `.agents/skills/add-match-rule/SKILL.md`.
Do: in `TestNeighborAddsItsBestLinkOnce` add `math.Abs(row.Score-3.875) <= 0.001` beside the equality check. Spell "neighbor" in the lines this PR added (`matching-model.md:37`, `promote-graph-alignment.md:141` last sentence, `add-match-rule/SKILL.md:35`); leave "neighbourhood" at `promote-graph-alignment.md:155` and `SKILL.md:91`, which predate this PR.
Check: `rg -n 'neighbour[^h]' docs/matching-model.md docs/promote-graph-alignment.md .agents/skills/add-match-rule/SKILL.md` prints only `SKILL.md:91`; scripts/lint.sh PASS.

## Round 1 — fix
Head `63f864ed2`. lint PASS. F-0, F-1, F-2, F-3 done in one commit (F-0 and F-1 share hunks). `TestNewDuplicateIsSymmetricOnATie` red before (`EVT-A flagged=false; EVT-B flagged=true`), green after; fixture `tiedLookAlikeEvents` is the implementer's own (the log described CON-1's test, not verbatim) and joins `TestAlignInvariants`. Tie-break: `pair.lowerThan` on the sorted ids.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1 blocker; GATE-1's struct change is in the same hunks).
Read by the orchestrator: F-2 (Landed note present) **Resolved**; F-3 (3.875 assert in T-1; "neighbor" at the three lines) **Resolved**.

CON round 2: CON-1 **Resolved** (`pair.lowerThan`, `rows.go:145-154`; test and invariants fixture pass); GATE-1 **Resolved** (`TestLayerPackages/core/graphalign` ok). No new blockers. Reviewer's note, not raised: a cross pair (x,y) against its mirror (y,x) can still tie only when a cross pair strictly beats both same-neighbor pairs on one key; logged, no Follow-up.

## Result
Full gate PASS at `63f864ed2` (go-perf ran, 420s; main had not moved) · open: none · follow-ups: none · to user: —

## Cost
Plan: 3,842 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 118k |
| 1 | SEC+PRF | opus | 51k |
| 1 | MNT | opus | 66k |
| 1 | CON | opus | 71k |
| 1 | implementer (fix) | sonnet | 94k |
| 2 | CON | opus | 32k |
