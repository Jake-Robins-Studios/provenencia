# S18-23 — Promote queues every nomination

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 6 — Search and Promote
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a via row reads as today, naming the role of the link that nominated it)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-23-promote-queues-every-nomination`
**Version bump:** patch — a bugfix in the proposal Promote makes and the role its rows name ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (layer 6, `core/graphalign`), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (a field on `PromoteGraphAlignmentRow`), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/match-rules.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [audit M16](../app-audit.md#m16--promote-leaves-a-strong-match-blank-depending-on-bridge-order); working rule (Batch 6) "Alignment does not depend on the order of its inputs"; [`promote-graph-alignment.md`](../../../promote-graph-alignment.md) §5 steps 1 and 4; [`matching-model.md`](../../../matching-model.md) `alignment.TopK` row; [`docs/ideas/matching-test-suite.md`](../../../ideas/matching-test-suite.md) §2 first rule; bar 14
**Planned:** 2026-12-04 against `main` @ `98d2bc0`
**Review:** [`S18-23-promote-queues-every-nomination.review.md`](S18-23-promote-queues-every-nomination.review.md) — round 1 answered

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

When two people on an Evidence graph are joined by two bridges (spouse and a second relationship, or one person in two roles at one event) and one of them is fixed, Promote proposes the other's match whatever order the bridges were drawn in, and the row names the role of the bridge that led to it. Today the first link marks the neighbour done, so a second link's nominations are scored but never queued: the row comes back blank, or on a weaker property-only handle. The audit found 21 of 3,000 random inputs that change with the order of `Layer.Bridges` alone. The page picks the role it names from the first bridge in its own list, so once those rows appear it can name the wrong one.

**Why now.** Audit M16, Batch 6; bar 14. The role answer is the user's (2026-12-04): the engine sends the bridge, the page reads it.

**What stays.** Every proposal for a graph whose pairs are joined by one bridge each; registry numbers, scoring, settling; the via copy (`promote.reason.via`, `promote.reason.viaNeighbor`).

## 2. User stories

**US-1.** As a researcher, when two people on a record are joined twice and I have promoted one, Promote proposes the other's match in whichever order I drew the bridges.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `twoBridgesOneEdge`, A fixed on H | B's row is `TargetHandle` on G, reason `via` (today: no target, `taken`, 3.88) |
| AC-1.2 | `twoRolesAtOneEvent`, E fixed on E′ | P's row is on P′, reason `via` (today, `witness` first: on P″, `agrees`, weak) |
| AC-1.3 | AC-1.1 and AC-1.2 with `layer.Bridges` reversed | The same proposal |

**US-2.** As a researcher, a via row names the role of the bridge that nominated it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `twoRolesAtOneEvent` | P's `Row.Via.BridgeSubjectID` is `br-subject`, in both bridge orders |
| AC-2.2 | A via row whose link is only implied (no bridge Subject) | `Via.BridgeSubjectID` is empty; the page says "via Ada → PER-e1" with no role |
| AC-2.3 | Page with bridges `br-witness` (term witness) and `br-subject` (term subject) between Ada and Bea, listed witness first; Bea's row via Ada through `br-subject` | Reason reads "via Ada → PER-e1 (subject)" |

**US-3.** As a contributor, the invariant test proves alignment does not depend on the order of any input list.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Every `TestAlignInvariants` fixture, its lists shuffled each on its own, `invariantCases` times | Rows equal the unshuffled run's, `Via` included |
| AC-3.2 | `twoBridgesTwoHandles`, `TopK` 1, `TieCap` 1 | B gains one nominated handle, G1 (today: G1 and G2, one per link) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `layerAdj` grouped by neighbour in a fixed order (D-1) | STEP-1 |
| `place` nominates per neighbour over all its links, then rescores or marks once (D-2, D-3) | STEP-2 |
| `seed` queues a listed candidate it already holds (D-4) | STEP-3 |
| The row carries the nominating bridge to the page (D-5, D-6) | STEP-4, STEP-5 |
| Seeded shuffles in `TestAlignInvariants` and four several-bridge fixtures (D-7, D-8) | STEP-6 |
| `promote-graph-alignment.md` §5 step 4 | STEP-7 |

| Out | Home |
| --- | --- |
| The other invariant rules (one-to-one, monotone evidence, unrelated data, ambiguity) and random graphs | [`docs/ideas/matching-test-suite.md`](../../../ideas/matching-test-suite.md) §2 |
| Editing a filed bridge's type | not planned (dropped in the map) |
| Shuffling values inside one Property | not planned: `core/propertycompare` `TestInvariants` AC-5.3 holds it |
| Moving the matching packages' invariant tests to `math/rand/v2` | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Adjacency | `core/graphalign/align.go` `newState`, `state.layerAdj`, `adjLink` | `map[string][]adjLink`, one entry per link end, in `layer.Bridges` order; `adjLink` drops the link's `Associations` |
| Nomination | `align.go` `(*state).place` | Link by link: own `keepTop`, `via`/`viaKey` on first nomination, then `done[nk]` lets only the first link of a neighbour rescore and push. A later link's new candidates are never queued |
| Seed | `align.go` `(*state).seed` | Skips a listed handle already in `st.cands[sk]` |
| Other neighbour walks | `align.go` `(*state).release` (own `done` map), `(*state).supports` (scans all links, filters by neighbour), `(*state).segments` (per link) | Three shapes of "each neighbour of a Subject" |
| Via | `align.go` `cand.via`/`viaKey`, `viaOf`; `core/graphalign/rows.go` `proposal`; `core/graphalign/types.go` `Via` | No bridge on the row |
| Bound | `core/graphalign/candidates.go` `keepTop` | Total order (similarity, evidence, ref, id) |
| Bridge Subjects | `core/database/evidencelayer/evidencelayer.go` (`set.Add` with `Associations: [][]byte{e.Association}`); `core/kinship/links.go` `LinkSet.Add` | A recorded layer link carries its bridge Subjects; an implied-only link carries none |
| Wire | `api/proto/engine.proto` `PromoteGraphAlignmentRow` (`via_neighbor_subject_id = 16`, `reserved 17, 18` / `"via_bridge_type", "via_role"`, last field 25); `api/ffi/handlers/promote_align.go` | Sends the neighbour only |
| Page | `macos/App/Features/Promote/PromoteFlow.swift` `Reason.via(neighborID:)`, `Reason.init?(via:)`, `bridge(between:and:)`; `PromoteModel.swift` `reasonText`; `macos/App/Platform/GenealogyStore.swift` `CatalogPromoteGraphAlignmentRow.viaNeighborSubjectID`; `GoStore.swift` | `reasonText` takes the role from the first bridge on the page between the two Subjects: a client copy of "which link nominated this row" |
| Tests | `core/graphalign/invariants_test.go` `TestAlignInvariants`; `align_test.go` helpers `withCandidates`, `alignWith`, `rowBySubject`, `bridge`, `edge`, `relLink`, `partLink`, `nameProp`, `nameVals`, `termProp`, `vals`, `mergeMetas`, `nameMetas`, `eventMetas`; `macos/ProvenenciaTests/PromoteFlowTests.swift` `theBridgeBetweenTwoSubjectsIsTheFirstOnThePageEitherWayRound` and the `caption` cases; `PromoteModelTests.swift` `viaReason`, `aViaReasonNamesTheTermInLowercase` | (a) only reverses four lists; no fixture joins one pair twice |

**Precedent.** `core/propertycompare/invariants_test.go` `TestInvariants`: constants `invariantSeed` and `invariantCases`, `rand.New(rand.NewSource(invariantSeed))` from `math/rand`, the model `add-match-rule` names. The wire field follows `via_neighbor_subject_id` (a UUID string through `database.UUIDString`, empty when unset).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `newState` builds `layerAdj map[string][]neighborLinks`: per Subject, its neighbours sorted by ref then id (as `sortedSubjects`; a neighbour off the layer sorts by id with an empty ref), each with its links sorted by `key.String()`, then by first association. `adjLink` gains `associations`, sorted. `place`, `release`, `supports` and `segments` read the groups; `release` loses its `done` map | One order-free definition of a Subject's neighbours; generic infrastructure over a third local dedup | A gathered map local to `place` — a third shape beside `release` and `supports` |
| D-2 | `place` per neighbour (not held, on the layer): gather the canon handles of its kind that its links reach through `corresponding`; the first link reaching a handle owns it. One `keepTop` over gathered handles not yet candidates. Then, unless fixed: `markDirty` if placed, else `rescore(nk, true)` | `alignment.TopK` is "per layer neighbor of a placed pair" (`matching-model.md`); §5 step 4 | One `keepTop` per link (today) — the set depends on link order |
| D-3 | A nominated candidate's `via`, `viaKey` and `viaBridge` *(new)* come from the owning link (D-2): its key and its first association, empty for an implied-only link. Same for a fixed neighbour's existing candidate with no `via` | With D-1's order the first link is the least key, order-free | — |
| D-4 | `seed` pushes a held listed candidate as it stands (`st.push(sk, c)`); a handle not held goes through `candidate` as today | Working rule (Batch 6). A held candidate was scored at its neighbour's placement, the last event that changes its segments | Re-scoring it — work with no effect |
| D-5 | `Via` gains `BridgeSubjectID`; `PromoteGraphAlignmentRow` gains `string via_bridge_subject_id = 26`, set by the handler beside `via_neighbor_subject_id`. 17 and 18 stay reserved | The user's call (2026-12-04): the engine owns which link nominated the row | Sending the role text — the page words terms from the bridge's own observations |
| D-6 | Swift: `Reason.via(neighborID:bridgeID:)`; `PromoteFlow.bridge(_ id: String) -> BridgeFact?` replaces `bridge(between:and:)`; `reasonText` reads `flow.bridge(bridgeID)?.term`. An empty id or a bridge not on the page gives `viaNeighbor` | Lookup by id, as `row(_:)` does; no client rule left | — |
| D-7 | Invariant (a) calls `shuffledInputs` *(new)*: one generator per fixture (`invariantSeed`), `invariantCases` = 50 runs; each run clones and shuffles `Layer.Subjects`, `Layer.Bridges`, `Canon.Handles`, `Canon.Edges`, `fixed` and each `Canon.Candidates` list (map cloned), in that order. Candidates come from `withCandidates` on the unshuffled canon; then `graphalign.Align`. Rows compare with `reflect.DeepEqual` on `sortedRows` | Working rule; the next §2 rule reuses the helper | `pgregory.net/rapid` — a new dependency |
| D-8 | Four fixtures in `invariants_test.go`, each in the table with its fixed row; §6 Fixtures gives their data. T-1–T-3 build from them | Each trips today's code; one home for two-bridge graphs | Building T-3's graph inline |

**Rules this plan bends.** None. D-5 and D-6 remove a client copy of an engine rule.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `neighborLinks` *(new)* | type | `adjLink` | Groups `adjLink`s; `adjLink` stays the per-link record |
| `adjLink.associations`, `cand.viaBridge`, `Via.BridgeSubjectID` *(new)* | fields | `kinship.Edge.Associations`, `cand.via`, `Via.NeighborSubjectID` | Carry what exists one layer further |
| `via_bridge_subject_id` *(new)*, `CatalogPromoteGraphAlignmentRow.viaBridgeSubjectID` *(new)* | proto field, Swift field | `via_neighbor_subject_id` | Same shape, beside it |
| `PromoteFlow.bridge(_:)` *(new)* | func | `PromoteFlow.row(_:)`, `bridge(between:and:)` | Replaces `bridge(between:and:)` |
| `shuffledInputs`, `invariantSeed`, `invariantCases` *(new)* | test helper, constants | `core/propertycompare/invariants_test.go` | Package-local by the precedent |
| `twoBridgesOneEdge`, `twoBridgesTwoEdges`, `twoBridgesTwoHandles`, `twoRolesAtOneEvent` *(new)* | fixture builders | `sparseAnnAmes`, `marriageFixture` | No fixture joins one pair twice |

**Builds on.** `keepTop`, `candidate`, `rescore`, `markDirty`, `corresponding`; `kinship.Edge.Associations`; `graphalign.NominatedForTest`.
**Deletes.** `place`'s and `release`'s `done` maps; `supports`' neighbour filter scan; `seed`'s held-candidate skip; `PromoteFlow.bridge(between:and:)` and `theBridgeBetweenTwoSubjectsIsTheFirstOnThePageEitherWayRound`; invariant (a)'s four `slices.Reverse` lines.
**Next adds.** The other §2 rules of the idea reuse `shuffledInputs` and the fixture table.

### Fixtures

Names use `nameProp` unless noted; ids `id("…")`; bridges point A→B as written; "both orders" means `layer.Bridges` as built and reversed.

| Builder | Layer | Canon | Fixed |
| --- | --- | --- | --- |
| `twoBridgesOneEdge` | `s-a` PER-A, `s-b` PER-B, both "Ann Ames"; `bridge(a, b, relLink("parent"))`, `bridge(a, b, relLink("spouse"))` | `h-a` PER-H, `h-b` PER-G, both "Ann Ames"; `edge(h, g, relLink("spouse"))` | `s-a` on `h-a` |
| `twoBridgesTwoEdges` | as above, `s-b` "Bea Ames" | as above, `h-b` "Bea Ames"; `edge(h, g, spouse)`, `edge(h, g, parent)` | `s-a` on `h-a` |
| `twoBridgesTwoHandles` | as `twoBridgesTwoEdges` | `h-a` "Ann Ames", `h-g1` PER-G1 "Bea Ames", `h-g2` PER-G2 "Zed Ward"; `edge(h, g1, spouse)`, `edge(h, g2, parent)` | `s-a` on `h-a` |
| `twoRolesAtOneEvent` | `s-p` PER-P `nameVals("Ann","Ames")`, `s-e` EVT-E `vals(termProp("event_type","gathering"))`; `bridge(p, e, partLink("witness","gathering"))`, `bridge(p, e, partLink("subject","gathering"))`, each `Associations` `br-witness`, `br-subject`; metas `mergeMetas(nameMetas(), eventMetas())` | `h-p` PER-H and `h-p2` PER-H2, both `nameVals("Ann","Ames")`; `h-e` EVT-H gathering; `edge(h-p, h-e, partLink("subject","gathering"))` only | `s-e` on `h-e` |

### Reach

None — no new path into existing code. Two-bridge via rows become reachable on the page; D-6 makes their role come from the engine.

### Scale

At the map's Scale (100 Subjects on the proposed graph, 16,000 persons): `newState` sorts each Subject's few neighbours once per run. Per placement, the same corresponding canon links are read as today; `keepTop` runs once per neighbour instead of once per link; `rescore` once per neighbour, as today. `seed` adds no scoring (D-4). `TestSameGraphBudgets` and the `promotealign` perf tests lean on this.

### Edges

- **Assumptions.** A candidate pushed twice is harmless: `walk` skips a stale version. `keepTop` sorts totally, so the gathered set's map order does not leak. `markDirty` keeps the first mark of a round; one per neighbour now. `segments` sums per link in D-1's order, which is now fixed; its "apart" pick reads only the layer key (`segmentcompare.apart`). T-4 holds all of it over shuffled lists.
- **Neighbors.** One bridge per pair: unchanged. Two bridges, one corresponding: queued (T-1, T-2). Two reaching different handles: one `TopK` across both (T-3). Two reaching one handle: one candidate, least key (T-4 on `twoBridgesTwoEdges`).
- **Removed inputs.** A held or off-layer neighbour is skipped; a fixed one is never rescored or marked, as today. A via bridge deleted after the proposal: `bridge(_:)` finds none and the row says `viaNeighbor` (T-6).
- **Real data.** None — no table drives the rule.
- **Untrusted size.** A neighbour's gathered set is bounded by the corresponding canon links of `hid`, as today; `TopK`/`TieCap` bound the candidates.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/graphalign` `align.go` | D-1 to D-4; doc comments on `place` and `seed` say what they now do |
| `core/graphalign` `rows.go`, `types.go` | `viaOf` returns the bridge too; `proposal` sets `Via.BridgeSubjectID` |

