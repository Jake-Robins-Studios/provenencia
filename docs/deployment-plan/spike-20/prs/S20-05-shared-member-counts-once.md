# S20-05 — A shared member counts once, whatever their roles

**Status:** Landed in #1231 (2026-12-10)
**Landed:** T-1 checks the neighbor score equals the one-bridge score and is 3.875. D-4 tie-break goes to the lower pair of neighbor ids, sorted so it is the same from either row (`pair.lowerThan`); the plan did not state it (found in review, CON-1). `pair` is a two-field struct, not a `[2]string`, so `rows.go` holds no number literal. The new fixture `tiedLookAlikeEvents` joins `TestAlignInvariants`.
**Spike / slice:** Spike 20 · Slice 3 — Organizations in Promote
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the Promote page draws the same rows and warnings; only which record a row auto-selects, and when the "looks the same" warning shows, change)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-05-shared-member-counts-once`
**Version bump:** patch — a bugfix to Promote's scoring ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md)
**Rules that bind:** `.cursor/rules/match-rules.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** working rules "(Batch 3) Evidence is counted once for each neighbour", "(Batch 3) \"Places\" and \"offers\" are what the Promote page shows", "(Batch 3) A matching name alone still auto-selects an organization"; the map's [S20-05 scope entry](../deployment-plan.md#s20-05--a-shared-member-counts-once-whatever-their-roles); audit [H3](../app-audit.md#h3--one-shared-person-with-two-roles-counts-as-two-members) and L5; [`matching-model.md`](../../../matching-model.md#the-stack); [`promote-graph-alignment.md`](../../../promote-graph-alignment.md#6-scoring) §6
**Planned:** 2026-12-10 against `main` @ `41fb977`
**Review:** [`S20-05-shared-member-counts-once.review.md`](S20-05-shared-member-counts-once.review.md) — Fits with changes / Ready with changes, 1 round

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

On the Promote page, a household that shares one person with a household already in the project is auto-selected when both records list that person under two roles (member and head): each role is a link, and graph alignment adds one result for each link. After this PR a neighbour adds its best result once, however many links join it, so that household is only a suggestion, as with one role. The same rule reaches the "looks the same" warning between two rows set to New (user, 2026-12-10). The matching document states the rule, and that the member rule does not weigh an organization's size.

**Why now.** Audit H3 (high): a stranger's household that shares one person in two roles merges unless the researcher notices. Audit L5 rides here.

**What stays.** Every knob and weight; a name alone still auto-selects an organization (working rule, Batch 3); S17-07's rows in `TestOrganizationsPromote` keep their scores; what a neighbour's one link adds.

## 2. User stories

**US-1.** As a researcher promoting a 1911 census, when its household shares only Ellen Smith with the 1901 household in my project, I see the 1901 household as a suggestion and pick it myself, even when both censuses list Ellen as member and head.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | 1901 household (type household) promoted with Ellen, John, Mary and Ann Smith as members and Ellen also as "Head"; a 1911 graph with the same four persons whose household (type household) has only Ellen, as member and as "Head" | The 1911 household row has no target ("Select where this promotes"); the 1901 household is its first alternative at 1.875. Today: placed at 3.250 |
| AC-1.2 | Every existing row of `TestOrganizationsPromote` | Same placement and score as at the planning base (two shared members place at 3.25; one offers at 1.875; a name alone places at 3) |
| AC-1.3 | `twoBridgesTwoEdges`: s-a fixed on h-a; s-b joined to s-a by a parent and a spouse bridge, and h-b joined to h-a by both | s-b is placed on h-b at 3.875, the score it has with either bridge alone. Today: 5.250 |
| AC-1.4 | `twoRolesAtOneEvent`: s-p a witness and the subject of s-e; the canon records only the subject | s-p is placed on h-p at 3.375 via `br-subject`, as today |

**US-2.** As a researcher with two rows set to New on one page, I am warned that they look the same only on what they share, not on how many roles a shared person holds.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Empty project; two events of type gathering; Ann Ames is the subject and a witness of both | Neither event row is flagged a possible duplicate. Today: both are |
| AC-2.2 | As AC-2.1, but Ann Ames is the subject of both and Bea Ames a witness of both | Both rows are flagged, each naming the other: two neighbours still count apart |
| AC-2.3 | As AC-2.1 with Ann as the subject only | Neither row is flagged, as today |

