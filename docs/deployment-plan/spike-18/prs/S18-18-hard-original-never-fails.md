# S18-18 — A hard original never fails the page or a saved edit

**Status:** Landed in #1133 (2026-12-03)
**Spike / slice:** Spike 18 · Batch 5 — Files
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a skipped thumbnail already shows the plain tile; only when a call fails changes)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s18-18-hard-original-never-fails`
**Version bump:** patch, 0.66.2 → 0.66.3 — a bugfix with no RPC or schema change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-catalog-model`](../../../../.agents/skills/add-catalog-model/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (its tests section)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [`core/database/effects/README.md`](../../../../core/database/effects/README.md) (what `None`, renamed `Unaudited`, means); [audit H11, L7, L18, L22](../app-audit.md#h11--one-unreadable-original-fails-its-source-page-and-saved-edits-report-as-failed); working rule "(Batch 5) After COMMIT, nothing fails the call"; [`catalog-caches.md`](../../../catalog-caches.md); [`source-layer-data-model.md` § derivatives](../../../source-layer-data-model.md)
**Planned:** 2026-12-03 against `main` @ `cf44dfe`
**Landed:** the version bump is 0.68.0 -> 0.68.1, because `main` was at 0.68.0 when the PR branched. AC-2.2 differs: `SetSourceCover` to an Artifact whose stage fails returns `sources.cover_not_image` (its own code and copy, user round 1) and sets no cover, because `sources.requireRasterCoverArtifact` already refuses a cover with no thumbnail; the user accepted that refusal (2026-12-03), and `TestWriteAfterFailedThumbnail` pins it in place of "the cover is set". The corrupt-object hold and the `RunChanges` pipeline share one commit. Otherwise as planned.
**Review:** [`S18-18-hard-original-never-fails.review.md`](S18-18-hard-original-never-fails.review.md) — Fits with changes / Ready with changes, 2 rounds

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

One original that cannot be read (a permission error, an I/O error) fails its whole Source page today, and a rename of an Artifact on that Source saves and then reports an error with no effects, so the app shows a failure for a write that landed. After this PR a thumbnail that cannot be made is that thumbnail skipped and logged; the page opens with the plain tile, and the write returns its effects. An object whose bytes do not match its checksum is remembered for the process, so it is not read and hashed again on every load until the object on disk changes. A new thumbnail's Source search documents are resolved by the effects registry and written by `writes.RunChanges` inside the thumbnail's transaction, so their failure can no longer fail a commit that landed. `catalog-caches.md` lists the process caches in `core/derivatives`, held by a test.

**Why now.** Audit H11 (high), with L7, L18 and L22, kept in Batch 5 (user, 2026-12-01).

**What stays.** Which files get a thumbnail, the refusal rules (`derivatives.Refused`), the batch size of 16, the session order (`need` in the first session, `Stage` outside, `Commit` in the next), the response shapes, and that a derivative is unaudited (no revision, no notice).

## 2. User stories

**US-1.** As a researcher, when one original on a Source cannot be read, I still open the Source page, with the plain tile for that Artifact.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source with two Artifacts and no thumbnails; the first job's stage fails with `permission denied`; `GetSourceWorkspace` | No error; the first Artifact's `thumbnail_rel_path` is `""`, the second's is set; the log holds `no thumbnail for file` and `permission denied` |
| AC-1.2 | The same Source, read again | The first job is staged again (the failure is not remembered); same result as AC-1.1 |

**US-2.** As a researcher, when I rename an Artifact whose original cannot be read, the rename saves and the app is told so.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | An Artifact with no thumbnail whose stage fails; `UpdateArtifact` with label "Renamed" | No error; the response carries `Effects` with a revision; the stored label is "Renamed"; `thumbnail_rel_path` is `""` |
| AC-2.2 | `SetSourceCover` to that Artifact | `sources.cover_not_image`; no cover set, as for an image that fails to decode (user, 2026-12-03) |

**US-3.** As the engine, I read a corrupt object once, not on every page load.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | An object whose bytes do not match its checksum; `Stage` twice | Both return `ErrCorruptObject`; the second does not read the bytes (the object, rewritten in place with the right bytes at its old size and mtime, is still refused) |
| AC-3.2 | That object is replaced through `objectstore.WriteIfAbsent` with the right bytes | The next `Stage` succeeds, and the hold is gone |

**US-4.** As the engine, a new thumbnail's search document lands with the thumbnail or not at all, through the one resolver every write uses.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A Source whose cover is an Artifact; `EnsureThumbnail` | The Source's search document has the thumbnail path when the call returns, and no revision is recorded |
| AC-4.2 | A trigger that aborts every insert into `catalog_search_docs`; `EnsureThumbnail` | An error, and no `file_derivatives` row: the link rolled back with the search write |
| AC-4.3 | `effects.Resolve` of a `file_derivative` Created change whose source File is held by two Artifacts on Sources A and B | `Set.Search` is `DocSource` with A and B |

## 3. Scope

| In | Covered by |
| --- | --- |
| A per-job stage, commit or link-read failure skips that thumbnail (D-1) | STEP-5, AC-1.1, AC-2.1 |
| After the response is built the pass fails no call (D-1, D-2) | STEP-5, AC-2.1, AC-2.2 |
| A corrupt object is held until its file on disk changes (D-3, D-4, D-5) | STEP-3, AC-3.1, AC-3.2 |
| The effects flag `None` becomes `Unaudited` (D-11) | STEP-1 |
| `file_derivatives` declares its Source search path; `RunChanges` is one pipeline (D-6, D-12) | STEP-2, STEP-4, AC-4.1–4.3 |
| `catalog-caches.md` `## Process caches`, held by a test (D-9) | STEP-6 |

| Out | Home |
| --- | --- |
| The decode budget counting bit depth | S18-20Q |
| A panic in a commit listener or after-commit step | S18-19 |
| Attaching a file in two transactions | not planned (dropped in the map) |
| A glyph for a refused image, which needs refusal told apart from failure | [depictions and likenesses idea](../../../ideas/depictions-and-likenesses.md) |
| A response read after the write that fails in the same session (`artifacts.Get`, `need`'s `Plan`, `ownerBoardProto`) | not planned: a read error there means the session itself failed; the audit found no case |
| Remembering a permission or I/O failure | not planned: D-3 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Pass | `api/ffi/handlers/thumbnail_pass.go` `thumbnailPass.run`, `thumbnailFill`, `fillLink` | A `Stage` error that is not `Refused` discards the batch and returns it; a `Commit` or `fillLink` error inside the session returns it. Either fails the call after the caller's write committed (H11). `thumbnailFill`'s `skipped` argument is read by no caller (`artifacts.go` `artifactProto` ignores it, `SetSourceCover` passes `nil`) |
| Callers, no `then` | `artifacts.go` `CreateArtifact` :79, `UpdateArtifact` :151, `IngestArtifactFile` :257; `source_move.go` `GetSourceMoveImpact` :76; `sources.go` `GetSourceWorkspace` :130 | `if err == nil { err = pass.run(dir, nil) }` |
| Caller with `then` | `sources.go` `SetSourceCover` :394 | `pass.run(dir, set)`: the cover write runs in the last batch's session |
| Stage | `core/derivatives/ensure.go` `Job.Stage`, `generate`, `readSourceObject` | `generate` takes `raster.Slot()`, then `readSourceObject` opens, reads and hashes up to 128 MiB on every call; a mismatch is `ErrCorruptObject`, not remembered (L18) |
| Refusals | `ensure.go` `refusals`, `refuse` | Process map of unprocessable derivatives, logged once; not in `catalog-caches.md` (L7) |
| Search | `ensure.go` `insertDerivativeLink`, `reprojectSourcesForNewThumbnail`, `Commit`'s `afterErr`; `searchindex.SourceIDsForFile` (its only caller) | A private copy of the `files` Search path, run in `tx.AfterCommit` on `c.DB()`; its error fails a `Commit` that landed (L22) |
| Registry | `core/database/effects/registry.go` `Effect.None` (14 entries), `"file_derivatives"`, `"files"` Search, `Effect.validate`; `resolve.go` `AllNone`, `WithoutNone`; `core/database/audit/audit.go` :128 | `validate` returns early for `None`, before its Search checks, and refuses Search there |
| Write | `core/writes/run.go` `RunChanges` | A `None`-only batch commits without `Resolve` and returns `Result{}`; a mixed batch drops `None` changes (`WithoutNone`) before `Resolve` |
| Release | `core/database/deleteimpact/release.go` `releaseFile` :301 | Deletes `file_derivatives` rows by raw SQL with no change; unchanged here |
| Cache doc test | `core/catalogsession/cache_doc_test.go` `TestCacheDocListsEveryEntry` | Holds only `## Registry entries` |
| Tests | `core/derivatives/thumbnail_test.go` `TestEnsureThumbnailRejectsUnsafeSources` :254, `TestEnsureThumbnailCommitsWithoutRevisionAndRefreshesSearch` :478, `TestStageAfterPurge` :760; `api/ffi/handlers/thumbnails_test.go` `TestWorkspaceThumbnailPass` :353, `thumbSource` :259, `newThumbSource` :263 | No case fails a stage with an error that is not a refusal |

**Precedent.** `refusals` and `refuse`: a process `sync.Map` with a logged first entry. `writes.RunChanges` already reprojects `set.Search` on `tx.Tx` before commit; D-12 makes that the one step for both kinds of batch. `ingest.maxBytes` (`core/ingest/file.go`, "overridden in tests") is the shape of `stageJob`. `TestCacheDocListsEveryEntry` is the shape of the new doc test, with `doctable.FirstColumn` and `gosrc.Files`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `run(projectDir)` returns nothing; `runThen(projectDir, then) error` returns `then`'s own error, or a session failure (`catalogsession.Key`, the `withStaged` session open) met before `then` ran, at once: no later batch, no `then`, nothing saved. A per-job failure is that job skipped in both, so no other error leaves the session closure | Working rule "After COMMIT, nothing fails the call"; the type says which caller can fail | one `run` that returns nil without `then` — callers would check an error that cannot come |
| D-2 | A session failure in `run` logs `provenencia: <n> thumbnails not made: <err>` once and stops. Fills already made stay: each follows its own committed `derivatives.Commit` | The response is built; a missing thumbnail is the whole loss | failing the read — the page already loaded |
| D-3 | Only a checksum mismatch is held. A permission or I/O error, or a non-regular object, is not | The mismatch is the 128 MiB read; an open error costs nothing and the researcher may fix it | holding every failure — a `chmod` would need a relaunch |
| D-4 | The hold is keyed by checksum and keeps the hashed file's `fs.FileInfo`; it answers while `os.SameFile`, `Size` and `ModTime` match. A new hold overwrites (`Store`) and logs `provenencia: object for file <checksum> does not match its checksum; not read again until it changes`; an identity that differs deletes the entry. The `FileInfo` is `f.Stat()` at open, in `generate`; a failed `Stat` holds nothing | Any repair (an ingest's rename into place, a restore) changes the identity, with no signal from `ingest` | a hook from `objectstore` or `ingest` — a new cross-package signal for one cache |
| D-5 | `generate` opens the object once, before `raster.Slot()`, and classifies the open as `readSourceObject` does today; a held object returns `ErrCorruptObject` before the slot; otherwise the same file is read and hashed | One open and one classification; the identity held is the one hashed (L18) | a second open to check the hold |
| D-6 | An `Unaudited` entry may declare `Search` and nothing else. `validate` runs its Search checks for every entry, then refuses any other field on an `Unaudited` one. `file_derivatives` declares `{Kind: DocSource, Path: chain(field("source_file_id"), inbound("artifacts", "file_id"), field("source_id"))}`, for any derivative type (only thumbnails exist) (user, 2026-12-03) | One resolver for which search documents a write moves | moving the private lookup into the transaction — a second resolver; an audited entry — it would audit a derivative |
| D-7 | A failed job logs through `(*Job).LogSkip(err)`: `provenencia: no <type> for file <checksum> on this call: <err>`, nothing for a `Refused` error | One log format beside `refuse`; the handler holds no checksum | `log.Printf` in the handler — it needs the job's private fields |
| D-8 | Handler tests fail a stage through the package variable `stageJob`, not `chmod 000` | Tests may run as root, which reads a `0000` file | a root skip — the case would not run in a root container |
| D-9 | `## Process caches` lists every package-level `sync.Map` var in non-test Go under `core/` and `api/`, by `<package>.<var>`; a test holds it both ways | L7 happened because nothing asked for the row | a hand-kept table |
| D-11 | `Effect.None` becomes `Unaudited`; `AllNone` → `AllUnaudited`, `WithoutNone` → `WithoutUnaudited` (user, 2026-12-03) | After D-6 the entry is not audited but may move search; "None" would read as no effects | keeping `None` with a new definition — one word for two concepts |
| D-12 | `RunChanges` is one pipeline: `Resolve` every change; when not all-unaudited, `audit.Record` the changes less unaudited ones with that set, then `RecomputeReported`; `Reproject(set.Search)`; commit; `RunAfterCommit`; when not all-unaudited, `Notify` and return the commit. An all-unaudited batch returns `Result{}` | One place applies a write's derived data before commit; audit, handles and notice are what an unaudited change skips | a second resolve-and-reproject in the unaudited branch |
| D-10 | `thumbnailFill` loses its `skipped` argument; a refused or failed job is not filled (the response's zero value is `""`) | Read by no caller; this PR would make it mean two things | keeping it for the refused-image glyph — that idea needs refusal apart from failure, which the flag would not carry |

**Rules this plan bends.** The effects registry's `None` ("the explicit empty entry", taught in `core/database/effects/README.md`, `core/writes/README.md`, `add-catalog-model`, `add-audit-scope`, `add-catalog-delete`, `add-catalog-migration`, `add-seeded-vocabulary` and `docs/audit-revision-history.md`) becomes `Unaudited`, which may move search → the user chose the registry path and the rename (2026-12-03) → STEP-1 and STEP-2 update each.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `corruptObjects` *(new)* `sync.Map` (checksum → `fs.FileInfo`), `holdCorrupt`, `corruptHeld(checksum, st) bool` *(new)* | var, funcs | `refusals`, `refuse` | Different key (per object) and end (the file changes) |
| `(*Job).LogSkip(err error)` *(new)* | method | `refuse`'s log line | Logs a failure that is not held |
| `(*thumbnailPass).runThen` *(new)* | method | `run` | D-1 |
| `stageJob` *(new)* `= (*derivatives.Job).Stage` | test var | `ingest.maxBytes` | — |
| `TestCacheDocListsProcessCaches` *(new)* | test | `TestCacheDocListsEveryEntry` | Same file, other section |
| `file_derivatives` Search path | registry entry | `"files"` Search | Extends it from `source_file_id` |
| `coverSourceFixture(t, c) (sourceID, fileID []byte)` *(new)* | test helper | the inline fixture in `TestEnsureThumbnailCommitsWithoutRevisionAndRefreshesSearch` | Extracted from it; T-5 and T-6 both use it |

**Builds on.** `effects.Resolve` and `searchindex.Reproject` in `writes.RunChanges`; the thumbnail pass; `derivatives.Refused`.
**Deletes.** `reprojectSourcesForNewThumbnail`; `searchindex.SourceIDsForFile`; the `searchindex` import in `derivatives`; `Commit`'s `afterErr`; the `tx.AfterCommit` call and the `c`, `afterErr` parameters of `insertDerivativeLink`; `run`'s `stages.Discard(); return err` branch; `thumbnailFill`'s `skipped` and the `skipped` result `fillLink` passes on (`derivedRelPath` keeps its signature for its other callers).
**Next adds.** A later unaudited table that feeds a search document declares `Search` on its entry, with no edit to `run.go`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A write handler returns success with a skipped thumbnail | Swift's write path (effects applied, `thumbnailRelPath` empty) | An empty path already shows the plain tile (a refused file today) |
| `SetSourceCover` runs its write after a job failed | `sources.SetCover` in the last batch | Same as a refused job today |

### Scale

At the map's Scale (a Source page with 500 Artifacts): a held corrupt object costs one open and one `Stat` per load instead of a read and hash of up to 128 MiB. A page whose 500 originals all fail to open logs 500 lines per load; this is a broken project, and each line names the File. The search write per new thumbnail is one `ReprojectSource` per Source holding the File, as today, now resolved through `Resolve`.

### Edges

- **Assumptions.** `run`'s batches commit only staged jobs; a skipped job is never staged (T-3). A rollback of a thumbnail leaves its staged object to `Stages.Settle`, as any rollback (T-5 counts no derived `files` row). `Resolve` on an unaudited change walks only its `Search` paths (T-7).
- **Neighbors.** A refused job (unprocessable, corrupt, gone) is skipped and not logged by `LogSkip`, as today. A failed job is skipped and logged on each call. A held object takes no slot.
- **Removed inputs.** A File deleted between `Plan` and `Stage` is `ErrInvalid`, unchanged (`TestStageAfterPurge`). An unaudited batch with no Search path (a `users` row) resolves an empty set and reprojects nothing.
- **Real data.** None — no table or seed drives this.
- **Untrusted size.** `corruptObjects` holds one entry per corrupt checksum; bounded by the project's Files.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/effects` | the rename (D-11); `Effect.validate` and `registry["file_derivatives"]` (D-6) |
| `core/database/audit` `audit.go` | `AllUnaudited` (D-11) |
| `core/writes` `run.go` | `RunChanges` and its doc comment per D-12 |
| `core/derivatives` `ensure.go` | `generate`, `readSourceObject(f *os.File, wantChecksum string)` per D-5; the hold per D-4; `LogSkip` per D-7; the deletes above |
| `api/ffi/handlers` `thumbnail_pass.go` | `run`, `runThen` per D-1, D-2; each job's stage through `stageJob`; `LogSkip` on a failed stage, commit or `fillLink` |
| `api/ffi/handlers` callers | The five without `then`: `if err == nil { pass.run(dir) }`. `SetSourceCover`: `err = pass.runThen(dir, set)` |

`runThen` tells `then`'s error from a session error with a local `thenRan bool` set before calling `then`. Errors: none new.

### FFI

None — no proto change.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — Rename `None` to `Unaudited`.**
Files: `core/database/effects/registry.go`, `resolve.go`, the effects tests that build `Effect{None: …}`, `core/database/audit/audit.go`, `core/database/audit/scopes_internal_test.go`, `core/writes/run.go`, and the docs under **Rules this plan bends**. Skill: `add-catalog-model`, `add-audit-scope`.
Do: D-11, a rename with no behavior change. Each doc says "`Unaudited`" where it said `None`.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/database/... ./core/writes/` passes; `rg -n 'AllNone|WithoutNone|None: true|\.None\b' core api .agents docs/*.md` shows only `RefBoostWeights.None` in `core/search`.

**STEP-2 — Let an `Unaudited` entry declare Search.**
Files: `core/database/effects/registry.go`, `core/database/effects/README.md`, `core/database/effects/registry_completeness_test.go`, `core/database/effects/derivative_search_test.go` *(new)*.
Do: D-6. The README says an `Unaudited` entry may carry `Search` alone. T-7, T-8.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/` passes.

**STEP-3 — Hold a corrupt object.**
Files: `core/derivatives/ensure.go`, `core/derivatives/thumbnail_test.go`.
Do: D-3, D-4, D-5. T-1, T-2.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/derivatives/` passes.

**STEP-4 — One pipeline in `RunChanges`; drop the private lookup.**
Files: `core/writes/run.go`, `core/writes/README.md`, `core/writes/run_test.go`, `core/derivatives/ensure.go`, `core/database/searchindex/searchindex.go`, `core/derivatives/thumbnail_test.go`.
Do: D-12; the Search deletes; `LogSkip` (D-7). `TestRunNoneOnlyCommits` (renamed `TestRunUnauditedOnlyCommits`) keeps its fixture: `readChangeColumn` reads the live row. T-5, T-6.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/writes/ ./core/derivatives/ ./core/database/...` passes.

**STEP-5 — Skip a failed job in the pass.**
Files: `api/ffi/handlers/thumbnail_pass.go`, `artifacts.go`, `source_move.go`, `sources.go`, `thumbnails_test.go`. Skill: `use-catalog-session`.
Do: D-1, D-2, D-8, D-10. T-3, T-4.
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./api/ffi/... ./core/catalogsession/` passes.

**STEP-6 — Process caches doc and its test.**
Files: `docs/catalog-caches.md`, `core/catalogsession/cache_doc_test.go`.
Do: a `## Process caches` section after `## Held sessions`, with the `## Swift caches` columns and a backticked first cell (Cache, Owner (path · symbol), Key, Fill, Updated by, Lifetime, Cap): `derivatives.refusals` (`core/derivatives/ensure.go` · `refusals`; checksum and derivative type; `refuse`; nothing, the answer changes with the decoder; the process; none) and `derivatives.corruptObjects` (`core/derivatives/ensure.go` · `corruptObjects`; checksum; `holdCorrupt`; the object's identity, compared on read; the process; none). T-9 (D-9).
Check: `PROVENENCIA_NO_SYNC=1 CGO_ENABLED=1 go test -tags fts5 ./core/catalogsession/` passes.

**STEP-7 — Version.**
Files: `VERSION`, `core/version.go`, every `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: 0.66.2 → 0.66.3, or the next patch from `main` at branch time.
Check: `scripts/check-pr.sh` passes its version check.

**STEP-8 — Docs.**
Files: `.agents/skills/use-catalog-session/SKILL.md` (Thumbnails line), `docs/source-layer-data-model.md` (the derivatives paragraph at :557), `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md`, this plan.
Do: the Thumbnails line adds "a job that fails is skipped and logged; `SetSourceCover` uses `runThen`". The data model adds that an original that cannot be read gets no thumbnail on that load. Sweep `pass.run(`, `thumbnailPass.run`, `afterErr`, `SourceIDsForFile`, `reprojectSourcesForNewThumbnail`, `AllNone`, `WithoutNone`, "explicit empty entry". Then per the DoD.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-18-hard-original-never-fails.md` reports no errors; `scripts/check-guidance-names.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/derivatives/thumbnail_test.go` `TestCorruptObjectIsHeld` *(new)*, subtest "held" | `tinyPNG` installed in its own `TempDir` project, tampered with same-length bytes; `Stage` → `ErrCorruptObject`. `chmod 0600`, write the right bytes in place, `os.Chtimes` back to the tampered mtime; `Stage` on a new `Plan` → still `ErrCorruptObject` | AC-3.1, D-4, D-5 |
| T-2 | Go | same test, subtest "replaced" | A fresh project, `tinyPNG` tampered; `Stage` → `ErrCorruptObject`; `objectstore.WriteIfAbsent(dir, rel, checksum, right)` → `wrote == true`; `Stage` succeeds; `corruptObjects` has no entry for the checksum | AC-3.2, D-4 |
| T-3 | Go | `api/ffi/handlers/thumbnails_test.go` `TestWorkspaceThumbnailPass` *(new subtests)* | `stageJob` fails its first call with `&fs.PathError{Op: "openat", Path: "x", Err: syscall.EACCES}` and calls `(*derivatives.Job).Stage` for the rest; log captured with `log.SetOutput` → workspace: no error, first path `""`, second set, log holds `no thumbnail for file` and `permission denied`; read again → `stageJob` called again | AC-1.1, AC-1.2 |
| T-4 | Go | `api/ffi/handlers/thumbnails_test.go` `TestWriteAfterFailedThumbnail` *(new)*, table-driven | With `stageJob` failing every call: `UpdateArtifact` "Renamed" → no error, `Effects` revision > 0, label stored; `SetSourceCover` → `sources.cover_not_image`, no cover set | AC-2.1, AC-2.2, D-1 |
| T-5 | Go | `core/derivatives/thumbnail_test.go` `TestThumbnailSearchWriteRollsBack` *(new)* | `coverSourceFixture`, then `CREATE TRIGGER … BEFORE INSERT ON catalog_search_docs BEGIN SELECT RAISE(ABORT, 'search down'); END`; `EnsureThumbnail` → error; `file_derivatives` count 0 | AC-4.2, D-6 |
| T-6 | Go | `core/derivatives/thumbnail_test.go` `TestEnsureThumbnailCommitsWithoutRevisionAndRefreshesSearch` (kept, on `coverSourceFixture`) | A cover Artifact's thumbnail → the search document has its path; revisions unchanged | AC-4.1 |
| T-7 | Go | `core/database/effects/derivative_search_test.go` `TestDerivativeSearch` *(new)* | A `file_derivative` Created change; the source File held by Artifacts on Sources A and B → `Set.Search` = `DocSource` {A, B}, every other `Set` field empty | AC-4.3, D-6 |
| T-8 | Go | `core/database/effects/registry_completeness_test.go` validate cases | `Unaudited` with `Search` validates; with `Lists`, `Reads`, `Handles`, `Deleted`, `Structure` or a scope path still fails; an `Unaudited` Search path naming a missing edge fails | D-6 |
| T-9 | Go | `core/catalogsession/cache_doc_test.go` `TestCacheDocListsProcessCaches` *(new)* | `go/parser` over `gosrc.Files(t, "core", "api")`, non-test files: every top-level `var` spec (grouped included) of type `sync.Map` has a `## Process caches` row `` `<package clause>.<var>` ``, and every row names one | D-9 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestEnsureThumbnailRejectsUnsafeSources`, `TestWorkspaceThumbnailPass`, `TestPlanStageCommit`, `core/writes` `TestRunUnauditedOnlyCommits` and `TestRunMixedOmitsUnaudited` (renamed), `registry_completeness_test.go`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: catalog-caches.md Process caches; source-layer-data-model.md derivatives; core/database/effects/README.md and core/writes/README.md Unaudited
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. In a project, add a Source with two image Artifacts. Quit the app. In Terminal, `chmod 000` the first original's object in the project's objects folder, and drop the thumbnails with `sqlite3 <project>/<name>.provenencia "DELETE FROM file_derivatives"`.
2. Open the app and the Source. See the page, the plain tile on the first Artifact and a thumbnail on the second. The console shows one `provenencia: no thumbnail for file …` line.
3. Rename the first Artifact. See it saved with no error, and the new label in the Sources list.
4. `chmod 400` the object; reopen the Source. The thumbnail appears.
5. Type the Source's title in the omnibar. Its hit shows the second Artifact's thumbnail if that Artifact is the cover.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A file system with coarse mtimes holds an object rewritten in place within one tick at the same size | `os.SameFile` differs on any rename into place, which every repair path uses |
| Skipped thumbnails hide a broken project | Each skip logs the File's checksum and cause |

**Stop and report if:**

- `Resolve` on an unaudited change needs more than its `Search` paths walked, or audit records a `file_derivative` change.
- The rename reaches a `None` that is not the effects flag (beyond `RefBoostWeights.None`).
- A caller of `thumbnailPass.run` other than the six in §4 exists at your base.
- T-5's trigger cannot be created on the open catalog, and no other abort of the search insert inside the transaction is available without a production change.
- A package-level `sync.Map` other than `refusals` and `corruptObjects` exists at your base: list it, add its row only if you can name its fill and its signal from the code.

## 12. Open questions

None.

## 13. PR

**Title:** S18-18 — A hard original never fails the page or a saved edit
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-18-hard-original-never-fails.md`.
