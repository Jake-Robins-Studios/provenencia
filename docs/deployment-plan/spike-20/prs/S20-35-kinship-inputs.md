# S20-35 — Kinship results drop through their inputs

**Status:** Landed in #1323 (2026-12-17)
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
**Context:** working rules (Batch 15): "`canonlinks.kinship` declares `Inputs`, and its `Apply` and `deps` go", "A chain result names the event results it reads", "What the reader returns does not change", "The docs say how kinship is dropped"; slice Check: Goal bar 27; [`catalog-caches.md`](../../../catalog-caches.md) `canonlinks.kinship` and `conclusionsummaries.places` rows
**Landed:** 2026-12-17. After review round 1: a keyed entry's `Inputs` are its own keys only (`Verify` fails others) and the general input index is gone; built-from names are held once; `kinship-B` measures 8.6 / 35.4 MB at 4,000 / 16,000 persons (1.13x of STEP-1's 31.2 MB at 16,000, limit 1.5x), key counts equal. Differs from the plan: the "remove link" place-entry test now expects the city's entry dropped too (both ends of a removed link move); tests that expected association ids in recorded inputs (`TestIndexReads`, `TestPageInputs`, persondetail and place input tests) expect the link list key; `TestComposedAnswersReusePivots` commits its setup before reading.
**Planned:** 2026-12-16 against `main` @ `5f5e797`; refreshed 2026-12-17 against `main` @ `dcd3f9cb7` and branch `s20-35-kinship-inputs` @ `9462a9e50`
**Review:** [`S20-35-kinship-inputs.review.md`](S20-35-kinship-inputs.review.md) — Fits with changes / Ready with changes; 2 rounds, then a 2-round refresh (2026-12-17)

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

The kinship cache (`canonlinks.kinship`) holds one result per pivot: what an event implies, or what a person implies as the parent between in a chain. Today a commit drops a result only when the nodes linking it to the change are in memory, because its `Apply` walks the cached neighbours of the commit's roots. After this PR a result depends on three things: its own node, its own link lists, and, for a chain, the event results it names. The first two are worked out from the result's id and kind, so nothing per result is stored for them. A commit drops a result through the graph cache, whatever nodes are loaded, and the graph cache then drops every result built from a dropped one.

For a link list's key to stand for its links, every link change moves its ends' list keys. Additions and edits already do, for both ends, loaded or not. This PR makes a removed or re-pointed link move its old ends' keys too, from the ends the search index recorded for it. Every reader that follows links then records the list key only, not each link's association.

**Why now.** Batch 15 (user, 2026-12-16): "every cache updates exactly" holds for kinship only because the graph never drops one node alone. A result's dependency record is the size of its outline, not its contents (user, 2026-12-17): recording each link held kinship at 3.48× its heap.

**What stays.** `For`, `Links` and `Relationships` return the same links for the same catalog. The Person page's Family section reads as it does. `core/kinship` does not change.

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

**US-3.** As a contributor, a keyed entry declares which of its own keys a value was built from, and loses the value when one of them leaves.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A keyed entry holds A, and B built from A | A dropped by a moved input, by `Drop`, or by eviction past the Cap → B is gone too; C built from B goes as well |
| AC-3.2 | B is stored naming A, which is not held | B is not stored; `Get` still returns it |
| AC-3.3 | A held value is replaced through `Set` or `Update` | Values built from it leave |
| AC-3.4 | A birth B with father F, mother M, subject C and a witness W; F filed as the child of Q; `For(C)` read | B's and F's results declare the keys and hold the names in T-4 |
| AC-3.6 | Ann is filed as the parent of event handle B1, so B1's chain result is stored first; Bea stands in B1; Cal is filed as Bea's child; `For(Cal)` read | Bea's chain is returned and not stored; `For(Cal)` equals a fresh world's; `Verify` passes |
| AC-3.5 | A held chain stored again with its fresh links and no event names | `Verify` returns an error |


**US-4.** As a contributor, an entry that reads a link list hears every change to that list: a link added, edited, removed or re-pointed, whatever nodes are loaded.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A test entry with `Inputs` holds a value for X recording `{P, participation}`; P joins event E; the node cache is emptied, the entry kept; the join is removed and committed | The value is no longer held |
| AC-4.2 | The same setup; the join's person end is re-pointed from P to D and committed | The value is no longer held |
| AC-4.3 | `RecomputeReported` for: the join removed; re-pointed; a label written on D | Ends `{P, participation, person}` and `{E, participation, event}`; those plus `{D, participation, person}`; none |
| AC-4.4 | A keyed entry declares own keys only (`NodeKey(id)`, `{id, bridge}`); a commit moves one | The value leaves; the input index holds no entry for it |

