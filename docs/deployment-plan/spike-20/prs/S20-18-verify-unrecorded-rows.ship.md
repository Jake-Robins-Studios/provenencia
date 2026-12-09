# Ship log — S20-18 Verify mode fails on an unrecorded row

**Plan:** [`S20-18-verify-unrecorded-rows.md`](S20-18-verify-unrecorded-rows.md) · **Branch:** `s20-18-verify-unrecorded-rows` · **PR:** #1221
**State:** ready

## Round 0 — implement
Head `d7ecdacb4`. Lint PASS. Full `scripts/test.sh go --verify -count=1` passes on the branch (3:10.25 wall). Report deviations: version 0.76.5 → 0.76.6 (main was already at 0.76.5); two `registry_completeness_test.go` lists gained an `Entity` (D-4's validate refuses an audited entry without one); `TestReleaseSchedulesPurge` "ReleaseOwner" reads `source_id` inside its closure. **STEP-6 baseline not run**: the comparison at `77ea978` needs a second checkout and the implementer was refused a worktree; the 25%-slower stop check is open (orchestrator to settle before Finish).

## Round 1 — review
Gate (beside review): PASS (no perf) at `d7ecdacb4` — go-test 93s, go-verify 179s, xcode-test 220s. Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | AC-2.3's Resolve assertion passes even if `Resolve` stops dropping marked changes | Fix now → F-1 | verified: the test's File has no Artifact, so `files`' `SourceScope`/`Search` paths (`registry.go:524-528`) are empty either way |
| CON-2 | CON | minor | New `## Verify mode counts rows` heading splits "New audited entity type" in `add-audit-scope` | Fix now → F-2 | verified: headings at lines 32, 44, 64; lines 52–63 belong to line 32's section |
| CON-3 | CON | minor | STEP-6 baseline missing; 25% stop check unchecked | Fix now (orchestrator) | resolved: `time scripts/test.sh go --verify -count=1` on a `git archive 77ea978` export (no worktree) = 3:22.33 wall, 717.7s user; branch 3:10.25 wall. Not slower; stop condition clear. Landed note updated by F-6 |
| MNT-1 | MNT | minor | Counter's function name and "empty it" query written in three places across `rowcounts.go` and `tx.go` | Fix now → F-3 | verified: literal at `rowcounts.go:52,63`, `tx.go:584` |
| MNT-2 | MNT | minor | `checkRowCounts` round-trips table→entity→table and ignores an impossible error | Fix now → F-4 | verified `core/writes/rowcounts.go:52-58` |
| MNT-3, CON-4 | MNT | minor | `RunChanges` comment: 112-column line, and "those rows are committed" reads as the unrecorded write | Fix now → F-5 | verified `run.go:36-38` |
| SEC+PRF | — | — | No findings | — | hook and counter registered only in verify mode; `Unaudited` set only by app code |

Nits (logged): `MNT-4 · ensure.go:257 / release.go:335 · same "map through rowchange.Unaudited" loop twice` · `MNT-5 · run_test.go:134,200,233 · files INSERT literal written three times` · `CON-5 · run_test.go TestRunCountsRows "AC-1.6 update only" · closure returns no changes, so the write rolls back; the AC's "commits" wording is off, not the code`

### Fix plan 1

**F-1 — AC-2.3's Resolve case must fail without the drop** (from CON-1)
Files: `core/database/effects/derivative_search_test.go`.
Failing test first: in `TestMarkedChangeIsUnaudited`, use a File that an Artifact references (make a Source and an Artifact with `file_id = f.ID` through the package's fixtures). Assert the unmarked change (e.g. `rowchange.Updated("file", f.ID, …)` or `Created`) resolves the Source in `Search`/`SourceScopes`, and the same change through `rowchange.Unaudited` resolves neither. Confirm by deleting the `slices.DeleteFunc(… ch.Unaudited)` line in `resolve.go` locally: the test must fail; restore it.
Check: the test passes; scripts/lint.sh PASS.

**F-2 — Move the verify-mode section in `add-audit-scope`** (from CON-2)
Files: `.agents/skills/add-audit-scope/SKILL.md`.
Do: move the `## Verify mode counts rows` section (heading and its paragraphs only) to just before `## Write changes so they resolve`, so the `ownedValue`, `SourceScope` and Row shape → Effect content stays under "New audited entity type".
Check: `grep -n "^#"` shows Verify mode directly before Write changes; scripts/lint.sh PASS.

**F-3 — Keep the row counter's protocol in `rowcounts.go`** (from MNT-1)
Files: `core/database/rowcounts.go`, `core/database/tx.go`.
Do: one const for the SQL function name (and the query built from it); an unexported `(c *Catalog) emptyRowCounts() error` in `rowcounts.go` that does the `countsRows` check and the query; `BeginWrite` calls it in place of its inline block; `TakeRowCounts` uses the const.
Check: `rg -n provenencia_row_counts core` prints only the const line in `rowcounts.go`; `scripts/test.sh go --verify ./core/writes ./core/database -run 'TestRunCountsRows|TestRunUnauditedOnlyCommits'` passes; scripts/lint.sh PASS.

**F-4 — `checkRowCounts` stops ignoring an error** (from MNT-2)
Files: `core/writes/rowcounts.go`.
Do: keep `EntityOf` + `AuditedTable` (D-4's surface), but return `AuditedTable`'s error instead of dropping it (`err == nil && audited` → return the error wrapped; then `if audited`). No new `effects` API.
Check: `TestRunCountsRows` passes; scripts/lint.sh PASS.

**F-5 — Rewrite the `RunChanges` comment's verify sentence** (from MNT-3, CON-4)
Files: `core/writes/run.go`.
Do: split into two sentences, wrapped to the neighbouring width (~78 columns): "… fails with ErrUnrecordedRow before COMMIT, and nothing is written (a marked, Unaudited change counts). A listener error that wraps graphcache.ErrVerify is returned after COMMIT; that write's rows are committed."
Check: no line in the comment over 80 columns; scripts/lint.sh PASS.
**F-6 — Record STEP-6's baseline in the Landed note** (from CON-3)
Files: `docs/deployment-plan/spike-20/prs/S20-18-verify-unrecorded-rows.md` (Landed line).
Do: replace "STEP-6's baseline run at `77ea978` was not made: creating the temporary worktree was refused; this branch's `go-verify` run is 3:10." with "STEP-6: `scripts/test.sh go --verify -count=1` took 3:22 at `77ea978` (run on a `git archive` export, not a worktree) and 3:10 on this branch."
Check: scripts/lint.sh PASS (plan-docs).

## Round 1 — fix
Head `0fcc4f2df`. Lint PASS. F-1 to F-6 done (commits `d7feb4dfc`, `5eb46faf2`, `0fcc4f2df`). F-1's test fails with the `Resolve` drop removed (implementer ran the mutation, restored it).

## Round 2 — review
None: round 1 had no Fix-now blocker or major. Orchestrator read the fix commits:
- CON-1 (F-1) Resolved — unmarked change now resolves the Source's Search and scope; marked resolves nothing.
- CON-2 (F-2) Resolved — section now directly before "Write changes so they resolve".
- CON-3 (F-6) Resolved — Landed note records 3:22 / 3:10.
- MNT-1 (F-3) Resolved — `rowCountsFunc` const and `emptyRowCounts()` in `rowcounts.go`; `BeginWrite` calls it.
- MNT-2 (F-4) Resolved — error returned, wrapped.
- MNT-3, CON-4 (F-5) Resolved — ambiguity fixed ("after COMMIT; that write's rows are committed"). Leftover: `run.go:40` is 97 columns; the file already has lines to 121 columns, so logged as a nit, no Fix plan 2.

Nits (logged): `F-5 leftover · core/writes/run.go:40 · 97-column comment line`

## Result
Full gate PASS at `0fcc4f2df` (`origin/main` unchanged since the branch was cut; perf PASS, go-verify 175s). Open: none · follow-ups: none · to user: none.

## Cost
Plan: 4,857 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 158k |
| 1 | CON | opus | 96k |
| 1 | MNT | opus | 81k |
| 1 | SEC+PRF | opus | 55k |
| 1 | implementer (fix) | sonnet | 84k |
| | **Total** | | **474k** |
