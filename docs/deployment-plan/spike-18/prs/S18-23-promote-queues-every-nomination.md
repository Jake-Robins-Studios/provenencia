# S18-23 — Promote queues every nomination

**Status:** Landed in #1147 (2026-12-04)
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
**Review:** [`S18-23-promote-queues-every-nomination.review.md`](S18-23-promote-queues-every-nomination.review.md) — Fits with changes / Ready with changes, 2 rounds
**Landed:** the version bump is 0.71.3 → 0.71.4, because `main` was at 0.71.3 when the PR branched. `state` gained `links(subjectID)` (an `iter.Seq` over a Subject's links, neighbour by neighbour, for `segments` and `newPairSegments`), `linksBetween` (for `supports`) and `nominate` (sets `via`, `viaKey`, `viaBridge`), none named in the plan. `shuffledInputs` takes `cfg` and lists candidates itself through `withCandidates`. `bothOrders` is a shared test helper. `PromoteModelTests` `viaReason` now wraps a general `viaReason(bridges:via:)` that `viaReasonOfTwoBridges` also uses, instead of a second copy. T-1 to T-3 were not run against the old code first (STEP-7 says no stash run). Otherwise as planned.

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
| AC-1.1 | `twoBridgesOneEdge`, `s-a` fixed on `h-a` | `s-b`'s row is `TargetHandle` on `h-b`, reason `via` (today: no target, `taken`, 3.88) |
| AC-1.2 | `twoRolesAtOneEvent`, `s-e` fixed on `h-e` | `s-p`'s row is on `h-p`, reason `via` (today, `witness` first: on `h-p2`, `agrees`, weak) |
| AC-1.3 | AC-1.1 and AC-1.2 with `layer.Bridges` reversed | The same proposal |

**US-2.** As a researcher, a via row names the role of the bridge that nominated it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `twoRolesAtOneEvent` | `s-p`'s `Row.Via.BridgeSubjectID` is `br-subject`, in both bridge orders |
| AC-2.2 | A via row whose link is only implied (its `Associations` hold the parent bridges it came from) | `Via.BridgeSubjectID` is empty; the page says "via Ada → PER-e1" with no role |
| AC-2.4 | A recorded spouse link (`br-z-spouse`) that a marriage also implies, so its `Associations` are `br-a-marriage`, `br-z-spouse` | `Via.BridgeSubjectID` is `br-z-spouse` |
| AC-2.3 | Page with bridges `br-witness` (term witness) and `br-subject` (term subject) between Ada and Bea, listed witness first; Bea's row via Ada through `br-subject` | Reason reads "via Ada → PER-e1 (subject)" |

**US-3.** As a contributor, the invariant test proves alignment does not depend on the order of any input list.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Every `TestAlignInvariants` fixture, its lists shuffled each on its own, `invariantCases` times | Rows equal the unshuffled run's, `Via` included |
| AC-3.2 | `twoBridgesTwoHandles`, `TopK` 1, `TieCap` 1 | `s-b` gains one nominated handle, `h-g1` (today: `h-g1` and `h-g2`, one per link) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `layerAdj` grouped by neighbour in a fixed order (D-1) | STEP-1 |
| `place` nominates per neighbour over all its links, then rescores or marks once (D-2, D-3) | STEP-2 |
| `seed` queues a listed candidate it already holds (D-4) | STEP-3 |
| A link knows the bridges that record it (D-9) | STEP-4 |
| The row carries the nominating bridge to the page (D-5, D-6) | STEP-5, STEP-6 |
| Seeded shuffles in `TestAlignInvariants` and four several-bridge fixtures (D-7, D-8) | STEP-7 |
| `promote-graph-alignment.md` §5 step 4 | STEP-8 |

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
| Bridge Subjects | `core/database/evidencelayer/evidencelayer.go` (`set.Add` with `Associations: [][]byte{e.Association}`, then `WithImplied`); `core/kinship/links.go` `LinkSet.Add`; `core/kinship/kinship.go` `Recording`, `Recording.Merge`, `Recording.Clone`, the `Implied` edges (`slices.Concat(x.edge.Associations, …)`, `associationsOf`), `core/kinship/siblings.go` | `Associations` is every bridge behind a link: an implied link inherits the bridges it was derived from, and a merge appends them to a recorded link's. Nothing says which bridges record the link directly |
| Wire | `api/proto/engine.proto` `PromoteGraphAlignmentRow` (`via_neighbor_subject_id = 16`, `reserved 17, 18` / `"via_bridge_type", "via_role"`, last field 25); `api/ffi/handlers/promote_align.go` | Sends the neighbour only |
| Page | `macos/App/Features/Promote/PromoteFlow.swift` `Reason.via(neighborID:)`, `Reason.init?(via:)`, `bridge(between:and:)`; `PromoteModel.swift` `reasonText`; `macos/App/Platform/GenealogyStore.swift` `CatalogPromoteGraphAlignmentRow.viaNeighborSubjectID`; `GoStore.swift` | `reasonText` takes the role from the first bridge on the page between the two Subjects: a client copy of "which link nominated this row" |
| Tests | `core/graphalign/invariants_test.go` `TestAlignInvariants`; `align_test.go` helpers `withCandidates`, `alignWith`, `rowBySubject`, `bridge`, `edge`, `relLink`, `partLink`, `nameProp`, `nameVals`, `termProp`, `vals`, `mergeMetas`, `nameMetas`, `eventMetas`; `macos/ProvenenciaTests/PromoteFlowTests.swift` `theBridgeBetweenTwoSubjectsIsTheFirstOnThePageEitherWayRound` and the `caption` cases; `PromoteModelTests.swift` `viaReason`, `aViaReasonNamesTheTermInLowercase` | (a) only reverses four lists; no fixture joins one pair twice |

**Precedent.** `core/propertycompare/invariants_test.go` `TestInvariants`: constants `invariantSeed` and `invariantCases`, `rand.New(rand.NewSource(invariantSeed))` from `math/rand`, the model `add-match-rule` names. The wire field follows `via_neighbor_subject_id` (a UUID string through `database.UUIDString`, empty when unset).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `newState` builds `layerAdj map[string][]neighborLinks`: per Subject, its neighbours sorted by ref then id through `refIDLess` *(new)*, which `sortedSubjects` also uses (a neighbour off the layer has an empty ref), each with its links sorted by `key.String()`, then by first `Recording.Bridges` entry. `place`, `release`, `supports`, `segments` and `rows.go` `newPairSegments` read the groups; `release` loses its `done` map | One order-free definition of a Subject's neighbours; generic infrastructure over a third local dedup | A gathered map local to `place` — a third shape beside `release` and `supports` |
| D-2 | `place` per neighbour (not held, on the layer): gather the canon handles of its kind that its links reach through `corresponding`; the first link reaching a handle owns it. One `keepTop` over gathered handles not yet candidates. Then, unless fixed: `markDirty` if placed, else `rescore(nk, true)` | `alignment.TopK` is "per layer neighbor of a placed pair" (`matching-model.md`); §5 step 4 | One `keepTop` per link (today) — the set depends on link order |
| D-3 | A nominated candidate's `via`, `viaKey` and `viaBridge` *(new)* come from the owning link (D-2): its key and the least of its `Recording.Bridges`, empty for an implied-only link. Same for a fixed neighbour's existing candidate with no `via` | With D-1's order the first link is the least key, order-free; `Bridges` holds only the bridges that record the link | The least of `Associations` — names a marriage bridge on a spouse link the marriage also implies |
| D-4 | `seed` pushes a held listed candidate as it stands (`st.push(sk, c)`, no re-score); a handle not held goes through `candidate` as today. A guard the Batch 6 rule names: after D-2 no test fails without it, so none is written for it | A held candidate was scored at its neighbour's placement, the last event that changes its segments | Re-scoring it — work with no effect |
| D-9 | `kinship.Recording` gains `Bridges [][]byte` *(new)*: the bridge Subjects that record the link directly. `LinkSet.Add` sets it from the link's `Associations` when `!OnlyImplied` (deduplicated, as `Associations` are); `Merge` unions it; `Clone` copies it. An implied-only link has none | `LinkSet` is the one merge and knows at add time whether a link is implied | Deriving it in `graphalign` from `Associations` — the list does not say which bridges are direct |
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
| `kinship.Recording.Bridges` *(new)* | field | `kinship.Edge.Associations` | `Associations` mixes in the bridges an implied link was derived from |
| `cand.viaBridge`, `Via.BridgeSubjectID` *(new)* | fields | `cand.via`, `Via.NeighborSubjectID` | Beside them |
| `refIDLess` *(new)* | func | `sortedSubjects`' comparator | Moved out so the neighbour sort shares it |
| `via_bridge_subject_id` *(new)*, `CatalogPromoteGraphAlignmentRow.viaBridgeSubjectID` *(new)* | proto field, Swift field | `via_neighbor_subject_id` | Same shape, beside it |
| `PromoteFlow.bridge(_:)` *(new)* | func | `PromoteFlow.row(_:)`, `bridge(between:and:)` | Replaces `bridge(between:and:)` |
| `shuffledInputs`, `invariantSeed`, `invariantCases` *(new)* | test helper, constants | `core/propertycompare/invariants_test.go` | Package-local by the precedent |
| `twoBridgesOneEdge`, `twoBridgesTwoEdges`, `twoBridgesTwoHandles`, `twoRolesAtOneEvent` *(new)* | fixture builders | `sparseAnnAmes`, `marriageFixture` | No fixture joins one pair twice |

**Builds on.** `keepTop`, `candidate`, `rescore`, `markDirty`, `corresponding`; `kinship.LinkSet`; `graphalign.NominatedForTest`.
**Deletes.** `place`'s and `release`'s `done` maps; `supports`' neighbour filter scan; `seed`'s held-candidate skip; `PromoteFlow.bridge(between:and:)` and `theBridgeBetweenTwoSubjectsIsTheFirstOnThePageEitherWayRound`; invariant (a)'s four `slices.Reverse` lines.
**Next adds.** The other §2 rules of the idea reuse `shuffledInputs` and the fixture table.

### Fixtures

Every Subject and handle is `Kind: "person"` unless noted, named with `nameProp` unless noted; ids are `id("…")` of the names in the table; metas `nameMetas()` unless noted. A link's `Recording.Bridges` is set by hand on the `kinship.Link` that `bridge` returns (no helper). "Both orders" means `layer.Bridges` as built and reversed.

| Builder | Layer | Canon | Fixed |
| --- | --- | --- | --- |
| `twoBridgesOneEdge` | `s-a` PER-A, `s-b` PER-B, both "Ann Ames"; `bridge(a, b, relLink("parent"))`, `bridge(a, b, relLink("spouse"))` | `h-a` PER-H, `h-b` PER-G, both "Ann Ames"; `edge(h-a, h-b, relLink("spouse"))` | `s-a` on `h-a` |
| `twoBridgesTwoEdges` | as above, `s-b` "Bea Ames" | as above, `h-b` "Bea Ames"; `edge(h-a, h-b, spouse)`, `edge(h-a, h-b, parent)` | `s-a` on `h-a` |
| `twoBridgesTwoHandles` | as `twoBridgesTwoEdges` | `h-a` "Ann Ames", `h-g1` PER-G1 "Bea Ames", `h-g2` PER-G2 "Zed Ward"; `edge(h-a, h-g1, spouse)`, `edge(h-a, h-g2, parent)` | `s-a` on `h-a` |
| `twoRolesAtOneEvent` | `s-p` PER-P `nameVals("Ann","Ames")`, `s-e` EVT-E, `Kind: "event"`, `vals(termProp("event_type","gathering"))`; `bridge(p, e, partLink("witness","gathering"))`, `bridge(p, e, partLink("subject","gathering"))`, with `Recording.Bridges` `br-witness` and `br-subject`; metas `mergeMetas(nameMetas(), eventMetas())` | `h-p` PER-H and `h-p2` PER-H2, both `nameVals("Ann","Ames")`; `h-e` EVT-H, `Kind: "event"`, gathering; `edge(h-p, h-e, partLink("subject","gathering"))` only | `s-e` on `h-e` |

### Reach

None — no new path into existing code. Two-bridge via rows become reachable on the page; D-6 makes their role come from the engine.

### Scale

At the map's Scale (100 Subjects on the proposed graph, 16,000 persons): `newState` sorts each Subject's few neighbours once per run. Per placement, the same corresponding canon links are read as today; `keepTop` runs once per neighbour instead of once per link; `rescore` once per neighbour, as today. `seed` adds no scoring (D-4). `TestSameGraphBudgets` and the `promotealign` perf tests lean on this.

### Edges

- **Assumptions.** A candidate pushed twice is harmless: `walk` skips a stale version. `keepTop` sorts totally, so the gathered set's map order does not leak. `markDirty` keeps the first mark of a round; one per neighbour now. `segments` sums per link in D-1's order, which is now fixed; its "apart" pick reads only the layer key (`segmentcompare.apart`). T-4 holds all of it over shuffled lists.
- **Neighbors.** One bridge per pair: unchanged. Two bridges, one corresponding: queued (T-1, T-2). Two reaching different handles: one `TopK` across both (T-3). Two reaching one handle: one candidate, least key (T-4 on `twoBridgesTwoEdges`).
- **Implied links.** A link only kinship implies has no `Bridges` and the row names no role; a recorded link that kinship also implies keeps only its own bridges (T-8, T-9).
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

`api/proto/engine.proto` `PromoteGraphAlignmentRow`: `string via_bridge_subject_id = 26;` with a comment ("the bridge Subject that records the link that nominated this row; empty for a link only kinship implies"). `api/ffi/handlers/promote_align.go`: `row.ViaBridgeSubjectId = database.UUIDString(r.Via.BridgeSubjectID)`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

`GenealogyStore.swift` `CatalogPromoteGraphAlignmentRow.viaBridgeSubjectID: String = ""` *(new)*; `GoStore.swift` maps it; D-6 in `PromoteFlow.swift` and `PromoteModel.swift`. No view changes.

### Strings

None — the via copy is unchanged.

## 7. Steps

**STEP-1 — Neighbours are grouped in one order**
Files: `core/graphalign/align.go`, `core/graphalign/rows.go`. Skill: `add-match-rule`.
Do: D-1, with `place` keeping today's behaviour over the groups.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/... ./core/database/promotealign/...` passes unchanged. This step is where a golden can move (visit order, `markDirty`'s first mark, the order `segments` sums): a moved golden here is §11's stop.

