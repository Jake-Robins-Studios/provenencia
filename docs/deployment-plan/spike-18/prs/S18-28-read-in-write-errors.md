# S18-28 — A cache read inside a write fails instead of hanging

**Status:** Landed in #1165 (2026-12-05)
**Landed:** `catalogQuerier` holds the `*sql.DB` it was attached with (`catalogQuerier{c, db}`), not only the catalog, so a graph read after `Close` returns `sql: database is closed` instead of panicking on a nil `c.db`; `TestGraphReadAfterClose` covers it. `BeginWrite` checks `c.db == nil` under `c.mu` and returns `ErrClosed` (§6). The `PurgeUnreferenced` comment is wrapped. The writes docs change rides in its own commit, apart from the code commits.
**Spike / slice:** Spike 18 · Batch 8 — Cache self-checks
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: Go core and docs only)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-28-read-in-write-errors`
**Version bump:** none — no production path reads the catalog inside an open transaction (a miss there would hang today), so the shipped app does not change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit M4](../app-audit.md#m4--a-cache-read-inside-a-write-hangs); working rule (Batch 8) "A cache read inside a write is an error"; bar 16, last clause
**Planned:** 2026-12-05 against `main` @ `d4fbdbd`
**Review:** [`S18-28-read-in-write-errors.review.md`](S18-28-read-in-write-errors.review.md) — Fits with changes / Ready with changes, 1 round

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

The catalog has one SQLite connection, and the transaction `writes.RunChanges` opens holds it. Today a read inside that transaction which needs the connection (a miss on the catalog's graph cache, or any query on `Catalog.DB()`) waits for it forever. After this PR it returns `database.ErrReadInWrite` at once, so the developer who writes such a read gets a failing test with a named error instead of a hung suite (audit M4: two reviewers hit the hang writing probes).

**Why now.** Bar 16: the cache checks are a gate, and S18-27's verify run is the first place a new fixture would hit this.

**What stays.** A write's own graph (`graphcache.Over(tx)`) reads through the transaction as before. Reads in `AfterCommit` steps and commit listeners, which run after COMMIT, read the catalog as before. A cache hit returns the committed value as before (D-2).

## 2. User stories

**US-1.** As a contributor, when code inside a write reads the catalog instead of the transaction, I get `database.ErrReadInWrite` within a second, so the mistake fails a test instead of hanging it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Inside a `writes.Call` closure on a catalog whose graph was just dropped, `c.Graph().Vocabulary()` | Returns an error that `errors.Is` `database.ErrReadInWrite`; the write returns within 1 s |
| AC-1.2 | Inside the closure, `c.DB()` | `nil, database.ErrReadInWrite` |
| AC-1.3 | Inside the closure, `c.Graph().QueryRow("SELECT 1").Scan(&n)` and `c.Graph().Query("SELECT 1")` | Each returns `database.ErrReadInWrite` |
| AC-1.4 | With the vocabulary loaded before the write, inside the closure, `c.Graph().Verify()` | `database.ErrReadInWrite` |
| AC-1.5 | Inside the closure, `graphcache.Over(tx.Tx).Vocabulary()` | The vocabulary, no error |

**US-2.** As the engine, every read that runs once the transaction is closed reads the catalog as it does today.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | An `AfterCommit` step reads `c.Graph().Vocabulary()` and queries `c.DB()` | Both succeed |
| AC-2.2 | A commit listener's `OnCommit` queries `c.DB()` | Succeeds; `RunChanges` returns no error |
| AC-2.3 | A closure returns an error (rollback), or an empty change list (rollback); then `c.DB()` | Succeeds |
| AC-2.4 | `BeginWrite`, then `tx.Commit()` or `tx.Rollback()`, then `c.DB()`, before `EndWrite` | Succeeds. Between `BeginWrite` and the close, `c.DB()` is `ErrReadInWrite` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `Catalog.DB()` returns `ErrReadInWrite` while a write's transaction is open | STEP-1, AC-1.2, AC-2.4 |
| The catalog graph's queries and `Verify` return `ErrReadInWrite` while a write's transaction is open | STEP-2, AC-1.1, AC-1.3, AC-1.4 |
| `writes` README, `add-catalog-query`, the `PurgeUnreferenced` comment and the `database.Querier` comment say a read inside a write returns the error | STEP-3 |

| Out | Home |
| --- | --- |
| A write's own graph (`graphcache.Over`) | not planned (map: unchanged) |
| A cache hit inside a write | not planned (D-2) |
| A `*sql.DB` fetched before the write and queried inside it | not planned: no non-test code outside `Catalog` and `graphcache` keeps the handle (`rg -n "\*sql\.DB\s*$" core api -g "!*_test.go"` lists `Catalog.db`, `Graph.db` and `graphcachetest`) |
| `Catalog.Read` | S18-29 (it calls `c.DB()`, so it gains the error) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Connection | `core/database/catalog.go` `openDBURI` | `SetMaxOpenConns(1)`: a second query waits for the one connection |
| Catalog handle | `core/database/catalog.go` `Catalog.DB` | Returns `c.db` with no check of an open write |
| Graph attach | `core/database/catalog.go` `attachGraph` | `graphcache.New(c.db)` |
| Write state | `core/database/tx.go` `BeginWrite`, `EndWrite`, `Catalog.writing` | `writing` spans the transaction, `AfterCommit` and the listeners; nothing records when the transaction itself closes. `BeginWrite` sets `writing`, then calls `c.DB()` |
| Tx | `core/database/tx.go` `Tx` | Embeds `*sql.Tx`; `Commit` and `Rollback` are the promoted `*sql.Tx` methods |
| Querier comment | `core/database/tx.go` `Querier` | "A read inside writes.Run must use the Tx: the catalog has one connection." |
| Graph reads | `core/database/graphcache/graph.go` `Graph.db`, `query`, `queryRow`, `New`, `Over` | `Graph.db` is a `*sql.DB`, read only by `query`/`queryRow` (after `g.note()`, when `alt` is unset) and `Verify`; `Over` and `LinkLoadSQL` call `New(nil)` |
| Graph as querier | `core/database/namealiases/namealiases.go` `Index` Build, `core/database/nameformats/nameformats.go` `Default` Build (uses `QueryRow`), `core/database/evidencegraphs/index.go` `Index` Build | Pass the `*Graph` to package reads as a `dbsql.Querier` |
| Verify | `core/database/graphcache/verify.go` `Graph.Verify` | `truthFn(g.db, ids)` reads `g.db` directly, past `query` |
| Listeners | `core/database/listen.go` `Notify`, `listenersNow` | Copy the list under `c.mu`, call listeners without it |
| Docs | `core/writes/README.md` paragraph 1; `.agents/skills/add-catalog-query/SKILL.md` "Reads inside a write" paragraph 1; `core/database/files/purge.go` `PurgeUnreferenced` comment | Say the closure must use the transaction; the skill says a `c.DB()` read "waits"; the purge comment says its lookup "waits for the connection the write holds" |
| Tests | `core/writes/run_test.go` `TestRunRefusesReentry`, `TestRunAfterCommitAndReentry`, `recListener`, `newCatalog`; `core/database/catalog_test.go` (package `database`) | No test reads inside a write |

A prototype of the refusal (a `txOpen` flag checked by `DB()` and by the graph's two query paths) at the planning base passed the whole Go suite; the one failure, `TestBusyPlaceBudgets` "delete one location at the city", fails on `main` on the same machine (725–834 ms against a 750 ms budget; S18-40Q's target).

**Precedent.** `database.ErrWriteReentry` (`core/database/tx.go`) refuses a second write from the `writing` flag under `c.mu`: the write phase replaces that flag (D-1). `database.ErrWholeOnWrite` (`core/database/wholeread.go`) is the precedent for a programmer-error sentinel made with `errors.New`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One write phase replaces `Catalog.writing`: idle, transaction open, closed (after COMMIT or rollback, still inside `RunChanges`). Only the open phase refuses reads | `AfterCommit`, listeners and the graph's association-endpoint load read after COMMIT, still inside the write | Checking `writing` — fails every after-commit read; a second bool beside `writing` — an impossible pair |
| D-2 | Only a read that needs the connection is refused: `Catalog.DB()` and each query on the graph's handle. A cache hit inside a write returns the committed value as today | A hit takes no connection and cannot hang; `WarmOnOpen` warms the graph, so production may read hits | Refusing every `Graph` method — a wider rule than the hang, over every entry API |
| D-3 | The catalog hands its graph a querier over `c.db` that refuses while the transaction is open; `graphcache` gains no gate of its own | The write state lives in `core/database`; every use of `Graph.db`, `Verify`'s `truthFn` included, goes through the handle | A callback checked at each graph read path — `Verify` bypasses the funnel and needs its own check |
| D-4 | The querier's `QueryRow` returns `c.db.QueryRowContext(refusedContext{err}, …)` when refused; `database/sql` returns the context's `Err()` before taking a connection, so `Scan` returns `ErrReadInWrite` | `*sql.Row` cannot be built with an error; `dbsql.Querier.QueryRow` returns `*sql.Row` | Changing `Querier.QueryRow` to return `Scanner` — about 40 files |
| D-5 | `ErrReadInWrite` is an `errors.New` sentinel; no apperr code, no L10n | A programmer error no production path reaches, as `ErrWholeOnWrite`; wire codes are permanent once shipped | An `apperr` code — a wire code and copy for a bug |
| D-6 | A refused graph read still counts in `SetQueryCounterForTest`: the refusal sits below `g.note()` | The counter counts what the graph asked for | — |
| D-7 | T-3 goes in `core/database/catalog_test.go`, not a new `tx_test.go` | S18-29 adds a `tx_test.go` in `core/database` *(new there)*; two new files of one name conflict | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `database.ErrReadInWrite` *(new)* | var | `database.ErrWriteReentry`, `database.ErrWholeOnWrite` | Different misuse: a read, not a second write or a graph-lifetime entry on `Over` |
| `writePhase` *(new, unexported type)*, `Catalog.phase` *(new, replaces `writing`)* | type, field | `Catalog.writing` | D-1 |
| `(*Catalog).readErr() error` *(new, unexported)* | func | `BeginWrite`'s `writing` check | One check for `DB()` and the graph's querier |
| `catalogQuerier` *(new, unexported, `core/database/tx.go`)* | type | `dbsql.Querier`; `graphcache.Over`'s `alt` | `alt` marks a write's graph (`cache.go` reads it); this guards the catalog's own handle |
| `refusedContext` *(new, unexported, `core/database/tx.go`)* | type | `context.WithCancelCause` | Its `Err()` is `context.Canceled`, not the cause (D-4) |
| `(*Tx).Commit`, `(*Tx).Rollback` *(new)* | method | promoted `*sql.Tx` methods | The close must move the phase |
| `TestRunRefusesReadInWrite`, `TestRunReadsAfterCommit`, `TestBeginWriteRefusesReads` *(new)* | tests | `TestRunRefusesReentry` | §8 |

**Builds on.** The reentry check under `c.mu` in `tx.go`; `dbsql.Querier`, which `Graph.db` becomes.
**Deletes.** `Catalog.writing` (replaced by `phase`).
**Next adds.** S18-29's `Catalog.Read` calls `c.DB()` and is refused inside a write with no change. Any new read on `Graph.db` is covered by the handle.

### Reach

None — no new path into existing code. The new state is an error where a call hung; no production path reaches it (§4).

### Scale

At the map's Scale nothing grows: each graph query and each `DB()` call takes `c.mu` once more.

### Edges

- **Assumptions.** One caller at a time: `catalogsession.Do` serializes, and `rg "go func" core api` finds no production goroutine, so no concurrent reader used to wait out a write. `Notify` calls listeners without `c.mu` (`listenersNow`), so `readErr()` taking `c.mu` from a listener does not deadlock (T-2). `database/sql`'s `DB.conn` returns `ctx.Err()` before it takes a connection (T-1 `QueryRow` row).
- **Neighbors.** After COMMIT, still inside `writing`: reads succeed (T-2). After a rollback: reads succeed (T-2, T-3). `Over(tx)`: reads succeed (T-1). A test that calls `BeginWrite` and never closes the transaction: reads now return the error instead of hanging. A `Commit` that fails: the phase moves to closed, since `database/sql` has released the connection.
- **Removed inputs.** None — no result is composed from inputs.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no data read.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database` (`tx.go`) | `ErrReadInWrite = errors.New("database: a read inside a write must use its transaction")`; its doc comment says it has no wire code, unlike `ErrWriteReentry`, because no production path reaches it. `writePhase` with `writeIdle` (zero), `writeOpen`, `writeClosed`. `BeginWrite`, under `c.mu`: a phase other than idle is `ErrWriteReentry`; `c.db == nil` is `ErrClosed`; `c.db.Begin()`, an error leaves the phase idle; then `writeOpen`. `Tx.Commit` and `Tx.Rollback` call the `*sql.Tx` method, then, when `t.catalog` is non-nil, move `writeOpen` to `writeClosed` under `c.mu` whatever the method returned. `EndWrite` sets `writeIdle`. `readErr()`: `ErrReadInWrite` in `writeOpen`. `catalogQuerier{c *Catalog}`: `Query` returns `readErr()`'s error or `c.db.Query`; `QueryRow` returns `c.db.QueryRowContext(refusedContext{err}, …)` when refused, else `c.db.QueryRow`. `refusedContext` implements `context.Context`: `Done` a closed channel, `Err` the error, `Deadline` none, `Value` nil; its doc comment names `database/sql`'s expired-context check and T-1. `Querier` comment: "A read inside writes.Run must use the Tx: the catalog has one connection, and a read on the catalog while the transaction is open returns ErrReadInWrite." |
| `core/database` (`catalog.go`) | `writing bool` → `phase writePhase`. `DB()` returns `nil, err` from `readErr()` after the closed check. `attachGraph`: `graphcache.New(catalogQuerier{c})` |
| `core/database/graphcache` (`graph.go`) | `Graph.db` and `New`'s parameter become `dbsql.Querier`; nothing else changes. `Over` and `LinkLoadSQL` keep `New(nil)` |
| `core/database/files` (`purge.go`) | `PurgeUnreferenced` comment: "Never call it inside a write function: there its lookup returns database.ErrReadInWrite and nothing is purged." |