**US-5.** As the maintainer, the kinship cache's bookkeeping stays smaller than what it protects.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | `BenchmarkCacheSizes` at 16,000 persons | `kinship-B` at most 1.5× the base figure (D-11); key counts equal the base |

## 3. Scope

| In | Covered by |
| --- | --- |
| `KeyedEntry.BuiltFrom`, `Keyed.Held`, `DropNodesForTest` (D-1 to D-4) | Done on the branch; AC-3.1, AC-3.2, AC-3.3 |
| The entry declares `Inputs` and `BuiltFrom`; `Apply` and `deps` go; a chain names the event results it reads (D-8, D-9) | Done on the branch; STEP-4 changes what `Inputs` returns |
| A commit moves the old and new ends of every link it changes (D-13, D-16) | STEP-1, AC-4.1, AC-4.2, AC-4.3 |
| The keyed index does not index a value's own keys (D-15) | STEP-3, AC-4.4 |
| Kinship's inputs worked out from id and kind (D-7, D-10) | STEP-4, AC-1.1, AC-1.2, AC-1.3, AC-3.4, AC-3.5 |
| Every follow records the list key only (D-14) | STEP-5 |
| The heap, measured at Scale, in the caches document | STEP-7, AC-5.1 |
| The caches document, `catalog-queries.mdc` and `add-match-rule` step 5 describe the own keys, link ends and the cascade | STEP-8 |

| Out | Home |
| --- | --- |
| What the patterns imply (`core/kinship`) | not planned |
| `Relationships` recording its pivots' inputs on the page instead of `neighborsOf`'s handles | not planned; proposed as a map row at the plan's report |
| A one-off rewrite of stored `catalog_search_inputs` rows that still name associations | not planned: a stale row only drops a summary row early, and the next write of its dependent rewrites it |
| The matching model's pivot entry | not planned: it does not name the drop |
| The value-slot refactor that also touches `graphcache` | S20-36 |

## 4. Current state

The branch `s20-35-kinship-inputs` exists, unpushed, at `9462a9e50` on `main` @ `dcd3f9cb7`: D-1 to D-6 and D-8, D-9 are built, with each result recording every association it followed. Rows describe the branch.