**STEP-2 — A neighbour's nominations are gathered over every link**
Files: `align.go`, `core/graphalign/invariants_test.go`, `core/graphalign/align_test.go`.
Do: the four builders, without `Recording.Bridges`; T-1, T-2 (target and reason only), T-3; see them fail; D-2, D-3 with `via` and `viaKey` (`viaBridge` comes in STEP-4).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/...` passes.

**STEP-3 — Seed queues a candidate it already holds**
Files: `align.go`. Do: D-4. Check: as STEP-2.

**STEP-4 — A link knows the bridges that record it**
Files: `core/kinship/kinship.go`, `core/kinship/links.go`, `core/kinship/links_test.go`, `core/graphalign/align.go`. Skill: `add-match-rule`.
Do: D-9; `twoRolesAtOneEvent` gains its `Recording.Bridges`; T-8, T-9; D-1's link sort and D-3 read `Recording.Bridges`. A kinship test that compares whole `Recording` or `Link` values gains the `Bridges` it now holds; no other expectation changes.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/kinship/... ./core/recordlinks/... ./core/graphalign/... ./core/database/canonlinks/... ./core/database/evidencelayer/...` passes.

**STEP-5 — The row carries its bridge**
Files: `rows.go`, `types.go`, `api/proto/engine.proto`, the generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/promote_align.go`, `api/ffi/handlers/promote_align_test.go`, `core/database/promotealign/promotealign_test.go`. Skill: `add-ffi-handler`.
Do: D-5; T-2's `BridgeSubjectID` line; T-5, T-10; `./scripts/generate-proto.sh` (needs `protoc` and its Go and Swift plugins: run it on the Mac).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/graphalign/... ./api/ffi/handlers/...` passes.

