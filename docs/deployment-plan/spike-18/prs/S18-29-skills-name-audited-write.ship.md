# Ship log — S18-29 Skills name the audited write path

**Plan:** [`S18-29-skills-name-audited-write.md`](S18-29-skills-name-audited-write.md) · **Branch:** `s18-29-skills-name-audited-write` · **PR:** #1169
**State:** ready

## Round 0 — implement
Head `f5302a86a`. Report: no deviations from the plan. `main` moved to `fab6a6197` since the Planned commit; implementer re-checked Current state, no row stale. Implementer's first gate run timed out in `api/ffi/handlers` under its own concurrent test load; its final run passed.

## Round 1 — review
Gate PASS at `f5302a86a` (orchestrator run).
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (route-reviewers matched only `macos/App/Platform/Generated/engine.pb.swift`, a regenerated doc-comment change with no user-facing effect).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-2 | CON, MNT | major | `date-values.mdc:11` attaches `ReleaseReplaced` to reads | Fix now → F-1 | verified: diff line reads "reads use … and releases a replaced one"; `name-values.mdc:11` has the right order. The plan's With text caused it; plain correctness, recorded in the Landed note |
| CON-2 (+ MNT outside-lens note) | CON | major | No Landed note; helper names differ from §6 | Fix now → F-2 | verified: plan diff changes only Status; `listWorkspacesOf`, `draftWorkspaceTx`, `renderAll` reuse, `ListSuggestions` inline |
| MNT-1 | MNT | major | `searchindextest` and `autoreconcilertest` hand-copy `Catalog.Read` and keep two guard rows | Fix now → F-3 | verified: `searchindextest.go:18-36` is `DB`/`Begin`/deferred `Rollback`/no commit, same as `tx.go:173`. Same-pass cleanup: this PR adds `Read` and the rows; supersedes the two `beginTestSupport` rows in the plan's Design table |
| CON-3 | CON | minor | New query-only bodies take `*sql.Tx`; the skill says `database.Querier` | Fix now → F-4 | the skill's repo-wide rule ("a read takes `database.Querier`") stands; change the signatures, not the skill. Call made in review |
| SEC/PRF | SEC+PRF | — | No findings | — | — |

Nits (logged): `MNT-3 · core/database/sourcemetadata/sourcemetadata.go:921 · rename listWorkspacesOf → listWorkspacesTx, draftWorkspaceTx → listDraftWorkspaceTx` · `MNT-4 · core/database/datevalues/datevalues.go:56 · narrow insert's Execer to *sql.Tx`

### Fix plan 1

**F-1 — Release clause back on the owner's write in `date-values.mdc`** (from CON-1, MNT-2)
Files: `.cursor/rules/date-values.mdc`.
Do: reorder line 11 to the `name-values.mdc` shape: "…through `datevalues.PutTx` (edit in place, audited) and releases a replaced one through `deleteimpact.ReleaseReplaced`; reads use `datevalues.LookupTx` / `LookupManyTx`; …". Change nothing else on the line.
Check: `grep -n "ReleaseReplaced; reads use\|ReleaseReplaced\`; reads use" .cursor/rules/date-values.mdc` prints line 11; scripts/check-pr.sh PASS.

**F-3 — Rebuild fixtures run on `c.Read`** (from MNT-1)
Files: `core/database/searchindex/searchindextest/searchindextest.go`, `core/database/autoreconciler/autoreconcilertest/autoreconcilertest.go`, `core/writes/begin_test.go`.
Do: in each fixture keep the `before` read outside, then wrap the rebuild and compare in `c.Read(func(tx *sql.Tx) error { …; return nil })` (fail the test on its error). Delete both rows' `beginAllowed` entries (`…searchindextest.go#AssertDocsMatchRebuild`, `…autoreconcilertest.go#AssertCacheMatchesRebuild`).
Check: `TestBeginOnlyInDatabaseAndWrites` passes (the stale-row check proves the rows are gone and no Begin is left); the packages that call these fixtures pass; `rg -n "\.Begin\(" core/database/searchindex/searchindextest core/database/autoreconciler/autoreconcilertest` prints nothing.