### FFI

`api/proto/engine.proto` `PromoteGraphAlignmentRow`: `string via_bridge_subject_id = 26;` with a comment ("the bridge Subject whose link nominated this row; empty for an implied link"). `api/ffi/handlers/promote_align.go`: `row.ViaBridgeSubjectId = database.UUIDString(r.Via.BridgeSubjectID)`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

`GenealogyStore.swift` `CatalogPromoteGraphAlignmentRow.viaBridgeSubjectID: String = ""` *(new)*; `GoStore.swift` maps it; D-6 in `PromoteFlow.swift` and `PromoteModel.swift`. No view changes.

### Strings

None — the via copy is unchanged.

## 7. Steps

**STEP-1 — Neighbours are grouped in one order**
Files: `core/graphalign/align.go`. Skill: `add-match-rule`.
Do: D-1, with `place` keeping today's behaviour over the groups.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/... ./core/database/promotealign/...` passes unchanged.

**STEP-2 — A neighbour's nominations are gathered over every link**
Files: `align.go`, `core/graphalign/invariants_test.go`, `core/graphalign/align_test.go`.
Do: the four builders; T-1, T-2, T-3; see them fail; D-2, D-3 (`viaBridge` stored, not yet on the row).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/...` passes.

**STEP-3 — Seed queues a candidate it already holds**
Files: `align.go`. Do: D-4. Check: as STEP-2.

**STEP-4 — The row carries its bridge**
Files: `rows.go`, `types.go`, `api/proto/engine.proto`, `api/ffi/handlers/promote_align.go`, `api/ffi/handlers/promote_align_test.go`. Skill: `add-ffi-handler`.
Do: D-5; T-5; `./scripts/generate-proto.sh`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/... ./api/ffi/handlers/...` passes.