**STEP-6 — The page names the engine's bridge**
Files: `GenealogyStore.swift`, `GoStore.swift`, `PromoteFlow.swift`, `PromoteModel.swift`, `PromoteFlowTests.swift`, `PromoteModelTests.swift`. Skill: `add-swift-test`.
Do: D-6; T-6, T-7; delete the Swift lines in Deletes.
Check: `xcodebuild test` for `ProvenenciaTests` passes (on the Mac).

**STEP-7 — The invariant test shuffles each list**
Files: `invariants_test.go`.
Do: D-7; the four fixtures join the table.
Check: T-4 passes. STEP-2's failing T-1 to T-3 are the proof against today's code; no stash run.

**STEP-8 — The model says it**
Files: `docs/promote-graph-alignment.md` §5 step 4.
Do: append one sentence after step 4's last sentence, leaving its text: a neighbour's links are taken in key order; it is nominated over all of them with one `TopK`, re-scored or marked once, and a nomination names the first link that reached it, whose bridge the page shows.
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-9 — Version, suite and docs**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj` (0.71.2 → 0.71.3 unless `main` moved); `completed.md`, `deployment-plan.md` (map row), this plan (status).
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `align_test.go` `TestSecondBridgeNominationIsQueued` *(new)* | `twoBridgesOneEdge`, both orders → B on `h-b`, `ReasonVia` | AC-1.1, AC-1.3 |
| T-2 | Go | `align_test.go` `TestTwoRolesAtOneEventPlace` *(new)* | `twoRolesAtOneEvent`, both orders → P on `h-p`, `ReasonVia`, `Via.BridgeSubjectID` `br-subject` (asserted from STEP-5) | AC-1.2, AC-1.3, AC-2.1 |
| T-3 | Go | `align_test.go` `TestPlacedPairNominatesTopKPerNeighbor` *(new)* | `twoBridgesTwoHandles`; `cfg.Alignment.TopK`, `TieCap` = 1 before `withCandidates`; `graphalign.NominatedForTest(layer, withCandidates(layer, canon, cfg).View(), fixed, cfg, id("s-b"))`, both orders → holds `h-g1`, not `h-g2` | AC-3.2, D-2 |
| T-4 | Go | `invariants_test.go` `TestAlignInvariants` (a) | Eight fixtures × `invariantCases` shuffles → rows equal the base run's; on `twoBridgesTwoEdges`, B's `Via.Key.String()` is `relationship·child·related_to` | AC-3.1, D-1, D-7 |
| T-8 | Go | `core/kinship/links_test.go` `TestLinkSet` (new rows) | Add recorded `[b1]`, then `AddImplied` with `[b2, b3]` on the same ends and keys → `Bridges` `[b1]`, `Associations` all three; `AddImplied` alone → `Bridges` empty | D-9 |
| T-9 | Go | `align_test.go` `TestViaNamesTheRecordingBridge` *(new)* | `twoBridgesOneEdge` with the spouse link's `Associations` `br-a-marriage`, `br-z-spouse` and `Bridges` `br-z-spouse` → B's `Via.BridgeSubjectID` `br-z-spouse`; the same link `OnlyImplied` with no `Bridges` → empty | AC-2.2, AC-2.4, D-3 |
| T-5 | Go | `api/ffi/handlers/promote_align_test.go` `TestProposalProtoSendsVia` *(new)* | As `TestProposalProtoSendsMove`: a hand-built row with `Via{NeighborSubjectID: n, BridgeSubjectID: br}` and one with no `Via` through `proposalProto` → `via_bridge_subject_id` is `br`'s UUID string, then empty | D-5 |
| T-10 | Go | `core/database/promotealign/promotealign_test.go` `TestProposeSeedFromPromotedNeighbor` | Keep layer B's `f.Participation(srcB, …)` return as `bridge` → `row.Via.BridgeSubjectID` equals `bridge.ID` | AC-2.1 |
| T-6 | Swift | `PromoteFlowTests.swift` `aBridgeIsFoundByItsID` *(new)*, the `caption` cases | `bridge("second")` → that fact; unknown id → nil; `caption(via: "a", viaBridge: "br")` → `.via(neighborID: "a", bridgeID: "br")` | D-6 |
| T-7 | Swift | `PromoteModelTests.swift`: `viaReason` sets `viaBridgeSubjectID = "br"` (its assertions unchanged); `aViaReasonNamesTheBridgeItCameThrough` *(new)* with a new helper `viaReasonOfTwoBridges(viaBridge:)` built as `viaReason`, two participation bridge Subjects `br-witness` (role witness) and `br-subject` (role subject), `br-witness` first in the subject list | `viaBridge: "br-subject"` → "via Ada → PER-e1 (subject)"; `viaBridge: ""` → `viaNeighbor` | AC-2.2, AC-2.3 |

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
- `BridgeFact.id` is not the bridge Subject's id, or the layer loader adds a recorded link through anything but `LinkSet.Add`.
- A kinship, `canonlinks` or `recordlinks` expectation other than a whole-value comparison changes in STEP-4.

## 12. Open questions

None.

## 13. PR

**Title:** S18-23 — Promote queues every nomination
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-23-promote-queues-every-nomination.md`.
