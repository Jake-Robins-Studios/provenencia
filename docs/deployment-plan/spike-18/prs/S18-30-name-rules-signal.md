# S18-30 — Name formats and aliases update from a signal

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 9 — Guidance and gates
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR touches Go, one Swift enum case nothing draws, and guidance)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-30-name-rules-signal`
**Version bump:** none — nothing writes the name tables after create, so the shipped app behaves the same ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit H14](../app-audit.md#h14--skills-teach-the-wrong-write-and-cache-patterns), audit L39 (part); working rule (Batch 9) "Every cache updates from a signal; none is dropped by hand"; bar 17's second clause; [`docs/catalog-caches.md`](../../../catalog-caches.md); [`core/database/effects/README.md`](../../../../core/database/effects/README.md)
**Planned:** 2026-12-06 against `main` @ `be44598`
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

The alias index (`namealiases.index`) and the default name format (`nameformats.default`) are the only cache entries a writer must drop by hand: each package exports an `Invalidate` that nothing in production calls, and the name tables are `Unaudited` in the effects registry, so a write to them reports nothing. This PR gives the name tables a catalog-wide list, `name_rules`, and both entries drop on it; the match index and the Evidence layers follow through their `DerivedFrom`. Both `Invalidate` functions and the unused `AddProductNicknames` go, and the skill and caches doc that teach the hand drop say what the code does. Audit H14; working rule (Batch 9) "Every cache updates from a signal".

**Why now.** Nothing writes these tables after create today. The signal exists so the first name format or alias editor reports its change through `writes.Run` like every other write, instead of remembering a call.

**What stays.** Install, Load, Warm, `Rules`, `LoadFor` and what every read returns. The tables' schema. The match index rebuild a name rules change causes is the first editor's to weigh.

## 2. User stories

**US-1.** As a contributor writing the first name format or alias editor, when my write returns its row changes through `writes.Run`, the alias index, the default name format and everything derived from them drop, so I call nothing by hand.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A warmed catalog with a proposal made; a `writes.RunChanges` that inserts a `name_alias_members` row and returns a `name_alias_table` update of its table | `namealiases.Index`, `nameformats.Default` and `promotealign.MatchIndex` hold nothing; no Evidence layer or candidates key is held |
| AC-1.2 | The same catalog; a `writes.RunChanges` that updates a `name_format_profiles` row's label and returns a `name_format_profile` update | The same three entries and the two keyed entries hold nothing |
| AC-1.3 | The same catalog; `Graph.OnCommit` with `Lists: [property_vocabulary]` (a vocabulary commit, no name table) | `namealiases.Index` and `nameformats.Default` are still held; the match index drops (it is derived from the vocabulary) |
| AC-1.4 | `Graph.OnCommit` with a set holding `Structure` and `name_rules` | `namealiases.Index` and `nameformats.Default` hold nothing |
| AC-1.5 | `effects.Resolve` on a `name_alias_table` update, and on a `name_format_profile` create | `Lists` is `[name_rules]` for each |

**US-2.** As a contributor, the skills and the caches doc name the signal, not a function to call.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `rg -n "func Invalidate" core` | No hit |
| AC-2.2 | `rg -n "Invalidate\b\|AddProductNicknames" .agents .cursor docs/*.md core --glob '!*_test.go'` | No hit naming the removed functions |

## 3. Scope

| In | Covered by |
| --- | --- |
| `effects.ListNameRules` and its Swift `CatalogList` case | STEP-1, AC-1.5 |
| `name_alias_tables` and `name_format_profiles` become audited entries that move `name_rules` | STEP-1, AC-1.5 |
| Both whole entries drop on `name_rules`; a `Structure` commit still reaches catalog-lifetime entries | STEP-2, AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| `namealiases.Invalidate`, `nameformats.Invalidate`, `AddProductNicknames` and its helpers go; the `Begin` guard row goes | STEP-3, AC-2.1 |
| Tests that called `Invalidate` use the signal or drop the entry directly | STEP-3, STEP-4 |
| `use-catalog-session` line 62, `catalog-caches.md` rows, `add-seeded-vocabulary`, `seeded-vocabulary.md`, effects README, package docs | STEP-5, AC-2.2 |

| Out | Home |
| --- | --- |
| A name format or alias editor | not planned |
| The app reloading `WorkspaceSession.nameFormat`, the Conclusion lists or any page on `name_rules` | the first name format editor's plan; not planned |
| The stored Conclusion summary rows (`displays`), which read the name format and do not drop on `name_rules` | the first name format editor's plan; not planned |
| Audit entries of their own for the facet tables and `project_settings` (D-2) | not planned |
| Folding the vocabulary's special case in `OnCommit` into the same list mechanism | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Effects | `core/database/effects/registry.go` `registry` (lines 595–604) | The seven name tables and `project_settings` are `{Unaudited: true}`: a write to them resolves no list and sends no notice |
| Effects | `core/database/effects/registry.go` `Lists`, `List` constants | Six lists; none for the name tables |
| Effects | `core/database/effects/registry.go` `Effect.validate` | An `Unaudited` entry may declare only `Search` |
| Write path | `core/writes/run.go` `RunChanges` | A batch of only `Unaudited` changes records no revision and notifies no listener, so `graphcache.OnCommit` never sees it |
| Cache | `core/database/namealiases/namealiases.go` `Index` (`init`), `Invalidate` | Catalog-lifetime whole entry with no Apply; `Invalidate` drops it by hand and has no production caller |
| Cache | `core/database/nameformats/nameformats.go` `Default` (`init`), `Invalidate`, package doc | Same shape; the package doc tells a future writer to call `Invalidate` |
| Cache | `core/database/graphcache/commit.go` `OnCommit` | A `Structure` set calls `g.Drop()` and returns before `applyEntries`, so a catalog-lifetime entry never sees that commit |
| Cache | `core/database/graphcache/cache.go` `DropNamedGraphs`, `DropDeletedGraphs` | Exported Apply helpers for keyed entries; none for a whole entry |
| Derived | `core/database/promotealign/index.go` `MatchIndex`; `core/database/evidencelayer/evidencelayer.go` `Layers` | `DerivedFrom` `namealiases.Index` and/or `nameformats.Default`: they empty when those drop. Correct as is |
| Unused | `core/database/namealiases/add.go` `AddProductNicknames`, `NicknameAdd`, `productNicknames`, `addProductNicknames`, `memberSet`, `loadMemberSets`, `tokenSet`, `supersetCount`, `isSubset`, `setContains`, `soleSmallerSet`, `insertMissing`, `insertNicknameTable` | No production caller; commits through `db.Begin()`. `insertSet`, `aliasTokens` and `valueWords` in the same file are used by `Install` |
| Guard | `core/writes/begin_test.go` `beginRows` row `core/database/namealiases/add.go#AddProductNicknames` | `{beginSetup, "no caller; S18-30 deletes it"}`; the stale check fails once the function goes |
| Swift | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogList` | Mirrors `effects.Lists`; `api/ffi/swift_vocabulary_test.go` "catalog-wide lists" holds the two equal |
| Docs | `.agents/skills/use-catalog-session/SKILL.md:62` | "a writer calls the owning package's `Invalidate`" |
| Docs | `docs/catalog-caches.md` rows `namealiases.index`, `nameformats.default`, Swift row "Name format" | "none; `Invalidate` drops it"; the Swift row says "a name format write" updates it, which nothing does. "Known exceptions: None" is false until this PR |
| Docs | `docs/seeded-vocabulary.md:563`, `.agents/skills/add-seeded-vocabulary/SKILL.md:31` | Name `Invalidate` and `AddProductNicknames` |
| Docs | `core/database/effects/README.md:17` | Lists the six lists |
| Tests | `core/database/namealiases/namealiases_test.go` `TestWarmHoldsAliasTablesUntilInvalidated`, `TestAddProductNicknamesFillsAnEmptyCatalog`, `TestAddProductNicknamesGrowsTheShortList`, `TestWarmClosedCatalog` | Call `Invalidate` or `AddProductNicknames` |
| Tests | `core/database/nameformats/nameformats_test.go` `TestWarmClosedCatalog` | Calls `Invalidate` on a closed catalog |
| Tests | `core/database/promotealign/memo_test.go` `TestEntriesFollowSignals` "a name format change" (line 290), the warm-fixture case "a name format change" (line 837) | Call `nameformats.Invalidate` to stand for a name format write |
| Tests | `core/database/evidencelayer/evidencelayer_test.go` "a name format change empties it" (line 145) | Same |
| Tests | `core/database/promotealign/bench_test.go` `BenchmarkCacheSizes` (707–708), `core/database/conclusionsummaries/placechains_test.go` (786) | Call `Invalidate` to empty the entries before a measured fill |
| Tests | `core/database/effects/lists_test.go` `TestResolveLists` | Table of changes → lists |

**Precedent.** The vocabulary commit is the same shape one level up: `ListPropertyVocabulary` on the vocab entries, and `OnCommit` empties what is derived from the vocabulary; the tests stand a commit up with `OnCommit(effects.Commit{…Lists: …})` (`memo_test.go:283`). Copy that for the tests. Facets reported as their parent's change: `name_value_parts` stays `Unaudited` and a parts write is a `name_value` change. Copy that for D-2.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The signal is a catalog-wide list, `ListNameRules = "name_rules"`, last in `Lists`, with its Swift `CatalogList` case | A name format or alias table is a catalog-wide fact no row id names: the definition of a `List`; the client will need it to reload names | A Set field read only by graphcache — a second mechanism for the same kind of fact |
| D-2 | Only `name_alias_tables` (`Entity: "name_alias_table"`) and `name_format_profiles` (`Entity: "name_format_profile"`) become audited entries, each `Lists: []List{ListNameRules}`. The facets and `project_settings` stay `Unaudited`; a write to a facet, or a change of which profile is the default, is reported as a change of its parent table or profile | As `name_value_parts` under `name_value`; facet rows have no 16-byte id `audit.Record` needs | Facet entries — their CASCADE FKs would turn `Audited` and need deleteimpact facet releases for tables nothing deletes |
| D-3 | `graphcache.DropOnList[T any](l effects.List)` *(new)* returns a whole entry's Apply that calls `w.Drop(g)` when `set.Has(l)`; both entries set `Apply` to `DropOnList` over `effects.ListNameRules` | One helper beside `DropNamedGraphs`; `Whole.Drop` already empties every reader | A `WholeEntry` field — new registry surface for two users |
| D-4 | In `OnCommit`'s `Structure` branch, after `g.Drop()`, run `g.applyEntries(nil, set, nil)` before `verifyIfSet` | `Drop` keeps catalog-lifetime entries, so they must still see the commit; after `Drop` only those are held | A name-rules special case in `OnCommit` |
| D-5 | `add.go` is deleted; `insertSet`, `aliasTokens` and `valueWords` move to `namealiases.go` beside `Install`, unchanged | They are `Install`'s helpers; everything else in `add.go` dies with `AddProductNicknames` | Keeping `add.go` for three helpers — its name says what is gone |
| D-6 | Tests that stood for a name format write call `OnCommit` with a `name_rules` set; tests that only reset before a measured fill call `namealiases.Index.Drop(c.Graph())` / `nameformats.Default.Drop(c.Graph())` | The first exercise the signal; the second are not about a write (map scope) | — |
| D-7 | `TestWarmClosedCatalog` in both packages keeps its `Warm` check and loses the `Invalidate` check | `Warm` still exists | — |
| D-8 | The `name_rules` doc comment says what moves it and that nothing in the app follows it yet; the Swift case says the same | No key follows it until an editor exists (Out) | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.ListNameRules` *(new)* | const | `ListPropertyVocabulary` | A different fact; a list per fact is the registry's shape |
| `CatalogList.nameRules` *(new)* | Swift case | `CatalogList.counts` | Mirror required by the parity test |
| `graphcache.DropOnList` *(new)* | func | `graphcache.DropNamedGraphs` | That one is keyed and reads graph ids |
| `TestNameRulesDropTheirEntries` *(new)* | test | `TestEntriesFollowSignals` (`memo_test.go`) | Its `none` helper checks keyed entries only; this one checks the whole entries through a real write. It reuses `newEntriesWorld` |

**Builds on.** The effects registry's lists (`effects.Lists`, `Effect.Lists`), the graphcache registry's `Apply` and `DerivedFrom`, the parent-carries-facet pattern of `name_values`.
**Deletes.** `namealiases.Invalidate`; `nameformats.Invalidate`; `core/database/namealiases/add.go` with every symbol §4 lists as unused; the `begin_test.go` row for it; `TestAddProductNicknamesFillsAnEmptyCatalog`, `TestAddProductNicknamesGrowsTheShortList`, and any `namealiases_test.go` helper left with no caller once they go (`rg -w` each helper they use).
**Next adds.** A name format or alias editor returns a `name_format_profile` or `name_alias_table` change through `writes.Run` and gets the drop; its client side follows `.list(.nameRules)`. A third catalog-lifetime entry that reads catalog-wide rows uses `DropOnList`.

### Reach

None — no write reaches the name tables today; the new `Structure` branch call reaches only catalog-lifetime entries, and the two that exist gain Apply in this PR.

### Scale

At the map's Scale (16,000 persons): a `name_rules` commit drops the alias index (0.77 MB), the name format (1.5 KB) and, through `DerivedFrom`, the match index (111.7 MB, rebuilt on the next proposal), every Evidence layer and every candidates key. No write makes that commit in this PR; the editor's plan weighs it (working rule). A commit without `name_rules` costs one `set.Has` per held name entry.

### Edges

- **Assumptions.** `applyEntries` runs in registration order and skips an entry no longer held; both name entries register before `MatchIndex` and `Layers` (their `DerivedFrom` requires it), so a drop empties the readers before their own Apply would run. T-3 holds it.
- **Neighbors.** A vocabulary commit drops the match index but not the catalog entries (AC-1.3, T-3). A `Structure` commit with `name_rules` drops them (AC-1.4, T-3); a `Structure` commit without it keeps them (T-3).
- **Removed inputs.** None — no row is decided, excluded or deleted by this PR.
- **Real data.** None — no table-driven rule changes.
- **Untrusted size.** None — no new list is read.

### Schema

None — no catalog change; the tables keep their buckets and FKs.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `ListNameRules List = "name_rules"` *(new)*, appended to `Lists`; doc per D-8. Registry: the two entries of D-2. `README.md` names the list |
| `core/database/graphcache` | `func DropOnList[T any](l effects.List) func(g *Graph, w Whole[T], roots [][]byte, set effects.Set) error` *(new)* in `cache.go` beside `DropNamedGraphs`. `OnCommit` per D-4 |
| `core/database/namealiases` | `Index` gets `Apply` = `DropOnList` over `effects.ListNameRules` (type `valuecompare.AliasIndex`); `Invalidate` goes; D-5; package doc: a write reports a member or role as a change of its table, and the index drops on `name_rules` |
| `core/database/nameformats` | `Default` gets `Apply` = `DropOnList` over `effects.ListNameRules` (type `Loaded`); `Invalidate` goes; package doc: a write reports a part, role, weight or default switch as a `name_format_profile` change, and the entry drops on `name_rules` |
| `core/writes` | `begin_test.go`: the `add.go#AddProductNicknames` row goes |

### FFI

None — `WriteEffects.lists` already carries any list string; no proto change.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| `case nameRules = "name_rules"` *(new)* | `CatalogList` | `macos/App/Features/Workspace/Session/CatalogMutation.swift` | After `counts`; doc per D-8. No descriptor follows it |

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The list and the two entries**
Files: `core/database/effects/registry.go`, `core/database/effects/lists_test.go`, `macos/App/Features/Workspace/Session/CatalogMutation.swift`. Skill: `add-audit-scope`.
Do: D-1, D-2, D-8. Add T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/ ./core/database/audit/ ./core/database/deleteimpact/ ./api/ffi/` passes.

**STEP-2 — Both entries drop on the list**
Files: `core/database/graphcache/cache.go`, `commit.go`, `core/database/namealiases/namealiases.go`, `core/database/nameformats/nameformats.go`.
Do: D-3, D-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/graphcache/ ./core/database/namealiases/ ./core/database/nameformats/` passes.

**STEP-3 — The hand drops go**
Files: `core/database/namealiases/add.go` (deleted), `namealiases.go`, `namealiases_test.go`, `core/database/nameformats/nameformats.go`, `nameformats_test.go`, `core/writes/begin_test.go`.
Do: D-5, D-7; delete `Invalidate` in both packages; T-4; delete the two `AddProductNicknames` tests and their orphan helpers; drop the guard row.
Check: `rg -n "func Invalidate|AddProductNicknames" core` finds nothing; `CGO_ENABLED=1 go test -tags fts5 ./core/database/namealiases/ ./core/database/nameformats/ ./core/writes/` passes.

**STEP-4 — The other callers use the signal**
Files: `core/database/promotealign/memo_test.go`, `bench_test.go`, `core/database/evidencelayer/evidencelayer_test.go`, `core/database/conclusionsummaries/placechains_test.go`.
Do: D-6; T-2, T-3, T-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ ./core/database/evidencelayer/ ./core/database/conclusionsummaries/` passes, and `CGO_ENABLED=1 go test -tags fts5 -run XXX -bench BenchmarkCacheSizes -benchtime 1x ./core/database/promotealign/` compiles and runs.

**STEP-5 — Docs**
Files: `.agents/skills/use-catalog-session/SKILL.md` (line 62: a write to a name alias table or name format profile reports `name_rules` and both entries drop on it; the next read rebuilds them), `docs/catalog-caches.md` (the two rows' Updated by: "Apply drops it on `effects.Set.Lists` `name_rules` (`DropOnList`); its readers follow through `DerivedFrom`"; the Swift "Name format" row's Updated by: "none: loaded at open; `name_rules` is the signal an editor follows"), `docs/seeded-vocabulary.md:563`, `.agents/skills/add-seeded-vocabulary/SKILL.md:31` (the index drops on `name_rules`; the `AddProductNicknames` sentences go), `core/database/effects/README.md:17` (add `name_rules`), `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-guidance-names.py` passes; `CGO_ENABLED=1 go test -tags fts5 ./core/catalogsession/` passes (the caches doc test).

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Drop the name caches on a name rules write.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/lists_test.go` `TestResolveLists` | New rows: `name_alias_table` update → `[name_rules]`; `name_format_profile` create → `[name_rules]`; `name_alias_table` update then `source_type` create → `[source_vocabulary, name_rules]` | AC-1.5, D-1, D-2 |
| T-2 | Go | `core/database/promotealign/memo_test.go` `TestEntriesFollowSignals` subtest renamed "a name rules commit", and the warm-fixture case of the same name | `OnCommit` with `Lists: [name_rules]` → `none` holds | D-6 |
| T-3 | Go | `core/database/promotealign/memo_test.go` `TestNameRulesDropTheirEntries` *(new)*, table-driven on `newEntriesWorld`, asserting `namealiases.Index.Peek`, `nameformats.Default.Peek`, `promotealign.MatchIndex.Peek` and `KeyCounts` | (a) `writes.RunChanges` (`writes.Op{Action: …, UserID: userID}`, as `titledbyref_test.go` does) inserting a `name_alias_members` row, returning a `name_alias_table` update → all empty; (b) updating a `name_format_profiles` label, returning a `name_format_profile` update → all empty; (c) `OnCommit` with `Lists: [property_vocabulary]` → both name entries held, match index empty; (d) `OnCommit{Structure, name_rules}` → both name entries empty; (e) `OnCommit{Structure}` → both name entries held. Each case asserts the entries were held first | AC-1.1, AC-1.2, AC-1.3, AC-1.4, D-3, D-4 |
| T-4 | Go | `core/database/namealiases/namealiases_test.go` `TestWarmHoldsAliasTablesUntilNameRulesCommit` (renamed) | Each `Invalidate(c)` becomes `c.Graph().OnCommit` with a `name_rules` set; same expectations | D-6 |
| T-5 | Go | `core/database/evidencelayer/evidencelayer_test.go` subtest "a name rules commit empties it" | `commit(t, w, effects.Set{Lists: [name_rules]})` → 0 layers | D-6 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/database/audit` `TestResolversCoverEveryEntityType`, `core/database/deleteimpact` pragma tests, `api/ffi` `TestSwiftVocabularyMatchesGo`, `core/catalogsession` `TestCacheDocListsEveryEntry`, and the verify run (`go-verify`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or command for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: `Invalidate`, `namealiases.Invalidate`, `nameformats.Invalidate`, `AddProductNicknames`, `NicknameAdd` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/` and `L10n.swift` with no hit left naming them; `scripts/check-guidance-names.py` passes
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] catalog-caches.md, use-catalog-session, add-seeded-vocabulary, seeded-vocabulary.md and the effects README updated as STEP-5 says
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. Run Promote on a Source with a proposal: it proposes as before (the warmed alias index and name format are used, and nothing drops them).
2. AC-2.1: `rg -n "func Invalidate" core` prints nothing.
3. AC-2.2: the sweep command in §2 prints no line naming a removed function.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| An audited entry with an `Entity` and no scope trips a registry or audit test | STEP-1 runs `effects`, `audit` and `deleteimpact` first |
| `Whole.Drop` from inside Apply changes what `applyEntries` iterates | It deletes map entries only; the loop checks `held` per entry. T-3 holds it |
| Verify mode fails after a name rules commit | `Check` skips an entry not held; `go-verify` runs T-3 |

**Stop and report if:**

- A test outside §8 fails because a name table entry is now audited (a registry, audit or deleteimpact rule that wants a scope, a Kind or a facet release).
- `TestSwiftVocabularyMatchesGo` needs more than the one `CatalogList` case.
- Running `applyEntries` after `Drop` in the `Structure` branch makes any test other than T-3 change behavior.
- A non-test caller of `Invalidate`, `AddProductNicknames` or an `add.go` helper exists at your base.
- `BenchmarkCacheSizes`' name-entry fill figures change by more than noise after D-6.

## 12. Open questions

None.

## 13. PR

**Title:** S18-30 — Name formats and aliases update from a signal
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-30-name-rules-signal.md`.
