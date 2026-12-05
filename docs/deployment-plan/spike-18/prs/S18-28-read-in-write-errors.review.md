# Review — S18-28 A cache read inside a write fails instead of hanging

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1 (no blocker; no round 2). **Reviewers:** maintainability (opus), executability (sonnet)
**Cost:** 2,911 words at round 1, 3,087 after the answers (+6%).

## To user

None.

## Writer's own calls

- A cache hit inside a write still returns the committed value; only a read that needs the connection is refused (D-2).
- `ErrReadInWrite` is an `errors.New` sentinel with no wire code or copy, as `ErrWholeOnWrite` (D-5).
- `QueryRow` is refused through a context whose `Err()` is the sentinel, since `*sql.Row` cannot carry an error (D-4).
- Version bump: none.

## Round 1 — maintainability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | major | Put the refusal in the handle the catalog gives the graph, not a callback checked at each graph read path and again in `Verify` | Fixed: D-3; `Graph.db` becomes `dbsql.Querier`, `catalogQuerier` in `core/database`; the graph callback, `readErr` on the graph and the `Verify` check are gone |
| M-2 | major | `PurgeUnreferenced`'s comment says its lookup waits; the sweep misses it | Fixed: §6 `purge.go` row, STEP-3, DoD sweep widened |
| M-3 | minor | Two bools for one write lifecycle | Fixed: D-1 one `writePhase` replaces `writing` |
| M-4 | minor | Facts written twice (Decisions restate §6; prototype result in four places) | Fixed: Decisions keep the reason; the prototype result is in §4 only |
| M-5 | nit | `readable` vs `readErr` naming | Fixed: `(*Catalog).readErr()` only |
| M-6 | nit | Say why `ErrReadInWrite` has no code, unlike `ErrWriteReentry` | Fixed: §6 `tx.go` row, doc comment |

## Round 1 — executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | major | Out row's `rg` claim is false | Fixed: the command excludes tests and lists the true set |
| X-2 | major | STEP-2's check does not compile the whole tree after a signature change | Fixed: `go vet ./core/... ./api/...` added |
| X-3 | major | `Verify` insertion point ambiguous | Fixed by M-1: `Verify` needs no check of its own; T-1's Verify row loads the vocabulary first |
| X-4 | minor | Refused read and `g.note()` | Fixed: D-6 |
| X-5 | minor | completed.md and map-row wording left open | Fixed: STEP-3 |
| X-6 | minor | "Most likely to break" lists too few `BeginWrite` callers | Fixed: §8 names `effects` too |
| X-7 | nit | Xcode tests could not be run in review | Noted: check-pr runs them |