**US-3.** As a contributor, I read in `matching-model.md` that a neighbour adds its best result once, and that the member rule does not weigh an organization's size.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `docs/matching-model.md` "The stack" | Holds the two sentences of STEP-5; `promote-graph-alignment.md` §6 links to them |

## 3. Scope

| In | Covered by |
| --- | --- |
| `segments` adds one result for each neighbour, the best of its links (H3) | STEP-1, AC-1.1, AC-1.3, AC-1.4 |
| The look-alike check counts a pair of neighbours once (user, 2026-12-10) | STEP-2, AC-2.1, AC-2.2, AC-2.3 |
| `TestOrganizationsPromote` row with a second role on both sides | STEP-3, STEP-4, AC-1.1 |
| `matching-model.md` states the rule and the size limit (L5); §6 of `promote-graph-alignment.md` points to it | STEP-5, AC-3.1 |

| Out | Home |
| --- | --- |
| A name alone auto-selecting an organization (audit M1) | [organizations later](../../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1) |
| Weighing an organization's size in the member rule | not planned: L5 asks only that the document say so (map scope entry) |
| A bar for each kind, label matching | not planned (refused in S17-07 D-5) |
| Ranking quality, B-2's vanished conflict | [Promote ranking](../../../ideas/promote-ranking.md) |
| `core/recordlinks` counting a person's two roles as two facts | not planned: it counts facts for the Person page, not Promote's score |
| A seeded "Head" membership role | not planned (refused 2026-12-01, [`organizations-later.md`](../../../ideas/organizations-later.md#refused)) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Neighbour groups | `core/graphalign/align.go` `groupLinks` (`:157`), `state.layerAdj`, `neighborLinks` | Each Subject's neighbours in ref, id order, each with its links in key order. Right shape; `segments` ignores it |
| Placement score | `align.go` `segments` (`:639`) | Loops `st.links(subjectID)`, one result per layer link, so a neighbour with two corresponding links adds twice. Its doc comment (`:631`) says "Each link stands on its own" |
| Sum | `align.go` `score` (`:282`), `score.go` `ScoreCandidate` | Sums `segments`' results. Unchanged |
| Precedent in the file | `align.go` `place` (`:379`) | Already walks `layerAdj` groups and nominates each neighbour once over all its links (S18-23) |
| Look-alike check | `core/graphalign/rows.go` `newPairSegments` (`:160`) | Per link key both rows have: best pair of neighbours, summed; one shared neighbour under two keys adds twice |
| Test term lookup | `core/database/evidencelayer/evidencelayertest/evidencelayertest.go` `Records.Term` (`:145`) | Looks up the product term only, so `Membership(…, "head")` fails: households have no product "head" role |
| Tests | `core/database/promotealign/promotealign_test.go` `TestOrganizationsPromote` (`:1601`), `household` (`:1574`) | Rows AC-1.1–1.8; every member cited as "member" only |
| Tests | `core/graphalign/invariants_test.go` `twoBridgesTwoEdges`, `twoRolesAtOneEvent`, `TestAlignInvariants` | Fixtures with two links to one neighbour; order invariants |
| Tests | `core/graphalign/align_test.go` `TestPossibleDuplicates` (`:1247`), `TestNewDuplicateCheckComparesDirectedNeighborsByEnd` (`:1728`) | Look-alike flags; no case with two links to one neighbour |
| Docs | `docs/matching-model.md` "The stack" (the paragraph that opens "Layer 6 decides what to compare (shortlisting)"); `docs/promote-graph-alignment.md` §6 "Edge comparisons" | Neither says how several links to one neighbour count, nor that size is not weighed |

**Precedent.** `place` in `align.go` (S18-23, [#1147](https://github.com/Jake-Robins-Studios/provenencia/pull/1147)) grouped nominations by neighbour over `layerAdj`. The test's term lookup follows `graphcachetest` `Canon.Term`, which prefers the product term and falls back to the researcher's.

**Measured at the planning base.** A throwaway prototype of D-1 and D-4 moved no test in `./core/graphalign/`, `./core/database/promotealign/`, `./core/database/promote/` or `./api/ffi/handlers/ -run 'Promote|Align'`, and reproduced §2's numbers except AC-2.2, which is computed (0.5 + 2 × 1.375 = 3.25, over the bar of 2). With "Head" on the 1911 side only, the score is 1.875 at the base already: the role is part of the link key, so only "member" corresponds.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `segments` ranges over `liveNeighbors` and appends, for each neighbour, the `linkSegment` result with the most `Result.Evidence` among its links (both in Codebase fit). `place` and `release` range over `liveNeighbors` too, so which neighbours count is one rule | Working rule (Batch 3) "Evidence is counted once for each neighbour"; it reads `groupLinks`' groups | Summing and capping a neighbour's links — a second rule |
| D-2 | A tie keeps the first link in key order (strict `>`) | Groups and links are sorted, so rows stay order-free (`TestAlignInvariants`) | — |
| D-3 | A neighbour whose links both support and conflict adds its best; the conflict drops | The rule says best. A conflict needs a one-cardinality key (subject of a birth or death) and a second link from the same person to that same event, which no record makes | Counting any conflict on top — two rules for one neighbour |
| D-4 | `newPairSegments` keeps its per-key best pair and per-key veto; a pair of neighbours (a's, b's) that is the best of several keys adds once, its highest value. Pairs are kept in first-seen order (a slice and an index map) and summed in that order (user, 2026-12-10: "Fix both") | One rule across layer 6; a pair keeps the check symmetric | Grouping by a's neighbour only — two rows could disagree on the warning |
| D-5 | No knob, weight or `segmentcompare` change | The rule is how layer 6 sums, not a number ([`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md)) | — |
| D-6 | The test cites "Head" as the researcher's term, made by `Records.UserTerm`; `Records.Term` falls back to the user-origin term with the key when no product term has it | As `graphcachetest` `Canon.Term` and `Canon.UserTerm`: making and finding a researcher's term live in one fixture package | A helper private to `promotealign_test.go`; a product term inserted by SQL — no such seed |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `(*state).linkSegment(link adjLink, ns *Subject, h *Handle, own float64, placedOf func([]byte) ([]byte, bool)) (segmentcompare.Result, bool)` *(new)* | func | today's loop body in `segments` | It is that body, moved, each `continue` becoming a `false` return |
| `(*state).liveNeighbors(sk string) iter.Seq2[*Subject, neighborLinks]` *(new)*, beside `links` | iterator | the loop openings of `place` (`:387`) and `release` (`:455`) | Yields each group of `layerAdj[sk]` whose neighbour is on the layer and not held; the two loops' nil and held checks go |
| `Records.UserTerm(propKey, label string) propertyterms.Term` *(new)* in `evidencelayertest` | test helper | `graphcachetest` `Canon.UserTerm`, `persondetail` `kinWorld.userTerm` (SQL inserts), about nine inline `propertyterms.Create` blocks (`promote/bridges_test.go:435`) | Goes through `writes.Run(r.C, writes.Op{Action: "create_property_term", UserID: UserID}, …)` and `propertyterms.Create`, the Property id read before the closure; the inline blocks mostly test refusals and stay |

`household` and the `files1901` closure gain a variadic `roles ...string` of term keys: `persons[0]` is also cited under each. The `row` struct gains `roles []string` of labels; the row loop turns each into a key with `f.UserTerm("membership_role", label).Key` before `files1901`, and passes the keys to `files1901` and to the 1911 `household` call.

**Builds on.** `groupLinks` / `layerAdj`; `place`'s per-neighbour loop; `links`' iterator shape; `graphcachetest` `Canon.Term`'s fallback.
**Deletes.** None — `st.links` keeps its caller in `newPairSegments`; the per-link comment of `segments` is rewritten.
**Next adds.** A new bridge type or kind gets the rule with no change ([`promote-ranking.md`](../../../ideas/promote-ranking.md) names this PR).

### Reach

None — no new path into existing code. A neighbour joined by several links is reachable today.

### Scale

At the map's Scale (60 household graphs of 6 members; an organization of 500 members), `segments` runs the same comparisons as today and keeps one result per neighbour instead of one per link. `newPairSegments` adds one map of at most one entry per key both rows hold. The `go-perf` budgets of `promotealign` are the check; none is changed.

### Edges

- **Assumptions.** `segments` relied on nothing about link counts. `layerAdj` holds every neighbour once, links in key order (`groupLinks`); D-2 keeps the result order-free (`TestAlignInvariants` (a), whose fixtures include two-link neighbours). A neighbour off the layer, or held, adds nothing, as before.
- **Neighbors.** One link per neighbour: unchanged (AC-1.2, AC-1.4, AC-2.3). Two links, one corresponding: unchanged (AC-1.4, and "Head" on one side only). Two links both corresponding: one result (AC-1.1, AC-1.3, AC-2.1). Two neighbours, one link each: two results (AC-1.2's two members, AC-2.2).
- **Removed inputs.** A second link's support, and per D-3 a conflict on a neighbour that another link supports.
- **Real data.** No table drives the rule. Every ranking suite was run with the prototype (§4): no score moved.
- **Untrusted size.** None new: links per neighbour were already walked; no dimension multiplies.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/graphalign` `align.go` | `segments` per D-1, D-2, D-3; doc comment: "one result for each layer neighbour: the best of its links" |
| `core/graphalign` `rows.go` | `newPairSegments` per D-4: remember each key's best pair `[2]string{a's neighbour, b's neighbour}`; sum the highest value per pair in first-seen order; a key with no pair still returns `0, true`; doc comment says so |
| `evidencelayertest` | `Records.Term` per D-6: on `errors.Is(err, sql.ErrNoRows)` from the product lookup, look up `vocabkey.OriginUser`; a miss there still fails through `Must`. Doc comment: "Term is the product term of the Property with the key, else the researcher's" |

### FFI

None — no proto or handler change.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — A neighbour adds its best result once**
Files: `core/graphalign/align.go`, `core/graphalign/align_test.go`. Skill: `add-match-rule`.
Do: D-1, D-2, D-3. Add T-1 and T-1's check in `TestTwoRolesAtOneEventPlace`.
Check: `scripts/test.sh go ./core/graphalign/` passes; T-1 fails on the base and passes after.

**STEP-2 — The look-alike check counts a pair once**
Files: `core/graphalign/rows.go`, `core/graphalign/align_test.go`.
Do: D-4. Add T-2.
Check: `scripts/test.sh go ./core/graphalign/` passes; T-2's AC-2.1 case fails without the change.

**STEP-3 — A test can cite a researcher's role**
Files: `core/database/evidencelayer/evidencelayertest/evidencelayertest.go`.
Do: D-6: `Records.UserTerm` and the `Records.Term` fallback.
Check: `scripts/test.sh go ./core/database/evidencelayer/... ./core/database/promotealign/` passes.

**STEP-4 — The household row with two roles**
Files: `core/database/promotealign/promotealign_test.go`.
Do: the `roles` parameters and field (Codebase fit), and T-3's row.
Check: `scripts/test.sh go ./core/database/promotealign/ -run TestOrganizationsPromote` passes; with STEP-1's `align.go` change reverted locally (not committed) the new row fails, placed at 3.250.

**STEP-5 — The documents state the rule**
Files: `docs/matching-model.md`, `docs/promote-graph-alignment.md`, `.agents/skills/add-match-rule/SKILL.md`.
Do: in the skill's "Layer 6 (`core/graphalign`) walks and decides" bullet, add "; a neighbour adds its best link once, in the score and in the look-alike check (matching model)" before its last sentence, "matching model" linking to `docs/matching-model.md#the-stack` relative to the skill. After the paragraph of "The stack" that opens "Layer 6 decides what to compare (shortlisting)", add: "A neighbour adds its best link once. However many links join a Subject to one neighbour (a person recorded in a household as member and head, a person at an event under two roles), the neighbour adds the best of its links' results to the pair's score. These are several links, unlike a kinship fact recorded two ways, which is one link. The look-alike check between two rows that would be new adds each link key's best pair of neighbours, and a pair that is the best of several keys adds once." and "The member rule does not weigh an organization's size: each shared member adds the same support, so two shared members place a household of three and a regiment of five hundred alike." In §6 "Edge comparisons", end the bullet that opens "A corresponding neighbor is compared by segment compare" with: "A neighbour joined by several links adds its best result once (matching model)", where "matching model" links to `matching-model.md` at the anchor `#the-stack`.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-05-shared-member-counts-once.md` and `scripts/lint.sh` pass.

**STEP-6 — Docs**
Files: `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note).
Do: per the Definition of done. Bump the patch version.
Check: links resolve; `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Count a shared member once on the Promote page, whatever their roles."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/graphalign/align_test.go` `TestNeighborAddsItsBestLinkOnce` *(new)*, table-driven, each case through `bothOrders` | (a) `twoBridgesTwoEdges`, `fixedA` → s-b on h-b, `Row.Score` equal (±0.001) to s-b's score in two copies of the fixture that each keep one entry of `layer.Bridges` (spouse, then parent) and leave the canon as is (3.875 at the shipped registry) | AC-1.3, D-1, D-2 |
| T-1b | Go | `align_test.go` `TestTwoRolesAtOneEventPlace` gains a score check | s-p's `Row.Score` 3.375 (±0.001) | AC-1.4 |
| T-2 | Go | `core/graphalign/align_test.go` `TestNewDuplicateCountsANeighborOnce` *(new)*, table-driven | Built as `twoRolesAtOneEvent` is (`termProp`, `mergeMetas(nameMetas(), eventMetas())`, refs `PER-A`, `PER-B`, `EVT-A`, `EVT-B`): person Ann Ames (and Bea Ames where named), events e-a and e-b (`event_type` gathering), empty canon, no fixed rows, bridges by `partLink`; only the two event rows are asserted: subject and witness of both → neither flagged; Ann subject of both and Bea Ames witness of both → both flagged, each `DuplicateOf` the other; Ann subject only → neither | AC-2.1, AC-2.2, AC-2.3, D-4 |
| T-3 | Go | `promotealign_test.go` `TestOrganizationsPromote` row "one shared member in two roles offers it" *(new)*: `type1`, `type2` household, `people: 4`, `member: 1`, `roles: {"Head"}`, `score: 1.875` | Not placed; the 1901 handle is an alternative at 1.875 | AC-1.1, D-6 |
| T-4 | Go | every existing row of `TestOrganizationsPromote`; `TestAlignInvariants`; `TestSecondBridgeNominationIsQueued`; the `place` and `release` tests in `align_test.go` | Unchanged and passing | AC-1.2, D-2 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `./core/database/promotealign/` (ranking rows, `go-perf` budgets) and `./core/graphalign/`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `rg 'Each link stands on its own'` across `core/`, `.agents/`, `.cursor/rules/`, `docs/*.md` has no hit; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory (no UI change)
- [ ] Version bump: the next patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ (not gated: no brief)
- [ ] Domain docs: docs/matching-model.md and docs/promote-graph-alignment.md §6 per STEP-5
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Makes bar 6 true, on a Mac, in a scratch project.

1. In the Citation composer, while citing a membership, open the role field's "Add custom term…" and add "Head".
2. Source "Census 1901": persons Ellen, John, Mary and Ann Smith; an organization of type Household; a membership for each of the four as Member, and one more for Ellen as Head. Open Promote, set every row to New, press Done.
3. Source "Census 1911": the same four persons; an organization of type Household; Ellen as Member and as Head, no one else. Open Promote and use "Map the rest of this graph".
4. See: the household row reads "Select where this promotes", and its menu lists the 1901 household. Ellen's row shows her 1901 record as its target.
5. Add John to the 1911 household as Member, open Promote again: the household row now shows the 1901 household as its target.
6. AC-3.1: `docs/matching-model.md` "The stack" holds STEP-5's two sentences, and §6 of `docs/promote-graph-alignment.md` links to them.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A ranking row elsewhere moves with the rule | The prototype moved none at the base (§4); T-4 holds the named rows |
| D-3 drops a real conflict | Needs a person in two roles at their own birth or death; Edges says so |

**Stop and report if:**

- `segments`, `groupLinks` or `newPairSegments` no longer do what §4 says, or `layerAdj` no longer groups links by neighbour.
- Any existing test in `./core/graphalign/`, `./core/database/promotealign/`, `./core/database/promote/` or `./api/ffi/handlers/` changes its result with STEP-1 or STEP-2 (name the test and both numbers).
- T-3 without STEP-1 does not place the household at 3.250, or with it does not give 1.875; or T-2's Ann-and-Bea case is not flagged.
- A `go-perf` budget in `promotealign` fails on the branch and passes on `main`.

## 12. Open questions

None.

## 13. PR

**Title:** S20-05 — A shared member counts once, whatever their roles
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-05-shared-member-counts-once.md`.
