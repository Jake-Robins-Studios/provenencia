# S20-35 — Kinship results drop through their inputs

**Status:** Draft
**Spike / slice:** Spike 20 · Batch 15 — Kinship results follow what they were built from
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the engine changes when it forgets a kinship result; the Family section reads as it does)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-35-kinship-inputs`
**Version bump:** patch — a cache fix with no new screen or RPC ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (step 5, which this PR rewrites); read [`docs/catalog-caches.md`](../../../catalog-caches.md) (the rule at its top and the keyed rows)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (table-driven; verify mode stays on)
**Context:** working rules (Batch 15): "`canonlinks.kinship` declares `Inputs`, and its `Apply` and `deps` go", "What the reader returns does not change", "The docs say how kinship is dropped"; slice Check: Goal bar 27; [`catalog-caches.md`](../../../catalog-caches.md) `canonlinks.kinship` and `conclusionsummaries.places` rows
**Planned:** 2026-12-16 against `main` @ `5f5e797`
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

The kinship cache (`canonlinks.kinship`) holds one result per pivot: what an event implies, or what a person implies as the parent between in a chain. Today a commit drops a result only when the nodes linking it to the change are in memory, because its `Apply` walks the cached neighbours of the commit's roots. After this PR each result records the keys its derivation read, and a commit drops it through the graph cache's input index, as every other keyed entry with `Inputs` is dropped, whatever nodes are loaded.

**Why now.** Batch 15 (user, 2026-12-16) took this from the graph cache follow-ups: the rule "every cache updates exactly" holds for kinship only because the graph never drops one node alone, and nothing states or tests that.

**What stays.** `For`, `Links` and `Relationships` return the same links for the same catalog. The Person page's Family section reads as it does. `Relationships`' page inputs (`PageInputs`) are a separate record and do not change. `core/kinship` does not change.

## 2. User stories

**US-1.** As a researcher, when I remove a person from a birth, the parent and grandparent links that birth implied leave the Family section, whatever the engine held in memory.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | G is filed as P's parent; birth B1 has P as father and C as subject; `For(C)` was read; the node cache is then emptied, the entry kept; C's participation in B1 is removed and committed | B1's and P's results are no longer held; `For(G)` returns what a fresh world with the same links returns (no grandparent link) |
| AC-1.2 | The same setup; a new person D joins B1 as subject and the join is committed | B1's and P's results are no longer held; `For(G)` returns the fresh world's links (G grandparent of D through P) |
| AC-1.3 | The same setup; B1 is retyped `residence` and committed | B1's and P's results are no longer held; `For(G)` returns the fresh world's links (none) |

**US-2.** As the engine, when a person's own values change, I keep the results of the events they stand in.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Ann married Bob (M1); Bea born of Ann and Bob (B1); Cal born of Bea (B2); every person's `For` read; Ann's label is written and Ann committed | Only Ann's chain result is dropped; M1 and B1 stay held; a second read of every `For` derives only Ann's chain |

**US-3.** As a contributor, I can see what each result was built from, and Verify fails a result whose recorded inputs are wrong.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A birth B with father F, mother M, subject C and a witness W; F filed as the child of a parent Q | B's result holds exactly the keys in D-3 for B; F's chain result holds the keys in D-3 for F plus every key of B's result |
| AC-3.2 | A stored result with the fresh links and no inputs | `Verify` returns an error |

## 3. Scope

| In | Covered by |
| --- | --- |
| `pivotResult` carries the keys its derivation read; a chain result carries every key of each event result it read (working rule Batch 15) | STEP-4, AC-1.*, AC-3.1 |
| The entry declares `Inputs`; `Apply` and `deps` are deleted | STEP-4, AC-1.*, AC-2.1 |
| `check` compares the inputs too | STEP-4, AC-3.2 |
| A test-only way to empty the node cache and keep the entries | STEP-2, AC-1.* |
| The heap the inputs cost, measured at Scale, in the caches document | STEP-1, STEP-7 |
| The caches document's row and `add-match-rule` step 5 describe the inputs | STEP-8 |

| Out | Home |
| --- | --- |
| What the patterns imply (`core/kinship`) | not planned |
| `Relationships`' page inputs (`neighborsOf`'s `PageInputs` record) | not planned: a separate record, unchanged |
| A cascade in `graphcache` (an entry dropping its own keys that read a dropped key) | not planned; only if D-9's budget fails (Stop conditions) |
| The matching model's pivot entry (`docs/matching-model.md` "pivot") | not planned: it does not name the drop |
| The value-slot refactor that also touches `graphcache` | S20-36 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Registration | `core/database/canonlinks/reader.go` `init`, `pivots` | Registers `Apply` (drops roots, then `deps(g, roots)`), no `Inputs`; the comment on `pivots` describes the one-hop drop |
| Neighbour drop | `reader.go` `deps` | Reads each root's cached node and its neighbours through `neighborsOf(…, g.NoPageInputs())`; a root that is not cached names only itself. Wrong for this PR: deleted |
| Result | `reader.go` `pivotResult` | `kind`, `rules`, `links`; no record of what was read |
| Derivation | `reader.go` `deriver`, `newDeriver`, `edge`, `edgesOf`, `eventLinks`, `eventLinksAt`, `chainLinks` | Reads nodes through `nodeSource` and links straight off `n.Links`; records nothing |
| Store path | `reader.go` `Reader.pivot`, `Reader.event`, `Reader.chain` | `pivot` returns links only; for an id held under the other kind it derives and does not store |
| Verify | `reader.go` `check` | Rebuilds from cached nodes only (`cachedNodes`), compares `kind`, `rules`, `links` |
| Commit | `core/database/graphcache/commit.go` `OnCommit` | `moved`: `NodeKey` of each written handle; `{end, bridge}` for each end of a committed association (old holders and its ends in the catalog); `{neighbour, bridge}` for a merged handle's neighbours. A removed association moves only its own `NodeKey`; when no end is loaded it adds no roots either |
| Index | `core/database/graphcache/cache.go` `KeyedEntry.Inputs`, `keyedValues.index`, `dropMoved`, `applyEntries` | Index key is `(ID, Bridge)`; `Endpoint` is not matched. `dropMoved` runs before `Apply` |
| Scopes | `core/database/graphcache/inputs.go` `Graph.Inputs`, `InputScope.Add`, `Keys`, `NodeKey`, `FollowKeys` | `Inputs(nil)` records every key; `Add` on a nil scope does nothing |
| Graph reset | `core/database/graphcache/graph.go` `clear` | Empties nodes, holders, kind indexes, stored rows, the vocabulary, labels, activity, and the graph-lifetime entries together; nothing empties nodes alone |
| Docs | `docs/catalog-caches.md` row `canonlinks.kinship`; `.agents/skills/add-match-rule/SKILL.md` step 5 | Both describe the one-hop `Apply` |
| Tests | `core/database/canonlinks/reader_test.go` `TestComposedAnswersReusePivots` "commit ann" | Asserts a commit on Ann drops Ann, M1 and B1: the old one-hop rule. Rewritten (T-2) |
| Tests | `reader_test.go` `TestForFollowsCommits` "an event deleted alone" | Its comment names "the neighbor drop"; the case passes through the event's own key |
| Tests | `reader_test.go` `TestFor`, `TestForMatchesDerive`, `TestForFollowsCommits`, `TestSiblingsFollowCommits`, `TestPivotKindMismatch`, `TestRelationshipsRecordInputs`, `TestRelationshipsQueryCount`, `TestVerifyCatchesAStaleResult` | Pass unchanged, except the two rows above and T-4's added case |

**Precedent.** `core/database/conclusionsummaries/placeentries.go`: `registerPlaceKeyed` declares `Inputs` from a field on the value, and `placeInputs` records the place's own `NodeKey` plus the keys of each link it followed, so a create drops an empty result. Copy that: inputs on the value, the pivot's own `NodeKey` always, `UniqueInputKeys` order. Do not copy its `GetMany` frontier fill: kinship results are derived one pivot at a time.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A pivot is derived by a scoped copy of the deriver: `deriver.in` holds the `InputScope`; the reader's own deriver has none and records nothing, so `For`, `Links`, `Relationships`, `loadSteps` and `siblingsOf` read as today | One deriver, one place each read records | Routing `nodeSource` through the scope: link reads come off `n.Links`, not `Node`, so the keys are added by hand either way |
| D-2 | The scope is `g.Inputs(nil)` | The pivot's own values are an input (an event's type; a node created later), as `placeInputs` records them | `g.Inputs(id)`: its self rule leaves them out |
| D-3 | What each read records: the pivot's node read (`eventLinks`, `chainLinks`) records `NodeKey(id)`, also when the node is missing; `edge`'s read of an event neighbour records `NodeKey(neighbour)`; `edgesOf(n, "")` records `{n, bridge, endpoint}` for each endpoint of each registered two-endpoint bridge whose type is n's type; `edgesOf(n, bridge)` the same for that bridge only; both add `NodeKey(association)` of each link they iterate; `eventLinksAt(n, …)` records `{n, bridge, endpoint}` for each bridge with an endpoint of n's type and an `Event` endpoint | Covers every key a commit moves for what the read saw or could see: a link added at a bridge with no link yet moves `{n, bridge}`; a removed link moves only `NodeKey(association)` | Keys for every registered bridge: about a third more keys for nothing a node of that type can hold |
| D-4 | n's type key comes from `Vocabulary.TypeKeysByID` read once in `newDeriver`, with the bridge ends per type key built there from `connectrules.Bridges()`. A link n holds at a bridge that list lacks also records its own end | One read per reader; a type the map lacks still records what it read | Looking the type up per node |
| D-5 | A chain result inherits each event result's keys: the reader's chain derivation reads events through a callback that adds `res.inputs` of the held or derived event result to the chain's scope; `check` derives the events inside the chain's scope, which records the same keys | Working rule (Batch 15): a change under an event drops the chains built on it, a removed association included | Recording only the event's links at the person: a role change or a participant count change elsewhere in the event changes the chain |
| D-6 | `Reader.pivot` returns the whole `pivotResult` on every path; the path that does not store (an id held under the other kind) returns its inputs too, and only the chain callback uses them | The chain needs an unstored event's keys | Throwing them away: a chain reading that event would miss its keys |
| D-7 | `check` keeps `cachedNodes` (no load) and compares the whole `pivotResult`, inputs included (`UniqueInputKeys` order) | Working rule (Batch 15): Verify compares inputs; a load in Verify changes what verify mode runs | Loading in `check`, as `placeentries`' fill does |
| D-8 | The test hook is `(*Graph).DropNodesForTest` *(new)*: `clear` splits into `clearNodes` *(new)* (nodes, holders, kind indexes, stored rows) and the rest; the hook calls `clearNodes` | No public call drops nodes alone; a split keeps one list of what the node cache is | A hook that copies `clear`'s lines |
| D-9 | Budget: `kinship-B` at 16,000 persons in `BenchmarkCacheSizes` at most 3× the STEP-1 base (31.2 MB on `main`, so about 94 MB). Planning counted about 426,000 keys at that size (154,000 on event results, 272,000 on chain results); the fixture's events hold at most 4 links | The node cache alone is 218 MB at that size; a cost that triples a 31 MB cache is accepted, more is the user's call | Gating on key count: heap is what the caches document states |
| D-10 | New tests live in `package canonlinks` (`reader_test.go`), table-driven where they have cases | The tests read `pivots` and `pivotResult`, as `TestVerifyCatchesAStaleResult` does | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `pivotResult.inputs []graphcache.InputKey` *(new)* | field | `placeEntry.inputs` (`conclusionsummaries/placeentries.go`) | Same shape, its own value type |
| `deriver.in *graphcache.InputScope` *(new)* and `(*deriver).scoped(in) *deriver` *(new)* | field, func | `nodeSource` (`loadingNodes`, `cachedNodes`), the deriver's other per-use policy | Extends the deriver; no second deriver type |
| `deriver.ends map[string][]graphcache.InputKey` *(new)*: per type key, `{"", bridge, endpoint}` templates for every two-endpoint bridge; `deriver.eventEnds` *(new)*: the same, bridges with an `Event` endpoint | field | `graphcache.AssociationInputs` (reads endpoints by bridge), `connectrules.LookupBridge` | Neither lists the bridge ends of a type; built once per reader |
| `(*deriver).recordEnds(n, list)` *(new)*: adds n's keys from a template list to `d.in` | func | `graphcache.FollowKeys` | `FollowKeys` takes a hop; the deriver reads `n.Links` by bridge, not by hop |
| `(*Reader).eventResult(id) (pivotResult, error)` *(new)* | func | `Reader.event` | `event` becomes its `.links` wrapper; the chain needs the inputs |
| `(*Graph).DropNodesForTest()` *(new)*, `(*Graph).clearNodes()` *(new)* | func | `Graph.clear`, `Graph.Drop`, `CorruptRefForTest` | Split from `clear` (D-8) |
| `TestKinshipDropsThroughInputs`, `TestPivotInputs` *(new)* | test | `TestForFollowsCommits`, `TestRelationshipsRecordInputs` | New behaviour; §8 |

**Builds on.** `graphcache.KeyedEntry.Inputs` and its input index; `InputScope`; `placeInputs`' own-key rule; `TestSiblingsFollowCommits`' `fresh` world for an expected answer.
**Deletes.** `init`'s `Apply`; `deps`; the `pivots` comment's one-hop text; `TestComposedAnswersReusePivots` "commit ann"'s three-pivot expectation; the "neighbor drop" words in "an event deleted alone"'s comment. `neighborsOf` stays: `loadSteps` uses it. The `effects` import in `reader.go`, whose only use is `Apply`.
**Next adds.** A new pattern over an event or a two-hop pattern records through the same scoped deriver; `add-match-rule` step 5 says so.

### Reach

None — no new path into existing code; the same reads run, recording into a scope.

### Scale

At the map's Scale (65,536 cap; 39,420 keys in the 16,000-person `kinship` fill, 31.2 MB): each result now holds its keys, and the index holds one `(ID, Bridge)` entry per distinct key. Planning's count (D-9) is about 426,000 keys; at roughly 150–200 bytes a key across the stored slice and the index, the entry grows by about 65–85 MB, inside D-9's budget. A commit's drop is now one index lookup per moved key, not a node walk. A name edit drops one chain result instead of every pivot one hop away.

### Edges

- **Assumptions.** The index matches `(ID, Bridge)` only (`inputIndexKey`), so a key's `Endpoint` is documentation, and `{n, bridge, endpoint}` keys for both ends of `relationship` collapse to one index entry. A removed association moves only its `NodeKey`; every result that read a link holds its association's `NodeKey` (D-3), and a chain holds its events' (D-5). The deriver is deterministic, so a held event result's keys equal a fresh derivation's (D-5, D-7). T-1, T-3.
- **Neighbors.** A write to a person's own values: drops that person's chain only, not the events they stand in (T-2). A write to a person linked to nobody drops nothing held (existing "commit a stranger"). A link added at an event's bridge with no link yet: dropped through `{event, bridge}` (T-1 "added"). A link re-pointed to another end: the event result holds the association's key, so it drops, and the chains inheriting it drop.
- **Removed inputs.** A deleted event drops its result (own key) and every chain inheriting it ("an event deleted alone"). A merged person moves `{neighbour, bridge}` at each event they stood in: those event results and their chains drop. A pivot that is no node holds `NodeKey(id)`, so a create drops the empty result. A vocabulary commit still empties the entry (`DerivedFrom`, existing AC-2.5).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** Keys per event result grow with its links; a chain's grow with the links of every event its person stands in, so a crafted event with n participants who each have a read chain costs n² keys. The entry's `Cap` bounds results, not keys; `kinship.Rules.MaxPivotEnd` bounds what an event implies, not what it is read from. This PR adds no bound: the fixture at Scale stays inside D-9, and a cascade (Out) is the remedy if a real catalog does not. Stop condition below.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/canonlinks` | `pivotResult` gains `inputs`; `init` registers `Inputs: func(_ []byte, r pivotResult) []graphcache.InputKey { return r.inputs }` and no `Apply`; `deps` deleted; deriver records per D-3, D-4; `Reader.pivot(kind, id, derive func(*deriver) ([]kinship.Implied, error)) (pivotResult, error)` creates `r.g.Inputs(nil)`, derives through `r.d.scoped(in)`, and sets `inputs: graphcache.UniqueInputKeys(in.Keys())`; `Reader.chain`'s derive passes `d.chainLinks` a callback that calls `r.eventResult` and adds its `inputs` to `d.in` (D-5); `check` builds one scope, derives through the scoped deriver (`chainLinks(id, sd.eventLinks)` for a chain), and compares the whole result (D-7) |
| `core/database/graphcache` | `clearNodes`, `DropNodesForTest` (D-8). Doc comment: "DropNodesForTest empties the node cache (nodes, holders, kind indexes, stored rows) and keeps every cache entry, the vocabulary and the labels: the state a graph that dropped nodes alone would reach. Tests only." |

