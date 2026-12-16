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
**Context:** working rules (Batch 15): "`canonlinks.kinship` declares `Inputs`, and its `Apply` and `deps` go", "A chain result names the event results it reads", "What the reader returns does not change", "The docs say how kinship is dropped"; slice Check: Goal bar 27; [`catalog-caches.md`](../../../catalog-caches.md) `canonlinks.kinship` and `conclusionsummaries.places` rows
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

The kinship cache (`canonlinks.kinship`) holds one result per pivot: what an event implies, or what a person implies as the parent between in a chain. Today a commit drops a result only when the nodes linking it to the change are in memory, because its `Apply` walks the cached neighbours of the commit's roots. After this PR each result records the keys it read, a chain result names the event results it was built from, and a commit drops a result through the graph cache's input index, whatever nodes are loaded; the graph cache then drops every result built from a dropped one.

**Why now.** Batch 15 (user, 2026-12-16): the rule "every cache updates exactly" holds for kinship only because the graph never drops one node alone. The user chose the cascade over copying event keys into chains (2026-12-16): each result stays a small piece that names what it was composed from, so cost grows with the pieces, not with an event's size, and the next entry built from another entry reuses the mechanism.

**What stays.** `For`, `Links` and `Relationships` return the same links for the same catalog. The Person page's Family section reads as it does. `Relationships`' page inputs (`PageInputs`) do not change. `core/kinship` does not change.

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
| AC-3.3 | A held value is replaced through `Set` | Values built from it stay |
| AC-3.4 | A birth B with father F, mother M, subject C and a witness W; F filed as the child of Q; `For(C)` read | B's and F's results hold exactly the keys and names in T-4 |
| AC-3.5 | A stored result with the fresh links and no inputs | `Verify` returns an error |

## 3. Scope

| In | Covered by |
| --- | --- |
| `KeyedEntry.BuiltFrom` in `graphcache`: a value leaves when a key it names leaves (D-1, D-2) | STEP-2, AC-3.1, AC-3.2, AC-3.3 |
| A test hook that empties the node cache and keeps the entries (D-3) | STEP-2, AC-1.1 |
| Two relationship hops in `core/hops` (D-5) | STEP-3 |
| `pivotResult` records its inputs and the event results it names; the entry declares `Inputs` and `BuiltFrom`; `Apply` and `deps` go | STEP-5, AC-1.1, AC-2.1, AC-3.4 |
| `check` compares inputs and names too | STEP-5, AC-3.5 |
| The heap, measured at Scale, in the caches document | STEP-1, STEP-8 |
| The caches document and `add-match-rule` step 5 describe the inputs and the cascade | STEP-9 |

| Out | Home |
| --- | --- |
| What the patterns imply (`core/kinship`) | not planned |
| `Relationships` recording its pivots' inputs on the page instead of `neighborsOf`'s handles | `docs/ideas/kinship-page-inputs.md` *(new)*, written in STEP-9 |
| Keying the entry by kind and id, so a handle held as one kind never makes an unstored result | not planned: the copy in D-8 covers it |
| The matching model's pivot entry | not planned: it does not name the drop |
| The value-slot refactor that also touches `graphcache` | S20-36 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Registration | `core/database/canonlinks/reader.go` `init`, `pivots` | Registers `Apply` (drops roots, then `deps(g, roots)`), no `Inputs`; the `pivots` comment describes the one-hop drop |
| Neighbour drop | `reader.go` `deps` | Walks each root's cached neighbours through `neighborsOf(…, g.NoPageInputs())`. Deleted |
| Result | `reader.go` `pivotResult` | `kind`, `rules`, `links` |
| Derivation | `reader.go` `deriver`, `eventLinks` (over `filedEdges`: every bridge), `relationshipEdges`, `eventLinksAt` (every link with an event neighbour), `chainLinks` | Records nothing |
| Store path | `reader.go` `Reader.pivot`, `event`, `chain` | Returns links only; an id held under the other kind is derived and not stored |
| Verify | `reader.go` `check` | Rebuilds from `cachedNodes` (no load); compares `kind`, `rules`, `links` |
| Commit | `core/database/graphcache/commit.go` `OnCommit` | `moved`: `NodeKey` of each written handle; `{end, bridge}` per end of a committed association; `{neighbour, bridge}` per neighbour of a merged handle. A removed association moves only its own `NodeKey` |
| Keyed store | `core/database/graphcache/cache.go` `KeyedEntry`, `keyedValues` (fields `inputs`, `byInput`; method `index`), `store`, `remove`, `evict`, `Drop`, `dropMoved`, `Update`, `applyEntries` | The input index matches `(ID, Bridge)`; every leave goes through `remove`; nothing links one key to another |
| Scopes | `core/database/graphcache/inputs.go` `Graph.Inputs`, `InputScope.Add`, `Keys` (sorted, once each), `FollowKeys`; `core/database/graphcache/follow.go` `(*Node).Follow` | `Inputs(nil)` records every key; `Add` on a nil scope does nothing |
| Hops | `core/hops/hops.go` | `EventsOfParticipant`, `ParticipantsOfEvent`; no relationship hop |
| Graph reset | `core/database/graphcache/graph.go` `clear` | Empties `nodes`, `holders`, `kinds`, `kindOn`, `kindSet`, `displays`, the vocabulary, labels, graph-lifetime entries and `activity` together |
| Docs | `docs/catalog-caches.md` line 5 (the rule) and the `canonlinks.kinship` row; `.agents/skills/add-match-rule/SKILL.md` step 5 | Describe the one-hop `Apply` |
| Tests | `core/database/canonlinks/reader_test.go` `TestComposedAnswersReusePivots` "commit ann" | Asserts the old one-hop drop (Ann, M1, B1). Rewritten (T-3) |
| Tests | `reader_test.go` `TestForFollowsCommits` "an event deleted alone" | Its comment names "the neighbor drop" |
| Tests | `reader_test.go` `TestFor`, `TestForMatchesDerive`, `TestSiblingsFollowCommits`, `TestPivotKindMismatch`, `TestRelationshipsRecordInputs`, `TestRelationshipsQueryCount`, `TestVerifyCatchesAStaleResult`; `core/database/graphcache/cache_test.go` `TestKeyedInputs`, `TestKeyedEvictsLeastRecentlyUsed` | Pass unchanged |

