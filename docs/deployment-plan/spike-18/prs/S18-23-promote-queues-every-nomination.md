# S18-23 — Promote queues every nomination

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 6 — Search and Promote
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Promote's rows look the same; only which handle a row proposes changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-23-promote-queues-every-nomination`
**Version bump:** patch — a bugfix in the proposal Promote makes ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (layer 6, `core/graphalign`)
**Rules that bind:** `.cursor/rules/match-rules.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [audit M16](../app-audit.md#m16--promote-leaves-a-strong-match-blank-depending-on-bridge-order); working rule (Batch 6) "Alignment does not depend on the order of its inputs"; [`promote-graph-alignment.md`](../../../promote-graph-alignment.md) §5 steps 1 and 4; [`matching-model.md`](../../../matching-model.md) `alignment.TopK` row; [`docs/ideas/matching-test-suite.md`](../../../ideas/matching-test-suite.md) §2 first rule; bar 14
**Planned:** 2026-12-04 against `main` @ `98d2bc0`
**Review:** — (not reviewed yet)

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

When two people on an Evidence graph are joined by two bridges (spouse and a second relationship, or one person in two roles at one event) and one of them is fixed, Promote proposes the other's match whatever order the bridges were drawn in. Today the first link marks the neighbour done, so a second link's nominations are scored but never queued: the row comes back blank, or on a weaker property-only handle. The audit found 21 of 3,000 random inputs that change with the order of `Layer.Bridges` alone.

**Why now.** Audit M16, Batch 6; bar 14.

**What stays.** Every proposal for a graph whose pairs are joined by one bridge each: the whole `core/graphalign` and `core/database/promotealign` suites pass unchanged against a trial of this design at the planning base. Registry numbers, scoring, settling and rows.

## 2. User stories

**US-1.** As a researcher, when two people on a record are joined twice and I have promoted one, Promote proposes the other's match in whichever order I drew the bridges.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Layer A, B ("Ann Ames" both) joined by `parent` then `spouse`; canon H, G ("Ann Ames" both) joined by `spouse`; A fixed on H | B's row is `TargetHandle` on G, reason `via` (today: no target, `taken`, 3.88) |
| AC-1.2 | Layer person P and gathering E joined as `witness` then `subject`; canon P′ `subject` of E′, and a look-alike P″ with no link; E fixed on E′ | P's row is on P′, reason `via` (today: on P″, `agrees`, weak) |
| AC-1.3 | AC-1.1 and AC-1.2 with the bridges in the other order | The same proposal |

**US-2.** As a contributor, the invariant test proves alignment does not depend on the order of any input list.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Every `TestAlignInvariants` fixture, each of its input lists shuffled on its own with a seeded generator, 50 times | Rows equal the unshuffled run's, field for field |
| AC-2.2 | A placed pair whose two links reach different canon handles of one neighbour, `TopK` 1, `TieCap` 1 | The neighbour gains one nominated handle, the most similar (today: one per link) |
| AC-2.3 | Two links of one neighbour reach the same canon handle | `Row.Via.Key` is the lesser key by `BridgeKey.String()`, in either bridge order |

## 3. Scope

| In | Covered by |
| --- | --- |
| `place` gathers every link's nominations per neighbour, then nominates and rescores or marks each neighbour once | STEP-1, AC-1.1–1.3, AC-2.2, AC-2.3 |
| `seed` queues a listed candidate it already holds | STEP-2 |
| `TestAlignInvariants` (a) shuffles each list with a seeded generator; three several-bridge fixtures | STEP-3, AC-2.1 |
| §5 step 4 of `promote-graph-alignment.md` says a neighbour is nominated and re-scored once | STEP-4 |

| Out | Home |
| --- | --- |
| The other invariant rules (one-to-one, monotone evidence, unrelated data, ambiguity) and random graph generation | [`docs/ideas/matching-test-suite.md`](../../../ideas/matching-test-suite.md) §2 |
| Editing a filed bridge's type | not planned (dropped in the map) |
| Shuffling the values inside one Property (`subjectcompare.Values` lists) | not planned: `core/propertycompare` `TestInvariants` AC-5.3 already holds it |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Nomination | `core/graphalign/align.go` `(*state).place` | Loops `st.layerAdj[sk]` link by link; each link runs its own `keepTop`, sets `via`/`viaKey` on first nomination, then `done[nk]` lets only the first link of a neighbour rescore and push. A later link's new candidates are scored by `candidate` and never queued; the per-link `keepTop` makes the nominated set depend on link order |
| Seed | `align.go` `(*state).seed` | `if _, ok := st.cands[sk][string(hid)]; ok { continue }` skips a listed handle already held, so one `place` created without pushing is never queued |
| Order of links | `align.go` `newState` | `layerAdj` follows `layer.Bridges` order; `canonIndex.Links` follows `Canon.Edges` order (`export_test.go`) |
| Via | `core/graphalign/rows.go` `proposal`, `align.go` `viaOf` | `Row.Via.Key` is the stored `viaKey`, the first nominating link's. `api/ffi/handlers/promote_align.go` sends only `Via.NeighborSubjectID`; the key reaches no page |
| Bound | `core/graphalign/candidates.go` `keepTop` | Sorts by similarity, evidence, ref, id; keeps `TopK` plus ties up to `TieCap`. Total order, so input order does not leak |
| Tests | `core/graphalign/invariants_test.go` `TestAlignInvariants` | (a) only reverses the four lists; four fixtures, none with two bridges between one pair |
| Tests | `core/graphalign/align_test.go` `TestPlacedPairNominatesTopK`, `withCandidates`, `alignWith`, `rowBySubject`, `bridge`, `edge`, `relLink`, `partLink`, `nameProp`, `nameVals`, `termProp`, `vals`, `mergeMetas`, `nameMetas`, `eventMetas` | One bridge per pair; the helpers the new fixtures use |

**Precedent.** `core/propertycompare/invariants_test.go` `TestInvariants`: a constant `invariantSeed`, one generator per subtest, a shuffle invariant (`shuffleChangesNothing`). Copy the constant-seed shape; use `math/rand/v2` `rand.New(rand.NewPCG(invariantSeed, invariantSeed))` as `core/database/promotealign/perf_test.go` does.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `place` runs in two passes. Pass 1 walks `layerAdj[sk]` and gathers, per neighbour not held and on the layer, each canon handle of the neighbour's kind that a corresponding link reaches, with its key (D-3); neighbours keep the order they first appear. Pass 2, per neighbour: D-2's nominations, then `markDirty` if placed, else `rescore(nk, true)`; a fixed neighbour gets neither | §5 step 4 is per neighbour; one rescore after all links | Drop `done` and rescore per link — rescores k times and leaves `keepTop` and `via` per link |
| D-2 | One `keepTop` per neighbour, over the gathered handles that are not yet its candidates | `alignment.TopK` is "per layer neighbor of a placed pair" (`matching-model.md`); §5 step 1 | One `keepTop` per link (today) — the set depends on link order |
| D-3 | A handle reached by several links carries the least key by `BridgeKey.String()`. It is `viaKey` for a new nomination and for a fixed neighbour's existing candidate with no `via` (the rule stays: only a fixed row's existing candidate gains `via`) | Order-free; the key reaches no page | The key of the strongest segment — a compare per nomination, and it moves with the walk |
| D-4 | `seed` calls `st.push(sk, st.candidate(sk, h))` for every listed handle of the kind, held or not; `candidate` re-scores a held one | Working rule (Batch 6); no queue entry depends on `place` having pushed | Push the held candidate's old score — it was scored before the later anchors |
| D-5 | No test of D-4 on its own: after D-1 no path leaves a held candidate unqueued at seed time. T-1, T-2 and T-4 run through it | A test needs a state D-1 removes | — |
| D-6 | Invariant (a) replaces the reverse: per fixture, 50 shuffles (`invariantShuffles`) of `Layer.Subjects`, `Layer.Bridges`, `Canon.Handles`, `Canon.Edges`, `fixed` and each `Canon.Candidates` list, each shuffled on its own; candidates come from `withCandidates` on the unshuffled canon, then `graphalign.Align` on the shuffled lists. Rows compare with `reflect.DeepEqual` on `sortedRows`. Invariants (b)–(d) stay as they are | Working rule; a candidate list is an input list too | `pgregory.net/rapid` — a new dependency; the idea keeps it |
| D-7 | Three fixtures join the table, builders in `invariants_test.go` (names in Codebase fit): AC-1.1's, AC-2.3's (both sides joined by `parent` and `spouse`; B "Bea Ames"), and AC-1.2's | "Includes pairs joined by several bridges"; each trips today's code (the first two differ in 96 and 93 of 200 trial shuffles; the third on reversing its bridges) | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `twoBridgesOneEdge`, `twoBridgesTwoEdges`, `twoRolesAtOneEvent` *(new)* | test fixture builders | `sparseAnnAmes` (`invariants_test.go`), `marriageFixture` (`align_test.go`) | No existing fixture joins one pair twice; same shape as `sparseAnnAmes` |
| `invariantSeed`, `invariantShuffles` *(new)* | test constants | `core/propertycompare/invariants_test.go` `invariantSeed` | Package-local by the precedent |
| `TestSecondBridgeNominationIsQueued` *(new)* | test | audit M16's test | The audit's test, building from `twoBridgesOneEdge` |
| `TestTwoRolesAtOneEventPlace` *(new)* | test | `TestPlacedPairNominatesTopK` | Different fixture and assertion |
| `TestPlacedPairNominatesTopKPerNeighbor` *(new)* | test | `TestPlacedPairNominatesTopK` | That table has one bridge per pair; a two-bridge row needs its own layer and a `cfg` with `TopK` 1 |

No new production type or function. The gathered nominations are a local in `place` (`map[string]map[string]vocabkey.BridgeKey`, neighbour → handle → key, plus a `[]string` of neighbours in first-seen order).

**Builds on.** `keepTop`, `candidate`, `rescore`, `markDirty`, `corresponding` as they are; `graphalign.NominatedForTest`.
**Deletes.** The `done` map in `place`; the per-link `fresh`/`seen` loop body (moved into pass 2); `seed`'s held-candidate skip; invariant (a)'s four `slices.Reverse` lines.
**Next adds.** The other §2 rules of the idea add rows to the same fixture table and generator.

### Reach

None — no new path into existing code. A neighbour joined by several links now reaches `rescore` once per placement instead of once with a partial candidate set.

### Scale

At the map's Scale (100 Subjects on the proposed graph, 16,000 persons): per placement, pass 1 visits the same corresponding canon links today's loop does; `keepTop` runs once per neighbour instead of once per link; `rescore` still runs once per neighbour. `seed` re-scores the held candidates of unplaced Subjects, at most `TieCap` (20) each: 2,000 scores at most, against the walk's own rescoring. `TestSameGraphBudgets` and the `promotealign` perf tests lean on this; they must stay green (the trial passed them).

### Edges

- **Assumptions.** A candidate pushed twice is harmless: `walk` skips an item whose version is stale. Map iteration over the gathered set does not leak: `keepTop` sorts totally. `markDirty` keeps the first mark of a round; one mark per neighbour now, same reason. `segments` picks "apart" on the first corresponding canon link, which depends on `Canon.Edges` order, but `segmentcompare.apart` reads only the layer key and own evidence, so the pick changes no number; the unplaced case keeps the most evidence, and an evidence tie gives the same score. T-4 holds all of this over shuffled `Canon.Edges`.
- **Neighbors.** One bridge per pair: unchanged (existing suites). Two bridges, one corresponding: the second's nominations are queued (T-1, T-2). Two bridges reaching different handles: one `TopK` across both, so fewer candidates than today (T-3). Two reaching the same handle: one candidate, least key (T-4 via AC-2.3 fixture).
- **Removed inputs.** A held neighbour or one off the layer is skipped in pass 1, as today. A fixed neighbour is never rescored or marked, as today.
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** The gathered set per neighbour is bounded by the corresponding canon links of `hid`, the same links today's loop reads; `TopK`/`TieCap` bound what becomes a candidate.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/graphalign` `align.go` | `place` per D-1–D-3; its doc comment says nominations are gathered over every link of a neighbour and each neighbour is re-scored or marked once. `seed` per D-4; its doc comment says a held candidate is re-scored and queued |

