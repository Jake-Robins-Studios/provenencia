# Ship log — S18-28 A cache read inside a write fails instead of hanging

**Plan:** [`S18-28-read-in-write-errors.md`](S18-28-read-in-write-errors.md) · **Branch:** `s18-28-read-in-write-errors` · **PR:** #1165
**State:** ready

## Round 0 — implement
Head `78b125af6`. Gate PASS (orchestrator run). Report: `main` moved `d4fbdbd`→`828682794`, no Current-state row changed; extra docs commit split from code commits; `PurgeUnreferenced` comment wrapped; `BeginWrite` checks `c.db == nil` under `c.mu` per §6.

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, SEC-1 | CON, SEC | major | Graph read after `Close` panics (nil `c.db`) instead of returning `sql: database is closed` | Fix now → F-1 | verified: both reviewers reproduced the panic with an overlay probe; `catalogQuerier` reads `q.c.db` per call (tx.go:47-61), `Close` nils it (catalog.go:241) |
| CON-2, MNT-2 | CON, MNT | major | `database.Querier` comment missing the ErrReadInWrite clause (Scope In row 3, §6) | Fix now → F-2 | verified: tx.go:95-96 unchanged from base |
| MNT-1, CON-5 | MNT, CON | minor | `BeginWrite`/`EndWrite` comments still describe the deleted busy flag | Fix now → F-2 | stale comment in a changed file; tx.go:141,190 |
| CON-3 | CON | major | Plan has no Landed note (STEP-3, DoD) | Fix now → F-3 | verified: only the Status line changed in 78b125af6; F-1 is now a difference from the plan |
| CON-4 | CON | minor | T-2 rollback rows read after `EndWrite`, cannot see the closed phase | Rejected | `RunChanges` runs no step between the deferred `Rollback` and `EndWrite` (run.go:48-49), so no T-2 row can observe it; T-3 `TestBeginWriteRefusesReads` covers the rollback phase directly (AC-2.3) |
| MNT-3 | MNT | minor | `Graph` holds `db` and `alt` of one type; fold `alt` into `db` with a write-graph marker | Follow-up | D-3 chose to keep `alt`; the change reaches `cache.go`, outside In. Dropped by the user (2026-12-05) |

Nits (logged): `MNT-4 · core/database/tx.go:70 · drop unused receiver r on refusedContext.Done, one line` · `MNT-5 · core/database/tx.go:76 · closedChan → refusedDone`

### Fix plan 1
**F-1 — A graph read after Close returns an error, not a panic** (from CON-1, SEC-1)
Files: `core/database/tx.go`, `core/database/catalog.go`, `core/database/catalog_test.go`.
Failing test first: `TestGraphReadAfterClose` in `core/database/catalog_test.go` — `Create`, `g := c.Graph()`, `g.Drop()`, `c.Close()`, then `g.Vocabulary()` must return a non-nil error and not panic.
Do: give `catalogQuerier` the handle it was attached with: `catalogQuerier{c: c, db: c.db}` in `attachGraph`; `Query`/`QueryRow` check `q.c.readErr()` and then query `q.db` (the refused `QueryRow` path too). Update the type's comment to say it holds the handle and asks the catalog only for the write phase.
Check: the test passes; T-1, T-2, T-3 still pass; scripts/check-pr.sh PASS.

**F-2 — Comments say what the write phase does** (from CON-2, MNT-2, MNT-1, CON-5)
Files: `core/database/tx.go`.
Do: `database.Querier` comment gets §6's text: "A read inside writes.Run must use the Tx: the catalog has one connection, and a read on the catalog while the transaction is open returns ErrReadInWrite." `BeginWrite`: say it opens the write's transaction (phase open) and a read on the catalog returns ErrReadInWrite until `Tx.Commit` or `Tx.Rollback` closes it. `EndWrite`: say it ends the write (phase idle); Run defers it so AfterCommit and listeners, which run after the close, still count as inside the write and refuse a second write.
Check: `rg -n "busy" core/database/*.go` finds no doc comment; scripts/check-pr.sh PASS.

**F-3 — Landed note** (from CON-3)
Files: `docs/deployment-plan/spike-18/prs/S18-28-read-in-write-errors.md`.
Do: add a Landed note under Status listing every difference from the plan, including F-1 (`catalogQuerier` holds the `*sql.DB` it was attached with, so a read after `Close` returns `sql: database is closed`).
Check: scripts/check-plan-docs.py on the plan passes.

## Round 1 — fix
Head `854815fb0`. Gate PASS (orchestrator run). F-1 (test red first: nil-pointer panic), F-2 in `afecb3d88`; F-3 in `854815fb0` (Landed note also records round-0 deviations).
Read by the orchestrator: MNT-1/CON-5 **Resolved** (BeginWrite/EndWrite comments name the phase); SEC-1 **Resolved** (`catalogQuerier` holds `db`, refused path too).

## Round 2 — review
Reviewers: CON (Scope `78b125af6...854815fb0`). Not re-sent: MNT, SEC+PRF (minors only, read above).

No findings. CON-1, CON-2, CON-3 **Resolved** (verified by the round-2 reviewer; targeted tests pass).

## Result
Gate PASS at `854815fb0` · open: none · follow-ups: MNT-3 (dropped by the user) · to user: —

## Cost
Plan: 3,094 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 102k |
| 1 | CON | opus | 56k |
| 1 | MNT | opus | 54k |
| 1 | SEC+PRF | opus | 50k |
| 1 | implementer (fix) | sonnet | 82k |
| 2 | CON | opus | 39k |
| | **Total** | | **383k** |
