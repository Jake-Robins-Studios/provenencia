# S18-29 — Skills name the audited write path

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 9 — Guidance and gates
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR touches Go, a guard test and guidance only)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-29-skills-name-audited-write`
**Version bump:** none — the removed functions have no production caller and the shipped app does not change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`; `.cursor/rules/date-values.mdc`; `.cursor/rules/name-values.mdc`
**Context:** [audit H14](../app-audit.md#h14--skills-teach-the-wrong-write-and-cache-patterns), audit L39 (part); working rule (Batch 9) "A skill names only what production calls"; bar 17
**Planned:** 2026-12-05 against `main` @ `92f1c1a`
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

The next agent that stores a date or a name learns the write the app uses: `PutTx` on the transaction of `writes.Run`, which audits the row and reports its effects. Today the value skills and both Cursor rules teach `datevalues.Insert` and `namevalues.Insert`, which commit on their own transaction with no audit and no effects, and which nothing in production calls (audit H14). Those functions and the two unused `UpdateTx` leave production code, and the guard that keeps `Begin` inside `core/database` and `core/writes` stops exempting every package under `core/database`: each subpackage function that begins a transaction is named, with its kind, and a read that commits fails. Five other stale guidance lines from the audit are corrected.

**Why now.** Batch 9 makes the guidance teach what the code does (bar 17), and a write path that skips `writes.Run` is the costliest thing a skill can teach.

**What stays.** Every production write and read. `datevalues.InsertTx` (three test-support callers), both `Lookup(c, id)` and `namevalues.LookupMany`. The name cache signal and `Invalidate` (S18-30).

## 2. User stories

**US-1.** As a contributor adding a dated or named owner, I read one write path in the skill and the rule, and it is the one production uses.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The two sweep commands in §10 step 1 | Neither prints a line |
| AC-1.2 | `add-date-value`, `add-name-value`, `date-values.mdc`, `name-values.mdc` | Each names `PutTx` inside `writes.Run` for a write, and `LookupTx` / `LookupManyTx` for a read |
| AC-1.3 | `add-name-value` "Identity" | Says `PutTx` edits the row the owner holds in place; no line says to prefer a new row |

**US-2.** As the engine, a transaction begun under `core/database` is one the guard knows about.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A non-test file under `core/database/<pkg>/` whose function calls `.Begin()` and is not in `beginAllowed` | `TestBeginOnlyInDatabaseAndWrites` fails naming `path#Func` |
| AC-2.2 | A `beginRead` entry whose function also calls `.Commit()` | The test fails naming the entry |
| AC-2.3 | An entry whose function no longer calls `.Begin()` or `.BeginTx()` | The test fails: the entry is stale |
| AC-2.4 | `core/database/tx.go` `BeginWrite`, `core/database/migrate.go` `BeginTx`, `core/writes/run.go` | Not flagged: files directly in `core/database/` and in `core/writes/` stay exempt |
| AC-2.5 | `main` after this PR | The test passes; `go vet ./...` passes with the functions gone |

**US-3.** As a contributor, the FFI, search and navigation skills and the effects README say what the code does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `add-ffi-handler` "Catalog RPCs" | Its unaudited examples are a subject position and the type–field join; no layout row |
| AC-3.2 | `add-searchable-kind` checklist | No "reproject on domain mutators" line; the line names the `effects` `Search` doc that `writes.Run` reprojects in the write's transaction |
| AC-3.3 | `add-workspace-location` §4 | The pattern it cites is `MetadataView` alone |
| AC-3.4 | `core/database/effects/README.md` | The read vocabulary describes all eight `effects.Reads`, `evidence_graphs` included; the `Unaudited` examples are no longer "layout rows" |

## 3. Scope

| In | Covered by |
| --- | --- |
| `datevalues.Insert`, `namevalues.Insert` move to their test files; `datevalues.UpdateTx`, `namevalues.UpdateTx`, `namevalues.InsertTx` go | STEP-1, AC-2.5 |
| `TestBeginOnlyInDatabaseAndWrites` takes a named, kinded list | STEP-2, AC-2.1–2.5 |
| The value skills, both Cursor rules, the proto comments, `namevalue.go`'s comment, `structured-name-model.md`, `share-packages.md` | STEP-3, AC-1.1–1.3 |
| `add-ffi-handler`, `add-searchable-kind`, `add-workspace-location`, the effects README | STEP-4, AC-3.1–3.4 |

| Out | Home |
| --- | --- |
| `namealiases.Invalidate`, `nameformats.Invalidate`, `AddProductNicknames`, `use-catalog-session` line 62, `catalog-caches.md` rows | S18-30 |
| `sourcevocab.AppendSuggestion` / `RemoveSuggestion` through `writes.Run` | S18-31 |
| `add-workspace-place` | S18-06 (landed) |
| `datevalues.Lookup`, `namevalues.Lookup` (no production caller; the rest of L39); the skills do not name them | not planned — dropped by the user, 2026-12-01 |
| `datevalues.InsertTx` (test-support callers only) | not planned — the rule names `Insert` and `UpdateTx`, and no guidance names it after this PR |
| The value row owner check, the hardening caps | [`docs/ideas/value-row-owner-check.md`](../../../ideas/value-row-owner-check.md), [`docs/ideas/share-packages.md`](../../../ideas/share-packages.md) |
| Moving the `beginRead` functions onto a shared read helper | not planned — the guard's kind check holds them; no read in the list commits today |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Date writes | `core/database/datevalues/datevalues.go` `Insert`, `UpdateTx` | No caller outside the package; `Insert` writes on `c.DB()` with no audit. `UpdateTx` has no caller at all. `PutTx`, `insert`, `update` stay |
| Date tests | `core/database/datevalues/datevalues_test.go` `TestInsertLookup` (package `datevalues`) | 33 calls to `Insert(c, …)` |
| Name writes | `core/database/namevalues/namevalues.go` `Insert`, `InsertTx`, `UpdateTx` | `Insert` calls `db.Begin()` and commits; `InsertTx`'s only caller is `Insert`; `UpdateTx` has no caller |
| Name tests | `core/database/namevalues/namevalues_test.go` `TestInsertLookup` (package `namevalues`) | 12 calls to `Insert(c, …)` |
| `InsertTx` users | `core/database/graphcache/graphcachetest/graphcachetest.go` `Canon.Date`, `core/database/deleteimpact/release_audit_test.go`, `core/database/sources/records_bench_test.go` | Call `datevalues.InsertTx`; unchanged |
| Begin guard | `core/writes/begin_test.go` `TestBeginOnlyInDatabaseAndWrites` | Skips every file under `core/database/`; checks only the selector `Begin` |
| Begin sites | 24 functions in 20 non-test files under `core/database/<pkg>/` | Listed in **Design → Go core**; `namevalues.Insert` is the 25th and goes |
| Skills | `.agents/skills/add-date-value/SKILL.md:30`, `.agents/skills/add-name-value/SKILL.md:30`, `:47`, `:55`, `:65` | Name `Insert(c, v)` and `Lookup(c, id)`; `:55` says to prefer a new row, while `PutTx` edits in place |
| Rules | `.cursor/rules/date-values.mdc:11`, `name-values.mdc:11`, `:12` | "use `…Insert` / `Lookup` for storage"; "(and Insert) rejects" |
| Comments | `api/proto/engine.proto` `DateValueInput`, `NameValueInput`; `core/namevalue/namevalue.go` `MaxPartBytes` | "maps to datevalues.Insert"; "Insert and Validate are not bounded" |
| Docs | `docs/structured-name-model.md` §part types; `docs/ideas/share-packages.md` row S14-26 | "Insert rejects unknown non-empty types"; "`namevalue` `Insert` or `Validate`" |
| FFI skill | `.agents/skills/add-ffi-handler/SKILL.md` "Catalog RPCs" | "(a layout row, the type–field join) … takes no `user_id`": layout rows are audited (`effects.metadataEffects`) and `ReorderMetadataRequest` carries `user_id` |
| Search skill | `.agents/skills/add-searchable-kind/SKILL.md` checklist "Write-path reproject on domain mutators (same tx when practical)" | Contradicts §3 item 2: `writes.Run` reprojects from the `Search` doc (`core/writes/run.go`, `searchindex.Reproject(tx.Tx, set.Search)`) |
| Navigation skill | `.agents/skills/add-workspace-location/SKILL.md` §4 "(pattern: `SourcesListView`, `MetadataView`)" | `SourcesListView` has no `onAppear` or `onChange(of: navigation.currentLocation)` |
| Effects README | `core/database/effects/README.md` `Set.Reads` paragraph; the `Unaudited` sentence | The vocabulary lists seven reads, not `evidence_graphs`; "`users`, layout rows, grade tables" |
| `registry.go:10` | `core/database/effects/registry.go` | The stale comment ("Nothing reads these until the write orchestrator does") went with the `Doc*` constants in S18-25 (#1154). Nothing to do |

**Precedent.** `099db63b4` deleted the unused `subjectcompare.Samples` and corrected the guidance in the same commit; copy that pairing. The kinded list copies `TestNoLocalSQLSurface`'s shape (`core/database/dbsql/guard_test.go`): `gosrc.Files`, `go/parser`, one `ast.Inspect`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Each value test file gets `putNew(c *database.Catalog, v) ([]byte, error)` *(new, unexported)*: begin on `c.DB()`, defer rollback, `PutTx(tx, nil, v)`, drop the change, commit, return the id or the first error. Every `Insert(c, ` in those tests becomes `putNew(c, ` | The tests then store through the production write | An exported `Insert` in `export_test.go` — keeps the name the skills must not teach |
| D-2 | `datevalues.UpdateTx`, `namevalues.UpdateTx` and `namevalues.InsertTx` are deleted; `datevalues.InsertTx` stays | The first three have no caller once D-1 lands; `InsertTx` has three test-support callers | Moving `InsertTx` callers to `PutTx` — `graphcachetest` holds a `*sql.DB`, not a transaction |
| D-3 | The guard keys its list by `path#Func` (`path#Type.Method` for a method) with a kind: `beginRead`, `beginSetup`, `beginTestSupport` *(new)* | Per function, because `evidencegraphs.go` holds a read (`UnlinkImpact`) and a write (`EnsureRefs`) | Per file — cannot tell those apart; a `*test` folder rule — the working rule asks for a named list |
| D-4 | A `beginRead` function that calls `.Commit()` fails; a listed function that calls neither `.Begin()` nor `.BeginTx()` fails as stale | The kind is checked, not trusted, and the list cannot rot | A reason string with no check |
| D-5 | The guard matches the selectors `Begin` and `BeginTx`; files directly in `core/database/` and in `core/writes/` stay exempt | `BeginTx` is the same escape; the root holds `BeginWrite` and the migrator | Matching `BeginWrite` — `writes.Run` owns it in an exempt folder |
| D-6 | `namealiases/add.go#AddProductNicknames` is a `beginSetup` row; its reason says S18-30 deletes it | The list holds what is there at the base; D-4 makes S18-30 drop the row | Leaving it out — the guard would fail today |
| D-7 | The guidance text is the text in **Design → Guidance**, word for word | One wording across two skills and two rules | — |
| D-8 | `date-values.mdc` is corrected with `name-values.mdc`, beyond the map row | The same stale line; working rule "A skill names only what production calls" | Leaving it — check-guidance would not catch `Insert` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `putNew` *(new)* in `datevalues_test.go` and `namevalues_test.go` | test helper | `Insert` | `Insert` is the name leaving; the helper calls `PutTx` |
| `beginAllowed` *(new)*, `beginKind` *(new)* with `beginRead`, `beginSetup`, `beginTestSupport` | test table, type | `TestNoLocalSQLSurface` `allowed` map | That map is a set of method names; this one needs a kind per entry |
| `beginSite` *(new)* `struct { key string; begins, commits bool }`; `beginSites(rel string, f *ast.File) []beginSite` *(new)*; `checkBegin(sites []beginSite, allowed map[string]beginEntry) []string` *(new)*, which returns the error lines; `beginEntry` *(new)* `struct { kind beginKind; why string }` | test type, funcs | the inline `ast.Inspect` in `TestBeginOnlyInDatabaseAndWrites` | The walk gains the function key and the Commit flag; the check is pure so T-2 feeds it a table-local list |

**Builds on.** `core/internal/gosrc` `Files`; the guard's own `ast.Inspect`; `PutTx` as the one value write.
**Deletes.** `datevalues.Insert`, `datevalues.UpdateTx`, `namevalues.Insert`, `namevalues.InsertTx`, `namevalues.UpdateTx`; the `core/database/` prefix skip in the guard; every stale line in §4.
**Next adds.** S18-30 deletes `AddProductNicknames` and its `beginAllowed` row (D-6); a new subpackage transaction is one row with a kind.

### Reach

None — no new path into existing code; production calls nothing removed.

### Scale

None — no write, list or loop changes; the guard parses the same files it parses today.

### Edges

- **Assumptions.** The guard reads a `FuncDecl`'s body, closures included; a `Begin` at package level (a `var` initializer) has no function and fails as unlisted with key `path#` (T-2 row 5).
- **Neighbors.** A `beginRead` whose `Commit` is in a different function of the same file is not flagged: the check is per function (T-2 row 2 holds the in-function case).
- **Removed inputs.** None — no rule decides on data.
- **Real data.** The list is the 24 functions below, found with `rg -n "\.Begin\(|\.BeginTx\(" core/database --type go -g '!*_test.go'`; none of the `beginRead` rows calls `Commit` at the base.
- **Untrusted size.** None — no input the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/datevalues` | Delete `Insert`, `UpdateTx`. Tests: `putNew` (D-1) |
| `core/database/namevalues` | Delete `Insert`, `InsertTx`, `UpdateTx`. Tests: `putNew` (D-1) |
| `core/writes/begin_test.go` | The guard below |

```go
type beginKind int

const (
	beginRead        beginKind = iota // one consistent read; never commits
	beginSetup                        // create- or open-time setup that commits before any researcher write
	beginTestSupport                  // a test-support package's fixture
)

// beginAllowed: key "path#Func" or "path#Type.Method".
var beginAllowed = map[string]beginEntry{ /* the rows below */ }
```

`beginSites` emits one site per top-level `FuncDecl` (key `rel#Name`, or `rel#Type.Method` with the receiver's base type name, `*` and type parameters dropped) and one site keyed `rel#` for a `Begin` outside any function; `begins` is a selector `Begin` or `BeginTx` anywhere in the body, closures included, and `commits` a selector `Commit`. `checkBegin` returns, sorted: each beginning site not in `allowed`; each `beginRead` site that commits; each `allowed` key with no beginning site (stale). Each line names the key. The test walks `gosrc.Files(t, "core", "api")`, skips `_test.go`, files with `path.Dir(file.Rel) == "core/database"` and files with the prefix `core/writes/`, parses the rest, calls `checkBegin` once over every file's sites with `beginAllowed`, and fails listing the lines. The doc comment says the three kinds and that a write outside them goes through `writes.Run`.

| Key | Kind | Why (the `why` string) |
| --- | --- | --- |
| `core/database/autoreconciler/autoreconciler.go#EnsureCatalog` | setup | rebuilds the stale cache on open |
| `core/database/autoreconciler/autoreconcilertest/autoreconcilertest.go#AssertCacheMatchesRebuild` | test support | compares the cache to a rebuild |
| `core/database/citationrender/preview.go#RenderPreview` | read | one snapshot for a preview |
| `core/database/citationrender/render.go#RenderAll` | read | one snapshot for a page's citations |
| `core/database/deleteimpact/impact.go#Snapshot` | read | the delete impact report |
| `core/database/deleteimpact/impact.go#UsedBy` | read | a usage count |
| `core/database/deleteimpact/impact.go#UsedByAll` | read | a kind's usage counts |
| `core/database/evidencegraphs/evidencegraphs.go#UnlinkImpact` | read | what an unlink would block |
| `core/database/evidencegraphs/evidencegraphs.go#EnsureRefs` | setup | mints missing refs on open |
| `core/database/evidencegraphs/evidencegraphstest/scaleseed.go#NewScaleSeed` | test support | seeds the scale fixture |
| `core/database/graphcache/graphcachetest/graphcachetest.go#Canon.Members` | test support | seeds a handle's members |
| `core/database/metadatafields/metadatafields.go#List` | read | the field list |
| `core/database/namealiases/add.go#AddProductNicknames` | setup | no caller; S18-30 deletes it |
| `core/database/namealiases/namealiases.go#Install` | setup | catalog create |
| `core/database/nameformats/registry.go#Install` | setup | catalog create |
| `core/database/promote/unpromote_impact.go#UnpromoteImpact` | read | what an unpromote would change |
| `core/database/searchindex/searchindex.go#EnsureCatalog` | setup | rebuilds the index on open |
| `core/database/searchindex/searchindextest/searchindextest.go#AssertDocsMatchRebuild` | test support | compares documents to a rebuild |
| `core/database/sourcemetadata/annotation.go#ListCitationWorkspaces` | read | Citation boards |
| `core/database/sourcemetadata/sourcemetadata.go#ListWorkspaces` | read | owner boards |
| `core/database/sourcemetadata/sourcemetadata.go#ListDraftWorkspace` | read | a draft board |
| `core/database/sourcetypes/formats.go#GetFormats` | read | a type's formats |
| `core/database/sourcetypes/sourcetypes.go#List` | read | the type list |
| `core/database/sourcevocab/sourcevocab.go#ListSuggestions` | read | a type's suggestions |

That is every function at the planning base. The implementer's run is the authority on the set: a function the guard finds that is not a row, or a row the guard reports stale, is a Stop condition, except `AddProductNicknames` when S18-30 has landed (drop the row).

### FFI

`api/proto/engine.proto`: comment-only. `DateValueInput` → "DateValueInput is an owner's date; the engine stores it with datevalues.PutTx (kind point|range; see docs/structured-date-model.md)." `NameValueInput` → "NameValueInput is an owner's name; the engine stores it with namevalues.PutTx (form + optional parts)." Regenerate with `./scripts/generate-proto.sh`.

### macOS

None — the regenerated `engine.pb.swift` changes two comments only.

### Guidance

| File | Replace | With |
| --- | --- | --- |
| `.agents/skills/add-date-value/SKILL.md:30` | "Call sites for storage: `datevalues.Insert(c, v)` / `datevalues.Lookup(c, id)`." | "Storage: an owner (an Observation, a Source) stores its date inside `writes.Run` with `datevalues.PutTx(tx, prevID, v)`, which edits the row the owner holds in place or inserts one and returns the audit change, and releases a replaced date through `deleteimpact.ReleaseReplaced`; reads use `datevalues.LookupTx` / `LookupManyTx`." |
| `.agents/skills/add-name-value/SKILL.md:30` | "Call sites for storage: `namevalues.Insert(c, v)` / `namevalues.Lookup(c, id)`." | The same sentence with "an owner (an Observation) stores its name", `namevalues.PutTx`, and reads `namevalues.LookupTx` / `LookupManyTx` |
| `.agents/skills/add-date-value/SKILL.md` "Extending helpers" item 3 | "Functions take `*database.Catalog` today (same as `users`). Tx-scoped inserts wait until an audited write path needs them." | "Writes take the transaction of `writes.Run`: `datevalues.PutTx(tx, prevID, v)` edits the row the owner holds in place (or inserts) and returns the audit change; `RowMap` builds the audit row; a replaced date is released through `deleteimpact.ReleaseReplaced`." |
| `docs/seeded-vocabulary.md` §4.1 | "Unknown non-empty keys are refused on Insert." | "`namevalue.Validate` refuses unknown non-empty keys." |
| `.agents/skills/review-pr/lenses/quick.md` "Good finding shape" | `UpdateTx` (each mention) and `(line 114)`, `(line 126)` | `PutTx`, with no line numbers |
| `.agents/skills/add-name-value/SKILL.md:47` | "`Validate` (and so Insert) **rejects**" | "`Validate` (and so `PutTx`) **rejects**" |
| `.agents/skills/add-name-value/SKILL.md:55` | "Prefer **new** rows when a name assertion changes rather than mutating an existing NameValue." | "When an owner's name changes, `PutTx` edits the row the owner holds in place, so the id stays." |
| `.agents/skills/add-name-value/SKILL.md:65` item 3 | "Functions take `*database.Catalog` today (same as `datevalues`). An owner on an audited write path uses the Tx forms:" | "Writes take the transaction of `writes.Run`:" (the rest of the item stays) |
| `.cursor/rules/date-values.mdc:11` | "use `datevalues.Insert` / `Lookup` for storage; an owner (an Observation, a Source) stores its date through `datevalues.PutTx` (edit in place, audited)" | "an owner (an Observation, a Source) stores its date inside `writes.Run` through `datevalues.PutTx` (edit in place, audited); reads use `datevalues.LookupTx` / `LookupManyTx`" |
| `.cursor/rules/name-values.mdc:11` | "use `namevalues.Insert` / `Lookup` for storage; an owner stores its name through `namevalues.PutTx`" | "an owner stores its name inside `writes.Run` through `namevalues.PutTx`" (the parenthesis stays), and "; reads use `namevalues.LookupTx` / `LookupManyTx`" before "; required `form`" |
| `.cursor/rules/name-values.mdc:12` | "(and Insert) rejects" | "(and `PutTx`) rejects" |
| `core/namevalue/namevalue.go` `MaxPartBytes` | "Insert and Validate are not bounded here yet." | "PutTx and Validate do not bound it yet." |
| `docs/structured-name-model.md` §part types | "Insert rejects unknown non-empty types." | "`Validate` rejects unknown non-empty types." |
| `docs/ideas/share-packages.md` row S14-26 | "not in `namevalue` `Insert` or `Validate`" | "not in `namevalues.PutTx` or `namevalue.Validate`" |
| `.agents/skills/add-ffi-handler/SKILL.md` "Catalog RPCs" | "(a layout row, the type–field join)" | "(a subject position, the type–field join)" |
| `.agents/skills/add-searchable-kind/SKILL.md` checklist | "Write-path reproject on domain mutators (same tx when practical)" | "A `Search` doc on the table's `effects` entry: `writes.Run` reprojects the document in the write's transaction (§3 item 2); a mutator never reprojects itself" |
| `.agents/skills/add-workspace-location/SKILL.md` §4 | "(pattern: `SourcesListView`, `MetadataView`)" | "(pattern: `MetadataView`)" |
| `core/database/effects/README.md` `Unaudited` sentence | "(`users`, layout rows, grade tables)" | "(`users`, subject positions, grade tables)" |
| `core/database/effects/README.md` `Set.Reads` vocabulary | after the `evidence_graph_progress` entry | add "`evidence_graphs` (a Source's graph list with each graph's linked Artifacts; moved by a graph row and by its Artifact links)" |

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The value writes leave production code**
Files: `core/database/datevalues/datevalues.go`, `datevalues_test.go`, `core/database/namevalues/namevalues.go`, `namevalues_test.go`. Skills: `add-date-value`, `add-name-value`.
Do: add `putNew` (D-1) to each test file and switch its `Insert(c, ` calls; delete the functions in **Deletes**; drop imports that go unused.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/datevalues/ ./core/database/namevalues/` passes; `go vet ./...` passes; `rg -n "\b(Insert|UpdateTx)\(" core/database/datevalues core/database/namevalues` prints nothing, and `rg -n "func InsertTx" core/database/datevalues` prints one line.

**STEP-2 — The Begin guard names each transaction**
Files: `core/writes/begin_test.go`.
Do: the guard in **Design → Go core**, and T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/writes/` passes.

**STEP-3 — The value guidance names `PutTx`**
Files: the value rows of **Design → Guidance**, `api/proto/engine.proto`, the regenerated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`.
Do: the replacements; `./scripts/generate-proto.sh`. Where `protoc` or a plugin is missing, edit the same two comments by hand in `engine.pb.go` and `engine.pb.swift` (comment text only) and say so in the PR body.
Check: the §10 step 1 commands print nothing; `python3 scripts/check-guidance-names.py` passes.

**STEP-4 — The other stale lines**
Files: the last five rows of **Design → Guidance**.
Do: the replacements.
Check: `rg -n "a layout row, the type|domain mutators|SourcesListView\`, \`MetadataView|layout rows, grade" .agents core/database/effects` prints nothing.

**STEP-5 — Docs**
Files: `docs/deployment-plan/spike-18/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note).
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Store test dates and names through PutTx and delete the unused Insert and UpdateTx.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `datevalues_test.go`, `namevalues_test.go` `TestInsertLookup`, `TestPutTx` | Unchanged cases through `putNew` → pass | AC-2.5, D-1 |
| T-2 | Go | `core/writes/begin_test.go` `TestBeginGuardRules` *(new)*, table-driven: each row a source string (rel `p`) parsed with `parser.ParseFile(…, src, 0)`, through `beginSites`, then `checkBegin` with the row's own `allowed` map | 1: `func F() { db.Begin() }`, unlisted → one error `p#F`. 2: listed `beginRead`, body `tx, _ := db.Begin(); tx.Commit()` → error. 3: listed `beginSetup` with `Begin` and `Commit` → none. 4: listed, body has no `Begin` → stale error. 5: `var _ = db.Begin` at package level → error `p#`. 6: `func (k *K) M() { db.BeginTx(ctx, nil) }` listed as `p#K.M` → none | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-3, D-4, D-5 |
| T-3 | Go | `core/writes/begin_test.go` `TestBeginOnlyInDatabaseAndWrites` | The repo at this PR → pass | AC-2.5 |

Must stay green: everything `scripts/check-pr.sh` runs; `check-guidance-names.py` is the check most likely to fail if a line in **Design → Guidance** is missed.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no UI
- [ ] Version bump as the header says — none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/structured-name-model.md (STEP-3)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

No app check: nothing the app shows changes.

1. AC-1.1: run both sweeps; neither prints a line:

   ```bash
   rg -n "(datevalues|namevalues)\.(Insert|UpdateTx)\b" -g '!docs/deployment-plan/**' .
   ```

   ```bash
   rg -nw Insert .agents/skills/add-date-value .agents/skills/add-name-value .cursor/rules/date-values.mdc .cursor/rules/name-values.mdc docs/structured-name-model.md docs/seeded-vocabulary.md core/namevalue/namevalue.go docs/ideas/share-packages.md
   ```

2. AC-1.2, AC-1.3, AC-3.1, AC-3.2, AC-3.3, AC-3.4: open each file named in the AC and read the line against **Design → Guidance**; each reads as the With column.
3. AC-2.1: add `func probe(c *database.Catalog) { db, _ := c.DB(); db.Begin() }` to `core/database/sources/sources.go` and run `CGO_ENABLED=1 go test -tags fts5 ./core/writes/ -run TestBeginOnlyInDatabaseAndWrites`: it fails naming `core/database/sources/sources.go#probe`. Remove the probe.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S18-30 lands first and deletes `add.go` | D-4 reports the row stale; drop it (§6 Go core) |
| A missed guidance line | The §10 sweeps; `check-guidance-names.py` does not catch them, since other packages keep an `UpdateTx` |

**Stop and report if:**

- A caller of `datevalues.Insert`, `datevalues.UpdateTx`, `namevalues.Insert`, `namevalues.InsertTx` or `namevalues.UpdateTx` exists outside their own packages' tests.
- A test in `TestInsertLookup` fails through `putNew` where it passed through `Insert`.
- The guard finds a function calling `Begin` or `BeginTx` that is not a row of §6, or reports a row other than `AddProductNicknames` stale.
- A `beginRead` row's function calls `Commit`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-29 — Skills name the audited write path
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence (the `rg` output, the test names); deviations from the plan; the manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-29-skills-name-audited-write.md`.