**F-4 — Query-only read bodies take `database.Querier`** (from CON-3)
Files: every unexported read body this PR added for `c.Read` (`metadatafields` `listTx`, `sourcetypes` `listTx`, `deleteimpact` `usedByAllTx`, and the rest of the new `…Tx` helpers in `citationrender`, `evidencegraphs`, `promote`, `sourcemetadata`, `sourcetypes/formats.go`, `sourcevocab`).
Do: a helper whose body only calls `Query`/`QueryRow` (directly or through other `Querier` functions) takes `q database.Querier` instead of `tx *sql.Tx`; a helper that needs more keeps `*sql.Tx`. Callers stay `c.Read(func(tx *sql.Tx) error { … helper(tx, …) })`. No behavior change.
Check: `git diff fab6a6197 -- core/database | grep -nE "^\+func \w+Tx\(tx \*sql\.Tx"` prints only helpers whose bodies need more than `Querier` (list each in the report with why); scripts/check-pr.sh PASS.

**F-2 — Landed note** (from CON-2) — do last
Files: `docs/deployment-plan/spike-18/prs/S18-29-skills-name-audited-write.md`.
Do: add a `**Landed:**` line under Status, in the shape of `S18-28-read-in-write-errors.md:4`. Name: `RenderAll` reuses `renderAll`; `ListWorkspaces` body is `listWorkspacesOf` (the name `listWorkspaces` was taken); `ListDraftWorkspace` body is `draftWorkspaceTx`; `ListSuggestions` keeps the map lookup in the closure; `date-values.mdc` With text reordered so the release clause stays on the write (F-1); the two rebuild fixtures run on `c.Read` and their guard rows are gone (F-3, supersedes those Design rows); query-only bodies take `database.Querier` (F-4). End "Otherwise as planned."
Check: scripts/check-plan-docs.py on the plan passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `c2804bf71`. Gate PASS (orchestrator run). F-1, F-2, F-3 done. F-4 not done: every new read body calls an existing helper typed `*sql.Tx` (`deleteimpact.InboundTotals`, `FillUsedBy`, `loadFiledPrimary`, `listWorkspaces`, `sourcetypes.ToStored`, …), so narrowing means widening those helpers, past the small-fix limit. CON-3 moves to the other fix it offered: reword the skill sentence (Fix plan 2). Commits lack the Co-Authored-By trailer (implementer note).

## Round 2 — review
Reviewers: CON, MNT (both had Fix-now majors). SEC+PRF not re-sent (no findings in round 1).

| ID | Lens | Round-1 finding | Status |
| --- | --- | --- | --- |
| CON-1, MNT-2 | CON, MNT | `date-values.mdc` release clause | Resolved (07c036bb8) |
| CON-2 | CON | Landed note | Resolved (c2804bf71); every named helper checked against the code |
| MNT-1 | MNT | Rebuild fixtures on `c.Read` | Resolved (929ac2c9f); guard stale-row check and the autoreconciler rebuild tests pass |

No new findings.

### Fix plan 2

**F-5 — The skill sentence says what a body under `c.Read` takes** (from CON-3; replaces F-4)
Files: `.agents/skills/add-catalog-query/SKILL.md` (the paragraph at line 54 that teaches `c.Read`).
Do: replace "Either way the unexported body takes `database.Querier` and the package's writes call it with their `tx.Tx`" so it matches the code: a body that only queries takes `database.Querier` and the package's writes call it with their `tx.Tx`; a body run under `c.Read` that calls a helper typed `*sql.Tx` takes the `*sql.Tx` it is given. Keep the rest of the paragraph. Add one clause to the plan's Landed note naming this rewording.
Check: scripts/check-pr.sh PASS (guidance-names and plan-docs included).

## Round 2 — fix
Head `19911a823`. Gate PASS (orchestrator run). F-5 done. `origin/main` has not moved since the branch was cut (`fab6a6197`).

## Result
Gate PASS · open: none · follow-ups: none · to user: — · nits logged: MNT-3, MNT-4

## Cost
Plan: 5,066 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 165k |
| 1 | CON | opus | 98k |
| 1 | MNT | opus | 109k |
| 1 | SEC+PRF | opus | 45k |
| 1 | implementer (fix) | sonnet | 88k |
| 2 | CON | opus | 33k |
| 2 | MNT | opus | 38k |
| 2 | implementer (fix) | sonnet | 65k |
| | **Total** | | **640k** |