### FFI

None — the proposal's shape is unchanged.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — A neighbour's nominations are gathered over every link**
Files: `core/graphalign/align.go`, `core/graphalign/invariants_test.go`, `core/graphalign/align_test.go`. Skill: `add-match-rule`.
Do: write `twoBridgesOneEdge`, `twoBridgesTwoEdges`, `twoRolesAtOneEvent` (D-7), T-1, T-2, T-3; see them fail; change `place` per D-1–D-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/...` passes.

**STEP-2 — Seed queues a candidate it already holds**
Files: `core/graphalign/align.go`.
Do: D-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/...` passes.

**STEP-3 — The invariant test shuffles each list**
Files: `core/graphalign/invariants_test.go`.
Do: D-6; add the three fixtures to the table, each with its fixed row (A on H; A on H; E on E′).
Check: T-4 passes; with STEP-1 reverted locally T-4 fails on the new fixtures (state it in the PR body; do not commit the revert).

**STEP-4 — The model says it**
Files: `docs/promote-graph-alignment.md` §5 step 4.
Do: add one sentence: a neighbour joined by several links is nominated over all of them, `TopK` once, and re-scored or marked once.
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-5 — Version and the whole suite**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`: patch, 0.71.2 → 0.71.3 unless `main` moved.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

**STEP-6 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/graphalign/align_test.go` `TestSecondBridgeNominationIsQueued` *(new)* | `twoBridgesOneEdge`, A fixed on H, bridges as built and reversed → B `TargetHandle` on G, `ReasonVia` | AC-1.1, AC-1.3 |
| T-2 | Go | `align_test.go` `TestTwoRolesAtOneEventPlace` *(new)* | `twoRolesAtOneEvent`, E fixed on E′, both bridge orders → P on P′, `ReasonVia` | AC-1.2, AC-1.3 |
| T-3 | Go | `align_test.go` `TestPlacedPairNominatesTopKPerNeighbor` *(new)* | A–B by `parent` and `spouse`; H–G1 `spouse` (G1 "Bea Ames"), H–G2 `parent` (G2 "Zed Ward"); A fixed on H; `TopK` 1, `TieCap` 1; `NominatedForTest(B)`, both bridge orders → holds G1, not G2 | AC-2.2, D-2 |
| T-4 | Go | `core/graphalign/invariants_test.go` `TestAlignInvariants` (a) | Seven fixtures × 50 seeded shuffles → rows equal the base run's, `Via` included; for `twoBridgesTwoEdges`, B's base row has `Via.Key.String()` = `relationship·child·related_to`, the lesser of its two keys | AC-2.1, AC-2.3, D-6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/graphalign` goldens (`TestGracieObituaryGolden`, the marriage tables) and `core/database/promotealign` (`TestSameGraphBudgets`, the align goldens).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: promote-graph-alignment.md §5 step 4
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. In the dogfood project, promote a gathering event with Ann Ames as its `subject`, and keep a second handle named Ann Ames with no link.
2. On a new Evidence graph, add Ann Ames and the gathering; draw `witness` from Ann to the event, then `subject`. Open Promote and set the graph's gathering on the promoted event: Ann's row proposes the linked Ann Ames, reason via the event.
3. Delete both bridges, draw `subject` first, then `witness`: the same proposal.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| One `TopK` per neighbour drops a candidate a golden relied on | The trial passed every suite; a golden that moves is a stop |
| Seed's re-score slows the proposal | `TestSameGraphBudgets` stays green |

**Stop and report if:**

- A golden in `core/graphalign` or `core/database/promotealign` changes (the trial showed none move).
- T-4 still finds an order-dependent row after STEP-1 and STEP-2: name the fixture, the list and the differing field; do not add a tie-break the plan does not name.
- `TestSameGraphBudgets` fails after STEP-2.
- `Row.Via.Key` turns out to reach Swift or the proto (D-3 assumes it does not).

## 12. Open questions

None.

## 13. PR

**Title:** S18-23 — Promote queues every nomination
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-23-promote-queues-every-nomination.md`.