| Area | Where | Today |
| --- | --- | --- |
| Kinship recording | `core/database/canonlinks/reader.go` `recording` (`keys`, `events`, `complete`), `pivotResult.inputs`, `(*deriver).pivotNode`, `(*deriver).follow`, `relationshipEdges` (a record-only loop over `hops.RelatedFromPerson`, `hops.RelatedToPerson`), `init` (`Inputs` returns `r.inputs`), `check` (compares inputs) | Each result stores the keys it read. All replaced (STEP-4) |
| Hops | `core/hops/hops.go` `RelatedFromPerson`, `RelatedToPerson` | Added on the branch; their one caller is the record-only loop |
| Commit | `core/database/graphcache/commit.go` `OnCommit`, `detachAssociation` | `moved`: `NodeKey` of each written handle; `{end, bridge}` for each end of a live committed association (cached holders and ends read from the catalog, loaded or not); `{neighbour, bridge}` per neighbour of a merged handle. A removed association moves only its own `NodeKey`; a re-pointed one's old end moves only when loaded |
| Link ends on write | `core/database/searchindex/inputs.go` `ReprojectChanged`, `oldEnds`; `core/database/graphcache/inputs.go` `AssociationInputs` | Already gathers, inside the write, the old ends of every gone or moved association (`catalog_search_inputs`, read before `reprojectOn`) and the fresh ends of every live moved one, as `InputKey`s; returns their IDs only |
| Write path | `core/database/autoreconciler/autoreconciler.go` `RecomputeReported`; `core/writes/run.go` | `set.SummaryDeps = deps` |
| Types | `core/database/graphcache/inputs.go` `InputKey`, `Key`, `Equal`; `core/database/effects/registry.go` `Set` | `effects` imports no graph package; `Set` has no field for keys |
| Callers of `RecomputeReported` / `ReprojectChanged` | `graphcachetest.go` `Bulk`, `observe`, `Commit` (each appends to `k.pending`); `core/database/autoreconciler/autoreconciler_test.go`; `core/database/conclusionsummaries/conclusionsummaries_test.go`; `core/database/promotealign/bench_test.go`; `core/database/conclusiondetails/placerecords_test.go`; `core/database/searchindex/inputs_test.go` | Take two returns |
| Keyed index | `core/database/graphcache/cache.go` `KeyedEntry.Inputs` (its comment explains association keys by "a removed association moves only its own {assoc}"), `keyedValues.index`, `unindex`, `dropMoved` | Every declared input is indexed in `byInput` |
| Follows | `graphcache` `FollowKeys` (list key plus `NodeKey` per association); callers `InputScope.Follow` (`inputs.go`), `Graph.Follow`'s test recorder (`follow.go`), `PageInputs.Follow`'s comment (`pageinputs.go`), `conclusionsummaries` `placeInputs` | One rule per caller: each association recorded |
| Docs | `docs/catalog-caches.md` line 5, the `canonlinks.kinship` row and the three `conclusionsummaries.place*` rows' update cells; `.cursor/rules/catalog-queries.mdc` (derived-cache line); `.agents/skills/add-match-rule/SKILL.md` step 5 | Describe the one-hop `Apply` and association keys |
| Tests | `TestPivotInputs`, `TestVerifyCatchesAStaleResult` (no-inputs case) | Rewritten (T-4, T-5) |
| Tests | `TestKinshipDropsThroughInputs`, `TestComposedAnswersReusePivots`, `TestFor`, `TestForMatchesDerive`, `TestSiblingsFollowCommits`, `TestPivotKindMismatch`; `graphcache` `TestKeyedBuiltFrom`, `TestKeyedInputs`, `TestAssociationInputs` | Pass; stay green |

**Base figures** (`Jakes-M1-Macbook-Pro.local`): `kinship-B` 7,641,240 / 31,233,848 bytes at 4,000 / 16,000 persons; `canonlinks.kinship-keys` 9,907 / 39,420. The branch measured 25,994,280 / 108,564,800.

**Precedent.** `searchindex.ReprojectChanged` already gathers both ends of a changed link; this PR hands them to the graph cache.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `KeyedEntry.BuiltFrom`: keys of the same entry a value was composed from; a key leaving or replaced drops every key built from it, transitively (built) | The user's call (2026-12-16) | Copying event keys into chains |
| D-2 | `store` evicts first, then refuses a value naming a key not held (built) | A value never outlives a piece | Storing, checking later |
| D-3 | `Graph.DropNodesForTest` over `clearNodes` (built) | One list of the node cache | — |
| D-4 | `Keyed.Held`: no use counted (built) | `check` must not reorder the LRU | `Peek` |
| D-5 | `hops.RelatedFromPerson` stays, for `pivotInputs`' relationship key; `RelatedToPerson` is deleted | Its one caller goes (STEP-4) | Both kept |
| D-6 | A chain derives through a scoped deriver holding a `*recording` of `events` and `complete` only (built, narrowed) | No `InputScope`, so no test recorder hears kinship | — |
| D-7 | `pivotInputs(id []byte, kind pivotKind) []graphcache.InputKey` *(new)*: an event `NodeKey(id)`, `BridgeKey(id, ParticipantsOfEvent)`; a chain `NodeKey(id)`, `BridgeKey(id, RelatedFromPerson)`, `BridgeKey(id, EventsOfParticipant)`. `Inputs` returns `pivotInputs(id, r.kind)`; `pivotResult.inputs` goes | Every key a pivot reads carries its own id (user, 2026-12-17) | Stored per result: 3.48× heap |
| D-8 | A chain names each event result it reads; one read from a result not held as an event result is returned and not stored (built) | — | — |
| D-9 | `Reader.pivot` stores only a complete recording (built) | — | — |
| D-10 | `check` compares kind, rules, links and events; each event a chain reads must be held (`Held`) | Inputs are not stored, so not compared | — |
| D-11 | Budget: `kinship-B` at 16,000 persons at most 1.5× the base, same machine; on another machine, measure the base first on `main` | Only `events` and `builtOn` remain (Scale) | 3× |
| D-12 | Tests are table-driven: `graphcache` cases in its package, kinship cases in `package canonlinks` | They read unexported fields | — |
| D-13 | `InputKey` with `Key` and `Equal` moves to `effects` (`NodeKey` stays in `graphcache`); `graphcache` keeps `type InputKey = effects.InputKey`. `Set.LinkEnds []InputKey` *(new)*: the old and new ends of every association the write changed | One type for a moved key | `effects.LinkEnd` plus two conversions |
| D-14 | `graphcache.BridgeKey(id []byte, hop hops.Hop) InputKey` *(new)* replaces `FollowKeys` for every caller | One rule for what a link list's read depends on (user, 2026-12-17) | Kinship-only |
| D-15 | An input whose ID equals its held key is an own key: `index` skips it; `dropMoved` probes `kv.items[string(m.ID)]` for each moved key and drops it when `inputsOf` lists m's `inputIndexKey` | A value's own keys need no index (user, 2026-12-17) | Indexing every key |
| D-16 | `ReprojectChanged(q, written, moved) (deps [][]byte, ends []graphcache.InputKey, err error)` returns its `old` and `fresh` keys unsorted-deduped by `UniqueInputKeys`; `RecomputeReported(q, entityIDs, relabeled) (deps [][]byte, ends []effects.InputKey, err error)` passes them; `Run` sets `set.LinkEnds`; `OnCommit` appends them to `moved` in its main path (a write with ends has handles). `deps` is unchanged: dependents plus end IDs | The write reads the recorded old ends before rewriting them; `graphcache` reading `catalog_search_inputs` crosses a layer | Ends from cached holders |

