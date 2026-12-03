# S18-22 — Promote keeps each Subject's ranking across a save

**Status:** Landed in #1121 (2026-12-03)
**Spike / slice:** Spike 18 · Batch 6 — Search and Promote
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Promote shows the same suggestions sooner)
**Board:** —
**Depends on:** —
**Blocks:** S17-07 (waits on this PR, [Spike 17 map](../../spike-17/deployment-plan.md))
**Branch:** `s18-22-promote-keeps-rankings`
**Version bump:** patch — a proposal after a same-graph save stops re-ranking every Subject ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (the rules for `core/database/promotealign` and its budgets)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit H12](../app-audit.md#h12--any-save-to-an-evidence-graph-discards-every-subjects-promote-ranking); working rule (Batch 6) "A ranking is kept with the values it ranked"; [`catalog-caches.md`](../../../catalog-caches.md) `promotealign.candidates` row; bar 13
**Planned:** 2026-12-03 against `main` @ `001091d`
**Review:** [`S18-22-promote-keeps-rankings.review.md`](S18-22-promote-keeps-rankings.review.md) — Fits with changes / Ready with changes, 2 rounds

**Landed:** the version bump is 0.65.4 → 0.65.5, because `main` was at 0.65.4 when the PR branched. T-3's "a graph delete" links the Source's Artifact to the new graph, because `evidencegraphstest.Create` refuses a graph with no Artifact. The base benchmark ran on `git archive` of `main` in the scratch folder, not a worktree. Otherwise as planned.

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

Promoting a page one Subject at a time stays fast. Today every write that names an Evidence graph (a Promote save, an Observation edit, a new Subject) drops that graph's whole candidates memo, so the next proposal re-ranks all 100 Subjects inside `catalogsession.Do`: 19 ms becomes 359 ms at 4,000 persons and 669 ms at 16,000 (audit H12). After this PR the memo keeps each Subject's ranking with the values it ranked, and a proposal re-ranks only a Subject that is new or whose values changed. The match index's `Narrow` still forgets the Subjects whose lookup keys a changed handle meets.

**Why now.** Bar 13, and S17-07 changes the same memo next.

**What stays.** Every proposal's rows, targets and alternatives; `Narrow` (`forgetCandidates`); the match index; `evidencelayer.layers`, which still drops per graph.

## 2. User stories

**US-1.** As a researcher promoting a census page one person at a time, I get the next suggestions without a pause, and they are the ones I get today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Graph proposed; one Subject whose name no other Subject of the graph shares is promoted | The next proposal ranks no Subject |
| AC-1.2 | Graph proposed; a name is cited on Subject X | The next proposal ranks only X |
| AC-1.3 | Graph proposed; Subject Y is added | The next proposal ranks only Y |
| AC-1.4 | After AC-1.1, 1.2 or 1.3 | The proposal equals one on a dropped graph (`reflect.DeepEqual`) |
| AC-1.5 | 4,000 and 16,000 persons, Source A; the AC-1.1 promote, then a proposal | No slower than 1.75 × a warm proposal (bar 13) |
| AC-1.6 | 4,000 and 16,000 persons; the AC-1.3 add, then a proposal | No slower than 1.75 × a warm proposal |

**US-2.** As the engine, the memo holds nothing for a graph or Subject that is gone, and verify mode agrees with it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Graphs A and B proposed; A is deleted | Candidates hold B and not A |
| AC-2.2 | Graph proposed; Subject Z deleted; graph proposed again | The memo does not hold Z |
| AC-2.3 | `PROVENENCIA_GRAPH_VERIFY=1`; graph proposed; a name cited on a Subject, no proposal after | The commit's Verify passes |

## 3. Scope

| In | Covered by |
| --- | --- |
| Each ranked Subject keeps the kind and values it was ranked from | STEP-2, AC-1.2 |
| A proposal ranks a Subject that is missing or whose kind or values differ, and stores only the layer's Subjects | STEP-2, AC-1.1, AC-1.4, AC-2.2 |
| The candidates entry drops a graph on its delete, not on every write that names it | STEP-1, STEP-3, AC-2.1 |
| `checkCandidates` ranks the stored values | STEP-3, AC-2.3 |
| Same-graph budgets at 4,000 and 16,000; the benchmark reports them | STEP-4, AC-1.5, AC-1.6 |
| `catalog-caches.md` rule and row; `promote-graph-alignment.md`; the common-surname cost in the ranking idea | STEP-5 |

| Out | Home |
| --- | --- |
| A promote whose handle meets other Subjects' keys re-ranks each of them (up to 225 ms at 16,000 for a common surname) | [`docs/ideas/promote-ranking.md`](../../../ideas/promote-ranking.md), STEP-5 (user, 2026-12-03) |
| Alike pairs on the graph's memo | [`docs/ideas/promote-ranking.md`](../../../ideas/promote-ranking.md) (map, "Left in the ideas folder") |
| Ranking quality | [`docs/ideas/promote-ranking.md`](../../../ideas/promote-ranking.md) |
| `TestListMergeMatchesReload` failing W4 and W5 in verify mode (fails on `main` too) | S18-27 |
| Other graph-keyed entries (`evidencelayer.layers`, `graphfill.graphs`, `graphfill.records`) | not planned: they read the graph's rows, so a named write moves them |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Entry | `core/database/promotealign/index.go` `init`, `candidates` registration | `Apply: graphcache.DropNamedGraphs[candidatesMemo]`: any write naming the graph drops its memo (the H12 cost) |
| Memo | `core/database/promotealign/canon.go` `rankedSubject` | `kind`, `keys`, `ids`; no record of the values ranked |
| Load | `canon.go` `loadCandidatesMemo` | Ranks only Subjects absent from the memo; a changed Subject is caught only by the graph drop; a deleted Subject stays |
| Rank | `canon.go` `rankCandidates` | Reads only `s.Kind`, `s.Values`, `layer.Metas`, `cfg` and the match index. `Metas` and `cfg` come from the vocabulary, aliases and name format, which the entry is `DerivedFrom` through `MatchIndex` |
| Check | `canon.go` `checkCandidates` | Ranks the graph's current Subjects; errors on a held Subject not in the graph. With no drop, a held stale Subject would fail Verify (seen in a prototype) |
| Narrow | `canon.go` `forgetCandidates` | Unchanged by this PR |
| Graph drop | `core/database/graphcache/cache.go` `DropNamedGraphs` | The only graph-keyed Apply helper |
| Effects | `core/database/effects/registry.go` `Set.Deleted`, `Set.IDsOf` | `Set.Deleted` lists `evidence_graph` ids on a graph or Source delete (S18-10, `api/ffi/handlers/evidence_graphs_test.go` `TestDeleteSourceReportsItsGraphs`); its only reader is the wire conversion `api/ffi/handlers/write_effects.go` `deletedProtos`, and no cache reads it |
| Entity name | `core/database/catalogmodel/model.go` `KindEvidenceGraph` | `"evidence_graph"`, the `Entity` of the `evidence_graphs` effects entry |
| Layer | `core/database/evidencelayer/evidencelayer.go` `Layers` | "A reader never changes a layer": its `Values` maps may be held by reference |
| Tests | `core/database/promotealign/memo_test.go` `TestEntriesFollowSignals` "a write that names a graph" | Asserts the candidates drop with the layer; becomes wrong |
| Tests | `memo_test.go` `TestCandidatesMemoFollowsCommits` | Warm equals fresh after five changes; stays green |
| Budgets | `core/database/promotealign/perf_test.go` `TestLargeSourceBudgets` "after a handle commit" | Commits on another Source; no same-graph budget |
| Bench | `core/database/promotealign/bench_test.go` `BenchmarkLargeSourcePropose`, `BenchmarkCacheSizes` | Report warm and after-commit; the `evidence` metric measures layer, graphs and candidates together |
| Test hooks | `core/database/promotealign/export_test.go` | `HeldSubjectsForTest`, `CandidatesHeldForTest`, `HoldCandidatesForTest` |

**Precedent.** `applyMatchIndex` (`index.go`) refiles only the handles whose profile changed, by `reflect.DeepEqual` against the held `subjectcompare.Subject`. Copy that comparison. `DropNamedGraphs` is the shape of the new graphcache helper; `Set.IDsOf` is the shape of the new `Set` method.

**Measured on a prototype at the planning base** (Xeon, 4 cores; `newLargeFixture`, Source A). Warm: 28–30 ms at 4,000, 34–36 ms at 16,000. After promoting a Subject whose handle meets no other Subject's keys: 0 ranked, 37–44 ms. After adding a Subject: 1 ranked, 36–65 ms. After promoting a common-surname Subject: 3–11 ranked over 1,500–15,000 handle compares, 60–302 ms.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `rankedSubject` holds the Subject's `values`, always the current layer's map: every store re-points a kept entry to the layer's `s.Values` | Working rule (Batch 6); layers are never changed, so the memo shares the live layer and holds no second copy | A hash of the values — a collision gives a wrong ranking |
| D-2 | A Subject is ranked when it is missing or `sameRanked` is false: its kind differs, or its held values are not `reflect.DeepEqual` to the layer's | As `applyMatchIndex`; ranking reads nothing else from the graph (§4 Rank) | — |
| D-3 | `loadCandidatesMemo(g, graphID, m, layer, todo, cfg) (map[string]rankedSubject, error)` keeps its signature and returns the map it stores. Each call stores a new map over `layer.Subjects`: a `todo` Subject gets its held entry re-pointed (D-1) or a new ranking (`toRank`); a fixed Subject (in the layer, not in `todo`) keeps its held entry, re-pointed, only when kind and values are equal, and is otherwise left out, never ranked; a held Subject absent from the layer is left out. With no unfixed Subject the call does not run, and the memo stays until the graph's next such proposal, its delete, or the cap | The memo stays exact and shares the layer at ≤100 map entries a proposal; caller-fixed Subjects keep their ranking across page toggles | Storing only when something was ranked — kept entries would pin the previous layer's maps |
| D-4 | The entry's Apply is `graphcache.DropDeletedGraphs` (Codebase fit) | A graph's held values leave with it (S18-10); a named write no longer drops | A promotealign-local Apply — the next graph-keyed memo would copy it |
| D-5 | `checkCandidates` keeps its "no Evidence graph" error, drops the "no primary Subject" error (it calls `evidencelayer.Fresh` only for `ErrNoGraph`, discarding the layer), and ranks each held entry as `graphalign.Subject{ID: []byte(id), Kind: string(r.kind), Values: r.values}` with `valuerules.Metas(g)` | The memo is a function of its stored values and the index; an entry for a changed or deleted Subject is legal until the next proposal | Checking against the current layer — fails Verify on every unproposed edit |
| D-6 | Budgets in their own test on fresh fixtures (T-7), so the shared fixture keeps its 100 Subjects. AC-1.5 promotes a just-added, just-proposed Subject with a name no other shares; AC-1.6 adds one to a proposed graph. Budget `warm*7/4` | Isolates H12 from `Narrow`'s surname cost (user, 2026-12-03) | Promoting the next filed person — its surname's Subjects re-rank (§4 measured) |
| D-7 | Tests count rankings through the pure `toRank` and the `ToRankForTest` hook; `newCanonView` and the hook share `unfixed` | No counter in production code; one fixed filter | A package-level counter |

**Rules this plan bends.** [`catalog-caches.md`](../../../catalog-caches.md) rule "every cache names the signal that updates it" lists four kinds of signal; D-2 adds a fifth, a held input compared on read. The user agreed it in the working rule (Batch 6) "A ranking is kept with the values it ranked" (2026-12-01). STEP-5 adds the kind to the rule.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `rankedSubject.values subjectcompare.Values` *(new)* | field | `matchIndex.handles` holds full `subjectcompare.Subject` | Extends the memo's own struct |
| `unfixed(layer graphalign.Layer, fixed []graphalign.Fixed) []graphalign.Subject` *(new)* in `canon.go` | func | the `fixedSubjects` loop in `newCanonView` | That loop, extracted so the test hook uses it too |
| `toRank(known map[string]rankedSubject, todo []graphalign.Subject) []graphalign.Subject` *(new)* in `canon.go` | func | the `missing` loop in `loadCandidatesMemo` | That loop, extracted with D-2's test; returns only the Subjects to rank, in `todo` order |
| `sameRanked(r rankedSubject, s graphalign.Subject) bool` *(new)* in `canon.go` | func | the comparison in `applyMatchIndex` | D-2's test, used by `toRank` and by D-3's fixed-Subject rule |
| `rankCandidates(m, metas subjectcompare.Metas, subjects, cfg)` *(changed)* | func | itself | It read only `layer.Metas`; the signature now says what ranking reads |
| `func (s Set) DeletedOf(kind catalogmodel.Kind) [][]byte` *(new)* in `core/database/effects/registry.go` | func | `Set.IDsOf`; `deletedHandleIDs` in `core/database/promote/unpromote_test.go` | Same shape over `Set.Deleted`; the test helper's loop moves onto it |
| `func DropDeletedGraphs[T any](g *Graph, k Keyed[T], _ [][]byte, set effects.Set) error` *(new)* in `core/database/graphcache/cache.go` | func | `DropNamedGraphs` | Drops `set.DeletedOf(catalogmodel.KindEvidenceGraph)`; sits beside it |
| `ToRankForTest(c *database.Catalog, graphID []byte) ([][]byte, error)` *(new)* in `export_test.go` | test helper | `ViewLinksForTest` | `loadInputs`, `mergeFixed` (anchors, fixed nil), `unfixed`, then `toRank` over `candidates.Peek`; stores nothing; ids sorted |

**Builds on.** The keyed-entry registry (`graphcache.RegisterKeyed`), `Narrow` from S16-32, the `Set.Deleted` report from S18-10.
**Deletes.** The "is no primary Subject" branch of `checkCandidates`, and its `alignLayer` call (it reads `valuerules.Metas`); the loop in `deletedHandleIDs`; the candidates assertions of `TestEntriesFollowSignals` "a write that names a graph" (replaced, §8). `DropNamedGraphs` stays: three entries use it.
**Next adds.** S17-07 adds organizations to the same memo: a new kind ranks through D-2 with no change; B-11's alike pairs ([`docs/ideas/promote-ranking.md`](../../../ideas/promote-ranking.md)) can key on the same held values. Any later graph-keyed memo that reads only Subject values takes `DropDeletedGraphs`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A held ranking for a Subject that is deleted, or a graph whose Subject changed, between proposals | `checkCandidates`, `loadCandidatesMemo` | D-3 prunes on the next store; D-5 checks it from stored values (AC-2.2, AC-2.3) |
| A held memo for a deleted graph | the candidates entry | D-4 drops it (AC-2.1) |

### Scale

At the map's Scale (16,000 persons, 100 Subjects on the proposed graph, 64 held graphs): `toRank` does one `reflect.DeepEqual` per unfixed Subject per proposal, 100 compares of a few values each, well under a millisecond. Memory: `values` shares the live layer's maps (D-1); a graph whose layer was dropped and not re-proposed holds one copy, in the memo. STEP-4 measures `BenchmarkCacheSizes` `evidence-B` on the base and the branch at 4,000 and 16,000; the PR body reports both. The budgets (D-6) run at 4,000 and 16,000.

### Edges

- **Assumptions.** Ranking reads only kind, values, metas, cfg and the match index (§4 Rank). Holds: T-1 (warm equals fresh after each change), and `TestCandidatesMemoFollowsCommits`.
- **Neighbors.** A write naming the graph that changes no Subject's values (a promote with an unshared name) ranks none; one that changes one Subject's values ranks that one only (T-1). A vocabulary, alias or name format change still empties the entry (`TestEntriesFollowSignals`, unchanged subtests).
- **Removed inputs.** A deleted Subject leaves at the next store (T-2); a deleted graph leaves at the commit (T-3). A fixed Subject keeps its ranking (D-3).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — the compare is over values the layer already loaded and bounded.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `Set.DeletedOf` *(new)*: the ids of the `DeletedIDs` whose `Entity` is `string(kind)`; nil for none |
| `core/database/graphcache` | `DropDeletedGraphs` *(new)*; the `KeyedEntry` comment names both graph Apply helpers |
| `core/database/promotealign` `index.go` | `candidates` Apply → `graphcache.DropDeletedGraphs[candidatesMemo]` |
| `core/database/promotealign` `canon.go` | D-1, D-2, D-3, D-5, D-7; doc comments of `candidates`, `candidatesMemo`, `rankedSubject`, `loadCandidatesMemo` say what drops and what re-ranks |

### FFI

None — no method changes.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — A deleted graph's signal**
Files: `core/database/effects/registry.go`, `core/database/graphcache/cache.go`, their tests.
Do: add `Set.DeletedOf` and `DropDeletedGraphs` (Codebase fit); move `deletedHandleIDs` onto `DeletedOf`; T-4, T-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/ ./core/database/graphcache/ ./core/database/promote/` passes.

**STEP-2 — The memo keeps values and re-ranks what changed**
Files: `core/database/promotealign/canon.go`, `export_test.go`, `memo_test.go`.
Do: D-1, D-2, D-3, D-7; `rankCandidates` takes metas; `sameRanked`; `ToRankForTest`; T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'TestCandidates' ./core/database/promotealign/` passes.

**STEP-3 — Drop on delete, check stored values**
Files: `index.go`, `canon.go` `checkCandidates`, `memo_test.go`.
Do: D-4, D-5; rewrite `TestEntriesFollowSignals` "a write that names a graph" and add its subtests (T-3, T-6).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/` passes, and `PROVENENCIA_GRAPH_VERIFY=1 CGO_ENABLED=1 go test -tags fts5 -skip TestListMergeMatchesReload ./core/database/promotealign/` passes.

**STEP-4 — Same-graph budgets**
Files: `perf_test.go`, `bench_test.go`.
Skill: —.
Do: T-7; `BenchmarkLargeSourcePropose` reports `same-graph-promote-ms` and `same-graph-add-ms`. Run `BenchmarkCacheSizes` on the branch and on the base (`git worktree add <scratch>/base 001091d`, or the branch's merge base if `main` moved).
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'TestSameGraphBudgets|TestLargeSourceBudgets' ./core/database/promotealign/` passes; `go test -tags fts5 -run '^$' -bench 'BenchmarkLargeSourcePropose|BenchmarkCacheSizes' -benchtime 1x ./core/database/promotealign/` output goes in the PR body.

**STEP-5 — Docs**
Files:
- `docs/catalog-caches.md`: the line-5 rule gains the fifth signal (an entry holds, beside each value, the inputs it was built from and rebuilds a value whose inputs differ on read; `promotealign.candidates` is the example). The `promotealign.candidates` row: Build ranks the missing or changed Subjects and keeps each with its values; Apply drops the graphs in `effects.Set.Deleted`; the Narrow text stays; the `evidencelayer.layers` row's joint size figure ("with `graphfill.graphs` and `promotealign.candidates`") takes STEP-4's branch figure.
- `docs/promote-graph-alignment.md` "The candidates" bullet: a changed Subject re-ranks on the next proposal and a graph delete drops the graph's, in place of "`Set.EvidenceGraphs` drops that graph's".
- `core/database/effects/README.md` line 9: candidates leave the `DropNamedGraphs` list, and `Set.Deleted` is also read by `graphcache.DropDeletedGraphs`.
- `docs/ideas/promote-ranking.md`: a `##` section after "Memoise a person's composed kinship", "A promote re-ranks the page's Subjects that share its keys", with §4's common-surname figures and that `Narrow` forgets a Subject whose lookup keys meet the new handle's.
- `docs/deployment-plan/spike-18/completed.md`, the map row, this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-22-promote-keeps-rankings.md` reports no errors; links resolve.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Keep each Subject's Promote ranking across a save to its graph.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `promotealign/memo_test.go` `TestCandidatesKeepRankingsAcrossSaves` *(new)*, table-driven, a fresh `newWarmFixture` per case | each case: "Lone A Person" added to `w.srcB` with `w.f.Person(w.srcB, w.artB, …)`, graph proposed; the case's write; `ToRankForTest` (before any proposal) → {promote "Lone A Person": none; cite "Johnny Smith" on `bPerson`: {`bPerson`}; add "Mary Quux" with `w.f.Person(w.srcB, w.artB, …)`: {her}; propose with `bPerson` fixed `TargetSkip`, cite "Johnny Smith" on it, propose with it fixed again: {`bPerson`}}; then the proposal equals one after `Graph().Drop()` | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-2, D-3 |
| T-2 | Go | same file · `TestCandidatesForgetDeletedSubjects` *(new)* | a Subject `f.Bare(w.srcB, "person")` added, graph proposed; `subjects.Delete` of it through `f.Run("delete_subject", …)`; graph proposed → `HeldSubjectsForTest` lacks it and holds the rest | AC-2.2, D-3 |
| T-3 | Go | `memo_test.go` `TestEntriesFollowSignals` "a write that names a graph" *(rewritten)* and "a graph delete" *(new)* | cite on graph a → layer a dropped, candidates a held, b both held. Delete: graph c = `evidencegraphstest.Create(t, c, evidencelayertest.UserID, w.srcB.ID, "Empty")` (no Subject, not the Source's last), `promotealign.HoldCandidatesForTest(g, c.ID, 1, 1)`, `evidencegraphs.Delete` of c through `f.Run("delete_evidence_graph", …)` → candidates c gone, a and b held | AC-2.1, D-4 |
| T-4 | Go | `effects/deleted_handles_test.go` `TestSetDeletedOf` *(new)* | Set with `source` {s1} and `evidence_graph` {g1, g2} → `DeletedOf(catalogmodel.KindEvidenceGraph)` = [g1 g2]; `KindSubject` → nil | D-4 |
| T-5 | Go | `graphcache/cache_test.go` `TestDropDeletedGraphs` *(new)*, on a keyed entry registered in the test as the file's other keyed-entry tests do | holding g1, g2; Apply with `EvidenceGraphs` {g1} and `Deleted` evidence_graph {g2} → g1 held, g2 gone | D-4 |
| T-6 | Go | `memo_test.go` `TestEntriesFollowSignals` "Verify after an unproposed edit" *(new)*, `PROVENENCIA_GRAPH_VERIFY=1` | propose a; cite a name on its Subject → the commit returns no error | AC-2.3, D-5 |
| T-7 | Go | `perf_test.go` `TestSameGraphBudgets` *(new)*, table over 4,000 and 16,000, a `newLargeFixture` per size | `warm := lf.warmProposal()`; a local `n`; "promote": `Collected(3, setup, read)`, setup `n++`, `s := lf.Person(lf.a, lf.artifact, "Lone "+letters(n)+" Person")`, propose A, `lf.promote(s)`; read: propose A. "add": `Collected(3, …)`, setup `n++`, propose A, add such a person; read: propose A → each within `warm*7/4` | AC-1.5, AC-1.6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestCandidatesMemoFollowsCommits`, `TestMemoIsNotMutated` (the layer, which this PR does not change), `TestCandidatesFollowMovedKeys`, `TestVerifyLeavesEntriesAlone`, `TestLargeSourceBudgets` "memo matches a fresh run".

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS
- [ ] The STEP-3 verify-mode command passes
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: `rg 'DropNamedGraphs\[candidatesMemo\]|no primary Subject|drops that graph.s|layers and candidates'` across `core/database/promotealign/`, `core/**/README.md`, `.agents/`, `.cursor/rules/`, `docs/*.md` has no hit left; `scripts/check-guidance-names.py` passes
- [ ] Version bump: patch, 0.65.2 → 0.65.3 unless `main` moved (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] docs/catalog-caches.md, docs/promote-graph-alignment.md and docs/ideas/promote-ranking.md updated per STEP-5
- [ ] PR description: what shipped, AC evidence, the STEP-4 benchmark lines before and after, deviations, manual check
```

## 10. Manual check

1. Open a project with a census Source of at least 30 people, several sharing a surname with people already in the tree.
2. Open Promote on its page. Promote one person whose surname no other person on the page has. The next suggestions appear with no pause, and match what reopening Promote shows.
3. Promote a person with a surname others on the page share. The suggestions are the same as before this PR; a short pause is expected (Out, first row).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A layer rebuild yields equal values in a different slice order, so every Subject re-ranks | T-1 and T-7 fail; Stop condition |
| A held ranking is stale after a change ranking reads that D-2 does not see | T-1 and "memo matches a fresh run" compare with a dropped graph |

**Stop and report if:**

- `rankCandidates` or `graphalign.Candidates` reads anything besides kind, values, metas, cfg and the match index.
- T-1 shows a Subject ranked after a write that changed none of its values.
- `Set.Deleted` lacks an `evidence_graph` id for a graph delete or a Source delete.
- T-7 fails at either size on two runs.
- `BenchmarkCacheSizes` `evidence-B` on the branch is over 1.5 × the base at either size.

## 12. Open questions

None.

## 13. PR

**Title:** S18-22 — Promote keeps each Subject's ranking across a save
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; the STEP-4 benchmark lines before and after; deviations; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-22-promote-keeps-rankings.md`.