Errors: none new.

### FFI

None — no wire change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Base figures**
Files: none.
Do: on the new branch before any edit, run `scripts/test.sh go ./core/database/promotealign -run '^$' -bench 'BenchmarkCacheSizes' -benchtime 1x -timeout 60m`. Keep `kinship-B` and `canonlinks.kinship-keys` at both sizes for the PR body.
Check: the output prints both metrics at `persons=4000` and `persons=16000`.

**STEP-2 — The test hook**
Files: `core/database/graphcache/graph.go`.
Do: D-8.
Check: `scripts/test.sh go ./core/database/graphcache` passes.

**STEP-3 — The failing tests**
Files: `core/database/canonlinks/reader_test.go`.
Do: write T-1 and T-2 (§8).
Check: `scripts/test.sh go ./core/database/canonlinks -run 'TestKinshipDropsThroughInputs|TestComposedAnswersReusePivots'` fails on T-1 (results still held) and on T-2 (M1, B1 dropped).

**STEP-4 — Results record their inputs**
Files: `core/database/canonlinks/reader.go`.
Do: Go core table; D-1 to D-7. Update the `pivots` comment: a commit drops a result through the keys it read.
Check: `scripts/test.sh go ./core/database/canonlinks` and `scripts/test.sh go --verify ./core/database/canonlinks` pass.