**Precedent.** `core/database/conclusionsummaries/placeentries.go`: `registerPlaceKeyed` declares `Inputs` from a field on the value, and `placeInputs` records the place's own `NodeKey` plus `FollowKeys` of each hop it followed, so a create drops an empty result. Copy that. Do not copy its `GetMany` frontier fill.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `KeyedEntry.BuiltFrom func(id []byte, v T) [][]byte` (optional): keys of the same entry v was composed from. Whenever a key leaves through `remove` (a moved input, `Drop`, eviction), every held key built from it leaves too, transitively. A replacement through `Set` or `Update` keeps its dependents | The user's call (2026-12-16): pieces name what they compose; one rule in the registry | Copying event keys into chains: cost grows with event size (n² on one event) |
| D-2 | `store` evicts first, then refuses a value whose `BuiltFrom` names a key not held (its own key aside); `Get` returns the value unstored | A held value must never outlive a piece it was built from | Storing it and checking later |
| D-3 | `(*Graph).DropNodesForTest()`: `clear` splits into `clearNodes` (`nodes`, `holders`, `kinds`, `kindOn`, `kindSet`, `displays`) and the rest; the vocabulary, labels, `activity` and every entry stay | No public call drops nodes alone; one list of what the node cache is | A hook copying `clear`'s lines |
| D-4 | `(k Keyed[T]) Held(g, id) (T, bool)`: the held value, counting no use | `check` reads other held results and must not reorder the LRU, as `RegisterKeyed`'s check loop already does not | `Peek`: counts a use |
| D-5 | `hops.RelatedFromPerson = MustHop("relationship", "person", "related_to", nil)` and `hops.RelatedToPerson = RelatedFromPerson.Reverse()` | Recording goes through `FollowKeys`, which takes a hop (working rule Batch 15) | Bridge-end templates built in `canonlinks`: a second key builder |
| D-6 | Each pivot derives through a scoped copy of the deriver (`deriver.in`, a `g.Inputs(nil)` scope); the reader's own deriver has none and records nothing | One deriver; `Inputs(nil)` keeps the pivot's own values, as `placeInputs` does | `g.Inputs(id)`: its self rule drops them |
| D-7 | What a pivot records, each list through `FollowKeys(n.ID, hop, n.Follow(hop))`: an event pivot `NodeKey(id)` and `ParticipantsOfEvent`, and it derives over its participation edges only (`edgesOf(n, participation)`, `n.Links` order); a chain pivot `NodeKey(id)`, `RelatedFromPerson`, `RelatedToPerson` and `EventsOfParticipant`, and `eventLinksAt` walks `n.Follow(EventsOfParticipant)`. `NodeKey(id)` is recorded also when the node is missing | `kinship.Derive` reads only participation keys on an event's edges; a removed link moves only its association's key, which `FollowKeys` records | Recording every bridge of the node's type: location and organization edits would drop births |
| D-8 | A chain names each event result it reads that is held as an event result (`pivotResult.events`, sorted, once each). An event result that is not stored (its id held under the chain kind) has its inputs copied into the chain's | The entry has one slot per id, so an unstored result can only be copied | Keying by kind (Out) |
| D-9 | `Reader.pivot` returns the whole `pivotResult`; `eventResult(id)` returns it with whether it is held as an event result; `event(id)` keeps returning links for `loadSteps`, `siblingsOf`, `forLinks` | The chain needs the inputs or the name | — |
| D-10 | `check` keeps `cachedNodes` and compares the whole result. For a chain, an event held as an event result (`Held`) is named and its links used; another is derived in a throwaway scope and copied, as D-8 | Same rule as the reader; each event result is checked on its own | Loading in `check` |
| D-11 | Budget: `kinship-B` at 16,000 persons at most 3× STEP-1's figure on the same machine | The node cache is 218 MB at that size; more is the user's call | Gating on key count |
| D-12 | Tests are table-driven: `graphcache` cases in `cache_test.go`, kinship cases in `package canonlinks` | They read `pivots` and `pivotResult`, as `TestVerifyCatchesAStaleResult` does | — |

