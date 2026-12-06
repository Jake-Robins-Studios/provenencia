# S18-30 — Name formats and aliases update from a signal

**Status:** Landed in [#1175](https://github.com/Jake-Robins-Studios/provenencia/pull/1175) (2026-12-06)
**Landed:** `TestNameRulesDropTheirEntries` installs the name rows (`namealiases.Install`, `nameformats.Install`) in its two write steps, since the warm fixture catalog holds none.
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
**Review:** [`S18-30-name-rules-signal.review.md`](S18-30-name-rules-signal.review.md) — Fits with changes / Ready with changes, 2 rounds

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

The alias index (`namealiases.index`) and the default name format (`nameformats.default`) are the only cache entries a writer must drop by hand: each package exports an `Invalidate` that nothing in production calls, and the name tables are `Unaudited` in the effects registry, so a write to them reports nothing. This PR gives the name tables a catalog-wide list, `name_rules`, and lets a cache entry derive from a list as it derives from the vocabulary; the match index and Evidence layers follow through their own `DerivedFrom`. Both `Invalidate` functions and the unused `AddProductNicknames` go, and the docs that teach the hand drop are corrected.

**Why now.** Nothing writes these tables after create today. The signal exists so the first name format or alias editor reports its change through `writes.Run` like every other write, instead of remembering a call.

**What stays.** Install (still `Install(c) error`, user 2026-12-06), Load, Warm, `Rules`, `LoadFor` and what every read returns. The tables' schema. What a vocabulary commit empties. The match index rebuild a name rules change causes is the first editor's to weigh.

## 2. User stories

**US-1.** As a contributor writing the first name format or alias editor, when my write returns its row changes through `writes.Run`, the alias index, the default name format and everything derived from them drop, so I call nothing by hand.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A warmed catalog with a proposal made; a `writes.RunChanges` that inserts a `name_alias_members` row and returns a `name_alias_table` update of its table (D-2's `members` field) | `namealiases.Index`, `nameformats.Default` and `promotealign.MatchIndex` hold nothing; no `evidencelayer.layers` or `promotealign.candidates` key is held |
| AC-1.2 | The same catalog; a `writes.RunChanges` that updates the default `name_format_profiles` row's label and returns its `name_format_profile` update | The same as AC-1.1 |
| AC-1.3 | The same catalog; `Graph.OnCommit` with `Lists: [property_vocabulary]` | `namealiases.Index` and `nameformats.Default` are still held; the match index holds nothing |
| AC-1.4 | `Graph.OnCommit` with a set holding `Structure` and `name_rules` | `namealiases.Index` and `nameformats.Default` hold nothing |
| AC-1.5 | `effects.Resolve` on a `name_alias_table` update, and on a `name_format_profile` create | `Lists` is `[name_rules]` for each |
| AC-1.6 | A warmed catalog; `Graph.Drop()` (what `DropListeners` runs when a write's after-commit step fails) | `namealiases.Index` and `nameformats.Default` hold nothing; the next `valuerules.Load` reads them again |

**US-2.** As a contributor, the skills and the caches doc name the signal, not a function to call.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `rg -n "func Invalidate" core` | No hit |
| AC-2.2 | `rg -n "namealiases\.Invalidate|nameformats\.Invalidate|AddProductNicknames|NicknameAdd" .agents .cursor docs/*.md core api macos` | No hit outside `docs/deployment-plan/` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `effects.ListNameRules` and its Swift `CatalogList` case | STEP-1, AC-1.5 |
| `name_alias_tables` and `name_format_profiles` become audited entries that move `name_rules` | STEP-1, AC-1.5 |
| A catalog-wide list is a graphcache `Source`; the vocabulary becomes the `property_vocabulary` list source; `Graph.Drop` empties every list-derived entry | STEP-2, AC-1.3, AC-1.4, AC-1.6 |
| Both name entries derive from `name_rules` | STEP-2, AC-1.1, AC-1.2 |
| `namealiases.Invalidate`, `nameformats.Invalidate`, `AddProductNicknames` and its helpers go; the `Begin` guard row goes | STEP-3, AC-2.1 |
| Tests that called `Invalidate` use the signal or drop the entry directly | STEP-3, STEP-4 |
| `use-catalog-session`, `catalog-caches.md`, `add-seeded-vocabulary`, `seeded-vocabulary.md`, effects README, package docs | STEP-2, STEP-5, AC-2.2 |

| Out | Home |
| --- | --- |
| A name format or alias editor | not planned |
| The app reloading `WorkspaceSession.nameFormat`, the Conclusion lists or any page on `name_rules` | the first name format editor's plan; not planned |
| The stored Conclusion summary rows (`displays`), which read the name format and do not drop on `name_rules` | the first name format editor's plan; not planned |
| Audit entries of their own for the facet tables and `project_settings` (D-2) | not planned |
| Converting `nameformats.Install` and `namealiases.Install` to `Install(tx)` through `installSeed` | not planned (user, 2026-12-06) |
| The three unrelated "Invalidate" words in `add-workspace-place` (lines 64, 204) and `review-pr/lenses/maintainability.md:186` | not planned: they name the Swift session's invalidation |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Effects | `core/database/effects/registry.go` `registry` (lines 596–604) | The name tables (`name_value_parts`, the four `name_format_profile*`, the three `name_alias_*`) and `project_settings` are `{Unaudited: true}`: a write to them resolves no list and sends no notice |
| Effects | `core/database/effects/registry.go` `Lists`, `List` constants | Six lists; none for the name tables |
| Write path | `core/writes/run.go` `RunChanges` | A batch of only `Unaudited` changes records no revision and notifies no listener, so `graphcache.OnCommit` never sees it |
| Cache | `core/database/graphcache/cache.go` `Source`, `vocabularySource`, `Vocabulary.source`, `register`, `RegisterKeyed` (the Narrow check) | The vocabulary is the one source that is not an entry; `register` refuses it for a catalog entry |
| Cache | `core/database/graphcache/commit.go` `OnCommit` | `set.Has(ListPropertyVocabulary)` resets the vocabulary and calls `g.readers(vocabularySource, …)`, before the `Structure` early return, which calls `g.Drop()`. No other list reaches an entry |
| Cache | `core/database/graphcache/graph.go` `Drop`, `clear` | `Drop` is `clear`, which keeps catalog-lifetime entries. `core/writes/run.go` `RunChanges` resets the cache with `c.DropListeners()` (`core/database/listen.go`) when `RunAfterCommit` fails, sending no commit; a catalog entry a commit can outdate would stay stale |
| Session | `core/catalogsession/session.go` `WarmOnOpen` doc (lines 80–88); `core/catalogsession/warm_test.go` `TestDoKeepsWarmEntries` rows "drop" and "failed call" | Say and assert that a `Drop` leaves the alias index and name format (`valuerules.Load` issues 0 SELECTs after it) |
| Cache | `core/database/namealiases/namealiases.go` `Index` (`init`), `Invalidate`, package doc (lines 1–7) | Catalog-lifetime whole entry with no `DerivedFrom`; `Invalidate` drops it by hand and has no production caller; the doc names both removed functions |
| Cache | `core/database/nameformats/nameformats.go` `Default` (`init`), `Invalidate`, package doc (lines 1–8) | Same shape; the doc tells a future writer to call `Invalidate` |
| Derived | `core/database/promotealign/index.go` `MatchIndex`; `core/database/evidencelayer/evidencelayer.go` `Layers` | `DerivedFrom` `namealiases.Index` and/or `nameformats.Default`: they empty when those drop. Correct as is |
| Unused | `core/database/namealiases/add.go` `AddProductNicknames`, `NicknameAdd`, `productNicknames`, `addProductNicknames`, `memberSet`, `loadMemberSets`, `tokenSet`, `supersetCount`, `isSubset`, `setContains`, `soleSmallerSet`, `insertMissing`, `insertNicknameTable` | No production caller; commits through `db.Begin()`. `insertSet`, `aliasTokens` and `valueWords` in the same file are used by `Install` |
| Guard | `core/writes/begin_test.go` row `core/database/namealiases/add.go#AddProductNicknames` | `{beginSetup, "no caller; S18-30 deletes it"}`; the stale check fails once the function goes |
| Swift | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogList` | Mirrors `effects.Lists`; `api/ffi/swift_vocabulary_test.go` `TestSwiftVocabularyMatchesGo` "catalog-wide lists" holds the two equal |
| Docs | `.agents/skills/use-catalog-session/SKILL.md:62` | "a writer calls the owning package's `Invalidate`" |
| Docs | `docs/catalog-caches.md:5` (the Rule), rows `namealiases.index`, `nameformats.default`, Swift row "Name format" | The Rule names the vocabulary as the only non-entry source; the two rows say "none; `Invalidate` drops it"; the Swift row says "a name format write" updates it, which nothing does. "Known exceptions: None" becomes true with this PR and stays as written |
| Docs | `docs/seeded-vocabulary.md:563`, `.agents/skills/add-seeded-vocabulary/SKILL.md:21`, `:31`, `:163` | 563 and 31 name `Invalidate` and `AddProductNicknames`; 21 and 163 justify the two `Install(c)` seeds by the tables being unaudited |
| Docs | `core/database/effects/README.md:17` | Lists the six lists |
| Tests | `core/database/namealiases/namealiases_test.go` `TestWarmHoldsAliasTablesUntilInvalidated`, `TestAddProductNicknamesFillsAnEmptyCatalog`, `TestAddProductNicknamesGrowsTheShortList`, `TestWarmClosedCatalog`, helper `setsWithAll` | Call `Invalidate` or `AddProductNicknames`; `setsWithAll` has no other caller |
| Tests | `core/database/nameformats/nameformats_test.go` `TestWarmClosedCatalog` | Calls `Invalidate` on a closed catalog |
| Tests | `core/database/promotealign/memo_test.go` `TestEntriesFollowSignals` "a name format change" (line 290), the warm-fixture case "a name format change" (line 837) | Call `nameformats.Invalidate` to stand for a name format write |
| Tests | `core/database/evidencelayer/evidencelayer_test.go` "a name format change empties it" (line 145) | Same |
| Tests | `core/database/promotealign/bench_test.go` `BenchmarkCacheSizes` (707–708), `core/database/conclusionsummaries/placechains_test.go` (786) | Call `Invalidate` to empty the entries before a measured fill |

**Precedent.** The vocabulary is today's one non-entry `Source`; this PR makes it one case of a list source. The tests stand a commit up with `OnCommit(effects.Commit{Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Lists: …}})` (`memo_test.go:283`). A facet reported as its parent's change: `core/database/namevalues/namevalues.go:178` reports parts as a `name_value` update with a `parts` field.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The signal is a catalog-wide list, `ListNameRules = "name_rules"`, last in `Lists`, with its Swift case; its doc says nothing in the app follows it yet | A name rule set is a catalog-wide fact no row id names: the definition of a `List` | A `Set` field read only by graphcache: a second mechanism |
| D-2 | Only `name_alias_tables` (`Entity: "name_alias_table"`) and `name_format_profiles` (`Entity: "name_format_profile"`) become audited, `Lists: []List{ListNameRules}`. Facets and `project_settings` stay `Unaudited`; a writer reports a facet write as an update of its parent with a field named for the facet (`members`, `roles`; `parts`, `roles`, `weights`), and a default switch as an update of the new default profile with field `default` (`false` → `true`) | The `namevalues` `parts` precedent; facet rows have no 16-byte id | Facet entries: their CASCADE FKs would turn `Audited` and need deleteimpact releases |
| D-3 | An `effects.List` is a `graphcache.Source` through `graphcache.OnList(l)`; `Vocabulary{}` is the `property_vocabulary` list source and stays its only spelling (`OnList` panics on that list and on a list not in `effects.Lists`); `OnCommit` empties the readers of every list in `set.Lists` it knows, skipping any other, before the `Structure` return | One way to derive from a catalog-wide fact, declared in `DerivedFrom`, reaching catalog entries on a `Structure` commit as the vocabulary already does | An `Apply` helper plus a `Structure`-branch call: two shapes for one job |
| D-4 | `register` reads a negative id as a list source; it refuses the vocabulary list for a catalog entry, as today, and allows any other | The vocabulary lives with the graph; the name rules do not | — |
| D-7 | `Graph.Drop` runs `clear` and then empties the readers of every list in `effects.Lists`, so the failure reset reaches any entry a commit could outdate; `OnCommit`'s `Structure` branch calls `clear` | A dropped listener must not keep state a commit outdated (`listen.go`); a `Structure` commit carries its own lists | Keeping `Drop` as is and sending the list part of a failed commit: bends `RunChanges`' failure rule |
| D-5 | `add.go` is deleted; its three surviving helpers move unchanged to `namealiases.go` beside `Install` | Everything else in it dies with `AddProductNicknames` | — |
| D-6 | Tests that stood for a name format write commit `name_rules`; tests that reset before a measured fill keep only their `g.Drop()` | The first exercise the signal; `Drop` now empties both entries (D-7) | — |

**Rules this plan bends.** `add-seeded-vocabulary` (lines 21, 163): a seed runs through `installSeed`, and `nameformats` / `namealiases` keep `Install(c) error` only because their tables were outside audit. D-2 makes the two parent tables audited, so their create-time rows now commit without a revision → the user kept the exception (2026-12-06) → STEP-5 rewords both lines to say the two seeds stay outside `installSeed` by that choice.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `effects.ListNameRules` *(new)* | const | `ListPropertyVocabulary` | A different fact; one list per fact is the registry's shape |
| `CatalogList.nameRules` *(new)* | Swift case | `CatalogList.counts` | Mirror the parity test requires |
| `graphcache.OnList` *(new)*, `listSource` *(new, unexported)* | func | `Vocabulary.source`, `vocabularySource` | Extends it: the vocabulary becomes one list source, and the constant goes |
| `TestNameRulesDropTheirEntries` *(new)* | test | `TestEntriesFollowSignals` (`memo_test.go`) | That test's `none` checks keyed entries; this one checks the whole entries through a real write, on the same `newEntriesWorld` |

**Builds on.** The effects lists (`effects.Lists`, `Effect.Lists`), graphcache's `DerivedFrom` and `readers`, the `namevalues` parent-carries-facet pattern.
**Deletes.** `vocabularySource`; the `Invalidate` lines after `g.Drop()` in `bench_test.go` (707–708, with their comment) and `placechains_test.go` (786, with its comment), since `Drop` now empties both entries; `namealiases.Invalidate`; `nameformats.Invalidate`; `core/database/namealiases/add.go` with every symbol §4 lists as unused; the `begin_test.go` row; `TestAddProductNicknamesFillsAnEmptyCatalog`, `TestAddProductNicknamesGrowsTheShortList` and `setsWithAll` (`insertTable`, `hasSet` and `tableByKey` keep other callers).
**Next adds.** A name format or alias editor returns D-2's change through `writes.Run` and gets the drop; its client side follows `.list(.nameRules)`. Any later entry derived from a catalog-wide list declares `DerivedFrom: OnList(l)`.

### Reach

None — no production write reaches the name tables; the list loop in `OnCommit` reaches only entries that declare a list source, which are the vocabulary's readers (unchanged) and the two name entries.

### Scale

At the map's Scale (16,000 persons): a `name_rules` commit drops the alias index (0.77 MB), the name format (1.5 KB) and, through `DerivedFrom`, the match index (111.7 MB, rebuilt on the next proposal), every Evidence layer and every candidates key. No write makes that commit in this PR; the editor's plan weighs it (working rule). A commit costs one `readers` walk per list it carries.

### Edges

- **Assumptions.** `readers` walks entries derived from a source, then their readers; a list source has no entry id, so it is never derived from (as the vocabulary today). `register` checks each source in `DerivedFrom`; the Narrow check in `RegisterKeyed` must count only entry sources (`source() > 0`), so a keyed entry derived from a list alone still panics with Narrow. A dropped listener (`DropListeners`) must hold nothing a commit outdated: today only graph-lifetime entries can be outdated, and `Drop` empties them; the name entries are the first catalog entries a commit can outdate, so `Drop` must reach them (D-7, AC-1.6). T-6 and T-7 hold these.
- **Neighbors.** A vocabulary commit empties what it empties today and leaves the name entries (AC-1.3); a `Structure` commit with `name_rules` empties them (AC-1.4); a `Structure` commit without it keeps them (T-3 e); a commit with an unrelated list (`counts`) keeps them (T-6).
- **Removed inputs.** None — no row is decided, excluded or deleted.
- **Real data.** None — no table-driven rule changes.
- **Untrusted size.** None — no new list is read.

### Schema

None — no catalog change; buckets and FKs stay.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | `ListNameRules List = "name_rules"` *(new)*, appended to `Lists`. D-2's two entries. `README.md:17` names the list beside the others |
| `core/database/graphcache` | `func OnList(l effects.List) Source` *(new)*: a source whose id is `listSource(l)`, `-1 - i` for `l = effects.Lists[i]`; an unknown list panics. `Vocabulary.source()` returns `listSource(effects.ListPropertyVocabulary)`; `vocabularySource` goes. `register`: D-4. `RegisterKeyed`: the Narrow check per Edges. `OnCommit`: the `ListPropertyVocabulary` branch keeps `DropLabels` and the vocabulary reset and loses its `readers` call; then, before `if set.Structure`, each known list in `set.Lists` empties its readers; the `Structure` branch calls `g.clear()`. `Drop`: D-7; its doc says so. The `Source` and `DerivedFrom` comments name a list |
| `core/database/namealiases` | `Index` gets `DerivedFrom: []graphcache.Source{graphcache.OnList(effects.ListNameRules)}`; `Invalidate` goes; D-5. Package doc lines 3–7 become: the index drops when a commit carries `name_rules`; a writer reports a member or role write as an update of its table (D-2) |
| `core/database/nameformats` | `Default` gets the same `DerivedFrom`; `Invalidate` goes. Package doc lines 5–8 become: a writer reports a part, role, weight or default switch as a `name_format_profile` update (D-2); the entry and, through the registry, the match index drop on `name_rules` |
| `core/writes` | `begin_test.go`: the `add.go#AddProductNicknames` row goes |

### FFI

None — `WriteEffects.lists` carries any list string; no proto change.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| `case nameRules = "name_rules"` *(new)* | `CatalogList` | `macos/App/Features/Workspace/Session/CatalogMutation.swift` | After `counts`. Doc: "A name format or alias table changed. No key follows it yet: a name rules editor's plan decides what the app reloads." |

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The list and the two entries**
Files: `core/database/effects/registry.go`, `core/database/effects/lists_test.go`, `macos/App/Features/Workspace/Session/CatalogMutation.swift`. Skill: `add-audit-scope`.
Do: D-1, D-2, the macOS row; T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/ ./core/database/audit/ ./core/database/deleteimpact/ ./api/ffi/` passes.

**STEP-2 — A list is a cache source**
Files: `core/database/graphcache/cache.go`, `commit.go`, `graph.go`, `cache_test.go`, `core/database/namealiases/namealiases.go`, `core/database/nameformats/nameformats.go`, `core/catalogsession/session.go`, `warm_test.go`.
Do: D-3, D-4, D-7; the `WarmOnOpen` doc says a `Drop` empties the alias index and name format and the next read rebuilds them; T-7; the §6 Go core rows for `graphcache`, `namealiases` (`DerivedFrom`, package doc) and `nameformats` (`DerivedFrom`, package doc); T-6.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/graphcache/ ./core/database/namealiases/ ./core/database/nameformats/ ./core/database/promotealign/ ./core/database/evidencelayer/ ./core/catalogsession/` passes (the vocabulary's readers behave as before).

**STEP-3 — The hand drops go**
Files: `core/database/namealiases/add.go` (deleted), `namealiases.go`, `namealiases_test.go`, `core/database/nameformats/nameformats.go`, `nameformats_test.go`, `core/writes/begin_test.go`.
Do: D-5; delete `Invalidate` in both packages; in both `TestWarmClosedCatalog` delete the `Invalidate` check and keep the `Warm` check; T-4; the deletes §6 names; drop the guard row.
Check: `rg -n "func Invalidate|AddProductNicknames" core` finds nothing; `CGO_ENABLED=1 go test -tags fts5 ./core/database/namealiases/ ./core/database/nameformats/ ./core/writes/` passes.

**STEP-4 — The other callers use the signal**
Files: `core/database/promotealign/memo_test.go`, `bench_test.go`, `core/database/evidencelayer/evidencelayer_test.go`, `core/database/conclusionsummaries/placechains_test.go`.
Do: D-6: T-2, T-3, T-5; delete the `Invalidate` lines and their comments after `g.Drop()` in `bench_test.go` (705–708) and `placechains_test.go` (784–786).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promotealign/ ./core/database/evidencelayer/ ./core/database/conclusionsummaries/` passes; `CGO_ENABLED=1 go test -tags fts5 -run XXX -bench BenchmarkCacheSizes -benchtime 1x ./core/database/promotealign/` reports the alias index and name format fills near `catalog-caches.md`'s 0.77 MB and 1.5 KB.

**STEP-5 — Docs**
Files and text:
- `.agents/skills/use-catalog-session/SKILL.md:62`: replace "a writer calls the owning package's `Invalidate`, which drops the entry so the next read rebuilds it" with "both derive from the `name_rules` list (`graphcache.OnList`): a write to a name alias table or name format profile reports it, both entries drop, and the next read rebuilds them"; and "a `Drop` or a vocabulary commit leaves them" with "a vocabulary commit leaves them; a `Drop` empties them".
- `docs/catalog-caches.md`: line 5 names "a catalog-wide list (`graphcache.OnList`; the vocabulary is the `property_vocabulary` list)" among the signals; the two rows' Updated by: "`DerivedFrom` the `name_rules` list (a name alias table or name format profile write)"; the Swift "Name format" row's Updated by: "none: loaded at open; `name_rules` is the signal an editor follows". Known exceptions unchanged.
- `docs/seeded-vocabulary.md:563`: "A future editor calls `namealiases.Invalidate` after a change." becomes "A write to the tables reports `name_rules`, and the open project's index drops on it."; the last three sentences (from "`namealiases.AddProductNicknames` copies" to "if that catalog stays open.") go.
- `.agents/skills/add-seeded-vocabulary/SKILL.md:31`: "`Invalidate` reloads it." becomes "A `name_rules` write drops it."
- `.agents/skills/add-seeded-vocabulary/SKILL.md:21` and `:163`: "only because S16-62's Out line left them" becomes "by choice (S16-62, kept 2026-12-06), though their parent tables are audited".
- `core/database/effects/README.md:17`: add `name_rules` (a name alias table or name format profile changed) after `counts`.
- `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md` (the S18-30 row), this plan (status).
Check: `python3 scripts/check-guidance-names.py` passes; `CGO_ENABLED=1 go test -tags fts5 ./core/catalogsession/` passes; AC-2.2's command prints nothing outside `docs/deployment-plan/`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Drop the name caches on a name rules write.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/lists_test.go` `TestResolveLists` | New rows: `name_alias_table` update with `Fields` `{"members": {Old: nil, New: "plugh"}}` → `[name_rules]`; `rowchange.Created("name_format_profile", id(30), {"label": "Western"})` → `[name_rules]`; that update then `sourceType` → `[source_vocabulary, name_rules]` | AC-1.5, D-1, D-2 |
| T-2 | Go | `core/database/promotealign/memo_test.go` `TestEntriesFollowSignals` subtest "a name format change" → "a name rules commit"; the warm-fixture case of the same name | The body of the neighbouring "a vocabulary commit" subtest or case, with `Lists: []effects.List{effects.ListNameRules}` | D-6 |
| T-3 | Go | `core/database/promotealign/memo_test.go` `TestNameRulesDropTheirEntries` *(new)*, table-driven on `newEntriesWorld`; each case first asserts `namealiases.Index.Peek`, `nameformats.Default.Peek` and `promotealign.MatchIndex.Peek` hold, then after the step asserts per case and checks `KeyCounts()["evidencelayer.layers"]` and `["promotealign.candidates"]` | (a) `writes.RunChanges(c, writes.Op{Action: "edit_name_aliases", UserID: userID}, …)` (as `titledbyref_test.go` calls it) inserting `name_alias_members (table_id, set_idx, token)` = (`SELECT id FROM name_alias_tables WHERE key = 'abbreviations' AND origin = 'provenencia'`, 99, `'plugh'`) and returning `rowchange.Change{EntityType: "name_alias_table", EntityID: <that id>, Action: rowchange.ActionUpdate, Fields: {"members": {Old: nil, New: "plugh"}}}` → all empty, 0 keys; (b) `Action: "edit_name_format"`, `UPDATE name_format_profiles SET label = 'Edited' WHERE id = ?` with the id of `nameformats.Load(tx)`'s `Profile.ID`, returning `*rowchange.Updated("name_format_profile", id, {"label": old}, {"label": "Edited"})` → all empty, 0 keys; (c) `OnCommit` with `Lists: [property_vocabulary]` → name entries held, match index empty; (d) `OnCommit{Structure: true, Lists: [name_rules]}` → name entries empty; (e) `OnCommit{Structure: true}` → name entries held | AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| T-4 | Go | `core/database/namealiases/namealiases_test.go` `TestWarmHoldsAliasTablesUntilNameRulesCommit` (renamed) | Each `Invalidate(c)` becomes `c.Graph().OnCommit(effects.Commit{Activity: effects.Activity{Revision: 1 << 40}, Effects: effects.Set{Lists: []effects.List{effects.ListNameRules}}})`; same expectations | D-6 |
| T-5 | Go | `core/database/evidencelayer/evidencelayer_test.go` subtest renamed "a name rules commit empties it" | `commit(t, w, effects.Set{Lists: []effects.List{effects.ListNameRules}})` → 0 layers | D-6 |
| T-6 | Go | `core/database/graphcache/cache_test.go` `TestEntryDerivedFromList` *(new)*, beside `TestEntryDerivedFrom`, with its own fixture: `L` (whole, catalog, `DerivedFrom: OnList(ListNameRules)`), `K` (keyed, `DerivedFrom: L`), `P` (whole, catalog, no source); `held` as `five.held` | After filling `"LKP"`: `name_rules` commit → `"P"`; `counts` commit → `"LKP"`; `Structure` + `name_rules` → `"P"`; `Structure` alone → `"LP"`; `Drop()` → `"P"`. `TestRegisterRejects` new rows: a keyed entry with Narrow derived only from `OnList(ListNameRules)` panics; `OnList(ListPropertyVocabulary)` panics; `t.cv` unchanged | D-3, D-4, D-7, AC-1.6 |
| T-7 | Go | `core/catalogsession/warm_test.go` `TestDoKeepsWarmEntries` | A `wantRules bool` field: true for "vocabulary commit", "handle commit", "source vocabulary commit" (0 SELECTs, as today); false for "drop" and "failed call", which now expect `valuerules.Load` to issue SELECTs | AC-1.6, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/database/audit` `TestResolversCoverEveryEntityType`, `core/database/deleteimpact` pragma tests, `api/ffi` `TestSwiftVocabularyMatchesGo`, `core/catalogsession` `TestCacheDocListsEveryEntry`, the vocabulary tests in `graphcache`, and the verify run (`go-verify`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or command for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: AC-2.2's command and `rg -n "vocabularySource" core` print nothing outside docs/deployment-plan/; scripts/check-guidance-names.py passes
- [ ] Rules this plan bends: add-seeded-vocabulary lines 21 and 163 reworded (STEP-5)
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] docs/deployment-plan/spike-18/deployment-plan.md: S18-30 row status; docs/deployment-plan/spike-18/completed.md: one short paragraph of what shipped
- [ ] STEP-5's doc edits are in the PR
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. Run Promote on a Source with a proposal: it proposes as before.
2. AC-2.1: `rg -n "func Invalidate" core` prints nothing.
3. AC-2.2: the command in §2 prints nothing outside `docs/deployment-plan/`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Folding the vocabulary into a list source changes what a vocabulary commit empties | STEP-2's check; AC-1.3 |

**Stop and report if:**

- A test outside §8 fails because a name table entry is now audited (a rule that wants a scope, a Kind or a facet release).
- `TestSwiftVocabularyMatchesGo` needs more than the one `CatalogList` case.
- Any test of a vocabulary commit changes result after STEP-2, or a test other than T-7 fails because `Drop` now empties the name entries.
- A non-test caller of `Invalidate`, `AddProductNicknames`, `vocabularySource` or an `add.go` helper exists at your base.
- `BenchmarkCacheSizes`' alias index or name format fill is more than twice or less than half the figure in `catalog-caches.md`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-30 — Name formats and aliases update from a signal
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-30-name-rules-signal.md`.