**STEP-5 — The input tests**
Files: `core/database/canonlinks/reader_test.go`.
Do: T-3, T-4; rewrite the "neighbor drop" comment of "an event deleted alone" to say the event's own key drops it and the chains that read it.
Check: `scripts/test.sh go ./core/database/canonlinks -run 'TestPivotInputs|TestVerifyCatchesAStaleResult'` passes.

**STEP-6 — Readers of kinship**
Files: none.
Do: run the packages that read `canonlinks`.
Check: `scripts/test.sh go ./core/database/persondetail ./core/database/promotealign ./core/database/evidencelayer ./core/database/conclusionsummaries ./core/catalogsession` and the same with `--verify` pass.

**STEP-7 — Measure**
Files: none.
Do: run STEP-1's command again.
Check: `kinship-B` at 16,000 persons is within D-9; key counts equal STEP-1's.

**STEP-8 — Docs and version**
Files: `docs/catalog-caches.md`, `.agents/skills/add-match-rule/SKILL.md`, `VERSION`, `core/version.go`, `MARKETING_VERSION` (`macos/Provenencia.xcodeproj/project.pbxproj`), `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md`, this plan.
Do: the caches row's update column reads "`DerivedFrom` the vocabulary and `Inputs` (its own values; each bridge end it reads links at with each link's association; each event node it reads; a chain also every key of each event result it reads: a write of the pivot or a link it read, a new link at it, or a merge of a neighbour)"; its cost column gives STEP-7's `kinship-B` at both sizes, with the key counts. `add-match-rule` step 5: replace "how far the pivot entry's Apply drops (the roots and their neighbours: one hop)" with "what the pivot's derivation records (each read goes through the scoped deriver, so a new read records its keys)", and "that Apply only" with "and what the deriver records". Bump the patch version. The DoD's docs lines.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed, ending in a period ("Drop kinship results through the keys they read.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/canonlinks/reader_test.go` `TestKinshipDropsThroughInputs` *(new)* | Table over "removed", "added", "retyped": world with G filed parent of P (`w.parent`), B1 birth with P father and C subject, D a person; `For(C)`; assert the held pivots are exactly B1 and P; `w.g.DropNodesForTest()`; the case's write and commit (`Remove`+`Commit` of C's join; a `join` of D as subject + `Commit`; `Retype(B1, event_type, "residence")` + `Commit(B1)`) → B1 and P not held; `For(G)` shapes equal a fresh world built with the end state | AC-1.1, AC-1.2, AC-1.3, D-3, D-5 |
| T-2 | Go | `reader_test.go` `TestComposedAnswersReusePivots` "commit ann" (rewritten) | `w.k.Label(ann, "Ann Smith")`, `Commit(ann)` → dropped is exactly {Ann}; M1 and B1 held; a second `readAll` derives exactly {Ann} | AC-2.1, D-2 |
| T-3 | Go | `reader_test.go` `TestPivotInputs` *(new)* | AC-3.1's world; `For(C)` → B's `inputs` equal `UniqueInputKeys` of: `NodeKey(B)`, `{B, participation, event}`, `{B, location, event}`, `{B, organization_participation, event}`, `NodeKey` of the four joins. F's chain `inputs` equal: `NodeKey(F)`, `{F, relationship, person}`, `{F, relationship, related_to}`, `{F, participation, person}`, `NodeKey` of the QF relationship, and all of B's keys | AC-3.1, D-3, D-4, D-5 |
| T-4 | Go | `reader_test.go` `TestVerifyCatchesAStaleResult` (a case added) | M1's held result set again with its links and `inputs: nil` → `Verify` returns an error | AC-3.2, D-7 |

T-3's endpoint names are the `vocabkey` constants (`PropertyEvent`, `PropertyPerson`, `PropertyRelatedTo`). Must stay green: everything `scripts/gate.sh` runs; most at risk: `TestComposedAnswersReusePivots` "commit cal", `TestForFollowsCommits`, `TestSiblingsFollowCommits`, `promotealign`'s `TestLargeSourcePerf` and `TestSameGraphPerf`, `catalogsession` `TestCacheDocListsEveryEntry`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `deps(` and "Apply drops" `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` with no hit naming kinship; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory (no UI)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] STEP-1 and STEP-7 figures in the PR body; caches row states STEP-7's
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain doc updated: docs/catalog-caches.md row; add-match-rule step 5
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a person who has a parent filed and is the father in a birth. On the child's Person page, the Family section shows the parent and the grandparent.
2. Remove the child from that birth. The Family section loses the parent and grandparent, as before this PR.
3. Edit the father's name. The child's Family section still shows him as parent.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A read that records too little leaves a stale result | T-1 empties the nodes so only the index can drop; verify mode compares every held result after each commit |
| The heap grows past the budget | STEP-7 against D-9 |

**Stop and report if:**

- `kinship-B` at 16,000 persons in STEP-7 is over 3× STEP-1's figure: report both figures and the key counts.
- T-1's setup holds a pivot besides B1 and P after `For(C)`: verify would meet an uncached held result; report which.
- Verify mode fails a commit in any package with "is not cached" from `canonlinks` `check`.
- `TestListsRecordNoInputs` (`conclusionsummaries`) fails: a list read derived a kinship pivot and created a recording scope.
- A key count in STEP-7 differs from STEP-1's: a result was stored or dropped differently.

## 12. Open questions

None.

## 13. PR

**Title:** S20-35 — Kinship results drop through their inputs
**Body:** objective in one sentence; what shipped against each US; AC evidence; STEP-1 and STEP-7 figures; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-35-kinship-inputs.md`.