**Rules this plan bends.** Batch 15's "Each pivot result carries the keys its derivation read, collected into a slice" and "`check` and `Verify` keep comparing a stored result with a fresh derivation, inputs included" — the user's answer (2026-12-17): own keys from id and kind; both rules are updated in the map.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `BuiltFrom`, `Held`, `DropNodesForTest`, `clearNodes`, `BuiltFromIndexSizeForTest`, `RelatedFromPerson`, `recording` | (built) | — | — |
| `Set.LinkEnds` *(new)* | field | `Set.SummaryDeps` | IDs only, mixed with summary rows; the cache needs the bridge |
| `graphcache.BridgeKey` *(new)* | func | `FollowKeys`' first key | Replaces it |
| `pivotInputs` *(new)* | func | `placeInputs` | Same shape, own hops; both are functions of id |
| `Canon.Repoint(assoc []byte, endpointProp string, to []byte)` *(new)* | test helper | `Canon.Retype` | Deletes the endpoint observation and calls `observe(assoc, endpointProp, "value_subject_id", to)`, as `Retype` does for a term |
| `TestCommitMovesLinkEnds`, `TestRecomputeReportedLinkEnds` *(new)* | test | `TestKeyedInputs` | §8 |

**Builds on.** `ReprojectChanged`'s ends; the keyed input index; `UniqueInputKeys`.
**Deletes.** `FollowKeys`; the `inputs` fields of `placeEntry`, `placePage`, `placeSuccession`; `pivotResult.inputs`; `recording.keys`; `(*deriver).pivotNode` and `(*deriver).follow` (their callers read `d.src.node` and `n.Follow` again); `relationshipEdges`' record-only loop; `hops.RelatedToPerson`; the `check` inputs comparison; on the branch already: `init`'s `Apply`, `deps`.
**Next adds.** An entry that reads only its own node and lists declares own keys and pays nothing per value.

### Reach

None — the same reads run; the write passes keys it already builds.

### Scale

At 16,000 persons the entry holds about 24,800 event and 14,600 chain results. Inputs cost nothing per value. What remains is each chain's `events` (about 2 names) and `builtOn` (one map per named event): about 29,000 names. A commit probes `items` once per moved key. A write adds two `LinkEnds` per changed association.

### Edges

