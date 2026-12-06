# Ship log — S18-30 Name formats and aliases update from a signal

**Plan:** [`S18-30-name-rules-signal.md`](S18-30-name-rules-signal.md) · **Branch:** `s18-30-name-rules-signal` · **PR:** #1175
**State:** ready

## Round 0 — implement
Head `bfd73f097`. Gate PASS (orchestrator run). Report: T-3 calls `namealiases.Install` / `nameformats.Install` first because the warm fixture holds no name rows (recorded in the Landed note); STEP-2–5 partly share one commit. Implementer noted `TestCraftedEventPlaces/4,000_places` takes ~330s and timed out once on a busy machine (pre-existing, same on `main`).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX on `CatalogMutation.swift`; SEC+PRF on `core/catalogsession`, `core/database/**`). UX: no findings. SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 | MNT, CON | major | `LifeCatalog` doc still says Drop leaves catalog entries | Fix now → F-1 | verified: `cache.go:27` vs `Graph.Drop` in `graph.go:250-258` emptying `OnList` entries; kept MNT's severity (guidance D-7 made false) |
| MNT-2, CON-2 | MNT, CON | minor | `TestPersonListQueryCountIsConstant` comment and `Warm` stale after D-7 | Fix now → F-2 | verified: `conclusionsummaries_test.go:294-295`; the same comment was already removed in `placechains_test.go` |
| MNT-3 | MNT | nit | `effects.Lists` reader walk copied in `commit.go` and `graph.go` | Fix now → F-3 | same-pass cleanup: this PR adds both copies |
| MNT-4 | MNT | nit | `effects/README.md` list has two "and"s | Fix now → F-4 | small fix in a line this PR changes |

### Fix plan 1

**F-1 — Say which catalog entries Drop empties** (from MNT-1, CON-1)
Files: `core/database/graphcache/cache.go`.
Do: reword the `LifeCatalog` comment (line 27): catalog entries live with the connection and Drop leaves them, except an entry derived from a catalog-wide list (`OnList`), which Drop empties. Check nothing else says so: `rg -n "Drop leaves" core` may print only `graph.go`'s `capsForTest` line.
Check: scripts/check-pr.sh PASS.

**F-2 — Drop the stale name format warm in the person list count test** (from MNT-2, CON-2)
Files: `core/database/conclusionsummaries/conclusionsummaries_test.go`.
Do: delete the comment "An open project holds its name format from open; a Drop leaves it." and the `must(t, nameformats.Warm(f.C))` line in `TestPersonListQueryCountIsConstant` (remove the import if it becomes unused), matching what the PR did in `placechains_test.go`.
Check: `TestPersonListQueryCountIsConstant` passes; scripts/check-pr.sh PASS.

**F-3 — One walk over the catalog-wide list readers** (from MNT-3)
Files: `core/database/graphcache/commit.go`, `core/database/graphcache/graph.go`.
Do: add one small unexported method on `Graph` that runs `g.readers(listSource(l), nil, false)` for each `effects.List` in `effects.Lists` a predicate keeps; `OnCommit` passes `set.Has`, `Drop` passes one that keeps every list. Keep the walk order `effects.Lists`.
Check: `rg -n "range effects.Lists" core/database/graphcache` prints only the new method; `TestEntryDerivedFromList`, `TestNameRulesDropTheirEntries`, `TestDoKeepsWarmEntries` pass; scripts/check-pr.sh PASS.

**F-4 — One "and" in the lists sentence** (from MNT-4)
Files: `core/database/effects/README.md`.
Do: in the `Set.Lists` paragraph, end the `counts (…)` entry with a comma so only `name_rules` takes "and".
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `220a52d3f`. Gate PASS. F-1 `224e54ee4`, F-2 `a8d0950e5`, F-3 `7036ba91e` (`Graph.emptyListEntries`), F-4 `220a52d3f` (the "and" before `counts` became a comma; same result as planned).

## Round 2 — review
Reviewers: MNT (the only Fix-now major). Scope `bfd73f097...220a52d3f`. MNT-1 Resolved; no new findings. MNT-2, MNT-3, MNT-4 read by the orchestrator: Resolved.

## Result
Merged `origin/main` (docs only: #1174). Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,317 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 181k |
| 1 | CON | opus | 92k |
| 1 | MNT | opus | 78k |
| 1 | UX | opus | 30k |
| 1 | SEC+PRF | opus | 61k |
| 1 | implementer (fix) | sonnet | 76k |
| 2 | MNT | opus | 36k |
| | **Total** | | **554k** |