### FFI

None — no RPC changes.

### macOS

None — Go only.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The catalog refuses a read while its transaction is open**
Files: `core/database/tx.go`, `core/database/catalog.go`, `core/database/catalog_test.go`. Skill: `add-catalog-query`.
Do: the `tx.go` and `catalog.go` rows of §6 except `attachGraph`; T-3.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/database/` passes.

**STEP-2 — The catalog graph refuses a query while the transaction is open**
Files: `core/database/graphcache/graph.go`, `core/database/catalog.go` (`attachGraph`), `core/writes/run_test.go`.
Do: the `graphcache` row of §6 and `attachGraph`; T-1, T-2.
Check: `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 ./core/writes/ ./core/database/graphcache/...` passes; `CGO_ENABLED=1 go vet -tags fts5 ./core/... ./api/...` passes (`New`'s callers are `attachGraph`, `Over` and `LinkLoadSQL` in `load.go`).

**STEP-3 — Docs**
Files: `core/writes/README.md`, `.agents/skills/add-catalog-query/SKILL.md`, `core/database/files/purge.go`, `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md` (map row), this plan.
Do: the `purge.go` row of §6. README paragraph 1, after "rather than `Catalog.DB`.": "A read on `Catalog.DB()` or a query on the catalog graph while the transaction is open returns `database.ErrReadInWrite`; `AfterCommit` steps and listeners run after the commit and read the catalog." Skill, "Reads inside a write" paragraph 1: replace "waits on the transaction that is already open" with "returns `database.ErrReadInWrite`, and so does a miss on `c.Graph()`". Map row status `Landed #N`; `completed.md` gets a paragraph at the top in the shape of the others (bold `**S18-28 — title** ([#N](…)).`, then two or three sentences); this plan's Status and a Landed note.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per step. The subject is one full imperative sentence ending in a period ("Return an error for a catalog read inside a write.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/writes/run_test.go` `TestRunRefusesReadInWrite` *(new)* | Table, each row a `read func(c *database.Catalog, tx *database.Tx) error` run inside `writes.RunChanges` returning `oneChange(t)`, after `c.Graph().Drop()`; the write runs in a goroutine and the test fails with "hung" after 1 s. Rows: `c.Graph().Vocabulary()`; `c.DB()`; `c.Graph().QueryRow("SELECT 1").Scan`; `c.Graph().Query("SELECT 1")`; `c.Graph().Verify()` with the vocabulary read before the write (Verify re-reads only what is loaded) → each `errors.Is(err, database.ErrReadInWrite)`. Row `graphcache.Over(tx.Tx).Vocabulary()` → nil | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, D-2, D-3, D-4 |
| T-2 | Go | `core/writes/run_test.go` `TestRunReadsAfterCommit` *(new)* | Table: an `AfterCommit` step reading `c.Graph().Vocabulary()` (after a drop) and `QueryRow("SELECT 1")` on `c.DB()` → nil; a listener (`Listen`) whose `OnCommit` queries `c.DB()` → nil and `RunChanges` returns nil; a closure returning `errors.New("fail")` and one returning no changes, then `c.DB()` and a query → nil | AC-2.1, AC-2.2, AC-2.3, D-1 |
| T-3 | Go | `core/database/catalog_test.go` `TestBeginWriteRefusesReads` *(new)* | Table over close = `Commit`, `Rollback`, `Commit` then `Rollback`: `Create` a catalog, `BeginWrite` → `DB()` is `ErrReadInWrite`; close → `DB()` and `SELECT 1` succeed before `EndWrite` | AC-2.4, D-1 |

