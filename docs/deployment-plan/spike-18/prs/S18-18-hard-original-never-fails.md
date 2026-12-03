# S18-18 — A hard original never fails the page or a saved edit

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 5 — Files
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a skipped thumbnail already shows the plain tile; only when a call fails changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-18-hard-original-never-fails`
**Version bump:** patch, 0.66.2 → 0.66.3 — a bugfix with no RPC or schema change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (its tests section)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit H11, L7, L18, L22](../app-audit.md#h11--one-unreadable-original-fails-its-source-page-and-saved-edits-report-as-failed); working rule "(Batch 5) After COMMIT, nothing fails the call"; [`catalog-caches.md`](../../../catalog-caches.md); [`source-layer-data-model.md` § derivatives](../../../source-layer-data-model.md)
**Planned:** 2026-12-03 against `main` @ `cf44dfe`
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

One original that cannot be read (a permission error, an I/O error) fails its whole Source page today, and a rename of an Artifact on that Source saves and then reports an error with no effects, so the app shows a failure for a write that landed. After this PR a thumbnail that cannot be made is that thumbnail skipped and logged; the page opens with the plain tile, and the write returns its effects. An object whose bytes do not match its checksum is remembered for the process, so it is not read and hashed again on every load until the object on disk is replaced. The search document for a new thumbnail is written inside the thumbnail's own transaction, so its failure can no longer fail a commit that landed. `catalog-caches.md` lists both process caches in `core/derivatives`.

**Why now.** Audit H11 (high), with L7, L18 and L22, kept in Batch 5 (user, 2026-12-01).

**What stays.** Which files get a thumbnail, the refusal rules (`derivatives.Refused`), the batch size of 16, the session order (`need` in the first session, `Stage` outside, `Commit` in the next), and the response shapes.

## 2. User stories

**US-1.** As a researcher, when one original on a Source cannot be read, I still open the Source page, with the plain tile for that Artifact.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source with two Artifacts and no thumbnails; the first one's `Stage` fails with `permission denied`; `GetSourceWorkspace` | No error; the first Artifact's `thumbnail_rel_path` is `""`, the second's is set; one log line names the first File's checksum and the cause |
| AC-1.2 | The same Source, read again | Its `Stage` runs again (the failure is not remembered); same result as AC-1.1 |

**US-2.** As a researcher, when I rename an Artifact whose original cannot be read, the rename saves and the app is told so.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | An Artifact with no thumbnail whose `Stage` fails; `UpdateArtifact` with label "Renamed" | No error; the response carries `Effects` with a revision; the stored label is "Renamed"; `thumbnail_rel_path` is `""` |
| AC-2.2 | `SetSourceCover` to that Artifact | No error; the cover is set; the Source's cover thumbnail is `""` |

**US-3.** As the engine, I read a corrupt object once, not on every page load.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | An object whose bytes do not match its checksum; `Stage` twice | Both return `ErrCorruptObject`; the second does not read the bytes (the object, rewritten in place with the right bytes and its old size and mtime, is still refused) |
| AC-3.2 | That object is replaced through `objectstore.WriteIfAbsent` with the right bytes | The next `Stage` succeeds |

**US-4.** As the engine, a new thumbnail's search document lands with the thumbnail or not at all.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A Source whose cover is an Artifact; `EnsureThumbnail` | The Source's search document has the thumbnail path when the call returns (today's test, kept) |
| AC-4.2 | A trigger that aborts every insert into `catalog_search_docs`; `EnsureThumbnail` | An error, and no `file_derivatives` row: the link rolled back with the search write |

## 3. Scope

| In | Covered by |
| --- | --- |
| A per-job `Stage`, `Commit` or link-read failure is that thumbnail skipped and logged | STEP-2, STEP-3, AC-1.1, AC-2.1 |
| The pass after the response is built never fails the call; only `SetSourceCover`'s session, before its write, does | STEP-3, AC-2.1, AC-2.2 |
| A corrupt object is held per process until its file on disk changes | STEP-1, AC-3.1, AC-3.2 |
| The new thumbnail's Source search documents are written in its transaction | STEP-2, AC-4.1, AC-4.2 |
| `catalog-caches.md` lists `refusals` and `corruptObjects`; `use-catalog-session` Thumbnails says a job is skipped | STEP-5 |

| Out | Home |
| --- | --- |
| The decode budget counting bit depth | S18-20Q |
| A panic in a commit listener or after-commit step | S18-19 |
| Attaching a file in two transactions | not planned (dropped in the map) |
| A glyph for a refused image | [depictions and likenesses idea](../../../ideas/depictions-and-likenesses.md) |
| A response read after the write that fails in the same session (`artifacts.Get`, `need`'s `Plan`, `ownerBoardProto`) | not planned: a read error there means the session itself failed; the audit found no case |
| Remembering a permission or I/O failure | not planned: D-3 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Pass | `api/ffi/handlers/thumbnail_pass.go` `thumbnailPass.run` | A `Stage` error that is not `Refused` discards the batch and returns it; a `Commit` or `fillLink` error inside the session returns it. Either fails the call after the caller's write committed (H11) |
| Callers, no `then` | `api/ffi/handlers/artifacts.go` `CreateArtifact` :79, `UpdateArtifact` :151, `IngestArtifactFile` :257; `source_move.go` `GetSourceMoveImpact` :76; `sources.go` `GetSourceWorkspace` :130 | `if err == nil { err = pass.run(dir, nil) }` |
| Caller with `then` | `api/ffi/handlers/sources.go` `SetSourceCover` :394 | `pass.run(dir, set)`: the cover write runs in the last batch's session |
| Stage | `core/derivatives/ensure.go` `Job.Stage`, `generate`, `readSourceObject` | `generate` takes `raster.Slot()` and reads and hashes up to 128 MiB on every call; a mismatch is `ErrCorruptObject`, not remembered (L18) |
| Refusals | `ensure.go` `refusals`, `refuse` | Process map of unprocessable derivatives, logged once; not in `catalog-caches.md` (L7) |
| Search | `ensure.go` `insertDerivativeLink`, `reprojectSourcesForNewThumbnail`, `Commit`'s `afterErr` | Reprojects in `tx.AfterCommit` on `c.DB()`, statement by statement; its error fails a `Commit` that landed (L22) |
| Search queries | `core/database/searchindex/searchindex.go` `SourceIDsForFile` (`database.Querier`), `ReprojectSource` (`database.Execer`) | Already take a transaction |
| Tests | `core/derivatives/thumbnail_test.go` `TestEnsureThumbnailRejectsUnsafeSources`, the cover search test at :490–550, `TestStageAfterPurge`; `api/ffi/handlers/thumbnails_test.go` `TestWorkspaceThumbnailPass`, `thumbSource` | No case fails a `Stage` with an error that is not a refusal |

**Precedent.** `refusals` and `refuse` in `ensure.go`: a process `sync.Map` with a first-time log; copy its shape for `corruptObjects`. `writes.RunChanges` (`core/writes/run.go`) reprojects search on `tx.Tx` before commit; do the same. `ingest.maxBytes` (`core/ingest/file.go`, "overridden in tests") is the test-variable shape for `stageJob`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `run` splits in two: `run(projectDir)` returns nothing; `runThen(projectDir, then) error` returns only a session failure before `then` or `then`'s own error. Every per-job failure, in both, is that job skipped | Working rule "After COMMIT, nothing fails the call"; the type says which callers can fail | one `run` that returns nil when `then` is nil — callers still check an error that cannot come |
| D-2 | `run` with a session failure (`catalogsession.Key`, opening the session) skips every job not yet filled and logs each | The response is built; a missing thumbnail is the whole loss | failing the read — the page already loaded |
| D-3 | Only `ErrCorruptObject` from a checksum mismatch is held. A permission or I/O error, or a non-regular object, is not | The mismatch is the 128 MiB read; an open error costs nothing to retry and may be fixed by the researcher | holding every failure — a `chmod` would need a relaunch |
| D-4 | The hold is keyed by checksum and keeps the object's `fs.FileInfo`; it answers only while `os.SameFile`, `Size` and `ModTime` all match a fresh `Stat` of the opened object | Any repair (an ingest's `installTemp` renames a new file into place; a restore rewrites it) changes the identity, with no signal from `ingest` into `derivatives` | a hook from `objectstore`/`ingest` — a new cross-package signal for one cache |
| D-5 | The hold check runs in `generate` before `raster.Slot()` | A held object takes no decode slot (L18) | — |
| D-6 | `insertDerivativeLink` reprojects on `tx.Tx` inside the closure; its error rolls back the link and the job is skipped | Working rule: the search document is written inside the transaction | marking `file_derivatives` non-`None` in the effects registry — it would audit a derivative, which stays unaudited |
| D-7 | Logging lives in `derivatives`: `(*Job).Skip(err)` logs `provenencia: no <type> for file <checksum> on this call: <err>` unless `Refused(err)`; the first hold logs once | One log format beside `refuse`; the handler holds no checksum | `log.Printf` in the handler — it would need the job's private fields |
| D-8 | The handler test fails `Stage` through a package variable `stageJob` (overridden in tests), not `chmod 000` | Tests may run as root, which reads a `0000` file | a root skip — the case would not run in a root container |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `corruptObjects` *(new)* `sync.Map` (checksum → `fs.FileInfo`) | var | `refusals` | Different key (per object, not per derivative type) and a different end (the file changes, not an app update) |
| `holdCorrupt(checksum string, st fs.FileInfo)` *(new)*, `corruptHeld(projectDir, rel, checksum string) bool` *(new)* | func | `refuse` | `refuse` holds forever; these compare the file's identity |
| `(*Job).Skip(err error)` *(new)* | method | `refuse`'s log line | Logs a failure that is not held |
| `(*thumbnailPass).runThen` *(new)* | method | `run` | Split from `run` (D-1) |
| `stageJob` *(new)* `= (*derivatives.Job).Stage` | test var | `ingest.maxBytes` | — |
| `done bool` on `thumbnailJob` *(new)*, set by `fill` | field | — | D-2 needs the unfilled jobs |

**Builds on.** The thumbnail pass and `derivatives.Refused`; `searchindex.SourceIDsForFile` and `ReprojectSource` on a transaction, as `writes.RunChanges` calls `Reproject`.
**Deletes.** `Commit`'s `afterErr` and the `tx.AfterCommit` in `insertDerivativeLink`; the `c *database.Catalog` and `afterErr` parameters of `insertDerivativeLink`; `reprojectSourcesForNewThumbnail`'s `c.DB()` (it takes `database.Execer`); the `stages.Discard(); return err` branch in `run`.
**Next adds.** None named.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A write handler returns success with a skipped thumbnail | Swift's write path (effects applied, `thumbnailRelPath` empty) | An empty path already shows the plain tile (a refused file today) |
| `SetSourceCover` runs its write after a job failed | `sources.SetCover` in the last batch | Same as a refused job today |

### Scale

At the map's Scale (a Source page with 500 Artifacts): each held corrupt object costs one open and one `Stat` per load instead of a read and hash of up to 128 MiB. A page whose 500 originals all fail to open logs 500 lines per load; this is a broken project, and each line names the File. The search write per new thumbnail is the same `ReprojectSource` calls as today, now inside the transaction (one Source per Artifact holding the File).

### Edges

- **Assumptions.** `run`'s batches assume a staged job is committed in the same batch; a skipped job is never in `staged` (T-3). `Commit` with a failed search write leaves the staged object; `Stages.Settle` purges it as for any rollback (T-5 counts no derived `files` row).
- **Neighbors.** A refused job (unprocessable, corrupt, gone) is skipped and not logged by `Skip`, as today. A job that fails is skipped and logged each call. A held corrupt object is refused without a slot (T-1).
- **Removed inputs.** A File deleted between `Plan` and `Stage` is `ErrInvalid` (refused), unchanged (`TestStageAfterPurge`).
- **Real data.** None — no table or seed drives this.
- **Untrusted size.** `corruptObjects` holds one entry per corrupt checksum seen; bounded by the project's Files.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/derivatives` `ensure.go` | `corruptObjects`, `holdCorrupt`, `corruptHeld`, `(*Job).Skip` *(new)*. `readSourceObject` on a mismatch calls `holdCorrupt(wantChecksum, st)` with `f.Stat()` of the open file, then returns `ErrCorruptObject`. `generate` returns `ErrCorruptObject` when `corruptHeld` before taking the slot. `corruptHeld` opens through `objectstore.OpenObject`; an open or `Stat` error is "not held" (the normal path classifies it). `insertDerivativeLink(tx, sourceFileID, derivedID, derivativeType)` calls `reprojectSourcesForNewThumbnail(tx.Tx, …)` and returns its error. Comments on `refusals`, `Commit` and `Refused` updated |
| `api/ffi/handlers` `thumbnail_pass.go` | `run(projectDir string)` and `runThen(projectDir string, then func(*database.Catalog) error) error` share one loop. A `stageJob` error: `j.job.Skip(err)`, fill skipped, continue. A `derivatives.Commit` or `fillLink` error: `j.job.Skip(err)`, fill skipped, continue. `run` on a loop error: `Skip` and fill each job with `done == false` |
| `api/ffi/handlers` callers | The five in §4 without `then`: `if err == nil { pass.run(dir) }`. `SetSourceCover`: `err = pass.runThen(dir, set)` |

