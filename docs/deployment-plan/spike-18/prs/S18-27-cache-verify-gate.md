# S18-27 — The cache verify run is a gate

**Status:** Landed in #1157 (2026-12-05)
**Spike / slice:** Spike 18 · Batch 8 — Cache self-checks
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Go, test fixtures, scripts and docs only)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-27-cache-verify-gate`
**Version bump:** patch: setting an Event's research label now updates the rows that show it (a bugfix, user decision 1) ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md) (the `decided:` budget comments in `core/database/promotealign`), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md) (what `audit_transaction_scopes` holds, which the activity check reads)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (STEP-10 adds the verify-mode lines)
**Context:** [audit M3](../app-audit.md#m3--the-cache-verify-run-is-not-a-gate), audit L2; S16-19 CON-5 (the large fixture files only `subject` roles); working rules (Batch 8) "Verify covers every cache and is a gate" and (Batch 5) "After COMMIT, nothing fails the call"; [`catalog-caches.md`](../../../catalog-caches.md); bar 16
**Planned:** 2026-12-04 against `main` @ `7b2238f`
**Review:** [review log](S18-27-cache-verify-gate.review.md)
**Landed:** setting an Event's research label drops the stored summaries that show it (`effects.Effect.Relabeled`, `autoreconciler.RecomputeReported` third argument; user, 2026-12-05). T-2 is `labels_test.go` with `export_test.go` hooks; `TestActivity` sets verify off; `Canon.commit` sends zero Activity; `ScaleSeed.Commit` drops the graph cache; `bulkCanon(tb, c, ...)` has no error return. The `TestLargeSourceBudgets` locate, unpromote and delete at the city have a 2 s ceiling; `TestLargeSourceBudgets` has a "set a research label on the city" subtest at 5 s, and `ceilingListRowsAtCity` is 750 ms, shared by W2, W4 and W5 (user, 2026-12-05; S18-40 map row); the four large-project timing tests skip in verify mode through `skipInVerifyMode` (S18-41 map row). AC-3.4 event key count is 87,192. Otherwise as planned.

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

A cache that disagrees with the catalog fails the gate. Today verify mode (`PROVENENCIA_GRAPH_VERIFY=1`) checks the graph after every commit, but nothing runs it, a mismatch is only logged since S18-19, and `Verify` skips the vocabulary, the label map and the activity map. A full verify run at the planning base logs 71 mismatches and fails one test; every mismatch is a test fixture that writes rows behind the cache (§4). After this PR `Verify` covers every typed cache, a mismatch fails the test that made it, every fixture is valid, and `check-pr.sh` and CI run the suite in verify mode beside the normal run. The large Promote fixture becomes a real catalog: its values come from Observations, its search inputs are filled, and it files witnesses and informants.

**Why now.** Bar 16; S18-28 and Batch 9 change the caches next and need the gate.

**What stays.** Production behavior: outside verify mode a failure after COMMIT is still logged and the write returns as saved. The normal `go-test` run and its budgets. `BenchmarkListRowsOfWrite`.

## 2. User stories

**US-1.** As a contributor, when my change leaves a cache unlike the catalog, the gate fails on the test that showed it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Verify mode; a listener's `OnCommit` returns an error wrapping `graphcache.ErrVerify` | `writes.RunChanges` returns that error; the rows are committed |
| AC-1.2 | Verify mode; a listener returns any other error, or panics | As today: logged, listeners dropped, the write returns as saved |
| AC-1.3 | `scripts/check-pr.sh` on this branch | Prints `PASS  go-verify` after `go-test` |
| AC-1.4 | A test that `DELETE`s an `evidence_graph_artifacts` row raw and then writes, with the graph index loaded | `go-verify` fails on that test |
| AC-1.5 | A non-draft PR touching `core/**` | `.github/workflows/go-test.yml` runs the suite in verify mode after the normal run |

**US-2.** As a contributor, `Verify` covers the vocabulary, the label map and the activity map.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Vocabulary loaded; `UPDATE properties SET label = 'X'` raw, no commit | `Verify` returns an error naming the vocabulary |
| AC-2.2 | Label map stored; a stored term label differs from the catalog's | `Verify` returns an error naming the labels |
| AC-2.3 | `ScopeSource` activity loaded; a newer revision for a Source seeded raw | `Verify` returns an error naming the activity and scope type |
| AC-2.4 | Each of the three loaded, catalog unchanged | `Verify` returns nil |
| AC-2.5 | The whole Go suite in verify mode | Passes |

**US-3.** As a contributor, the large Promote fixture is a catalog the app could have written, and the list merge test compares against a fresh read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `newLargeFixtureWith(4000, Households 2000)`; every primary kind loaded | `Verify` returns nil |
| AC-3.2 | The same fixture | Holds participations with role `witness` and with role `informant` (D-9); the count is logged |
| AC-3.3 | `TestLargeSourceBudgets` "search inputs and reindex" | `catalog_search_inputs` holds more than 0 rows before the reindex and the same count after |
| AC-3.4 | Same test, "inputs match isolated composition" | Its logged event key count is in the PR body beside the planning base's 86,392 |
| AC-3.5 | `TestListMergeMatchesReload`, each of W1–W6 | The merged lists equal the lists read after `Graph().Drop()` |
| AC-3.6 | Same test | W4 and W5 filtered reads within 250 ms; W1–W3 and W6 within 30 ms |

**US-4.** As a contributor, `docs/catalog-caches.md` cannot drift from the registry.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Every "Registry entries" row | Its Lifetime (`graph` / `catalog`) and Cap (a keyed entry's `Cap` with thousands commas, `none` for a whole entry) equal the registered entry's |
| AC-4.2 | The `promotealign.candidates` row's Cap edited to `65` | `TestCacheDocListsEveryEntry` fails naming the row and column |
| AC-4.3 | `catalog-caches.md` after this PR | Every large-fixture figure is from one `BenchmarkCacheSizes` run, and the sizes line names that run's machine and date |

## 3. Scope

| In | Covered by |
| --- | --- |
| `Verify` compares the vocabulary, the label map and each loaded activity map | STEP-1, AC-2.1–2.4 |
| A Verify mismatch fails the write in verify mode | STEP-1, AC-1.1, AC-1.2 |
| The fixtures that write behind the cache are made valid | STEP-2, AC-2.5 |
| `bulkCanon` writes Subjects and Observations, recomputes, and files non-subject roles | STEP-3 to STEP-5, AC-3.1–3.4 |
| `TestListMergeMatchesReload` compares after a drop; W4 and W5 get their own ceiling | STEP-6, AC-3.5, AC-3.6 |
| `TestCacheDocListsEveryEntry` holds Lifetime and Cap | STEP-7, AC-4.1, AC-4.2 |
| `go-verify` in `check-pr.sh` and CI | STEP-8, AC-1.3–1.5 |
| New `BenchmarkCacheSizes` baselines | STEP-9, AC-4.3 |

| Out | Home |
| --- | --- |
| A cache read inside a write | S18-28 |
| A clean build in the gate | not planned (map, Batch 8 rule) |
| A cheaper re-read when a busy place changes (W4 and W5 read about 6,000 rows) | not planned (user, 2026-12-04: the 250 ms ceiling) |
| A production write that reports less than it changes, if the verify suite finds one | a new map row through [`plan-spike`](../../../../.agents/skills/plan-spike/SKILL.md) (Stop condition) |
| The label map as a registry entry | not planned (Codebase fit) |
| Baselines of benchmarks on their own fixtures (`BenchmarkGraphIndex`, `BenchmarkGraphRecords`, `BenchmarkSourceRecords`) | not planned: their fixtures do not change |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Verify | `core/database/graphcache/verify.go` `Verify` | Checks nodes, kind indexes, `displays` (through `displayFn`) and registry entries; never `vocab`, `labels` or `activity` |
| Verify hook | `core/database/graphcache/commit.go` `verifyIfSet` | Returns `Verify`'s error unwrapped from `OnCommit` |
| Typed fields | `core/database/graphcache/graph.go` `Graph` `vocab`/`vocabOK`, `labels`/`labelsOK`, `activity` | Loaded by `vocab.go` `loadVocabulary` (no `ORDER BY` on properties, types, terms), `activity.go` `loadActivity`, and `core/database/conclusionsummaries/compose.go` `vocabulary`/`loadVocab`, which runs its own selects on `properties`, `property_terms` and `subject_types`: a second read of what `Vocabulary()` holds |
| Owner check | `core/database/graphcache/display.go` `SetDisplayCheck`, `displayFn`; `verify.go` `Verify` loops `displays` itself; `core/database/conclusionsummaries/display_register.go` `checkDisplay` | The one hook a typed field's owner gives Verify; `checkDisplay` finishes rows with the stored labels |
| After commit | `core/writes/run.go` `RunChanges` | A `Notify` error is logged and the write returns as saved (S18-19, #1138) |
| Notify | `core/database/listen.go` `Notify` | Drops every listener on the first error and returns it |
| Registry names | `core/database/graphcache/cache.go` `EntryNames`, `entry.life`, `entry.cap` | Names only; the only caller is the doc test |
| Doc test | `core/catalogsession/cache_doc_test.go` `TestCacheDocListsEveryEntry` | Holds the first column only (audit L2) |
| Doc reader | `core/internal/doctable/doctable.go` `Section`, `FirstColumn` | No reader for another column |
| Large fixture | `core/database/promotealign/bench_test.go` `bulkCanon(db, city, shape)` (callers: `bench_test.go` lines 177, 202, 224; `perf_test.go:191`), `bulkTree` (statements passed in) | Raw `canonical_entities` and `auto_reconciler_values` rows with no Subject or Observation, outcome rows with random Observation ids, no search documents; every participation has role `subject` |
| Scale seed | `core/database/evidencegraphs/evidencegraphstest/scaleseed.go` `ScaleSeed` (`Exec`, `Subject`, `Obs`) | One transaction of direct inserts. `Subject` and `Obs` fix the id kind, the person type and the remark property; `Exec` prepares the statement on every call |
| Fixture use | `core/database/promotealign/perf_test.go` `newLargeFixtureWith` | Calls `bulkCanon` then `Graph().Drop()` |
| List merge | `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReload`, `ceilingListRowsOfWrite` (30 ms) | Compares the merge with a cached reload stale the same way; one ceiling for every write |
| Reindex subtest | `perf_test.go` `TestLargeSourceBudgets` "search inputs and reindex" | Logs 246 rows before and 118,861 after; asserts nothing |
| Fixture writes behind the cache | `core/database/evidencegraphs/evidencegraphs_test.go` `newArtifact` (raw `DELETE FROM evidence_graph_artifacts`; `TestLink`, `TestUpdate`); `core/database/sourcemove/sourcemove_test.go` lines 223 and 892 (same `DELETE`; `TestImpact`); `core/database/deleteimpact/facets_test.go` line 201 (raw `INSERT INTO evidence_graphs`; `TestFacetReleaseAuditsSourceSide`); `core/database/sourcemetadata/sourcemetadata_test.go` line 1960 (same; `TestCitationPages`); `core/database/subjects/setsource_test.go` `TestSetSourceTx` (drops `evidencegraphs.SetSourceTx`'s changes) | Each fails `evidencegraphs.index`'s Check in verify mode. Other raw `INSERT INTO evidence_graphs` sites (`core/database/citationrender/scale_test.go:106`, `core/database/metadatafields/metadatafields_test.go:969`, `evidencegraphs_test.go:919`, `core/database/evidencegraphs/index_bench_test.go:50`) need a drop only when the index is loaded before them; STEP-2's run decides |
| Fabricated commits | `core/database/graphcache/graphcachetest/graphcachetest.go` `Canon.commit` (`Revision: k.rev`, no audit row); `core/database/graphcache/graph_test.go` `TestActivity` | Valid today; fail the new activity check |
| Gate | `scripts/check-pr.sh` `run go-test`; `.github/workflows/go-test.yml` "Run unit tests" | No verify run |
| Budgets | `core/database/databasetest/budget.go` `WithinBudget` | Skips every budget in verify mode, so the normal run stays |

Measured at the planning base (Xeon, 4 vCPU): the whole suite takes 176 s normally and 323 s in verify mode (`promotealign` 106 s → 267 s, `persondetail` 57 s → 177 s). With the fixture's search inputs filled by hand, W4 and W5's filtered reads take 117–122 ms; every other budget passes.

**Precedent.** `checkDisplay`'s registration for the owner's hook. `graphcachetest.Canon` (`Entity`, `member`, `observe`, `Link`, `Bulk`) for the row shape of an observed handle and one recompute at the end. `TestActivity`'s `seedActivity` for an audit row in a test. `ceilingListRowsOfWrite`'s `decided:` comment for the new ceiling.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `verifyIfSet` wraps `Verify`'s error in `ErrVerify`; `RunChanges` logs a `Notify` error that `errors.Is` `ErrVerify` and returns `Result{}, err`; `Run[T]` returns its zero `T` with it. Every other after-commit failure stays logged (user, 2026-12-04) | Verify mode is test-only, and a mismatch must fail the test that made it | A panic — one mismatch stops the package; a cleanup check in fixture openers — misses catalogs opened elsewhere |
| D-2 | `Verify` calls `verifyTyped` first: the vocabulary when `vocabOK`, each loaded activity scope type, then the owner checks (labels when `labelsOK`, then each stored display row); then nodes, kind indexes and entries as today | Vocabulary before labels, labels before displays: each later check reads the earlier field | — |
| D-3 | The vocabulary compares with `loadVocabulary` after sorting copies of `Properties`, `Terms` and `Types` by id; `Bindings` compare as loaded | Those three selects have no `ORDER BY`; changing the load order could move readers | Adding `ORDER BY` to `loadVocabulary` |
| D-4 | `labelsOf(v graphcache.Vocabulary) vocab` *(new)* projects a vocabulary (properties and types with `Origin == vocabkey.OriginProvenencia`, every term); `loadVocab(g)` is `labelsOf(g.Vocabulary())` and runs no SQL. One owner hook, `SetSummaryChecks(display, labels)`, replaces `SetDisplayCheck`; `verifyTyped` passes the labels check the vocabulary it just compared (or a fresh `loadVocabulary` when `vocabOK` is false), and the check compares the stored `vocab` with `labelsOf(v)` by `reflect.DeepEqual`, reading nothing itself | One read of labels; the vocabulary is already compared with the catalog (D-2); `graphcache` cannot import the type | A second set of selects in the check; dropping the label map (Out) |
| D-5 | Each loaded activity map equals `loadActivity` for its type by `reflect.DeepEqual` | `audit_transaction_scopes.scope_id` has no foreign key, so a deleted entity's rows stay and both sides keep it | Comparing only the ids a commit names |
| D-6 | A test that writes rows a held cache reads, outside a write, calls `Graph().Drop()` after them; a test that runs a write returns every change it made. `Canon.commit` sends a zero `Activity` (it writes no audit row). A graphcache test of the activity patch on input no write produces sets `PROVENENCIA_GRAPH_VERIFY=0` with a comment saying why; elsewhere only a test that compares verify on with off (`promotealign` `TestVerifyLeavesEntriesAlone`) sets it. `TestActivity` seeds each commit's audit rows with `seedActivity` first | Working rule (Batch 8): fixtures are valid under Verify | Turning verify off per failing test |
| D-7 | `bulkCanon(tb, c, city, shape)` writes through `ScaleSeed` (Codebase fit), each handle as `Canon` does: a Subject with the handle's id and ref `SUB-<handle ref>`, an accepted identity claim `BenchID(0xB1, n)`, one Observation per value (`BenchID(0xB2, k)`, ref `benchRef("OBS", k)`) in the column the Go core table gives. Per handle: the `canonical_entities` row, the Subject (same type id), the claim (`id`, `subject_id`, `entity_id`, `subject_type_id`, `status = 'accepted'`), then its Observations. Every vocabulary id, the `witness` and `informant` terms included, is read before `NewScaleSeed` opens its transaction (one connection). Then one `autoreconciler.RecomputeReported(seed.Tx(), ids)` over every bulk handle id, its returned deps ignored | The rows a real write leaves, so Verify, `SummaryDeps` and the input index see a real catalog | Filling only search inputs — values still fail Verify; a second bulk writer beside `ScaleSeed` |
| D-8 | Bulk Subjects go on `ScaleSeed.Source(1)` (its book type and one Artifact) and `ScaleSeed.Graph(g, 1)`, 100 Subjects per graph in write order, each graph with its own Citation; no promotealign id uses `BenchID` kinds 1–6 | The map's Scale: graphs of about 100 Subjects | One graph of every Subject — `BenchmarkCacheSizes` "graphRecords" would load all of them as one |
| D-9 | City and town event `n` with `n % 10 == 9` gets a second participation: person `(p+1) % Persons`, role `witness` when `(n/10)` is even, else `informant`; id `BenchID(0xB0, partID+50000+n)`, ref `benchRef("PAR", refN+50000)`. Nothing is drawn from `shape.Rand` | CON-5; the rest of the catalog keeps its draws | A share drawn from `r` — every later draw would move |
| D-10 | `listWrite` gains `ceiling`; W4 and W5 use `ceilingListRowsAtCity` = 250 ms, the rest `ceilingListRowsOfWrite` (user, 2026-12-04) | They re-read the city's ~6,000 events: 117–122 ms measured, a whole compose is about 390 ms | Keeping 30 ms; no budget for W4 and W5 |
| D-11 | The gate is `go-verify`: `env CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 ./api/... ./core/...`, after `go-test` in `check-pr.sh`, and a step "Run unit tests in verify mode" after "Run unit tests" in `go-test.yml` (user, 2026-12-04) | Budgets skip in verify mode, so both runs stay; Go's test cache keys on the variable, so the run is incremental | On under every `go test` — no budget would gate |
| D-12 | `graphcache.Entries()` returns `EntryInfo{Name, Whole, Lifetime, Cap}`; `Lifetime.String()` gives `graph` / `catalog`. The doc test reads the Lifetime and Cap columns through `doctable.Columns` | The registry owns the values; the doc test only reads them | Parsing `init` source |

**Rules this plan bends.** Working rule (Batch 5) "After COMMIT, nothing fails the call": D-1 returns a Verify mismatch from `RunChanges` in verify mode. The user agreed (2026-12-04): verify mode never runs in the app. The map's rule carries the exception.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `graphcache.ErrVerify` *(new)* | var | `core/database/wholeread.go` `ErrWholeOnWrite` | Another sentinel; none marks a Verify mismatch |
| `graphcache.SetSummaryChecks(display func(g *Graph, id []byte, stored any) error, labels func(g *Graph, v Vocabulary, stored any) error)` *(new)*, `labelsFn` *(new)* | func, var | `SetDisplayCheck` (deleted), `displayFn` | One owner registers both checks of the summary fields in one call |
| `(*Graph).verifyTyped` *(new)* in `verify.go`, `sameVocabulary` *(new)* | func | `verifyIDs`, `sameLinks` | Holds every typed field's check, the `displays` loop moved in from `Verify` |
| `conclusionsummaries.checkLabels` *(new)* in `display_register.go` | func | `checkDisplay` | Registered with it in one `SetSummaryChecks` call |
| `graphcache.EntryInfo` *(new)*, `Entries` *(new)*, `Lifetime.String` *(new)* | type, func | `EntryNames` (deleted) | Names alone cannot hold Lifetime and Cap |
| `doctable.Columns(t, path, section string, headers ...string) map[string][]string` *(new)*, `rows` *(new, private)* | test helper | `FirstColumn` | Returns, for each row's first backticked span, the named cells trimmed, in order; fails on a missing header or a short row. `FirstColumn` and `Columns` both read through `rows` |
| `ScaleSeed.SubjectOf(id []byte, ref string, typeID, graphID, sourceID []byte)`, `ScaleSeed.ObsOf(id []byte, ref string, citationID, subjectID, propertyID []byte, column string, value any)`, `ScaleSeed.Tx() *sql.Tx` *(new)* | test helper methods | `ScaleSeed.Subject`, `Obs` | The general forms; `Subject` and `Obs` call them. `Exec` keeps one prepared statement per query text, so 40,000+ handles reuse them |
| `ceilingListRowsAtCity` *(new)*, `listWrite.ceiling` *(new)* | const, field | `ceilingListRowsOfWrite` | A second figure for the two writes at the city |

The label map stays a typed field: as a whole entry of graph lifetime it could not be read on a write's graph (`ErrWholeOnWrite`), and the search projection composes rows on one.

**Builds on.** The Verify hooks (`SetTruth`, the display check now registered through `SetSummaryChecks`), `Canon`'s observed-handle shape, `check-pr.sh`'s `run`.
**Deletes.** `graphcache.EntryNames`; `graphcache.SetDisplayCheck`; `loadVocab`'s selects and `scanVocab`; the drops after `ScaleSeed.Commit` in `core/database/evidencegraphs/index_bench_test.go`, `core/database/graphfill/records_bench_test.go` and `newLargeFixtureWith`; in `bulkCanon` the `val`, `nameVal`, `dateVal` and `textVal` statements, the outcome `INSERT`, and `bulkTree`'s statement parameters.
**Next adds.** S18-28's read-in-write error is caught by `go-verify` the first time a fixture hits it. A new typed field gets a check through the same `verifyTyped`.

### Reach

None — verify mode only, and test fixtures.

### Scale

At the map's Scale the gate's added cost is the verify run: 323 s here against 176 s for the normal run, incremental per package through Go's test cache. The large fixture grows by a Subject, a claim and an Observation per value plus one recompute and reprojection: the reprojection alone of 18,243 handles took 3.7 s at 4,000 persons; the 16,000-person build pays about four times that. D-9 adds one participation per ten city and town events: 800 at the default shape (6,000 city and 2,000 town events). Verify on a commit recomputes every loaded node's values; `TestListMergeMatchesReload` ran 28 s in verify mode against 14 s.

### Edges

- **Assumptions.** Verify compares only what is loaded: an unloaded vocabulary, label map or scope type is not read (AC-2.4). The activity map holds `At` as the writer's `project.NowUTC()` string, which `audit.Record` stores unchanged, so the compare is exact.
- **Neighbors.** A listener error that is not a Verify mismatch keeps S18-19's handling (AC-1.2, `TestRunPanicAfterCommitIsSaved`, `TestRunDropsListeners`). A Verify query error is wrapped too and fails the write in verify mode.
- **Removed inputs.** A deleted Source keeps its activity on both sides (D-5). A raw delete in a fixture is followed by a drop (D-6).
- **Real data.** None — no shipped table drives a rule.
- **Untrusted size.** None — no input the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/graphcache` | `ErrVerify`; `verifyIfSet` returns `fmt.Errorf("%w: %w", ErrVerify, err)`; `Verify` calls `verifyTyped` first (D-2); errors read `graphcache: vocabulary: …`, `graphcache: labels: …`, `graphcache: activity <scope type>: …`; `SetSummaryChecks` (D-4); `EntryInfo`, `Entries`, `Lifetime.String` (D-12) |
| `core/database/conclusionsummaries` | `labelsOf`; `loadVocab` from `g.Vocabulary()`; `checkLabels` and `checkDisplay` registered by `SetSummaryChecks` in `display_register.go`'s `init` (D-4) |
| `core/writes` | `RunChanges` (D-1) |
| `core/database/evidencegraphs/evidencegraphstest` | `SubjectOf`, `ObsOf`, `Tx`, the statement cache in `Exec` (D-7) |
| `core/database/promotealign` (tests) | `bulkCanon`, `bulkTree` through `ScaleSeed` (D-7 to D-9) |

`bulkCanon` writes each value in this Observation column:

| Value | Column | How |
| --- | --- | --- |
| A term (role, event type, membership role, organization type, relationship type) | `value_term_id` | the term id `bulkCanon` reads today |
| A link end (person, event, place, organization, related person) | `value_subject_id` | the end handle's Subject; the city's is `SELECT subject_id FROM identity_claims WHERE entity_id = ? AND status = 'accepted'` |
| A name | `value_name_id` | `namevalues.PutTx(seed.Tx(), nil, v)` |
| A date | `value_date_id` | `datevalues.PutTx(seed.Tx(), nil, v)` |
| A toponym or organization name | `value_text` | the string |

### FFI

None — no RPC changes.

### macOS

None — no Swift change.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — Verify covers the typed fields and fails the write**
Files: `core/database/graphcache/verify.go`, `commit.go`, `display.go`, `graph_test.go`, `cache_test.go`; `core/database/conclusionsummaries/display_register.go`, a new `labels_internal_test.go`; `core/writes/run.go`, `run_test.go`.
Do: D-1 to D-5 (the `displays` loop moves into `verifyTyped`; `SetSummaryChecks` replaces `SetDisplayCheck`); T-1 to T-4.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/database/graphcache/... ./core/database/conclusionsummaries/ ./core/writes/` passes, and with `PROVENENCIA_GRAPH_VERIFY=1` the same packages pass.

**STEP-2 — The small fixtures are valid**
Files: the §4 "Fixture writes behind the cache" and "Fabricated commits" rows.
Do: D-6. Then run the whole suite in verify mode and fix each failure outside `promotealign` the same way, or stop (§11).
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 PROVENENCIA_GRAPH_VERIFY=1 go test -tags fts5 -skip 'TestListMergeMatchesReload|TestLargeSourceBudgets|TestSameGraphBudgets|TestHouseholdBudgets' ./api/... ./core/...` passes; the normal suite passes.

**STEP-3 — `ScaleSeed` writes any Subject and Observation**
Files: `core/database/evidencegraphs/evidencegraphstest/scaleseed.go`; `core/database/evidencegraphs/index_bench_test.go`, `core/database/graphfill/records_bench_test.go` (their drops go).
Do: `SubjectOf`, `ObsOf`, `Tx`, the statement cache in `Exec`; `Subject` and `Obs` call the new methods; `Commit` calls `c.Graph().Drop()` after the commit, and the callers' own drops after `Commit` go.
Check: `go test -tags fts5 ./core/database/evidencegraphs/... ./core/database/graphcache/...` passes (env as STEP-1).

**STEP-4 — The large fixture writes Subjects and Observations**
Files: `core/database/promotealign/bench_test.go` (`bulkCanon`, `bulkTree`), its callers (lines 177, 202, 224; `perf_test.go:191`).
Do: D-7, D-8 and the column table in Go core; `bulkCanon(tb, c, city, shape)` opens a `ScaleSeed`, `bulkTree` takes the seed instead of statements; one `RecomputeReported` at the end, then `Commit`; T-8's `Verify` case.
Check: `go test -tags fts5 -run 'TestLargeSourceBudgets' ./core/database/promotealign/` passes (env as STEP-1), T-8's `Verify` included, and logs the fixture build time.

**STEP-5 — The fixture files witnesses and informants**
Files: `bench_test.go` (the event loop, `catalogShape` comment).
Do: D-9; T-8's role case.
Check: as STEP-4.

**STEP-6 — The list merge compares a fresh read**
Files: `core/database/promotealign/listmerge_test.go`, `perf_test.go`.
Do: `lf.c.Graph().Drop()` before `after`; D-10; T-6, T-7.
Check: `go test -tags fts5 ./core/database/promotealign/` passes, normal and in verify mode.

**STEP-7 — The doc test holds Lifetime and Cap**
Files: `core/database/graphcache/cache.go`, `core/internal/doctable/doctable.go`, `core/catalogsession/cache_doc_test.go`; `docs/catalog-caches.md` rows that disagree.
Do: D-12; `FirstColumn` and `Columns` read through one private `rows`; T-5.
Check: `go test -tags fts5 ./core/catalogsession/ ./core/internal/...` passes; with the `promotealign.candidates` Cap edited to `65` it fails naming the row (AC-4.2), then revert the edit.

**STEP-8 — The gate runs verify mode**
Files: `scripts/check-pr.sh` (header list, `run go-verify`, and the `--help` `sed` range widened to the header's new last line), `.github/workflows/go-test.yml`, `README.md` (the `check-pr` sentence and "Go core").
Do: D-11.
Check: `scripts/check-pr.sh` prints `PASS  go-verify` (on Linux it still fails `xcode-test`, as today).

**STEP-9 — New baselines**
Files: `docs/catalog-caches.md`.
Do: run `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 -run '^$' -bench BenchmarkCacheSizes -benchtime 1x ./core/database/promotealign/` once; replace each cell whose figure is a `BenchmarkCacheSizes` metric of that run in "Registry entries" and "Typed `Graph` fields", and the sizes line's machine and date. Figures from other benchmarks and dated history stay.
Check: each changed figure is in the run's output, which goes in the PR body.

**STEP-10 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status), `docs/catalog-caches.md` (the opening paragraph says the gate runs verify mode and `Verify` checks the typed fields; the `vocab`, `labels` and `activity` rows say how), `.cursor/rules/go-tests.mdc` (four lines: the gate runs the suite in verify mode; a test that writes rows a held cache reads, outside a write, calls `Graph().Drop()` after them; a write returns every change it makes; no test turns verify off except a `graphcache` patch test or one that compares verify on with off).
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/graphcache/graph_test.go` `TestVerifyTypedFields` *(new)*, table-driven | vocabulary loaded, label updated raw → error contains `vocabulary`; `ScopeSource` loaded, newer revision seeded with `seedActivity` → error contains `activity source`; both loaded, nothing changed → nil | AC-2.1, AC-2.3, AC-2.4, D-3, D-5 |
| T-2 | Go | `core/database/conclusionsummaries/labels_internal_test.go` `TestLabelsCheck` *(new)* | `List` of persons fills the labels; `SetLabels` with one term label changed → `Verify` error contains `labels`; unchanged → nil; `loadVocab` equals what its selects gave at the planning base for the seeded vocabulary (one Property label, one term label) | AC-2.2, AC-2.4, D-4 |
| T-3 | Go | `core/writes/run_test.go` `TestRunReturnsVerifyMismatch` *(new)* | verify on; a `recListener` failing with an error wrapping `graphcache.ErrVerify` → `errors.Is(err, graphcache.ErrVerify)` and the row is in the catalog | AC-1.1, D-1 |
| T-4 | Go | `core/database/graphcache/cache_test.go` `TestEntryVerify` | the two rejected commits' errors also satisfy `errors.Is(err, graphcache.ErrVerify)` | D-1 |
| T-5 | Go | `core/catalogsession/cache_doc_test.go` `TestCacheDocListsEveryEntry` | each row's Lifetime and Cap equal `Entries()`'s (`Cap` formatted with thousands commas in the test, `none` for a whole entry) | AC-4.1, AC-4.2, D-12 |
| T-6 | Go | `core/database/promotealign/listmerge_test.go` `TestListMergeMatchesReload` | compares after `Graph().Drop()`; per-write ceiling | AC-3.5, AC-3.6 |
| T-7 | Go | `perf_test.go` `TestLargeSourceBudgets` "search inputs and reindex" | row count before > 0 and equals after | AC-3.3 |
| T-8 | Go | `perf_test.go` `TestLargeSourceBudgets` "fixture verifies" *(new)*, after "fixture" | every primary kind loaded → `Graph().Verify()` nil; at least one `witness` and one `informant` participation; their count logged | AC-3.1, AC-3.2 |
| T-9 | Go | `core/writes/run_test.go` `TestRunPanicAfterCommitIsSaved`, `TestRunDropsListeners` (unchanged) | a panic or a plain listener error in verify mode → logged, saved, no error | AC-1.2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/database/promotealign` (fixture build time and budgets), `core/writes` (S18-19's tests), `core/database/graphcache`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: `EntryNames` and `SetDisplayCheck` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (done in planning: the Batch 5 rule in the map)
- [ ] UI matches the brief inventory — no UI in this PR
- [ ] Version bump as the header says — patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated — not gated
- [ ] Domain doc updated: docs/catalog-caches.md (STEP-9, STEP-10); README.md (STEP-8); .cursor/rules/go-tests.mdc (STEP-10)
- [ ] PR description: what shipped, AC evidence, the normal and go-verify times, the BenchmarkCacheSizes output, deviations
```

## 10. Manual check

1. Run `scripts/check-pr.sh`: `go-test` and `go-verify` pass; note both times (AC-1.3, AC-2.5).
2. Add `db.Exec("DELETE FROM evidence_graph_artifacts")` after a write in any `evidencegraphs` test, with the graph index loaded; `go-verify` fails on that test (AC-1.4). Revert.
3. Open the CI run of the PR: "Run unit tests in verify mode" ran and passed (AC-1.5).
4. Set each changed figure in `docs/catalog-caches.md` beside the STEP-9 output in the PR body; the sizes line names that run (AC-4.3).
5. Copy `TestLargeSourceBudgets`' logged event key count into the PR body beside 86,392 (AC-3.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The verify run surfaces mismatches the logs hid behind the first failure | STEP-2 runs the whole suite and sorts each into fixture or production (Stop below) |
| The valid fixture slows a Promote budget | The planning measurement shows only W4 and W5 move; any other is a Stop |
| `go-verify` is slow on a change to `core/database` | Measured: 323 s on 4 vCPU; incremental otherwise |

**Stop and report if:**

- A verify-mode failure comes from a production write that changes rows its effects do not report, or from a cache that keeps a stale value after a reported change. Report the test, the write and the entry; it gets its own map row.
- A budget other than W4 and W5's fails on the valid fixture, normal mode; report the figure. Do not raise a ceiling.
- `go test ./core/database/promotealign/` in normal mode takes more than twice its 106 s base on the same machine, or any package passes the 10-minute test timeout in verify mode.
- `RecomputeReported` over the bulk handles writes kept rows that differ from what the raw rows held (rank, reason, support), so a figure moves for a reason other than the new rows.
- A test outside `graphcache`, other than `TestVerifyLeavesEntriesAlone`, needs verify turned off to pass.
- A verify-mode failure is neither a fixture writing behind a held cache nor a production write (for example a cache check that disagrees with itself on an unchanged catalog). Report the test and the error.
- `g.Vocabulary()` cannot be read where `loadVocab` runs (a write's graph), so D-4's projection fails a test.

## 12. Open questions

None.

## 13. PR

**Title:** S18-27 — The cache verify run is a gate
**Body:** objective in one sentence; what shipped against each US; AC evidence; the `go-test` and `go-verify` times; the `BenchmarkCacheSizes` output; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-27-cache-verify-gate.md`.