Must stay green: everything `scripts/check-pr.sh` runs, `go-verify` included (every commit there runs `Verify` from a listener, after COMMIT). Most likely to break: `core/database/graphcache` (the `New` signature) and every test that calls `BeginWrite` directly (`deleteimpact`, `sourcetypes`, `effects`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: `rg -n "waits (on|for) the (transaction|connection)" .agents .cursor docs core` finds nothing; `rg -n "\bwriting\b" core/database/*.go` finds no field; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] PR description: what shipped, AC evidence, deviations
```

## 10. Manual check

None in the app: no production path changes. The reviewer runs `CGO_ENABLED=1 PROVENENCIA_NO_SYNC=1 go test -tags fts5 -run 'TestRunRefusesReadInWrite|TestRunReadsAfterCommit' -v ./core/writes/` and sees both pass in well under a second each.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A production path reads the catalog inside a transaction and now fails | The prototype suite run found none; `go-verify` and every FFI handler test run in check-pr |
| `database/sql` stops returning the context's own error | T-1's `QueryRow` row fails on the Go upgrade |

**Stop and report if:**

- A test outside §8 fails with `ErrReadInWrite`: name the test and the read; do not move the read onto the transaction.
- T-1's `QueryRow` row returns `context.Canceled` or another error than `ErrReadInWrite` (D-4).
- `TestCommitOfAnAssociationLoadsEndpoints` or any `go-verify` test fails with `ErrReadInWrite` (D-1).
- A file under §4 has changed so `BeginWrite`, `DB` or `query` no longer reads as described, or something other than `query`, `queryRow` and `Verify` reads `Graph.db` as a `*sql.DB`.

## 12. Open questions

None.

## 13. PR

**Title:** S18-28 — A cache read inside a write fails instead of hanging
**Body:** objective in one sentence; US-1 and US-2 with the T-# for each AC; deviations from the plan; `Plan: docs/deployment-plan/spike-18/prs/S18-28-read-in-write-errors.md`.