**Rules this plan bends.** None. The Batch 15 rule on chains was changed in the map by the user's answer (2026-12-16).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `KeyedEntry.BuiltFrom`, `keyedValues.from`, `keyedValues.builtOn` *(new)* | field | `KeyedEntry.Inputs` with `inputs`/`byInput` | Inputs index other handles' keys; this indexes the entry's own keys |
| `Keyed.Held` *(new)* | func | `Keyed.Peek` | Peek counts a use (D-4) |
| `Graph.DropNodesForTest`, `Graph.clearNodes` *(new)* | func | `Graph.clear`, `CorruptRefForTest` | Split from `clear` (D-3) |
| `hops.RelatedFromPerson`, `hops.RelatedToPerson` *(new)* | var | `hops.EventsOfParticipant` | No relationship hop exists |
| `pivotResult.inputs`, `pivotResult.events` *(new)* | field | `placeEntry.inputs` | Same shape |
| `deriver.in`, `(*deriver).scoped`, `(*deriver).follow(n, hops...)` *(new)* | field, func | `nodeSource`; `InputScope.Follow` | `InputScope.Follow` reloads the node by id; the deriver already holds it |
| `(*Reader).eventResult` *(new)* | func | `Reader.event` | D-9 |
| `TestKeyedBuiltFrom`, `TestKinshipDropsThroughInputs`, `TestPivotInputs` *(new)* | test | `TestKeyedInputs`, `TestForFollowsCommits` | §8 |

**Builds on.** The keyed registry and its input index; `FollowKeys`; `placeInputs`' own-key rule; `TestSiblingsFollowCommits`' `fresh` world.
**Deletes.** `init`'s `Apply`; `deps`; the `effects` import in `reader.go` (its only use is `Apply`); the `pivots` comment's one-hop text; "commit ann"'s three-pivot expectation; "the neighbor drop" in "an event deleted alone"'s comment. `neighborsOf` stays: `loadSteps` uses it.
**Next adds.** Any keyed entry composed from another of its keys declares `BuiltFrom`. A new kinship pattern records through the scoped deriver.

### Reach

None — the same reads run, recording into a scope.

### Scale

At the map's Scale (65,536 cap; 39,506 keys in the 16,000-person fill per the caches document, 31.2 MB): an event result holds its own key, one bridge end and its participation associations (about 4 keys on the fixture, whose events hold at most 4 links); a chain its own key, three bridge ends, its relationship and participation associations, and one name per event. Planning counted about 154,000 event keys and, for chains, roughly 8 keys each over 14,600 held chains. Every key costs once in the stored slice and once in an index. A commit's drop is one index lookup per moved key plus the cascade over the dependents it reaches.

### Edges

