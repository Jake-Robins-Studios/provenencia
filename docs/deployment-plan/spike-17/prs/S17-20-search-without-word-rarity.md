# S17-20 — Search ranks without word rarity

**Status:** Landed in [#1145](https://github.com/Jake-Robins-Studios/provenencia/pull/1145) (2026-12-04)
**Spike / slice:** Spike 17 · Slice 4 — Organizations as Conclusions
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the hit row, the omnibar and Promote's picker draw what they draw today; only the order of hits changes)
**Board:** —
**Depends on:** S17-10 (landed [#1141](https://github.com/Jake-Robins-Studios/provenencia/pull/1141))
**Blocks:** —
**Branch:** `s17-20-search-without-word-rarity`
**Version bump:** patch — a ranking fix in an existing feature, no new feature or wire change ([`docs/versioning.md`](../../../versioning.md)); the next patch after `main`'s version (0.71.2 → 0.71.3 at the refresh)
**Skills to load:** [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md)
**Rules that bind:** `.cursor/rules/searchable-kinds.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [S17-20 scope entry](../deployment-plan.md#s17-20--search-ranks-without-word-rarity); [S17-10 ship log](S17-10-organizations-in-search.ship.md), user rounds 2 and 3; [`omnibar-search.md` § Ranking and context](../../archive/spike-3/omnibar-search.md#ranking-and-context), the live search contract
**Planned:** 2026-12-04 against `main` @ `47c0eeb`; refreshed 2026-12-04 against `98d2bc0` (S18-21Q's query cap; no Current state row changed)
**Review:** [`S17-20-search-without-word-rarity.review.md`](S17-20-search-without-word-rarity.review.md) — Fits with changes; Ready with changes (two rounds)

**Landed:** Version 0.71.3 (main was 0.71.2). STEP-5's "main" run checked out `666031333`'s `core/` (code identical to `main`) on the branch and restored it, instead of a `git worktree`; the probe files are deleted. STEP-4's tests are their own commit. `mergeFTS` writes each row over the last pass's, as no field survives the passes, and `mergeTrigramCandidates` skips a row whose kind has no spec. `roleOf` was not needed: `matchFields` and `bestFuzzyFieldScore` read each field's `Role`. The `T-6` cases are one table-driven test. `sortHits` takes the limit and builds title keys only for the hits an equal rank and kind could reorder across the page cut, ends ties on the hit ID, and `MatchField.Typo` names the fields the typo pass reads. After hand-off (user, 2026-12-04, USR-1): a hit's role is the lowest of each matched word's best role, not the best field any word reached, so a title holding one word with the other in a description no longer ties a title holding both (`TestATitleHoldingEveryWordOutranksTheSection`).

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

A researcher's omnibar lists the records whose titles hold the words they typed before any record that holds a word only in a description, a note or a metadata field. Today BM25 multiplies every score and rewards rare words, so a record matching a rare second word in its description outranks every record titled with the catalog's most common surname. The user dropped word rarity from ranking and kept shortness (user, 2026-12-04, S17-10's manual check).

Hits now sort key by key: the share of the query's words matched, the role of the best field matched (title, other names, descriptors, body), the kind (a kind word, the workspace section, the kind's priority), then how much of that field the words cover, so "Robins" ranks before "Robins Family Bible". FTS still finds the candidates.

**Why now.** S17-10's manual check found it on the dogfood project; S17-10 fixed the kind word and left the rarity here.

**What stays.** Which records are found, match lines, the hit limit, the documents and `ProjectionVersion`, the wire, and all Swift.

## 2. User stories

**US-1.** As a researcher, when I type a surname and another word, the records titled with my words come first, whatever words are rare in my catalog.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Thirty Sources titled "Robins family letters 0" … "29", no description; Source "Quiet title" with the description "mentions Ilminster only here"; query "Robins Ilminster" | The thirty Robins Sources are hits 0–29; "Quiet title" is hit 30 |
| AC-1.2 | Sources "Robins" and "Robins Family Bible"; metadata field "Homepage" with description "the Robins family website"; query "Robins", in the Metadata section and in no section | Both Sources rank above the field in both cases |
| AC-1.3 | The dogfood fixture (§8 T-7); each query in T-7's table | The fixture's records come back in the table's order |

**US-2.** As a researcher, within the same kind and field, the record my words cover most comes first.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Sources "Jake Robins" and "Engagement of Jake Robins and Amy Long"; query "Jake" | "Jake Robins" first |
| AC-2.2 | Sources "Ilminster parish register" and "Ilminsterish notes"; query "Ilminster" | "Ilminsterish notes" first (9 of 17 letters over 9 of 23) |
| AC-2.3 | Queries "Montreal" and "Montréal" against Source "Montréal parish register" | The same rank |

**US-3.** As a researcher, a kind word sorts its kind first among records matched as well, never above a better match.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Organization "Robins" and person "Robins"; query "Robins org" | The organization first, then the person |
| AC-3.2 | Person "Robins"; organization named "Jones" and "Robins Farm" (titled "Jones"); query "Robins org" | The person first: a title match over the organization's other-name match |

## 3. Scope

| In | Covered by |
| --- | --- |
| BM25 leaves the score: `mergeFTS` selects no rank, and nothing multiplies a hit by one | STEP-3, AC-1.1 |
| Each registry field declares a role, not a weight; ranking reads the role | STEP-2, AC-1.2 |
| Cover: the share of the best field's letters the matched words cover | STEP-2, AC-2.1, AC-2.2 |
| Hits sort key by key (D-2); ties break on kind, title, then ref | STEP-3, AC-1.3, AC-3.1, AC-3.2 |
| Ref-path, typo-only and floor hits get a defined place in the order (D-4) | STEP-3, T-8 |
| Retire the score knobs the order replaces (§6 Deletes) | STEP-3 |
| Tests whose expected order changes on purpose are rewritten (§8) | STEP-1, STEP-3, STEP-4 |
| Before and after: T-7's queries on `main` and on the branch, in the PR body | STEP-5 |
| The search contract and the searchable-kind skill describe the new order | STEP-6 |

| Out | Home |
| --- | --- |
| Splitting a handle's secondary column into other names and descriptors, each with its own role | not planned (raised in S17-10's manual check, not scheduled) |
| The typo shortlist's Jaro–Winkler gate and candidate cap | not planned |
| A ref token matched as a substring ("jo" against `JO3K2`) ranking as a title match, as its weight 12 does today | not planned |
| Capping the query's words | S18-21Q |
| Phrase or nearness boosts | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Search | `core/search/fts.go` `FTSSearcher.Search` | Scores each candidate: `scoreFields`, then floors (ref 12, fuzzy `sim·12·ScoreScale`, FTS-only 0.1), then multiplies by `1 + abs(bm25)`, `contextMultiplier`, `refBoostFor`, `applyScoreMix`. The BM25 factor is the rarity the user dropped |
| Sort | `fts.go` `sortHits(hits, named)` | Named kinds first above every other key, then `Score`, kind, title. A named kind outranks a better match (AC-3.2), and two hits of one kind and title sort in map order |
| FTS read | `fts.go` `mergeFTS`, `docRow.ftsRank`, `docRow.hasFTS`, `absFloat` | Select `bm25(...)` with `FTSBM25Weights` and keep the better rank across passes; only the score reads it |
| Mix | `fts.go` `applyScoreMix`, `maxKindPriority` | Kind priority as a tenth of the score; becomes a sort key |
| Fields | `core/search/registry.go` `FieldWeight`, `KindSpec.Fields` | Per-kind weights (title 10, ref 12, other 6, key 8, description 3, notes 1.5, metadata 1.5, filename 1); summed per matched word |
| Knobs | `registry.go` `FTSBM25Weights`, `RefBoostWeights`, `ScoreMix`, `KindSpec.ContextBoost`, `FuzzyWeights.ScoreScale` | Numbers that only feed the score |
| Section | `registry.go` `contextMultiplier` | 1.1 when the query's section is in `ContextSections` |
| Matcher | `registry.go` `scoreFields` | Returns a summed weight × word share, the best-weighted field, a snippet. Holds each field's `TextKey` (letters joined, folded) |
| Ref tier | `core/search/refpath.go` `refBoostFor` | Exact 8, prefix 3; a query is either ref-shaped (ref path only, no FTS) or not, so every hit of one query has the same tier |
| Hit | `core/search/search.go` `Hit.Score` | `float64`, "internal; not exposed on the wire"; `api/ffi/handlers/search_catalog.go` `hitToProto` does not read it |
| Tests | `core/search/search_test.go` `TestSearchRanksTitleOverDescriptionAndMapsLocation`, `TestShorterTitleOutranksALongerTitle`, `TestTighterTitleOutranksALongerExactTitle`, `TestFoldedQueryScoresLikeExact`, `TestScoreFieldsJoinsWordBreaks`, `BenchmarkScoreFieldsSource` | Compare `Score` or call `scoreFields` |
| Tests | `core/search/handles_test.go` `TestKindPriorityIsATenthOfTheScore`, `TestSimilarTitlesRankThePersonAheadOfTheSource` | Call `applyScoreMix`; assert the order follows `Score` |

On `main` @ `98d2bc0`, the T-1 fixture puts "Quiet title" (description match) first: 8.87 against 5.45 for the best "Robins" title (throwaway probe). The defect needs the common word in most documents: with ten Robins Sources the two scores tie within 0.01 and either order comes out, and unrelated filler Sources raise "Robins"'s rarity instead.

**Precedent.** `691a78618` and `05bfd0a5c` (S17-10 user rounds 2 and 3): one test per behavior, red on `main`, and a docs change to `omnibar-search.md`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Ranking is an ordered key (`rankKey`), compared key by key, not a weighted float | The map's order is lexicographic; a float with factors is what let one factor (BM25) swamp the others | A float with new weights — any factor can again outweigh the field role |
| D-2 | Order, each higher first: share of the query's words matched; field role; a kind word names the kind; the query's section is the kind's; kind priority; cover. Then kind name, then title order as the lists sort it (`conclusionsummaries.TitleListKey`: case and diacritics ignored, then ref) | The map row's order (user, 2026-12-04); a kind word is the researcher's explicit ask, so it leads the kind keys; title order has one owner, and ref makes identical titles stable | Kind word above everything (today) — lifts an other-name match over a title match (AC-3.2) |
| D-3 | Four roles: title (title, label, ref), other name (a handle's `other`), descriptor (description, a type's or field's `key`), body (notes, metadata, filename). The registry declares each field's role (Codebase fit) | "Title over other names over descriptors over body" (map row); `key` and `description` read the same secondary text, so one role | A role per column in `searchindex` — roles are per kind's field, as weights were |
| D-4 | A ref-path hit is share 1, role title, cover 1, and keeps reason `ref` with no match line (D-6 does not apply). A typo-only hit is share 0, the role of the field its similarity came from (`bestFuzzyFieldScore` returns that `MatchField`), cover = its similarity. A floor hit (FTS found, no field holds a word) is share 0, role 0, cover 0. A trigram candidate whose fields hold a query word ranks as `matchFields` measures it, with no demotion | Every hit of a ref-shaped query is a ref-path hit; share 0 keeps typo and floor hits below every real match, as `ScoreScale` meant to | Keep the 12 and 0.1 floors — numbers with no meaning in a key |
| D-5 | Cover is measured on the `TextKey`s the matcher already holds, in runes: the sum of the distinct query keys a field contains, over the field key's length, capped at 1; the best over the fields at the hit's role | "Measured per field from the text the scorer already holds" (map row); letters rank "Ilminsterish notes" over "Ilminster parish register" as today | Words matched over words in the field — the keys hold no word breaks |
| D-6 | The match reason is the first declared field at the hit's role that matched | Keeps `key` over `description` and `notes` over `filename`; a hit matched in both its title and its ref token now reports `title`, not `ref` (ref weighed 12 to the title's 10) | Highest cover — reasons would flip between equal fields |
| D-7 | `Hit.Score` becomes the unexported `Hit.rank` and `Hit.titleKey` (the tie key, built once per hit); tests compare ranks with `rankKey.less` | Nothing outside `core/search` reads the score; `rankKey` stays comparable with `==` | An exported rank type — no caller |
| D-8 | A match line (snippet) is given when the hit's role is body, in place of `matchSnippetForField`'s name list | The role is the body list; a new body field gets its line from its role | Keep the name list — a second list beside the registry |
| D-9 | Fields keep no column slot: `fieldValuesForKind` stays a per-kind switch | [Search kinds should own their columns](../../../ideas/search-index-followups.md#search-kinds-should-own-their-columns) is pulled in with the next searchable kind, which this PR is not; no behavior here needs it | Move column mapping into `MatchField` now — a refactor beside a ranking fix |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `FieldRole` *(new)* and `RoleBody`, `RoleDescriptor`, `RoleOtherName`, `RoleTitle` (1–4, zero = no match) | type, consts in `registry.go` | `FieldWeight.Weight` | Replaces it: a weight is a score input |
| `MatchField{Name string; Role FieldRole}` *(new)* | type in `registry.go` | `FieldWeight` | Renamed with the field it now holds; `KindSpec.Fields` becomes `[]MatchField` |
| `fieldMatch{share, cover float64; role FieldRole}` *(new)* | type in `registry.go` | the `score` float `scoreFields` returns | What the matcher measures, before kind keys |
| `matchFields(spec, values, q) (m fieldMatch, field, snippet string)` | func in `registry.go` | `scoreFields` | `scoreFields` renamed and returning `fieldMatch`; snippet per D-8 |
| `rankKey{fieldMatch; named, section bool; priority int}` and `(rankKey) less(rankKey) bool` *(new)* | type, method in `fts.go` | `applyScoreMix`, `sortHits`'s score compare; `conclusionsummaries.ListKey.Less` (the name) | Holds D-2's keys in one place |
| `conclusionsummaries.TitleListKey(title, ref string) ListKey` | func in `core/database/conclusionsummaries/order.go` | `titleListKey` | Exported (renamed) so search ties sort as the lists do; `core/search` already depends on the package through `searchindex`, which does not import `core/search` |
| `inSection(spec KindSpec, section string) bool` | func in `registry.go` | `contextMultiplier` | Renamed; returns the key, not 1.1 |
| `bestFuzzyFieldScore(spec KindSpec, values, tokens) (sim float64, field MatchField)` | func in `fuzzy.go` | itself | Loops over `spec.Fields` whose name is `title`, `label`, `ref` or `key` (its set today) and returns the field, role included; its caller passes `kindSpec(d.kind)` and skips a row whose kind has no spec; `docRow.fuzzyReason` becomes `fuzzyField MatchField` |
| `FuzzyShortlist` | var in `registry.go` | `FuzzyWeights` | Renamed: without `ScoreScale` it holds two gates and a cap, no weight |

Registry roles, the whole table:

| Kind | title | ref | label | other | key | description | notes, metadata, filename |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `source` | Title | Title | — | — | — | Descriptor | Body |
| `source_type`, `metadata_field` | — | — | Title | — | Descriptor | Descriptor | — |
| `evidence_graph` | Title | Title | — | — | — | Descriptor | — |
| person, event, place, organization (`handle` in `init`) | Title | Title | — | OtherName | — | — | — |

Field declaration order stays as today (it decides D-6).

**Builds on.** The registry in `core/search/registry.go` (`KindSpec`, `Priority`, `ContextSections`, `Words`); `readKindWords`; `valuecompare.TextKey` keys.
**Deletes.** `FTSBM25Weights`, `RefBoostWeights`, `refBoostFor`, `ScoreMix`, `applyScoreMix`, `maxKindPriority`, `KindSpec.ContextBoost` (and its `1.1` values), `FuzzyWeights.ScoreScale`, `contextMultiplier`, `absFloat`, `docRow.ftsRank`, `docRow.hasFTS`, `FieldWeight`, `scoreFields`, `Hit.Score`, `sortHits`'s `named` parameter, the `bm25(...)` select in `mergeFTS`, `TestKindPriorityIsATenthOfTheScore`, `matchSnippetForField`, the `export_test.go` helper `TitleListKey`, `refMatchTier` with its consts and `betterRefMatch` (a ref-path document never reaches `mergeFTS`; `docRow.fromRef bool` replaces `refMatch`).
**Next adds.** A new searchable kind declares roles, never weights, and pulls in [Search kinds should own their columns](../../../ideas/search-index-followups.md#search-kinds-should-own-their-columns). Splitting the secondary column (Out) also needs new `searchindex` tags, `fieldValuesForKind` cases and `alternateMatch` lines, then two roles in `handle`.

### Reach

None — no new path into existing code; hits reach the same views in a new order.

### Scale

No write changes. Per candidate, `matchFields` adds one rune count per matched field and one title collation key per hit; `mergeFTS` drops `bm25`. STEP-5 records the benchmark before and after; no budget is set.

### Edges

- **Assumptions.** `sort.SliceStable` needs a strict weak order: every key is a bool, int or float in [0, 1] with no NaN (a field key is never empty when it contains a query key, and the share's denominator is the non-empty key list), and `TitleListKey` ends in the ref, unique per record for the kinds that have one; for the kinds with no ref (source types, fields) the hit ID ends the order (T-4). `limit` truncates after the sort, as today.
- **Neighbors.**
  - One query word in the title, another in the description: share 1, role title, cover from the title (T-7 "James Robins").
  - Both words in a note outrank one word in a title (share first, map row; T-9).
  - A query word repeated ("Robins Robins") counts once in cover and twice in the share's denominator, as today (T-6).
  - In the Sources section a source title outranks a person title of the same share, never a person title over a source description (T-4).
  - A typo-only hit ranks below every hit that holds a query word, whatever its kind (T-8).
- **Removed inputs.** BM25 also counted repetition and field length. Repetition no longer counts; length is the cover key.
- **Real data.** The registry is the whole table (Codebase fit). T-7 runs the dogfood queries over the fixture; the seeded "URL" field (description "https://example.org/calder/1880") is the manual check's case.
- **Untrusted size.** No new dimension: the query's words are capped by S18-21Q, not here.

### Schema

None — no catalog change; the documents and `ProjectionVersion` stay.

### Go core

| Package | Change |
| --- | --- |
| `core/search/registry.go` | Roles, `MatchField`, `fieldMatch`, `matchFields`, `inSection`, `roleOf` (Codebase fit); registry entries declare roles; knobs deleted |
| `core/search/fts.go` | `Search` builds a `rankKey` per hit (D-4 for ref, typo and floor hits); `sortHits(hits)` orders by `rank.less`, then `Kind`, then `titleKey.Less`; `mergeFTS` selects `docColumns` alone |
| `core/search/refpath.go` | `refBoostFor`, `refMatchTier`, `betterRefMatch` deleted; `lookUpRefDocs` sets `fromRef` |
| `core/search/fuzzy.go` | `bestFuzzyFieldScore` per Codebase fit |
| `core/database/conclusionsummaries/order.go` | `titleListKey` → `TitleListKey`, its callers renamed |
| `core/search/search.go` | `Hit.Score` → `rank rankKey`, `titleKey conclusionsummaries.ListKey` |

```go
// less reports whether a ranks ahead of b: D-2's keys in order, higher first.
func (a rankKey) less(b rankKey) bool
```

### FFI

None — `hitToProto` never read the score.

### macOS

None — Swift draws hits in the order sent; `FakeStore` ranks nothing.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — The defect, red**
Files: `core/search/search_test.go`, `core/search/handles_test.go`.
Do: add T-1 and T-3 on `main`'s code. STEP-1 to STEP-3 are one commit, made when STEP-3's check passes; no commit before it.
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'TestATitleWordOutranksARareDescriptionWord|TestHandleSearchReadsTheKindWord' ./core/search/` fails on both, each on the order it asserts.

**STEP-2 — Fields declare roles; the matcher measures share, role and cover**
Files: `core/search/registry.go`, `core/search/fts.go`, `core/search/search_test.go`. Skill: `add-searchable-kind`.
Do: add `FieldRole`, `MatchField`, `fieldMatch`; rename `scoreFields` → `matchFields` per D-5, D-6 and D-8; declare every registry field's role (Codebase fit table) and drop the weights. Until STEP-3, `Search` takes `m.share` where it took the summed score. Rename `TestScoreFieldsJoinsWordBreaks` → `TestMatchFieldsJoinsWordBreaks` and `BenchmarkScoreFieldsSource` → `BenchmarkMatchFieldsSource`; add T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'TestMatchFields' ./core/search/` passes. Ordering tests may fail until STEP-3.

**STEP-3 — Hits sort by rank; BM25 leaves**
Files: `core/search/fts.go`, `core/search/search.go`, `core/search/refpath.go`, `core/search/fuzzy.go`, `core/search/fuzzy_test.go`, `core/search/registry.go`, `core/search/search_test.go`, `core/search/handles_test.go`, `core/database/conclusionsummaries/order.go`, `core/database/conclusionsummaries/export_test.go`.
Do: export `TitleListKey` and delete the test helper of the same name in `export_test.go` (`TestListKeysFile` then calls the real function); add `rankKey` and `less` (D-2); build each hit's rank and its title key, `TitleListKey(d.displayTitle, d.displayRef)`, in `Search` (D-4); `sortHits(hits)` per §6 Go core; replace `contextMultiplier` with `inSection`; `bestFuzzyFieldScore` and `FuzzyShortlist` per Codebase fit; delete everything in Deletes. Rewrite T-4, T-5, T-10 and rename T-11 in this step, so the package's tests compile.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/search/... ./core/database/conclusionsummaries/... ./api/ffi/...` passes, T-1 and T-3 included; `rg -n 'bm25|ScoreMix|RefBoostWeights|FTSBM25Weights|ContextBoost:|\.ContextBoost|ScoreScale|scoreFields|FuzzyWeights|refMatchTier|matchSnippetForField|titleListKey' core api` and `rg -n '\.Score\b|Score:' core/search api/ffi` print nothing (Go comments that name a deleted symbol are reworded).

**STEP-4 — The rest of the order, pinned**
Files: `core/search/search_test.go`, `core/search/handles_test.go`.
Do: add T-2, T-7, T-8, T-9.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/search/...` passes.

**STEP-5 — Before and after**
Files: none committed.
Do: a throwaway `zz_probe_test.go` in `core/search` builds T-7's fixture (copied, as T-7 is not on `main`) and prints the top ten hits (kind, title, reason) for T-7's queries. Run it with `CGO_ENABLED=1 go test -tags fts5 -count=1 -v -run TestZZProbe ./core/search/` in a `git worktree` of `main` and on the branch; delete both copies. Benchmarks: `CGO_ENABLED=1 go test -tags fts5 -run '^$' -bench BenchmarkScoreFieldsSource ./core/search/` in the `main` worktree, `-bench BenchmarkMatchFieldsSource` on the branch.
Check: both tables and both benchmark lines are in the PR body; `git status` shows no probe file.

**STEP-6 — Docs and version**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (`MARKETING_VERSION`, every occurrence) to 0.71.3; `docs/deployment-plan/archive/spike-3/omnibar-search.md` (every passage that teaches weights, a score or a boost: the goal's "Weighted field matching" and "boost kinds"; "register fields, weights" under the stack rules; the pipeline sketch's "90% text + 10% kind priority" line; the Registry table's **Weights** row; "weighted lower than title/ref" and "with lower weights" under associated entities; the results row's "ordered by engine score"; the resolved decisions on context ranking, multi-word queries and field weights; § Ranking and context; § Multi-word queries: the candidate table's "Why it ranks", the Product rule, and the Example ordering rewritten by D-2, where Person "John Smith" now ranks before Source type "Birth certificate"), `.agents/skills/add-searchable-kind/SKILL.md` (frontmatter "field weights", the checklist's "fields + weights" line, the checklist's "ContextSections for ranking boosts" line, the `Fields`, `ContextSections`, `ContextBoost`, `Priority` rows, "Keep weights", "Global knobs", the Tests table's "Ranking" line, `FuzzyWeights` → `FuzzyShortlist`), `.cursor/rules/searchable-kinds.mdc` ("weights"), `completed.md`, `deployment-plan.md` (map row), this plan.
Do: the contract states D-2's order and D-3's roles in place of the `score = text × …` formula; the skill teaches roles; the DoD lines.
Check: `python3 scripts/check-guidance-names.py` and `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-17/prs/S17-20-search-without-word-rarity.md` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

All in `core/search`, table-driven where the cases share a shape.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `search_test.go` `TestATitleWordOutranksARareDescriptionWord` *(new)* | AC-1.1's fixture → hits 0–29 are the Robins Sources, hit 30 "Quiet title". Red on `main` | AC-1.1, D-2 |
| T-2 | Go | `search_test.go` `TestADescriptionMatchRanksBelowTitles` *(new)* | AC-1.2's fixture (`runFieldCreate` "Homepage"), section Metadata and none → both Sources before the field | AC-1.2, D-3 |
| T-3 | Go | `handles_test.go` `TestHandleSearchReadsTheKindWord` | Last subtest, "a title match outranks the named kind's other name", on its own `newHandleFixture(t)`: `f.person("Robins")`, `f.organization("Jones", "Robins Farm")` (the first name titles it, as in `TestHandleSearchFindsOrganizations`); "Robins org" → the person, then the organization. Red on `main`. The existing subtests stay | AC-3.1, AC-3.2, D-2 |
| T-4 | Go | `search_test.go` `TestRankOrdersKeyByKey` *(new; replaces `handles_test.go` `TestKindPriorityIsATenthOfTheScore`)* | Pairs of `rankKey`, the first `less` than the second (hand-built hits set `titleKey` themselves): share 1 role body over share 0.5 role title; role title over role other name with `named`; `named` over `section`; `section` over priority 4; priority 4 over priority 1 with cover 1; cover 0.6 over 0.5. Then `sortHits` on seven hits whose ranks are equal except `priority`, the raw `kindSpec(kind).Priority` → person, event, organization, place, source, evidence_graph, source_type; equal ranks of one kind: "émile Robins" before "Zoe Robins" (collated, not bytewise), and two "Robins" by ref | D-2, D-4 |
| T-5 | Go | `handles_test.go` `TestSimilarTitlesRankThePersonAheadOfTheSource` | Body rewritten: "Robins" → person "James Robins", place "Robins", Source "Robins parish", in that order | AC-1.3, D-2 |
| T-6 | Go | `search_test.go` `TestMatchFieldsMeasuresCover` *(new)* | Source spec: title "Robins", query robins → share 1, role title, cover 1; title "Robins Family Bible" → cover 6/17; "rob robins" on "Robins" → cover 1 (capped); "robins robins" on "Robins Bible" → share 1, cover 6/11; description only → role descriptor, reason `description`; notes and filename → role body, reason `notes`; no match → zero `fieldMatch`, reason "" | D-3, D-5, D-6 |
| T-7 | Go | `handles_test.go` `TestDogfoodQueriesRank` *(new)* | Fixture: persons "James Robins", "Mary Robins"; organization "Robins"; Sources (type `seedType` "Book") "Robins Family Bible", "Letters to James" (description "From the Robins line"); field "Homepage" (description "the family website, such as example.org"). Asserts the order of the fixture's records among the hits, ignoring others: "Robins" → Mary Robins, James Robins, Robins, Robins Family Bible, Letters to James. "Robins org" → Robins, Mary Robins, James Robins, Robins Family Bible, Letters to James. "James Robins" → James Robins, Letters to James, Mary Robins, Robins, Robins Family Bible. "Robins Family Bible" → Robins Family Bible, Mary Robins, James Robins, Robins, Letters to James, Homepage. "Homepage" → Homepage. "example" → Homepage | AC-1.3, D-2, D-5 |
| T-8 | Go | `search_test.go` `TestATypoOnlyHitRanksBelowAWordMatch` *(new)* | Sources "Ilminster parish register" and "Ilminstr notes"; query "Ilminstr" → "Ilminstr notes" (holds the typed word), then "Ilminster parish register" (typo only) | D-4 |
| T-9 | Go | `search_test.go` `TestAFullerShareOutranksABetterField` *(new)* | Source "Quiet title" with the note "John Smith"; Source "John Jones"; query "John Smith" → "Quiet title" (both words, in a note), then "John Jones" (one word, in the title) | D-2 (share first) |
| T-10 | Go | `search_test.go` `TestSearchRanksTitleOverDescriptionAndMapsLocation`, `TestShorterTitleOutranksALongerTitle`, `TestTighterTitleOutranksALongerExactTitle`, `TestFoldedQueryScoresLikeExact`, `TestMatchFieldsJoinsWordBreaks` | `Score` compares become `hits[0].rank.less(hits[1].rank)`; the folded test asserts equal ranks; the word-break test asserts share 1 and role title | AC-2.1, AC-2.2, AC-2.3 |
| T-11 | Go | `search_test.go` `TestTheSectionSortsItsKindFirst` (renamed from `TestContextBoostPrefersMatchingSection`, body unchanged) | As today | D-2 |

`TestExactRefIsTopHit`, `TestPrefixRefPromotesSource` and the rest of `core/search` pass unchanged.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/search` (order assertions), `api/ffi/handlers` search tests.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes; T-1 and T-3 shown red on main
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no UI change)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated): not gated
- [ ] Domain doc updated: omnibar-search.md § Ranking and context and § Multi-word queries; add-searchable-kind; searchable-kinds.mdc
- [ ] PR description: what shipped, AC evidence, STEP-5's before and after tables and benchmarks, deviations, manual check
```

## 10. Manual check

On the dogfood project, in the omnibar, from the Persons list (no kind is lifted by the section):

1. Type "Robins". Records titled with Robins lead: persons, then events, then organizations and places, then Sources, shorter titles first within each; records holding Robins only in another name, a description or a note follow. From the Sources list, the Sources titled with Robins lead instead.
2. Type "Robins org". The Robins organizations lead, then the same order as step 1.
3. Type "James Robins". James Robins leads; records holding only one of the words follow every record holding both.
4. Type a Source's full title. That Source is first.
5. Type "URL". The URL metadata field is listed. Type "Robins example": the URL field (its description holds "example.org") ranks below every record titled Robins.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Kind priority above cover puts a long person title before a short place title | D-2's order (map row); T-5 pins it |

**Stop and report if:**

- T-1 or T-3 passes on `main`'s code: the fixture does not show the defect, and the plan's account of today's order is wrong.
- A test outside §8 needs an expected order that D-2 does not produce, and the old order looks right for the researcher: report the test and both orders.
- `hitToProto` or any code outside `core/search` reads `Hit.Score`.
- T-7's "Robins" order cannot hold without a role or key not in D-2 or D-3.

## 12. Open questions

None.

## 13. PR

**Title:** S17-20 — Search ranks without word rarity
**Body:** objective in one sentence; what shipped against each US; AC evidence; STEP-5's before and after tables and benchmarks; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-20-search-without-word-rarity.md`.