- **Assumptions.** `inputIndexKey` matches `(ID, Bridge)`, so `BridgeKey`'s endpoint does not matter to the cache; `dependentsOf` in `searchindex` matches the endpoint too, and `BridgeKey`'s endpoint (`hop.From()`) equals `AssociationInputs`' (`e.PropertyKey`) for the same end. Every association is a dependent in `catalog_search_inputs` (`writeInputs`); `oldEnds` runs before `reprojectOn`. Kinship reads no neighbour's own values: it reads its own links and named event results.
- **Neighbors.** An association's value edit moves both ends' list keys (`detachAssociation`). A place or organization linked to a birth no longer drops it. A page that followed a link reloads through the link's ends in `SummaryHandles`, not the association's id.
- **Removed inputs.** A removed association moves its old ends (`LinkEnds`); a re-pointed one old and new. A deleted event drops its result by `NodeKey` and its chains by the cascade. A merged person moves `{neighbour, bridge}` as today.
- **Other writers.** An association write whose recompute moves no displayed row reports no ends; it moved no association key for summary rows before either, and `detachAssociation` still moves its ends for the graph cache.
- **Real data.** Stored summary inputs written before this PR still name associations: harmless (Out).
- **Untrusted size.** `LinkEnds` grows with the associations a write changes, as `SummaryDeps` does.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | D-13 |
| `core/database/searchindex` | D-16 |
| `core/database/autoreconciler` | D-16 |
| `core/writes` | `run.go` sets `set.LinkEnds` |
| `core/database/graphcache` | `OnCommit` appends `set.LinkEnds`; D-13 alias; D-14; D-15; `KeyedEntry.Inputs`' comment: a moved input includes `Set.LinkEnds`, and a value's own keys are matched without the index |
| `core/database/graphcache/graphcachetest` | `Bulk`, `observe`, `Commit` collect ends into `k.pendingEnds` *(new)*, reset with `pending`; `Commit` passes `LinkEnds`; `Repoint` |
| `core/database/canonlinks` | D-5, D-6, D-7, D-10 |
| `core/database/conclusionsummaries` | `placeInputs(id []byte, hopList []hops.Hop)` returns `NodeKey(id)` and `BridgeKey(id, h)` per hop; `registerPlaceKeyed` takes the entry's hop list and declares `Inputs: func(id []byte, _ T) []graphcache.InputKey { return placeInputs(id, hopList) }`; the `inputs` fields of `placeEntry`, `placePage` and `placeSuccession` and their comments go; `placechains.go` (`reach` callers, `AddKeys` at the page) calls `placeInputs` with `entryHops`, `pageHops`, `succHops`; `pageHops` and `succHops`, locals today, become package vars beside `entryHops` |
| `core/hops` | delete `RelatedToPerson` |

### FFI

None — no wire change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

Work on the existing branch.

**STEP-1 — Link ends reach the commit**
Files: `core/database/effects/registry.go`, `core/database/graphcache/inputs.go`, `core/database/graphcache/cache.go` (the `Inputs` comment), `core/database/graphcache/commit.go`, `core/database/searchindex/inputs.go`, `core/database/autoreconciler/autoreconciler.go`, `core/writes/run.go`, `core/database/graphcache/graphcachetest/graphcachetest.go`, the test callers in Current state, `core/database/graphcache/inputs_test.go`, `core/database/autoreconciler/autoreconciler_test.go`.
Do: `Repoint` first, then T-6 against the branch; then D-13, D-16 and T-8.
Check: T-6's "removed" and "re-pointed" fail before D-16 (value still held) and pass after; `scripts/test.sh go ./core/database/graphcache ./core/database/searchindex ./core/database/autoreconciler ./core/writes` passes.

**STEP-2 — The write path's readers**
Do: no code of its own.
Check: `scripts/test.sh go ./core/...` and `scripts/test.sh go --verify ./core/database/...` pass.

**STEP-3 — Own keys skip the index**
Files: `core/database/graphcache/cache.go`, `core/database/graphcache/cache_test.go`.
Do: D-15; T-9.
Check: `scripts/test.sh go ./core/database/graphcache ./core/database/conclusionsummaries` passes, with `--verify` too.

**STEP-4 — Kinship declares its keys**
Files: `core/database/graphcache/inputs.go`, `core/database/canonlinks/reader.go`, `core/database/canonlinks/reader_test.go`, `core/hops/hops.go` (with the comment that names `RelatedToPerson`).
Do: D-14's `BridgeKey` (in `core/database/graphcache/inputs.go`, beside `NodeKey`); D-5, D-6, D-7, D-10; T-4, T-5.
Check: `scripts/test.sh go ./core/database/canonlinks` and the same with `--verify` pass; T-2 passes unchanged.