- **Assumptions.** The input index matches `(ID, Bridge)`. Every leave of a key goes through `remove`, so the cascade has one hook; `Clear` empties all at once. A dependent is stored after the keys it names (D-2). The deriver is deterministic, so `check` and the reader name the same events (D-10). T-1, T-2, T-4.
- **Neighbors.** A write to a person's own values drops that person's chain only (T-3). A write to a person linked to nobody drops nothing (existing "commit a stranger"). A first participation at an event moves `{event, participation}` (T-2 "added"). A place or organization linked to a birth no longer drops it.
- **Removed inputs.** A deleted event drops its result by its own key; its chains go by the cascade ("an event deleted alone"). A merged person moves `{event, participation}` at each event they stood in. A pivot that is no node holds `NodeKey(id)`, so a create drops it. An evicted event result takes its chains with it, so no chain outlives the piece it named. A vocabulary commit empties the entry (`DerivedFrom`).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** An event result's keys grow with its participations; a chain's with its own links and the events it stands in. No key is copied from one result into another except D-8's rare unstored case. The cascade visits each dependent once; with chains built only from events, its depth is one.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/graphcache` | D-1, D-2 in `cache.go` (`RegisterKeyed` passes `BuiltFrom` as it passes `Inputs`; `remove` cascades; `index` and `unindex` keep `builtOn`); D-3 in `graph.go`; D-4 |
| `core/hops` | D-5 |
| `core/database/canonlinks` | `init`: `Inputs` returns `r.inputs`, `BuiltFrom` returns `r.events`, no `Apply`; `deps` deleted; D-6 to D-10. `inputs` is `in.Keys()` |

### FFI

None — no wire change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Base figures**
Do: before any edit, run `scripts/test.sh go ./core/database/promotealign -run '^$' -bench 'BenchmarkCacheSizes' -benchtime 1x -timeout 60m`. Keep `kinship-B` and `canonlinks.kinship-keys` at both sizes, with the machine's name.
Check: both metrics print at `persons=4000` and `persons=16000`.

**STEP-2 — Built-from keys and the test hook**
Files: `core/database/graphcache/cache.go`, `core/database/graphcache/graph.go`, `core/database/graphcache/cache_test.go`.
Do: D-1 to D-4; T-1.
Check: `scripts/test.sh go ./core/database/graphcache` passes.

**STEP-3 — Relationship hops**
Files: `core/hops/hops.go`.
Do: D-5.
Check: `scripts/test.sh go ./core/hops` passes.

**STEP-4 — The failing kinship tests**
Files: `core/database/canonlinks/reader_test.go`.
Do: T-2, T-3.
Check: `scripts/test.sh go ./core/database/canonlinks -run 'TestKinshipDropsThroughInputs|TestComposedAnswersReusePivots'` fails: results still held (T-2), M1 and B1 dropped (T-3).

**STEP-5 — Results record their inputs**
Files: `core/database/canonlinks/reader.go`.
Do: the `canonlinks` row of Go core. Rewrite the `pivots` comment: a commit drops a result through the keys it read, and a chain with the events it names.
Check: `scripts/test.sh go ./core/database/canonlinks` and `scripts/test.sh go --verify ./core/database/canonlinks` pass.

**STEP-6 — Input tests**
Files: `core/database/canonlinks/reader_test.go`.
Do: T-4, T-5; reword "an event deleted alone"'s comment: the event's own key drops it, and the cascade its chains.
Check: `scripts/test.sh go ./core/database/canonlinks` passes.

**STEP-7 — Readers of kinship**
Files: none.
Do: run the packages that read `canonlinks`.
Check: `scripts/test.sh go ./core/database/persondetail ./core/database/promotealign ./core/database/evidencelayer ./core/database/conclusionsummaries ./core/catalogsession`, and the same with `--verify`, pass.

**STEP-8 — Measure**
Files: none.
Do: STEP-1's command again.
Check: `kinship-B` at 16,000 persons within D-11; key counts equal STEP-1's.