**STEP-5 — The page names the engine's bridge**
Files: `GenealogyStore.swift`, `GoStore.swift`, `PromoteFlow.swift`, `PromoteModel.swift`, `PromoteFlowTests.swift`, `PromoteModelTests.swift`. Skill: `add-swift-test`.
Do: D-6; T-6, T-7; delete the Swift lines in Deletes.
Check: `xcodebuild test` for `ProvenenciaTests` passes.

**STEP-6 — The invariant test shuffles each list**
Files: `invariants_test.go`.
Do: D-7; the four fixtures join the table.
Check: T-4 passes. Then `git stash` the `align.go` changes, run T-4 (it fails on the new fixtures), `git stash pop`; state the failing count in the PR body.

**STEP-7 — The model says it**
Files: `docs/promote-graph-alignment.md` §5 step 4.
Do: one sentence: a neighbour's links are taken in key order; it is nominated over all of them with one `TopK`, re-scored or marked once, and a nomination names the first link that reached it, whose bridge the page shows.
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-8 — Version, suite and docs**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj` (0.71.2 → 0.71.3 unless `main` moved); `completed.md`, `deployment-plan.md` (map row), this plan (status).
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `align_test.go` `TestSecondBridgeNominationIsQueued` *(new)* | `twoBridgesOneEdge`, both orders → B on `h-b`, `ReasonVia` | AC-1.1, AC-1.3 |
| T-2 | Go | `align_test.go` `TestTwoRolesAtOneEventPlace` *(new)* | `twoRolesAtOneEvent`, both orders → P on `h-p`, `ReasonVia`, `Via.BridgeSubjectID` `br-subject` (after STEP-4) | AC-1.2, AC-1.3, AC-2.1 |
| T-3 | Go | `align_test.go` `TestPlacedPairNominatesTopKPerNeighbor` *(new)* | `twoBridgesTwoHandles`, `cfg.Alignment.TopK`, `TieCap` = 1; `NominatedForTest(s-b)`, both orders → holds `h-g1`, not `h-g2` | AC-3.2, D-2 |
| T-4 | Go | `invariants_test.go` `TestAlignInvariants` (a) | Eight fixtures × `invariantCases` shuffles → rows equal the base run's; on `twoBridgesTwoEdges`, B's `Via.Key.String()` is `relationship·child·related_to` | AC-3.1, D-1, D-7 |
| T-5 | Go | `api/ffi/handlers/promote_align_test.go` (existing table, a via row case) | A via row through a filed bridge → `via_bridge_subject_id` is that bridge Subject's id | AC-2.1, D-5 |
| T-6 | Swift | `PromoteFlowTests.swift` `aBridgeIsFoundByItsID` *(new)*, the `caption` cases | `bridge("second")` → that fact; unknown id → nil; `caption(via: "a", viaBridge: "br")` → `.via(neighborID: "a", bridgeID: "br")` | D-6 |
| T-7 | Swift | `PromoteModelTests.swift` `viaReason` (sets `viaBridgeSubjectID = "br"`), `aViaReasonNamesTheBridgeItCameThrough` *(new)* | AC-2.3's page → "(subject)"; the same row with an empty bridge id → `viaNeighbor` | AC-2.2, AC-2.3 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/graphalign` goldens, `core/database/promotealign` (`TestSameGraphBudgets`, `promotealign_test.go` via assertions), `aViaReasonNamesTheTermInLowercase`.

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

1. In the dogfood project, promote a gathering with Ann Ames as its `subject`; keep a second handle named Ann Ames with no link.
2. On a new Evidence graph, add Ann Ames and a gathering; draw `witness` from Ann to the event, then `subject`. Open Promote and set the gathering on the promoted event: Ann's row proposes the linked Ann Ames and reads "via … (subject)".
3. Delete both bridges, draw `subject` first, then `witness`: the same proposal and the same reason.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| One `TopK` per neighbour or D-1's fixed link order moves a golden | A trial of D-2–D-4 passed every `graphalign` and `promotealign` suite; a moved golden is a stop |
| `seed` skips scoring a stale candidate | T-4 shuffles fixed rows and candidate lists |

**Stop and report if:**

- A golden in `core/graphalign` or `core/database/promotealign` changes, including a score by more than 1e-9.
- T-4 still finds an order-dependent row after STEP-3: name the fixture, the list and the field; add no tie-break the plan does not name.
- `TestSameGraphBudgets` fails.
- A layer link's `Associations` holds something other than bridge Subject ids, or `BridgeFact.id` is not the bridge Subject's id.

## 12. Open questions

None.

## 13. PR

**Title:** S18-23 — Promote queues every nomination
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-23-promote-queues-every-nomination.md`.