Errors: none new.

### FFI

None — no proto change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Hold a corrupt object.**
Files: `core/derivatives/ensure.go`, `core/derivatives/thumbnail_test.go`.
Do: D-3, D-4, D-5 as Go core says. T-1, T-2.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/derivatives/` passes.

**STEP-2 — Write the search document in the transaction; add `Skip`.**
Files: `core/derivatives/ensure.go`, `core/derivatives/thumbnail_test.go`.
Do: D-6, D-7. T-5; T-6 stays green.
Check: as STEP-1.

**STEP-3 — Skip a failed job in the pass.**
Files: `api/ffi/handlers/thumbnail_pass.go`, `artifacts.go`, `source_move.go`, `sources.go`, `thumbnails_test.go`. Skill: `use-catalog-session`.
Do: D-1, D-2, D-8. T-3, T-4.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./api/ffi/... ./core/catalogsession/` passes.

**STEP-4 — Version.**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in the Xcode project.
Do: 0.66.2 → 0.66.3 (or the next patch from `main`).
Check: `scripts/check-pr.sh` passes its version check.

**STEP-5 — Docs.**
Files: `docs/catalog-caches.md`, `.agents/skills/use-catalog-session/SKILL.md`, `docs/source-layer-data-model.md`, `completed.md`, `deployment-plan.md`, this plan.
Do: `catalog-caches.md` gains `## Process caches` after `## Held sessions`, one row each for `derivatives.refusals` (key checksum and derivative type; fill `refuse`; updated by nothing, the answer changes with the decoder; process; no cap) and `derivatives.corruptObjects` (key checksum; fill `holdCorrupt`; updated by the object's identity, compared on read; process; no cap). The `use-catalog-session` Thumbnails line adds "a job that fails is skipped and logged; `SetSourceCover` is `runThen`". The data model's derivatives paragraph (line 557) adds that an original that cannot be read gets no thumbnail on that load. Then per the DoD.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-18-hard-original-never-fails.md` reports no errors; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/derivatives/thumbnail_test.go` `TestCorruptObjectIsHeld` *(new)* | Tamper an object with same-length bytes; `Stage` → `ErrCorruptObject`. `chmod 0600`, write the right bytes in place, `os.Chtimes` back to the tampered mtime; `Stage` on a new `Plan` → still `ErrCorruptObject` | AC-3.1, D-4 |
| T-2 | Go | same file, same test, second subtest | After T-1's state, `objectstore.WriteIfAbsent(dir, rel, checksum, right)` → `wrote == true`; `Stage` succeeds | AC-3.2 |
| T-3 | Go | `api/ffi/handlers/thumbnails_test.go` `TestWorkspaceThumbnailPass` *(new subtests)* | `stageJob` fails the first File with `&fs.PathError{Op: "openat", Err: syscall.EACCES}`: workspace → no error, first path `""`, second set; read again → `stageJob` called again | AC-1.1, AC-1.2 |
| T-4 | Go | `api/ffi/handlers/thumbnails_test.go` `TestWriteAfterFailedThumbnail` *(new)*, table-driven | With `stageJob` failing every job: `UpdateArtifact` "Renamed" → no error, `Effects` revision > 0, label stored; `SetSourceCover` → no error, cover set, cover thumbnail `""` | AC-2.1, AC-2.2, D-1 |
| T-5 | Go | `core/derivatives/thumbnail_test.go` `TestThumbnailSearchWriteRollsBack` *(new)* | `CREATE TRIGGER … BEFORE INSERT ON catalog_search_docs BEGIN SELECT RAISE(ABORT, 'search down'); END` on a Source whose cover is the Artifact; `EnsureThumbnail` → error; `file_derivatives` count 0 | AC-4.2, D-6 |
| T-6 | Go | `core/derivatives/thumbnail_test.go` `TestEnsureThumbnailCommitsWithoutRevisionAndRefreshesSearch` (kept) | A cover Artifact's thumbnail → the Source's search document has its path when `EnsureThumbnail` returns | AC-4.1 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestEnsureThumbnailRejectsUnsafeSources`, `TestWorkspaceThumbnailPass`, `TestPlanStageCommit`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: catalog-caches.md Process caches; source-layer-data-model.md derivatives
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. In a project, add a Source with two image Artifacts. Quit the app. In Terminal, `chmod 000` the first original's object in the project's objects folder, and drop the thumbnails with `sqlite3 <project>/<name>.provenencia "DELETE FROM file_derivatives"`.
2. Open the app and the Source. See the page, the plain tile on the first Artifact and a thumbnail on the second. Console shows one `provenencia: no thumbnail for file …` line.
3. Rename the first Artifact. See it saved with no error, and the new label in the Sources list.
4. `chmod 400` the object; reopen the Source. The thumbnail appears.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A file system with coarse mtimes holds an object rewritten in place within one tick at the same size | `os.SameFile` still differs on any rename-into-place, which every repair path uses |
| Skipped thumbnails hide a broken project | Each skip logs the File's checksum and cause |

**Stop and report if:**

- `reprojectSourcesForNewThumbnail` on `tx.Tx` blocks or errors because something it calls reads `c.DB()` or the graph cache inside the write.
- A caller of `thumbnailPass.run` other than the six in §4 exists at your base.
- `go vet` or a test shows `stageJob` read from more than `run`'s loop (a second seam would be needed).
- T-5's trigger cannot be created on the open catalog (schema check refuses it), and no other abort of the search insert inside the transaction is available without a production change.

## 12. Open questions

None.

## 13. PR

**Title:** S18-18 — A hard original never fails the page or a saved edit
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-18-hard-original-never-fails.md`.