**STEP-5 — One rule for every follow**
Files: `core/database/graphcache/inputs.go`, `follow.go`, `pageinputs.go`, `core/database/conclusionsummaries/placeentries.go`, `placechains.go`, `core/database/conclusionsummaries/export_test.go`, and the tests that record follows: `core/database/graphcache/inputs_test.go`, `core/database/persondetail/timeline_test.go`, `core/database/observations/observations_test.go` and the `conclusionsummaries` place tests (`rg -ln "SetInputRecorderForTest|placeInputs|\.inputs\b" core --glob '*_test.go'`). An expected association key becomes the follow's `BridgeKey`.
Do: D-14 for every caller; the `conclusionsummaries` row of Go core; `FollowKeys` deleted; the `InputScope.Follow` and `PageInputs.Follow` comments say "records the hop's bridge end at id".
Check: `rg -n "FollowKeys" core` prints nothing; `scripts/test.sh go ./core/...` passes.

**STEP-6 — Readers, verify mode**
Do: no code of its own.
Check: `scripts/test.sh go --verify ./core/...` passes.

**STEP-7 — Measure**
Do: in the background, `scripts/test.sh go ./core/database/promotealign -run '^$' -bench 'BenchmarkCacheSizes' -benchtime 1x -timeout 60m`. If `hostname` is not `Jakes-M1-Macbook-Pro.local`, run it on `main` first for the base.
Check: AC-5.1.

