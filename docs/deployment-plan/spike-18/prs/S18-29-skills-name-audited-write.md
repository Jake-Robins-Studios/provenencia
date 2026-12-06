# S18-29 — Skills name the audited write path

**Status:** Landed in [#1169](https://github.com/Jake-Robins-Studios/provenencia/pull/1169) (2026-12-05)
**Landed:** `RenderAll` reuses `renderAll`; the `ListWorkspaces` body is `listWorkspacesOf` (the name `listWorkspaces` was taken); the `ListDraftWorkspace` body is `draftWorkspaceTx`; `ListSuggestions` keeps the map lookup in the closure; the `date-values.mdc` With text is reordered so the release clause stays on the write; the two rebuild fixtures (`searchindextest`, `autoreconcilertest`) run on `c.Read` and their guard rows are gone, which supersedes those Design rows; the new query-only bodies keep `*sql.Tx` because each calls an existing helper that takes `*sql.Tx`, so narrowing them to `database.Querier` would widen those helpers' signatures, out of scope here, so the `add-catalog-query` skill sentence says a query-only body takes `database.Querier` and a body that calls a `*sql.Tx` helper takes the `*sql.Tx` it is given. Otherwise as planned.
**Spike / slice:** Spike 18 · Batch 9 — Guidance and gates
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR touches Go, a guard test and guidance only)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-29-skills-name-audited-write`
**Version bump:** none — the removed functions have no production caller, the moved reads read the same rows, and the shipped app does not change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`; `.cursor/rules/date-values.mdc`; `.cursor/rules/name-values.mdc`
**Context:** [audit H14](../app-audit.md#h14--skills-teach-the-wrong-write-and-cache-patterns), audit L39 (part); working rule (Batch 9) "A skill names only what production calls"; bar 17
**Planned:** 2026-12-05 against `main` @ `92f1c1a`
**Review:** [`S18-29-skills-name-audited-write.review.md`](S18-29-skills-name-audited-write.review.md) — Fits with changes / Ready with changes, 2 rounds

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

The next agent that stores a date or a name learns the write the app uses: `PutTx` on the transaction of `writes.Run`, which audits the row and reports its effects. Today the value skills and both Cursor rules teach `datevalues.Insert` and `namevalues.Insert`, which commit on their own transaction with no audit and no effects, and which nothing in production calls (audit H14). Those functions, the two unused `UpdateTx` and both `InsertTx` leave the code, so each value package exports one write. A read that needs one consistent snapshot runs through `Catalog.Read`, which always rolls back, and the guard that keeps `Begin` inside `core/database` and `core/writes` stops exempting every package under `core/database`: what still begins a transaction there is a named create- or open-time setup or a test fixture. Five other stale guidance lines from the audit are corrected.

**Why now.** Batch 9 makes the guidance teach what the code does (bar 17), and a write path that skips `writes.Run` is the costliest thing a skill can teach.

**What stays.** Every production write, and what every read returns. Both `Lookup(c, id)` and `namevalues.LookupMany`. The name cache signal and `Invalidate` (S18-30).

## 2. User stories

**US-1.** As a contributor adding a dated or named owner, I read one write path in the skill and the rule, and it is the one production uses.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The two sweep commands in §10 step 1 | Neither prints a line |
| AC-1.2 | `add-date-value`, `add-name-value`, `date-values.mdc`, `name-values.mdc` | Each names `PutTx` inside `writes.Run` for a write, and `LookupTx` / `LookupManyTx` for a read; each skill states the owner-write rule once |
| AC-1.3 | `add-name-value` "Identity" | Says `PutTx` edits the row the owner holds in place; no line says to prefer a new row |

**US-2.** As the engine, a transaction begun under `core/database` is a read that cannot commit, or one the guard names.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A non-test file under `core/database/<pkg>/` whose function calls `.Begin()` and is not in `beginAllowed` | `TestBeginOnlyInDatabaseAndWrites` fails naming `path#Func` |
| AC-2.2 | A `beginTestSupport` row whose file is not in a folder whose name ends in `test` | The test fails naming the row |
| AC-2.3 | A row whose function no longer calls `.Begin()` or `.BeginTx()` | The test fails: the row is stale |
| AC-2.4 | `core/database/tx.go`, `core/database/migrate.go`, `core/writes/run.go` | Not flagged: files directly in `core/database/` and in `core/writes/` stay exempt |
| AC-2.5 | `Catalog.Read(fn)` where `fn` returns nil after an `INSERT` on its `tx` | The row is not there afterwards: `Read` rolled back |
| AC-2.6 | `main` after this PR | The guard passes; `go vet ./...` and the suite pass with the functions gone and the reads moved |

**US-3.** As a contributor, the FFI, search and navigation skills and the effects README say what the code does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `add-ffi-handler` "Catalog RPCs" | Its unaudited examples are a subject position and the type–field join; no layout row |
| AC-3.2 | `add-searchable-kind` checklist | No "reproject on domain mutators" line; the line names the `effects` `Search` doc that `writes.Run` reprojects in the write's transaction |
| AC-3.3 | `add-workspace-location` §4 | The pattern it cites is `MetadataView` alone |
| AC-3.4 | `core/database/effects/README.md` | The read vocabulary lists all eight `effects.Reads` in their order; the `Unaudited` examples are no longer "layout rows" |

## 3. Scope

| In | Covered by |
| --- | --- |
| `datevalues.Insert`, `namevalues.Insert` move to their test files; both `UpdateTx` and both `InsertTx` go; three callers move to `PutTx` | STEP-1, AC-2.6 |
| `Catalog.Read`; the 14 read transactions under `core/database` move onto it | STEP-2, AC-2.5, AC-2.6 |
| `TestBeginOnlyInDatabaseAndWrites` takes a named, kinded list | STEP-3, AC-2.1–2.4 |
| The value skills, both Cursor rules, the proto comments, `namevalue.go`'s comment, `structured-name-model.md`, `seeded-vocabulary.md`, `share-packages.md`, the quick lens example | STEP-4, AC-1.1–1.3 |
| `add-ffi-handler`, `add-searchable-kind`, `add-workspace-location`, the effects README | STEP-5, AC-3.1–3.4 |

| Out | Home |
| --- | --- |
| `namealiases.Invalidate`, `nameformats.Invalidate`, `AddProductNicknames`, `use-catalog-session` line 62, `catalog-caches.md` rows | S18-30 |
| `sourcevocab.AppendSuggestion` / `RemoveSuggestion` through `writes.Run` | S18-31 |
| A read on `Catalog.DB()` while a write is open returns an error | S18-28 (`Read` goes through `DB()`, so it gains that) |
| `add-workspace-place` | S18-06 (landed) |
| `datevalues.Lookup`, `namevalues.Lookup` (no production caller; the rest of L39); the skills do not name them | not planned — dropped by the user, 2026-12-01 |
| Reads that run without a transaction (`c.DB()` then `Query`) | not planned — they read one statement and the guard does not see them |
| The value row owner check, the hardening caps | [`docs/ideas/value-row-owner-check.md`](../../../ideas/value-row-owner-check.md), [`docs/ideas/share-packages.md`](../../../ideas/share-packages.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Date writes | `core/database/datevalues/datevalues.go` `Insert`, `InsertTx`, `UpdateTx` | `Insert` writes on `c.DB()` with no audit; `InsertTx` takes an `Execer` (a bare `*sql.DB` too) and is called only by test code; `UpdateTx` has no caller. `PutTx`, `insert`, `update` stay |
| Date tests | `core/database/datevalues/datevalues_test.go` `TestInsertLookup` (package `datevalues`) | 33 calls to `Insert(c, …)` |
| Name writes | `core/database/namevalues/namevalues.go` `Insert`, `InsertTx`, `UpdateTx` | `Insert` calls `db.Begin()` and commits; `InsertTx`'s only caller is `Insert`; `UpdateTx` has no caller |
| Name tests | `core/database/namevalues/namevalues_test.go` `TestInsertLookup` (package `namevalues`) | 12 calls to `Insert(c, …)` |
| `InsertTx` callers | `core/database/graphcache/graphcachetest/graphcachetest.go` `Canon.Date` (on `k.db`); `core/database/deleteimpact/release_audit_test.go:36` (on `sqlTx`); `core/database/sources/records_bench_test.go:54` (on `tx`) | `Canon.Members` in the same file already begins on `k.db` |
| Read transactions | the 14 functions in §6 **Go core**, each `c.DB()`, `db.Begin()`, `defer Rollback`, then a `…Tx` read; `deleteimpact.Snapshot(db *sql.DB, …)` takes the handle | No root helper; `core/database/tx.go` holds only the write opener `BeginWrite` |
| `Snapshot` callers | `api/ffi/handlers/delete_impact.go` `GetDeleteImpact` (inside `withProjectCatalog`), `core/database/evidencegraphs/evidencegraphs_test.go` `graphImpact` | Each calls `c.DB()` only to pass `db` |
| Begin guard | `core/writes/begin_test.go` `TestBeginOnlyInDatabaseAndWrites` | Skips every file under `core/database/`; checks only the selector `Begin` |
| Skills | `.agents/skills/add-date-value/SKILL.md:30`, item 3 of "Extending helpers"; `.agents/skills/add-name-value/SKILL.md:30`, `:47`, `:55`, `:65` | Name `Insert(c, v)` and `Lookup(c, id)`; date item 3 says Tx-scoped inserts wait; `:55` says to prefer a new row, while `PutTx` edits in place |
| Rules | `.cursor/rules/date-values.mdc:11`, `name-values.mdc:11`, `:12` | "use `…Insert` / `Lookup` for storage"; "(and Insert) rejects" |
| Comments | `api/proto/engine.proto` `DateValueInput`, `NameValueInput`; `core/namevalue/namevalue.go` `MaxPartBytes` | "maps to datevalues.Insert"; "Insert and Validate are not bounded" |
| Docs | `docs/structured-name-model.md` §part types; `docs/seeded-vocabulary.md` §4.1; `docs/ideas/share-packages.md` row S14-26; `.agents/skills/review-pr/lenses/quick.md` "Good finding shape" | Name `Insert`, `InsertTx` or `UpdateTx` |
| Read guidance | `.agents/skills/add-catalog-query/SKILL.md:54`; `core/writes/README.md:15`; `core/database/namevalues/namevalues.go` package comment | Teach `db.Begin` for a multi-query read and the old guard exemption; the comment names `UpdateTx` |
| FFI skill | `.agents/skills/add-ffi-handler/SKILL.md` "Catalog RPCs" | "(a layout row, the type–field join) … takes no `user_id`": layout rows are audited (`effects.metadataEffects`) and `ReorderMetadataRequest` carries `user_id` |
| Search skill | `.agents/skills/add-searchable-kind/SKILL.md` checklist "Write-path reproject on domain mutators (same tx when practical)" | Contradicts §3 item 2: `writes.Run` reprojects from the `Search` doc (`core/writes/run.go`, `searchindex.Reproject(tx.Tx, set.Search)`) |
| Navigation skill | `.agents/skills/add-workspace-location/SKILL.md` §4 "(pattern: `SourcesListView`, `MetadataView`)" | `SourcesListView` has no `onAppear` or `onChange(of: navigation.currentLocation)` |
| Effects README | `core/database/effects/README.md` `Set.Reads` paragraph; the `Unaudited` sentence | Lists seven reads, without `evidence_graphs` and not in `effects.Reads` order; "`users`, layout rows, grade tables" |
| `registry.go:10` | `core/database/effects/registry.go` | The stale comment went with the `Doc*` constants in S18-25 (#1154). Nothing to do |

**Precedent.** `099db63b4` deleted the unused `subjectcompare.Samples` and corrected the guidance in the same commit. `Catalog.BeginWrite` (`core/database/tx.go`) is the root opener `Read` sits beside. The guard copies `TestNoLocalSQLSurface`'s shape (`core/database/dbsql/guard_test.go`): `gosrc.Files`, `go/parser`, one `ast.Inspect`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Each value test file gets `putNew(c *database.Catalog, v) ([]byte, error)` *(new, unexported)*: begin on `c.DB()`, defer rollback, `PutTx(tx, nil, v)`, drop the change, commit, return the id or the first error. Every `Insert(c, ` there becomes `putNew(c, `, and `TestInsertLookup` becomes `TestPutLookup` | The tests store through the production write; the test names no deleted function | An exported `Insert` in `export_test.go` — keeps the name the skills must not teach; `writes.Run` — `writes` imports these packages |
| D-2 | Both `InsertTx` go. The two `_test.go` callers call `datevalues.PutTx(tx, nil, v)` and drop the change; `Canon.Date` begins on `k.db`, calls `PutTx`, commits, as `Canon.Members` does | Each value package exports one write, and no exported value write takes a bare `*sql.DB` | Keeping `datevalues.InsertTx` for its test callers |
| D-3 | `func (c *Catalog) Read(fn func(tx *sql.Tx) error) error` *(new)* in `core/database/tx.go`: `c.DB()`, `Begin`, `fn(tx)`, always `Rollback`; the 14 reads in §6 call it and return what `fn` captured. `deleteimpact.Snapshot` takes `c *database.Catalog` | A read cannot commit by construction, and a new read adds no guard row (user, 2026-12-05) | A `beginRead` kind the guard checks for `Commit`; a generic `Read[T]` — `ListCitationWorkspaces` returns two values |
| D-4 | The guard's list is keyed `path#Func` (`path#Type.Method`) with a kind, `beginSetup` or `beginTestSupport` *(new)*; a test-support row outside a folder ending in `test` fails, and a row whose function no longer begins fails as stale | Per function, because `evidencegraphs.go` holds `EnsureRefs` beside a read; each kind is checked | Per file; a `*test` folder rule with no list — the working rule asks for a named list |
| D-5 | The guard matches the selectors `Begin` and `BeginTx`; files directly in `core/database/` and in `core/writes/` stay exempt; the test keeps its name | `BeginTx` is the same escape; the root holds `BeginWrite`, `Read` and the migrator; the working rule names the test | Matching `BeginWrite`; renaming the test |
| D-6 | `namealiases/add.go#AddProductNicknames` is a `beginSetup` row; its reason says S18-30 deletes it | The list holds what is there at the base; the stale check makes S18-30 drop the row | Leaving it out — the guard would fail today |
| D-7 | The guidance text is the text in **Design → Guidance**, word for word | One wording across two skills and two rules | — |
| D-8 | `date-values.mdc`, `seeded-vocabulary.md` and the quick lens are corrected with the map row's files | The same stale names; working rule "A skill names only what production calls" | Leaving them — `check-guidance-names.py` misses `Insert` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Catalog.Read` *(new)* | method | `Catalog.BeginWrite` (`tx.go`); `database.ReadWhole` (`wholeread.go`) | `BeginWrite` marks the catalog busy for `writes.Run`; `ReadWhole` reads the graph cache, not SQL |
| `putNew` *(new)* in `datevalues_test.go` and `namevalues_test.go` | test helper | `Insert` | `Insert` is the name leaving; the helper calls `PutTx` |
| `beginKind` *(new)* (`beginSetup`, `beginTestSupport`), `beginEntry` *(new)* `struct { kind beginKind; why string }`, `beginAllowed` *(new)* `map[string]beginEntry` | test type, table | `TestNoLocalSQLSurface` `allowed` | That map is a set of method names; this one needs a kind per entry |
| `beginSite` *(new)* `struct { key string; begins bool }`; `beginSites(rel string, f *ast.File) []beginSite` *(new)*; `checkBegin(sites []beginSite, allowed map[string]beginEntry) []string` *(new)* | test type, funcs | the inline `ast.Inspect` in `TestBeginOnlyInDatabaseAndWrites` | The walk gains the function key; the check is pure so T-2 feeds it a table-local list |

**Builds on.** `core/internal/gosrc` `Files`; the guard's own `ast.Inspect`; `PutTx` as the one value write; `BeginWrite` as the root opener.
**Deletes.** `datevalues.Insert`, `datevalues.InsertTx`, `datevalues.UpdateTx`, `namevalues.Insert`, `namevalues.InsertTx`, `namevalues.UpdateTx`; the `c.DB()` / `Begin` / `Rollback` lines in the 14 reads; the `db *sql.DB` parameter of `deleteimpact.Snapshot` and its callers' `c.DB()`; the `core/database/` prefix skip in the guard; every stale line in §4.
**Next adds.** A new read under `core/database` calls `c.Read` and adds no row. S18-28's write-open check reaches every such read through `DB()`. S18-30 deletes `AddProductNicknames` and its row.

### Reach

None — the reads return what they return today; production calls nothing removed.

### Scale

None — each moved read runs the same queries in one transaction, as now; the guard parses the same files.

### Edges

- **Assumptions.** `Read` rolls back after `fn` returns, error or not, and returns `fn`'s error; a read that panics still rolls back (`defer`). The guard reads a `FuncDecl`'s body, closures included; a `Begin` at package level has no function and fails as unlisted with key `path#` (T-2 row 4).
- **Neighbors.** `Catalog.Read` itself calls `Begin` in `core/database/tx.go`, which is exempt (AC-2.4). A function that calls `c.Read` is not a beginning site.
- **Removed inputs.** None — no rule decides on data.
- **Real data.** The rows below (10 at the base, plus `Canon.Date` from D-2) and the 14 reads are every non-test `Begin` under `core/database/<pkg>/` at the base, from `rg -n "\.Begin\(|\.BeginTx\(" core/database --type go -g '!*_test.go'`, less `namevalues.Insert`.
- **Untrusted size.** None — no input the app did not write.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database` (`tx.go`) | `Read` (D-3). Doc comment: one consistent read on its own transaction, always rolled back; a write goes through `writes.Run` |
| `core/database/datevalues` | Delete `Insert`, `InsertTx`, `UpdateTx`. Tests: `putNew`, `TestPutLookup` (D-1) |
| `core/database/namevalues` | Delete `Insert`, `InsertTx`, `UpdateTx`. Tests: `putNew`, `TestPutLookup` (D-1) |
| `core/database/graphcache/graphcachetest`, `core/database/deleteimpact/release_audit_test.go`, `core/database/sources/records_bench_test.go` | `PutTx` (D-2) |
| The 14 reads | `c.Read(func(tx *sql.Tx) error { … })`; the body and the returned values stay. `deleteimpact.Snapshot(c *database.Catalog, kind, id)`; `GetDeleteImpact` and `graphImpact` pass `c` |
| `core/writes/begin_test.go` | The guard below |

The 14 reads: `citationrender` `RenderPreview` (`preview.go`), `RenderAll` (`render.go`); `deleteimpact` `Snapshot`, `UsedBy`, `UsedByAll` (`impact.go`); `evidencegraphs` `UnlinkImpact`; `metadatafields` `List`; `promote` `UnpromoteImpact` (`unpromote_impact.go`); `sourcemetadata` `ListCitationWorkspaces` (`annotation.go`), `ListWorkspaces`, `ListDraftWorkspace`; `sourcetypes` `GetFormats` (`formats.go`), `List`; `sourcevocab` `ListSuggestions`. Each read keeps its exported signature and becomes a wrapper; its body moves unchanged into an unexported `…Tx(tx *sql.Tx, …) (T, error)` *(new)* in the same file, named for the function (`renderPreviewTx`), or calls the existing `…Tx` twin where the body is already one call (`UsedBy` → `InboundTotal`, `Snapshot` → `Impact`):

```go
func RenderPreview(c *database.Catalog, in PreviewInput) (Preview, error) {
	var out Preview
	err := c.Read(func(tx *sql.Tx) (err error) {
		out, err = renderPreviewTx(tx, in)
		return err
	})
	if err != nil {
		return Preview{}, err
	}
	return out, nil
}
```

A read with two results captures both the same way. On an error the wrapper returns the zero values, as today. A check that runs before `c.DB()` today (an id length, an empty list) stays before `c.Read`. `GetFormats` checks the id after `c.DB()` today; it now checks it first, so a closed catalog with a bad id returns `ErrInvalid` (accepted). `Snapshot` keeps `if c == nil { return Report{}, ErrInvalid }`.

`beginSites` emits one site per top-level `FuncDecl` (key `rel#Name`, or `rel#Type.Method` with the receiver's base type name, `*` and type parameters dropped) and one site keyed `rel#` for a `Begin` outside any function; `begins` is a selector `Begin` or `BeginTx` anywhere in the body, closures included. `checkBegin` returns, sorted: each beginning site not in `allowed`; each `beginTestSupport` row whose `path.Dir` has no segment ending in `test`; each `allowed` key with no beginning site (stale). Each line names the key. The test walks `gosrc.Files(t, "core", "api")`, skips `_test.go`, files with `path.Dir(file.Rel) == "core/database"` and files with the prefix `core/writes/`, parses the rest, calls `checkBegin` once over every file's sites with `beginAllowed`, and fails listing the lines. The doc comment says a read uses `Catalog.Read`, a write `writes.Run`, and the two kinds are the rest.

| Key | Kind | Why (the `why` string) |
| --- | --- | --- |
| `core/database/autoreconciler/autoreconciler.go#EnsureCatalog` | setup | rebuilds the stale cache on open |
| `core/database/autoreconciler/autoreconcilertest/autoreconcilertest.go#AssertCacheMatchesRebuild` | test support | compares the cache to a rebuild |
| `core/database/evidencegraphs/evidencegraphs.go#EnsureRefs` | setup | mints missing refs on open |
| `core/database/evidencegraphs/evidencegraphstest/scaleseed.go#NewScaleSeed` | test support | seeds the scale fixture |
| `core/database/graphcache/graphcachetest/graphcachetest.go#Canon.Members` | test support | seeds a handle's members |
| `core/database/graphcache/graphcachetest/graphcachetest.go#Canon.Date` | test support | stores a kept date |
| `core/database/namealiases/add.go#AddProductNicknames` | setup | no caller; S18-30 deletes it |
| `core/database/namealiases/namealiases.go#Install` | setup | catalog create |
| `core/database/nameformats/registry.go#Install` | setup | catalog create |
| `core/database/searchindex/searchindex.go#EnsureCatalog` | setup | rebuilds the index on open |
| `core/database/searchindex/searchindextest/searchindextest.go#AssertDocsMatchRebuild` | test support | compares documents to a rebuild |

The implementer's run is the authority on the set: a function the guard finds that is neither a row nor one of the 14 reads, or a row the guard reports stale, is a Stop condition, except `AddProductNicknames` when S18-30 has landed (drop the row).

### FFI

`api/proto/engine.proto`: comment-only. `DateValueInput` → "DateValueInput is an owner's date; the engine stores it with datevalues.PutTx (kind point|range; see docs/structured-date-model.md)." `NameValueInput` → "NameValueInput is an owner's name; the engine stores it with namevalues.PutTx (form + optional parts)." Regenerate with `./scripts/generate-proto.sh`. `api/ffi/handlers/delete_impact.go`: `Snapshot(c, kind, id)` (D-3).

### macOS

None — the regenerated `engine.pb.swift` changes two comments only.

### Guidance

The full owner-write rule stays where it is: `add-date-value` § Owning a DateValue and `add-name-value` Extending helpers item 3. The other lines point there.

| File | Replace | With |
| --- | --- | --- |
| `.agents/skills/add-date-value/SKILL.md:30` | "Call sites for storage: `datevalues.Insert(c, v)` / `datevalues.Lookup(c, id)`." | "Storage: an owner writes its date with `datevalues.PutTx` inside `writes.Run` (§ Owning a DateValue); reads use `datevalues.LookupTx` / `LookupManyTx`." |
| `.agents/skills/add-name-value/SKILL.md:30` | "Call sites for storage: `namevalues.Insert(c, v)` / `namevalues.Lookup(c, id)`." | "Storage: an owner writes its name with `namevalues.PutTx` inside `writes.Run` (Extending helpers, item 3); reads use `namevalues.LookupTx` / `LookupManyTx`." |
| `.agents/skills/add-date-value/SKILL.md` "Extending helpers" item 3 | "Functions take `*database.Catalog` today (same as `users`). Tx-scoped inserts wait until an audited write path needs them." | "Writes take the transaction of `writes.Run` (§ Owning a DateValue)." |
| `docs/seeded-vocabulary.md` §4.1 | "Unknown non-empty keys are refused on Insert." | "`namevalue.Validate` refuses unknown non-empty keys." |
| `.agents/skills/review-pr/lenses/quick.md` "Good finding shape" | `datevalues.InsertTx` and `UpdateTx` (each mention) and `(line 114)`, `(line 126)` | `datevalues.PutTx` for the guarded write and "an edit through `update`" for the unguarded one, with no line numbers |
| `.agents/skills/add-name-value/SKILL.md:47` | "`Validate` (and so Insert) **rejects**" | "`Validate` (and so `PutTx`) **rejects**" |
| `.agents/skills/add-name-value/SKILL.md:55` | "Prefer **new** rows when a name assertion changes rather than mutating an existing NameValue." | "When an owner's name changes, `PutTx` edits the row it holds in place (item 3)." |
| `.agents/skills/add-name-value/SKILL.md:65` item 3 | "Functions take `*database.Catalog` today (same as `datevalues`). An owner on an audited write path uses the Tx forms:" | "Writes take the transaction of `writes.Run`:" (the rest of the item stays) |
| `.cursor/rules/date-values.mdc:11` | "use `datevalues.Insert` / `Lookup` for storage; an owner (an Observation, a Source) stores its date through `datevalues.PutTx` (edit in place, audited)" | "an owner (an Observation, a Source) stores its date inside `writes.Run` through `datevalues.PutTx` (edit in place, audited); reads use `datevalues.LookupTx` / `LookupManyTx`" |
| `.cursor/rules/name-values.mdc:11` | "use `namevalues.Insert` / `Lookup` for storage; an owner stores its name through `namevalues.PutTx`" | "an owner stores its name inside `writes.Run` through `namevalues.PutTx`" (the parenthesis stays), and "; reads use `namevalues.LookupTx` / `LookupManyTx`" before "; required `form`" |
| `.cursor/rules/name-values.mdc:12` | "(and Insert) rejects" | "(and `PutTx`) rejects" |
| `core/namevalue/namevalue.go` `MaxPartBytes` | "Insert and Validate are not bounded here yet." | "PutTx and Validate do not bound it yet." |
| `docs/structured-name-model.md` §part types | "Insert rejects unknown non-empty types." | "`Validate` rejects unknown non-empty types." |
| `docs/ideas/share-packages.md` row S14-26 | "not in `namevalue` `Insert` or `Validate`" | "not in `namevalues.PutTx` or `namevalue.Validate`" |
| `.agents/skills/add-catalog-query/SKILL.md:54` | "opens one read transaction (`db.Begin`, deferred `Rollback`), as `deleteimpact.Snapshot` does, so its queries see one state." | "runs inside `c.Read(func(tx *sql.Tx) error { … })`, which always rolls back, so its queries see one state; a function that begins its own transaction under `core/database` fails `TestBeginOnlyInDatabaseAndWrites`." (the rest of the paragraph stays) |
| `core/writes/README.md:15` | "A test fails on `.Begin()` outside `core/database` and `core/writes`." | "A read takes one transaction through `Catalog.Read`; a test fails on any other `.Begin()` outside the `core/database` root and `core/writes`, except a named setup or test-support function." |
| `core/database/namevalues/namevalues.go` package comment | "Observation saves call UpdateTx to rewrite a row an observation already points at, so value_name_id stays stable. Other callers attach a new row." | "An owner stores its name with PutTx, which rewrites the row it already points at, so value_name_id stays stable." |
| `.agents/skills/add-ffi-handler/SKILL.md` "Catalog RPCs" | "(a layout row, the type–field join)" | "(a subject position, the type–field join)" |
| `.agents/skills/add-searchable-kind/SKILL.md` checklist | "Write-path reproject on domain mutators (same tx when practical)" | "A `Search` doc on the table's `effects` entry: `writes.Run` reprojects the document in the write's transaction (this skill's §3 item 2); a mutator never reprojects itself" |
| `.agents/skills/add-workspace-location/SKILL.md` §4 | "(pattern: `SourcesListView`, `MetadataView`)" | "(pattern: `MetadataView`)" |
| `core/database/effects/README.md` `Unaudited` sentence | "(`users`, layout rows, grade tables)" | "(`users`, subject positions, grade tables)" |
| `core/database/effects/README.md` `Set.Reads` vocabulary | the seven entries, in their current order | the eight entries in the order of `effects.Reads` (`citations`, `citation_boards`, `evidence_graph_progress`, `evidence_graphs`, `inherited_values`, `property_terms`, `source_holdings`, `source_records`), the new one reading "`evidence_graphs` (a Source's graph list with each graph's linked Artifacts; moved by a graph row and by its Artifact links)"; the other entries' text stays |

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — Each value package exports one write**
Files: `core/database/datevalues/datevalues.go`, `datevalues_test.go`, `core/database/namevalues/namevalues.go`, `namevalues_test.go`, `core/database/graphcache/graphcachetest/graphcachetest.go`, `core/database/deleteimpact/release_audit_test.go`, `core/database/sources/records_bench_test.go`. Skills: `add-date-value`, `add-name-value`.
Do: D-1 and D-2; delete the six functions; drop imports that go unused.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/...` passes; `go vet ./...` passes; `rg -n "\b(Insert|InsertTx|UpdateTx)\(" core/database/datevalues core/database/namevalues` prints nothing.

**STEP-2 — Reads run through `Catalog.Read`**
Files: `core/database/tx.go`, `core/database/tx_test.go` *(new)*, the 14 reads' files, `api/ffi/handlers/delete_impact.go`, `core/database/evidencegraphs/evidencegraphs_test.go`. Skill: `use-catalog-session`.
Do: D-3 and T-3; move each read, keeping its body and checks.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/...` passes; `rg -n "\.Begin\(\)" core/database --type go -g '!*_test.go'` lists only `tx.go` and the 11 functions of §6.

**STEP-3 — The Begin guard names each transaction**
Files: `core/writes/begin_test.go`.
Do: the guard in **Design → Go core**, and T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/writes/` passes.

**STEP-4 — The value guidance names `PutTx`**
Files: the value rows of **Design → Guidance** (the `namevalues.go` comment included), `api/proto/engine.proto`, the regenerated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`.
Do: the replacements; `./scripts/generate-proto.sh`. Where `protoc` or a plugin is missing, edit the same two comments by hand in `engine.pb.go` and `engine.pb.swift` (comment text only) and say so in the PR body.
Check: the §10 step 1 commands print nothing; `python3 scripts/check-guidance-names.py` passes.

**STEP-5 — The other stale lines**
Files: the `add-catalog-query`, writes README, `add-ffi-handler`, `add-searchable-kind`, `add-workspace-location` and effects README rows of **Design → Guidance**.
Do: the replacements.
Check: `rg -n "a layout row, the type|domain mutators|SourcesListView\`, \`MetadataView|layout rows, grade" .agents core/database/effects` prints nothing; `rg -n "db\.Begin" .agents .cursor docs/*.md core --glob '*.md' --glob '*.mdc'` prints nothing.

**STEP-6 — Docs**
Files: `docs/deployment-plan/spike-18/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note).
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Store test dates and names through PutTx and delete the unused Insert and UpdateTx.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `datevalues_test.go`, `namevalues_test.go` `TestPutLookup` (renamed), `TestPutTx` | Unchanged cases through `putNew` → pass | AC-2.6, D-1 |
| T-2 | Go | `core/writes/begin_test.go` `TestBeginGuardRules` *(new)*, table-driven: each row a source string and a rel path, parsed with `parser.ParseFile(…, src, 0)`, through `beginSites`, then `checkBegin` with the row's own `allowed` map | 1: `func F() { db.Begin() }` at `p/x.go`, unlisted → one error `p/x.go#F`. 2: the same, listed `beginSetup` → none. 3: listed, body has no `Begin` → stale error. 4: `var _ = db.Begin` at package level → error `p/x.go#`. 5: `func (k *K) M() { db.BeginTx(ctx, nil) }` at `p/ptest/x.go` listed `beginTestSupport` as `p/ptest/x.go#K.M` → none. 6: the same at `p/x.go` listed `beginTestSupport` → error | AC-2.1, AC-2.2, AC-2.3, D-4, D-5 |
| T-3 | Go | `core/database/tx_test.go` `TestReadRollsBack` *(new)*, package `database`, catalog from `Create(t.TempDir(), …)` as `TestCreateOpen` does | `c.Read` with `fn` running `INSERT INTO users (id, display_name, ref)` as `core/writes/run_test.go` does and returning nil → the row is absent after; `fn` returning `errX` → `Read` returns `errX` | AC-2.5, D-3 |
| T-4 | Go | `core/writes/begin_test.go` `TestBeginOnlyInDatabaseAndWrites` | The repo at this PR → pass | AC-2.4, AC-2.6 |

Must stay green: everything `scripts/check-pr.sh` runs; the handler tests under `api/ffi/handlers` (delete impact, metadata, source types) are the suites most likely to break if a read's body moved wrong.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/structured-name-model.md, docs/seeded-vocabulary.md (STEP-4)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

No app check: nothing the app shows changes.

1. AC-1.1: run both sweeps; neither prints a line:

   ```bash
   rg -n "(datevalues|namevalues)\.(Insert|InsertTx|UpdateTx)\b" -g '!docs/deployment-plan/**' .
   ```

   ```bash
   rg -nw "Insert|InsertTx|UpdateTx" .agents/skills/add-date-value .agents/skills/add-name-value .agents/skills/review-pr/lenses/quick.md .cursor/rules/date-values.mdc .cursor/rules/name-values.mdc docs/structured-name-model.md docs/seeded-vocabulary.md core/namevalue/namevalue.go core/database/namevalues/namevalues.go docs/ideas/share-packages.md
   ```

2. AC-1.2, AC-1.3, AC-3.1, AC-3.2, AC-3.3, AC-3.4: open each file named in the AC and read the line against **Design → Guidance**; each reads as the With column.
3. AC-2.1: add `func probe(c *database.Catalog) { db, _ := c.DB(); db.Begin() }` to `core/database/sources/sources.go` and run `CGO_ENABLED=1 go test -tags fts5 ./core/writes/ -run TestBeginOnlyInDatabaseAndWrites`: it fails naming `core/database/sources/sources.go#probe`. Remove the probe.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S18-30 lands first and deletes `add.go` | The stale check reports the row; drop it (§6 Go core) |
| A read's early return moves inside `fn` and changes an error | STEP-2 keeps each check before `c.Read`; the handler suites hold the errors |
| A missed guidance line | The §10 sweeps; `check-guidance-names.py` does not catch them, since other packages keep an `UpdateTx` |

**Stop and report if:**

- A caller of a function in **Deletes** exists outside the files STEP-1 names.
- A case of `TestPutLookup` fails through `putNew` where it passed through `Insert`.
- One of the 14 reads cannot move onto `c.Read` without changing what it returns or its error, or calls `Commit`.
- The guard finds a function calling `Begin` or `BeginTx` that is not a row of §6, or reports a row other than `AddProductNicknames` stale.

## 12. Open questions

None.

## 13. PR

**Title:** S18-29 — Skills name the audited write path
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence (the `rg` output, the test names); deviations from the plan; the manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-29-skills-name-audited-write.md`.