**STEP-9 — Docs and version**
Files: `docs/catalog-caches.md`, `.agents/skills/add-match-rule/SKILL.md`, `docs/ideas/kinship-page-inputs.md` *(new)*, `VERSION`, `core/version.go`, `MARKETING_VERSION` (`macos/Provenencia.xcodeproj/project.pbxproj`), `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md`, this plan.
Do: line 5's list of signals gains "a key of the same entry it was built from leaving (`BuiltFrom`)". The kinship row's update cell: "`DerivedFrom` the vocabulary, `Inputs` (its own values and the participation links it read, or for a chain its relationship and participation links, each with its association) and `BuiltFrom` (a chain leaves with any event result it names)"; its cost cell replaced whole by STEP-8's figures and machine. `add-match-rule` step 5: "how far the pivot entry's Apply drops (the roots and their neighbours: one hop)" becomes "what the pivot records (its hops through `FollowKeys`, and for a chain the event results it names)", and "and that Apply only" becomes "and what the pivot records". The idea file: one paragraph, from this plan's Out row, with the `core/database/conclusionsummaries/placechains.go` `AddKeys` precedent. Patch bump. The DoD's docs lines.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per step that changes code (STEP-2, STEP-3, STEP-5 with STEP-4's tests, STEP-6, STEP-9). Each subject is one full imperative sentence ending in a period ("Drop kinship results through the keys they read.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/graphcache/cache_test.go` `TestKeyedBuiltFrom` *(new)* | A test entry (registered under `SnapshotRegistryForTest`) with `Inputs` and `BuiltFrom` holds A, B from A, C from B. Cases: A's input moved; `Drop(A)`; cap reached with A least recent → A, B, C gone. B stored naming an absent X → not held, `Get` returns it. `Set(A)` again → B, C held | AC-3.1, AC-3.2, AC-3.3, D-1, D-2 |
| T-2 | Go | `core/database/canonlinks/reader_test.go` `TestKinshipDropsThroughInputs` *(new)* | Cases "removed", "added", "retyped": G filed parent of P (`w.parent`), B1 a birth with P father and C subject, D a person; `For(C)`; assert, through `pivots.Held` over `w.all`, that exactly B1 and P are held; `w.g.DropNodesForTest()`; the case's write and commit (`Remove`+`Commit` of C's join; `w.join` of D as subject + `Commit`; `Retype(B1, PropertyEventType, "residence")` + `Commit(B1)`) → B1 and P not held; `w.shapes(For(G))` equals the shapes a second world built with the end state returns | AC-1.1, AC-1.2, AC-1.3, D-7 |
| T-3 | Go | `core/database/canonlinks/reader_test.go` `TestComposedAnswersReusePivots` "commit ann" (rewritten) | `w.k.Label(ann, "Ann Smith")`, `Commit(ann)` → dropped is exactly {Ann}; M1 and B1 held; a second `readAll` derives exactly {Ann} | AC-2.1, D-6 |
| T-4 | Go | `core/database/canonlinks/reader_test.go` `TestPivotInputs` *(new)* | AC-3.4's world, `For(C)`. B's `inputs` equal `NodeKey(B)`, `{B, participation, event}` and `NodeKey` of the four joins; `events` empty. F's `inputs` equal `NodeKey(F)`, `{F, relationship, person}`, `{F, relationship, related_to}`, `{F, participation, person}`, `NodeKey` of the Q–F relationship and of F's join; `events` equal [B]. Compared after `UniqueInputKeys` | AC-3.4, D-7, D-8 |
| T-5 | Go | `core/database/canonlinks/reader_test.go` `TestVerifyCatchesAStaleResult`, made a table with the current case and one more | M1's held result set again with its fresh links and `inputs: nil` → `Verify` returns an error | AC-3.5, D-10 |

Must stay green: everything `scripts/gate.sh` runs; most at risk: `TestForMatchesDerive`, `TestPivotKindMismatch`, `TestSiblingsFollowCommits`, `promotealign` `TestLargeSourcePerf` and `TestSameGraphPerf`, `catalogsession` `TestCacheDocListsEveryEntry`, `conclusionsummaries` `TestListsRecordNoInputs`.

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
- [ ] STEP-1 and STEP-8 figures, with the machine, in the PR body; the caches row states STEP-8's
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain doc updated: docs/catalog-caches.md (line 5 and the kinship row); add-match-rule step 5; docs/ideas/kinship-page-inputs.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project with a person who has a parent filed and is the father in a birth. On the child's Person page, the Family section shows the parent and the grandparent.
2. Remove the child from that birth. The Family section loses the parent and grandparent, as before this PR.
3. Edit the father's name. The child's Family section still shows him as parent.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A read records too little and a result goes stale | T-2 empties the nodes so only the index and the cascade can drop; verify mode compares every held result after each commit |
| A chain outlives an event it named | D-1 cascades on every leave, D-2 refuses a dangling name; T-1 |

**Stop and report if:**

- `kinship-B` at 16,000 persons in STEP-8 is over 3× STEP-1's figure: report both, with the key counts.
- `TestForMatchesDerive` or `TestFor` fails after `eventLinks` reads participation edges only: an event's other edges fed a pattern.
- T-2's setup holds a pivot besides B1 and P after `For(C)`.
- Verify mode fails a commit with "is not cached" from `canonlinks` `check`.
- `TestListsRecordNoInputs` fails: a list read derived a kinship pivot and created a recording scope.
- A key count in STEP-8 differs from STEP-1's.

## 12. Open questions

None.

## 13. PR

**Title:** S20-35 — Kinship results drop through their inputs
**Body:** objective in one sentence; what shipped against each US; AC evidence; STEP-1 and STEP-8 figures; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-35-kinship-inputs.md`.