**STEP-8 — Docs and version**
Files: `docs/catalog-caches.md`, `.cursor/rules/catalog-queries.mdc`, `.agents/skills/add-match-rule/SKILL.md`, `VERSION`, `core/version.go`, `MARKETING_VERSION` (`macos/Provenencia.xcodeproj/project.pbxproj`), `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md`, this plan.
Do: in `catalog-caches.md` line 5, after "a moved key among its declared `Inputs` (the `InputKey`s summary rows use)," insert "where a commit moves the old and new ends of every link it changes (`Set.LinkEnds`) and a value's own keys are matched without the index, a key of the same entry it was built from leaving or changing (`BuiltFrom`),". The kinship row's update cell: "`DerivedFrom` the vocabulary, `Inputs` from the result's id and kind (its own values and link lists: an event's participations, a person's relationships and participations) and `BuiltFrom` (a chain leaves with any event result it names)"; its cost cell becomes STEP-7's figures and machine. In the three `conclusionsummaries.place*` rows, "its part_of links' associations and its `place_relationship` ends" and "the associations and `place_relationship` ends of the links it followed" become "its `place_relationship` link lists, from its id". In `catalog-queries.mdc` line 16, "with `graphcache.NodeKey` and `FollowKeys`" becomes "with `graphcache.NodeKey` and `BridgeKey`". In its derived-cache line, "(each counts as a use; a Check reads none of them)" becomes "(each counts as a use; a Check reads other held values through `Keyed.Held`, which counts none)", and "its Apply or its `Inputs`, `DerivedFrom`" becomes "its Apply or its `Inputs`, `BuiltFrom` when a value is composed from other keys of the entry, `DerivedFrom`". `add-match-rule` step 5: "how far the pivot entry's Apply drops (the roots and their neighbours: one hop)" becomes "what `pivotInputs` declares for each kind, and for a chain the event results it names", and "and that Apply only" becomes "and `pivotInputs`". Version 0.95.0 → 0.95.1. The DoD's docs lines.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per step that changes code (STEP-1, STEP-3, STEP-4, STEP-5, STEP-8); a fix STEP-2 or STEP-6 needs is its own commit. Each subject is one full imperative sentence ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/graphcache/cache_test.go` `TestKeyedBuiltFrom` (built) | As built | AC-3.1, AC-3.2, AC-3.3 |
| T-2 | Go | `core/database/canonlinks/reader_test.go` `TestKinshipDropsThroughInputs` (built) | "removed", "added", "retyped" after `DropNodesForTest`; unchanged | AC-1.1, AC-1.2, AC-1.3, D-7, D-13 |
| T-3 | Go | `reader_test.go` `TestComposedAnswersReusePivots` "commit ann" (built) | Dropped is exactly {Ann} | AC-2.1 |
| T-4 | Go | `reader_test.go` `TestPivotInputs` (rewritten) | A table over `pivotInputs`: an event id → `NodeKey`, `BridgeKey(id, ParticipantsOfEvent)`; a chain id → `NodeKey`, `BridgeKey(id, RelatedFromPerson)`, `BridgeKey(id, EventsOfParticipant)`. AC-3.4's world, `For(C)`: F's `events` equal [B], B's empty. Case "other kind" as built | AC-3.4, AC-3.6, D-7 |
| T-5 | Go | `reader_test.go` `TestVerifyCatchesAStaleResult` (table) | The built case; F's held chain set again with `events: nil` → `Verify` returns an error | AC-3.5, D-10 |
| T-6 | Go | `core/database/graphcache/inputs_test.go` `TestCommitMovesLinkEnds` *(new)* | A test entry (`SnapshotRegistryForTest`) whose `Inputs` returns `{P, participation}` for key X; `NewCanon`; P joins E, committed; value set for X; `DropNodesForTest`. "removed" (`Remove(join)`, `Commit(join)`), "re-pointed" (`Repoint(join, "person", D)`, `Commit(join)`), "edited" (`Retype` of the join's role) → not held; "unrelated" (label on D, `Commit(D)`) → held | AC-4.1, AC-4.2, D-16 |
| T-7 | Go | `core/database/promotealign/bench_test.go` `BenchmarkCacheSizes` (existing) | STEP-7 at 16,000 persons → `kinship-B` ≤ 46,850,772 bytes on the base machine; `canonlinks.kinship-keys` 39,420 | AC-5.1, D-11 |
| T-8 | Go | `core/database/autoreconciler/autoreconciler_test.go` `TestRecomputeReportedLinkEnds` *(new)* | AC-4.3's three cases, ends compared after `UniqueInputKeys` | AC-4.3, D-16 |
| T-9 | Go | `cache_test.go` `TestKeyedInputs`, new case "own keys" | An entry whose `Inputs` returns `NodeKey(id)` and `{id, b}`: `InputIndexSizeForTest` 0; a commit moving `{id, b}` drops it; one moving `{other, b}` keeps it | AC-4.4, D-15 |

Must stay green: everything `scripts/gate.sh` runs; most at risk: `searchindex` `ReprojectChanged` tests, `persondetail` page-input tests, `conclusionsummaries` place tests, `TestForMatchesDerive`, `promotealign` `TestLargeSourcePerf`, `catalogsession` `TestCacheDocListsEveryEntry`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or measurement for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `FollowKeys`, `deps(`, "each returned association" and "a Check reads none of them" `rg`'d across `core/`, `.agents/`, `.cursor/rules/`, `docs/*.md` with no hit; "moves only its own" across `core/` with no hit; "Apply drops" with no hit in the kinship row or `add-match-rule`; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (Batch 15, done in planning)
- [ ] UI matches the brief inventory (no UI)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] Base and STEP-7 figures, with the machine, in the PR body; the caches row states STEP-7's
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain doc updated: docs/catalog-caches.md (line 5, the kinship and place rows); .cursor/rules/catalog-queries.mdc; add-match-rule step 5
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a person who has a parent filed and is the father in a birth. On the child's Person page, the Family section shows the parent and the grandparent.
2. Remove the child from that birth. The Family section loses the parent and grandparent, as before this PR.
3. Edit the father's name. The child's Family section still shows him as parent.
4. Change a relationship's term (parent to spouse) on the father. The child's Family section updates.
5. On a Place page, remove its part-of link. The page and its parent's page update.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A link change moves no list key and a result goes stale | T-2 and T-6 empty the nodes so only the inputs can drop; verify mode compares every held result after each commit |
| A page or summary row relied on an association's id | STEP-5 runs every package; verify mode checks summary rows |

**Stop and report if:**

- `kinship-B` at 16,000 persons in STEP-7 is over 1.5× the base: report it with the key counts.
- A key count in STEP-7 differs from the base.
- Verify mode fails a commit in `canonlinks` `check` or a summary row after STEP-4 or STEP-5.
- `BridgeKey`'s endpoint and `AssociationInputs`' differ for one end of one association type.
- A test fails after STEP-5 because a page did not reload on an association write: the reply's `SummaryHandles` lacked the link's ends.

## 12. Open questions

None.

## 13. PR

**Title:** S20-35 — Kinship results drop through their inputs
**Body:** objective in one sentence; what shipped against each US; AC evidence; base and STEP-7 figures; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-35-kinship-inputs.md`.
