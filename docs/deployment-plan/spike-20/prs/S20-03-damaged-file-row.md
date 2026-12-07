# S20-03 — A damaged File row never hides a page

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 2 — File rows and the audit trail
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a damaged File's Artifact shows the plain tile a file off the allowlist already shows; the attach sheet is unchanged)
**Board:** —
**Depends on:** —
**Blocks:** S20-19
**Branch:** `s20-03-damaged-file-row`
**Version bump:** patch — a bugfix to a shipped feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md) (the attach revision gains a File change)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [audit M9 and L9 (b)](../app-audit.md#m9--one-damaged-file-row-hides-its-source-page); working rule (Batch 2) "A File row that cannot be read is a file the app will not show, and `core/database/files` says so once"; the map's [S20-03 scope entry](../deployment-plan.md#s20-03--a-damaged-file-row-never-hides-a-page); S18-18 ([#1133](https://github.com/Jake-Robins-Studios/provenencia/pull/1133)), which gave a stored type off the allowlist no path
**Planned:** 2026-12-07 against `main` @ `36a9f01`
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

One damaged File row costs one tile, not a page. Today a File row whose checksum is not a checksum, or an Artifact whose File row is gone, makes the Source page fail to open, and renaming that Artifact saves and then reports failure. After this PR the page opens, that Artifact shows the plain tile a file off the allowlist shows, and the rename reports success. Attaching a file to an Artifact becomes one commit, so a stop halfway leaves the Artifact with its file or with neither.

**Why now.** Audit M9 and L9 (b), one PR by the map (2026-12-07). S20-19 waits on it: it changes the read `UpdateArtifact` makes after its commit.

**What stays.** The stored bytes and how an object is installed (both paths already go through `Staged.install`); `files.StorageRelPath` for writes, stage and purge; `RelPaths`' result; the proto and the Swift client; what a reused file returns (`Reused`, `IngestedAs`, the stored name).

## 2. User stories

**US-1.** As a researcher, when one File row in my project is damaged, I still open its Source and edit its Artifacts, so that one bad row never hides my work.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Source with one PNG Artifact; its File row's `checksum_sha256` set to `not-a-checksum`; `GetSourceWorkspace` | Replies. The Artifact has a file ref with its name, type and size, `rel_path` empty, `thumbnail_rel_path` empty |
| AC-1.2 | The same Source with the Artifact's File row deleted (its `file_id` kept); `GetSourceWorkspace` | Replies. The Artifact has a file ref holding only its File id: name, type, `rel_path` and `thumbnail_rel_path` empty |
| AC-1.3 | Each damage of AC-1.1 and AC-1.2; `UpdateArtifact` with label "Renamed" | Replies with the Artifact labelled "Renamed"; the stored label is "Renamed" |
| AC-1.4 | A Source whose cover is an Artifact; the cover thumbnail's File row (`derived_file_id`) given checksum `not-a-checksum`; `ListSources`, `GetSourceWorkspace`, then `UpdateSource` with a new title | All three reply; the cover's `thumbnail_rel_path` is empty |
| AC-1.5 | A Source with one PNG Artifact; its `file_derivatives` rows deleted and its File row's checksum set to `not-a-checksum`; `SetSourceCover` to that Artifact | Replies; no thumbnail is made (`Plan` reaches `ReadRelPath` only with no derivative link) |

**US-2.** As a researcher, when I attach a file to an Artifact, the attach is saved whole or not at all.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `IngestArtifactFile` with a new PNG | One revision, `update_artifact`, holds the `file create` change and the `artifact update` change; no `create_file` revision |
| AC-2.2 | `IngestArtifactFile` with bytes already stored under another name ("b.png", stored as "a.png") | `Reused` true, `File.OriginalFilename` "a.png"; one `update_artifact` revision holds a `file update` change with `ingested_as` "a.png" → "b.png" and the `artifact update`; no `reuse_file` revision |
| AC-2.3 | A picked file's write that fails after `FileTx` in the same write | No `files` row, no object at its path, no temp left |

## 3. Scope

| In | Covered by |
| --- | --- |
| M9: one tolerant parse in `files`; every reader of a File's path uses it | STEP-1, STEP-2, STEP-3; AC-1.1 to AC-1.5 |
| L9 (b): the attach is one transaction; `CommitFile` and the `reuse_file` revision go; `ingest.File` uses the same path | STEP-4, STEP-5; AC-2.1 to AC-2.3 |
| `add-ffi-handler` line 69 and the `ingest` package doc teach the new calls | STEP-6 |

| Out | Home |
| --- | --- |
| One helper for the read every write handler makes after its commit | S20-19 |
| A cover whose Artifact's original is damaged still shows its existing thumbnail (the cover reads only the derived File) | not planned: the cover never opens the original |
| A refused image's glyph | [depictions and likenesses idea](../../../ideas/depictions-and-likenesses.md) |
| The thumbnail pass reopening a closed project (audit L9 (c)) | [project open and close idea](../../../ideas/project-open-and-close.md) |
| Audit rows for deletes of File rows | S20-04 |
| The verify-mode count of rows each write adds | S20-18 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Read path rule | `core/database/files/files.go` `ReadRelPath` | Returns `("", nil)` only for a type off the allowlist; a checksum that does not parse returns `ErrInvalid` |
| Many-row read | `files.go` `RelPaths` | Already tolerant: skips a row whose `ReadRelPath` errors or is empty, and an id with no row |
| One-row read | `files.go` `Lookup` | Returns `sql.ErrNoRows` for a missing row; each caller maps it its own way |
| Artifact proto | `api/ffi/handlers/artifacts.go` `artifactProto` | Returns `Lookup`'s and `ReadRelPath`'s errors, so `listArtifactsProto` (the Source page) and `UpdateArtifact`'s post-commit read fail; always calls `pass.need` |
| Thumbnail path | `api/ffi/handlers/thumbnails.go` `derivedRelPath` | Maps `ErrNoRows` to skipped but returns `ReadRelPath`'s error; `existingThumbnailRelPath` and `fillLink` (`thumbnail_pass.go`) read through it |
| Search cover | `core/database/searchindex/searchindex.go` `existingSourceCoverThumb` | Holds checksum and type from a join; turns `ReadRelPath`'s error into an error, so every write that reprojects that Source fails |
| Thumbnail plan | `core/derivatives/ensure.go` `Plan` | Returns `ReadRelPath`'s error (not a refusal), so `thumbnailPass.need` fails the response; `SetSourceCover` (`api/ffi/handlers/sources.go`) calls `need` too |
| Artifact write | `core/database/artifacts/artifacts.go` `Update` | Calls `requireFile` whenever `a.FileID` is set, so a rename of an Artifact whose File row is gone is `ErrInvalid` before the commit |
| Attach | `api/ffi/handlers/artifacts.go` `IngestArtifactFile` | `staged.CommitFile` commits a `create_file` or `reuse_file` revision, then a second `update_artifact` revision sets `file_id`: a stop between leaves a File no Artifact points at |
| Picked-file commit | `core/ingest/file.go` `CommitFile`, `reuseFile`, `recordReuse` | Decides reuse with `files.LookupByChecksum` before its own `writes.Run`; records `ingested_as` in a `reuse_file` revision |
| In-write insert | `core/ingest/stage.go` `Staged.InsertTx` | Finds a File by checksum or inserts one with its create change, then installs; behind `observations.StagedFile` (`core/database/observations/depiction.go`); reports no reuse |
| Fixture helper | `core/ingest/file.go` `File` | `StageFile` then `CommitFile`; 15 call sites in tests and `observationstest` |
| Guidance | `.agents/skills/add-ffi-handler/SKILL.md` line 69; `core/ingest/file.go` package doc; `core/ingest/stage.go` `Staged` doc | Name `CommitFile`, `reuse_file` and `ReadRelPath`'s allowlist-only rule |
| Tests | `core/database/files/files_test.go` `TestReadRelPath` | Its "bad checksum" row expects `ErrInvalid` |
| | `core/ingest/file_test.go` `TestFile` "dedup same bytes records reuse_file" | Counts a `reuse_file` revision |
| | `core/ingest/stage_test.go` `TestStagedPurgeAndDiscard` "CommitFile on a stage Go made is invalid" | Calls `CommitFile` |
| | `api/ffi/handlers/artifacts_test.go` `TestCreateArtifactAndIngest` | Asserts a `create_file` revision |
| | `api/ffi/handlers/sources_test.go` `TestGetSourceWorkspace` and `TestListSources` rows "a stored type off the allowlist…", "cover thumbnail with a damaged type…" | S18-18's damage rows, through `damageCatalog` (`harness_test.go`), which runs with foreign keys on |

**Precedent.** S18-18 ([#1133](https://github.com/Jake-Robins-Studios/provenencia/pull/1133)) made a type off the allowlist read as no path in `ReadRelPath` and pinned it with `damageCatalog` rows in `sources_test.go`; copy those rows' shape. For the one-transaction file write, copy `core/database/observations/depiction.go` `resolveDepiction`: the stage's `InsertTx` runs inside the caller's write and its changes join the write's.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ReadRelPath(f File) string` drops its error: a type off the allowlist, a checksum or a path that does not parse, all give `""`. It is the one tolerant parse; `RelPaths`, `existingSourceCoverThumb` and `Plan` call it | Working rule (Batch 2): one parse, no path and no error | A second function beside `ReadRelPath` — two read rules |
| D-2 | `files.Read` *(new)* reads one File by id with its path: a missing row is `File{ID: id}` with no path and no error. Errors only from the database, or `ErrInvalid` for an id not 16 bytes | The one-row twin of `RelPaths`; ends the callers' own `ErrNoRows` mapping | Each caller mapping `ErrNoRows` (today's three ways) |
| D-3 | A missing row gives the Artifact a file ref holding only the File id | It reads as a file off the allowlist does: `hasFile` true, plain tile, Open says the file cannot be opened; Add file is not offered, which `ErrFileAlreadyAttached` would refuse | No file ref — Swift would offer Add file, which the engine refuses |
| D-4 | `artifactProto` asks the thumbnail pass only for a File that has a path | A File the app will not show shows no preview, whatever derivative exists (AC-1.1) | Asking always — a damaged original would show a thumbnail whose file cannot open |
| D-5 | `derivedRelPath(c, link) (string, error)`: `""` is no path; the `skipped` result goes | With D-2 it is `rel == ""` in both callers | — |
| D-6 | `Plan` keeps its `rel == ""` branch: a source File with no path is `ErrUnprocessable` | `derivatives.Refused` counts it, so `thumbnailPass.need` returns nil and records no job, as for a type off the allowlist | — |
| D-7 | `Staged.FileTx(tx *sql.Tx) (Result, []rowchange.Change, error)` *(new)* replaces `CommitFile`: `InsertTx`, then for a File it found, the reuse's `ingested_as` change. A stage not from `StageFile` is `ErrInvalid` | One commit path, inside the caller's write | Changing `InsertTx`'s result — it is the `observations.StagedFile` interface, which cannot name `ingest.Result` |
| D-8 | `InsertTx` records on the stage whether it found the File (`reused`); its signature and its changes stay | `FileTx` reads it; depictions and thumbnails are unchanged | Inferring reuse from an empty change list |
| D-9 | `IngestArtifactFile` is one `writes.Run`, action `update_artifact`: `FileTx`'s changes, then `artifacts.Update`'s | The revision is the Artifact gaining its file, as today's last revision is named | A new action name — nothing reads action names but tests |
| D-10 | `ingest.File` stages, then one `writes.Run` with action `create_file` whose closure is `FileTx`. A reuse is a `create_file` revision holding the `ingested_as` change | Tests and fixtures only; the action is fixed before the write knows reuse | Looking up the checksum first to pick `reuse_file` — a second reuse decision |
| D-11 | `damageCatalog` runs its statement through `dbtest.Damage` | A dangling `file_id` needs foreign keys off for the statement; one damage path | A second harness helper |
| D-12 | `artifacts.Update` checks the File row (`requireFile`) only when it sets a File the Artifact did not have; a rename keeps `file_id` unchecked | A write never depends on a row it does not change; `Create` keeps its check | Dropping AC-1.3's missing case — the rename would still report failure |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `files.Read(c *database.Catalog, id []byte) (File, string, error)` *(new)* | func | `files.Lookup` + `ReadRelPath`; `RelPaths` | `Lookup` stays for writers and tests that want `ErrNoRows`; `RelPaths` returns paths only and drops the row |
| `Staged.FileTx` *(new)* | method | `Staged.CommitFile` (goes), `Staged.InsertTx` | Built on `InsertTx`; `CommitFile` owns its own write |
| `Staged.reused` *(new)* | field | `Staged.haveFile`, `Staged.file` | Set beside them in `InsertTx` |
| `reuseChange(existing files.File, filename string) rowchange.Change` *(new)* | func | `recordReuse` (goes) | The same change, without the `*database.Tx` and `Result` it no longer needs |

**Builds on.** `RelPaths`' tolerance (D-1 moves it into `ReadRelPath`); `resolveDepiction`'s in-write `InsertTx`; `latestRevisionTypes` and `dbtest.LatestRevision` for revision asserts; `dbtest.Damage`.
**Deletes.** `Staged.CommitFile`, `reuseFile`, `recordReuse` (`core/ingest/file.go`); the `reuse_file` action; `derivedRelPath`'s `skipped` result; `existingSourceCoverThumb`'s "bad checksum for object path" error; `artifactProto`'s and `derivedRelPath`'s `ErrNoRows` handling; the `errChecksumTaken` fallback in `CommitFile` (the sentinel stays: `insertFile` returns it, and its doc comment is corrected to say the write fails).
**Next adds.** S20-19's helper wraps `UpdateArtifact`'s and `IngestArtifactFile`'s reads, which no longer fail on a damaged row. A later reader of one File's path calls `files.Read`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A file ref with an id and nothing else (D-3) | `macos/App/Platform/GenealogyStore.swift` `CatalogArtifact.hasFile`, `openableRelPath`, `fileDisplayName`; `SourceArtifactsSection.open` | `hasFile` true; `openableRelPath` nil, so `open` shows `L10n.ObjectOpen.refused` with the ref as the name (`fileDisplayName` falls back to it) — the path a file off the allowlist takes since S18-18 |
| A File with no path reaching `Plan` (D-6) | `thumbnailPass.need`, `SetSourceCover` | Refused, so skipped; no job is recorded |
| An attach revision holding a File change | `effects.Resolve` for `files` (`core/database/effects/registry.go`): Source scope and the Source search document through `artifacts.file_id` | The Artifact points at the File inside the same write, so the scope resolves to its Source; the Source was already reprojected by the Artifact's update |

### Scale

At the map's Scale (a Source page of 500 Artifacts): `artifactProto` still reads each File row once (`files.Read` is one query, as `Lookup` was), and asks the pass for no more Files than today. The attach is one write instead of two. No list, cache key or invalidation changes.

### Edges

- **Assumptions.** `fileRefProto` assumes a full row; with D-3 it gets `File{ID}` and fills only the id and empty type identifiers (`mediatypes.TypeIdentifiers("")` → none; T-5 asserts it). `InsertTx`'s lookup and insert share one transaction inside the held session, so a checksum taken between them cannot happen; if it did, `insertFile`'s `errChecksumTaken` fails the attach, as it fails a depiction today.
- **Neighbors.** A type off the allowlist: file ref with name, no path, no thumbnail (unchanged; S18-18's rows stay green). A good row: path and thumbnail as today. A bad checksum on the derived File only: the Artifact keeps its file path and shows no thumbnail (T-4). Mixed-case checksum from a legacy row in the cover join: still lower-cased and read.
- **Removed inputs.** A File row deleted under an Artifact (AC-1.2) keeps the Artifact's `file_id`; nothing repairs it, and Add file stays refused. A derivative link whose source File is gone: `Plan` refuses it (`ErrInvalid` is a refusal), as today.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — no new list or loop over stored data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/files` | `ReadRelPath(f File) string` (D-1). `Read` *(new)* (D-2). `RelPaths` drops its error branch for `ReadRelPath` |
| `core/database/artifacts` | `Update` (D-12) |
| `core/database/searchindex` | `existingSourceCoverThumb` calls `ReadRelPath` with no error (lower-casing kept); its doc comment says "a thumbnail row that cannot be read gives the Source no cover thumbnail" |
| `core/derivatives` | `Plan` calls `ReadRelPath` with no error (D-6) |
| `core/ingest` | `Staged.reused` set in `InsertTx` when `LookupByChecksumTx` finds the row (D-8). `FileTx` *(new)* (D-7). `File` (D-10). `CommitFile`, `reuseFile`, `recordReuse` go |

```go
// FileTx makes a StageFile stage a File inside the caller's write: InsertTx,
// plus, when the checksum was already stored, the reuse's ingested_as change.
func (s *Staged) FileTx(tx *sql.Tx) (Result, []rowchange.Change, error)
```

`reuseChange` returns the change `recordReuse` returns today: entity `file`, `ActionUpdate`, field `ingested_as` with `Old` the stored name and `New` the picked name. `Result` is `{File, RelPath: s.rel, Reused: s.reused, IngestedAs: s.filename}`. A reuse under the same name still records the change, as today. A second `FileTx` on the stage returns the same `Result` and no changes, as `InsertTx` does.

Errors: none new. `files.ErrInvalid` for an id not 16 bytes in `Read`; `ingest.ErrInvalid` for `FileTx` on a stage with no filename.

### FFI

No proto change. `api/ffi/handlers`:

| Function | Change |
| --- | --- |
| `artifactProto` | `files.Read`; a file ref always (D-3); `pass.need` only when the path is not empty (D-4) |
| `derivedRelPath` | `files.Read`; returns `(string, error)` (D-5); `existingThumbnailRelPath` and `fillLink` (`thumbnail_pass.go`) follow |
| `IngestArtifactFile` | One `writes.Run[ingest.Result]` (D-9) whose closure returns `FileTx`'s `Result` and both change lists; the response's `File` and `Reused` come from that `Result` |

### macOS

None — the client already handles a file ref with no path (Reach).

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — One tolerant parse in `files`**
Files: `core/database/files/files.go`, `files_test.go`.
Do: D-1 and D-2. `RelPaths` keeps its result. Drop the error at the other four `ReadRelPath` callers (`searchindex.go` `existingSourceCoverThumb`, `ensure.go` `Plan`, `thumbnails.go` `derivedRelPath`, `artifacts.go` `artifactProto`); STEP-2 and STEP-3 finish them.
Check: `go build ./...` succeeds; `CGO_ENABLED=1 go test -tags fts5 ./core/database/files/ ./core/database/searchindex/ ./core/derivatives/` passes with T-1 and T-2.

**STEP-2 — The search cover and the thumbnail plan read through it**
Files: `core/database/searchindex/searchindex.go`, `core/derivatives/ensure.go`.
Do: D-6; the searchindex row in Go core.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/searchindex/ ./core/derivatives/` passes.

**STEP-3 — The handlers read a damaged File as no path**
Files: `core/database/artifacts/artifacts.go`, `artifacts_test.go`; `api/ffi/handlers/artifacts.go`, `thumbnails.go`, `thumbnail_pass.go`, `harness_test.go`, `sources_test.go`, `artifacts_test.go`, `search_catalog_test.go`, `cover_test.go`. Skill: `add-ffi-handler`.
Do: D-3, D-4, D-5, D-11, D-12; T-3 to T-6, T-11.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'TestGetSourceWorkspace|TestListSources|TestUpdateArtifact|TestSetSourceCover|TestSearchHit'` and `CGO_ENABLED=1 go test -tags fts5 ./core/database/artifacts/` pass.

**STEP-4 — A picked file is written inside the caller's write**
Files: `core/ingest/stage.go`, `file.go`, `file_test.go`, `stage_test.go`.
Do: D-7, D-8, D-10; delete `CommitFile`, `reuseFile`, `recordReuse`; T-7, T-8; the "CommitFile on a stage Go made is invalid" subtest calls `FileTx` inside a `writes.RunChanges` and expects `ErrInvalid`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/ingest/` passes.

**STEP-5 — The attach is one commit**
Files: `api/ffi/handlers/artifacts.go`, `artifacts_test.go`.
Do: D-9; T-9, T-10.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'TestCreateArtifactAndIngest|TestIngest'` passes; `rg -n 'CommitFile|reuse_file|recordReuse|reuseFile' core api` prints nothing.

**STEP-6 — Guidance**
Files: `.agents/skills/add-ffi-handler/SKILL.md` line 69; `core/ingest/file.go` package doc and `File` doc; `core/ingest/stage.go` `Staged` doc (the `StageFile` bullet names `FileTx`); `core/database/files/files.go` `ReadRelPath` doc.
Do: line 69 says the write installs the object through `Staged.FileTx` (a picked file) or `InsertTx` (an image or derived bytes), and a one-File path comes from `files.Read` or `files.ReadRelPath`, which give a row that is missing or does not parse no path. The package doc says a reuse records `ingested_as` in the caller's revision.
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-7 — Docs**
Files: `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status), `VERSION`, `core/version.go`, `MARKETING_VERSION`.
Do: per the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Open a Source page whose File row is damaged.", "Attach a file to an Artifact in one commit.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/files/files_test.go` `TestReadRelPath` | Rows: png → path; type off allowlist → `""`; empty type → `""`; checksum `abcd` → `""`; 64 × `z` → `""` | D-1 |
| T-2 | Go | `files_test.go` `TestRead` *(new)* | Stored png → its File and path; stored row with checksum `zz…` → its File, `""`; unknown id → `File{ID: id}`, `""`, nil; 3-byte id → `ErrInvalid` | D-2 |
| T-3 | Go | `api/ffi/handlers/sources_test.go` `TestGetSourceWorkspace` new rows "a checksum that does not parse keeps the file and drops its path" and "a missing File row keeps its id and drops the rest" | Damage of AC-1.1 / AC-1.2 → as AC-1.1 / AC-1.2 | AC-1.1, AC-1.2, D-3, D-4 |
| T-4 | Go | `sources_test.go` row "cover thumbnail with a checksum that does not parse has no path" in `TestListSources` and in `TestGetSourceWorkspace` | Damage of AC-1.4 → replies, cover `thumbnail_rel_path` empty; the Artifact's own file keeps its path | AC-1.4 |
| T-5 | Go | `api/ffi/handlers/artifacts_test.go` `TestUpdateArtifactDamagedFile` *(new)* | Table over the damages of AC-1.1 and AC-1.2: `UpdateArtifact` label "Renamed" → reply label "Renamed", stored label "Renamed", `File.TypeIdentifiers` empty in the missing case | AC-1.3 |
| T-6 | Go | `api/ffi/handlers/search_catalog_test.go` `TestSearchHitHidesDamagedCoverThumbnail` becomes a table over two damages of the cover's derived File (`WHERE id IN (SELECT derived_file_id FROM file_derivatives)`): type `application/x-sh` (today's) and checksum `not-a-checksum`; `api/ffi/handlers/cover_test.go` `TestSetSourceCover` gains the AC-1.5 row (`DELETE FROM file_derivatives`, then `UPDATE files SET checksum_sha256 = 'not-a-checksum' WHERE id IN (SELECT file_id FROM artifacts)`) | `UpdateSource` and `SetSourceCover` reply; the hit and the Source have no thumbnail | AC-1.4, AC-1.5, D-6 |
| T-7 | Go | `core/ingest/file_test.go` `TestFile` "dedup same bytes records the reuse in its revision" | Second `File` of the same bytes → `Reused`, `IngestedAs` "b.bin", stored name "a.bin"; two `create_file` revisions, none `reuse_file`; the latest holds one `file update` with `ingested_as` "a.bin" → "b.bin" | D-10 |
| T-8 | Go | `core/ingest/stage_test.go` `TestStagedSettle` "a failed picked-file write leaves no row and no object" *(new)* | `StageFile`; `writes.RunChanges` whose closure calls `FileTx` and then returns an error; `Settle` → no `files` row, no object, no temp | AC-2.3, D-7 |
| T-9 | Go | `artifacts_test.go` `TestCreateArtifactAndIngest` | `latestRevisionTypes` after the ingest → exactly `["file create", "artifact update"]`; line 78's `assertAuditActionPresent(…, "create_file")` becomes a check that no `create_file` revision exists | AC-2.1 |
| T-10 | Go | `artifacts_test.go` `TestIngestArtifactFileReuse` *(new)* | Ingest "a.png" on one Artifact, the same bytes as "b.png" on another → second reply `Reused`, name "a.png"; latest revision `update_artifact` holds `file update` (`ingested_as` "a.png" → "b.png") and `artifact update`; no `reuse_file` revision | AC-2.2 |

| T-11 | Go | `core/database/artifacts/artifacts_test.go` `TestArtifactUpdateFileCheck` *(new)* | Table: an Artifact whose File row is deleted (`dbtest.Damage`), new label → saved; a fileless Artifact given an id with no File row → `ErrInvalid`; an Artifact with a File given another File id → `ErrFileAlreadyAttached` | D-12, AC-1.3 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: the suites that call `ingest.File` (`core/database/artifacts`, `sources`, `sourcecopy`, `sourcemove`, `audit` `TestSourceScopes`, `effects`), which may count revisions; `TestIngestStagesBeforeSession`; `TestEveryAuditedWriteReturnsEffects`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] Sweep: `CommitFile`, `recordReuse`, `reuseFile`, `reuse_file` and `derivedRelPath`'s `skipped` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/`, `api/` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. In a test project, attach a PNG to an Artifact on a Source. Quit the app. In a terminal: `sqlite3 <project>/provenencia.sqlite "UPDATE files SET checksum_sha256='not-a-checksum' WHERE id=(SELECT file_id FROM artifacts LIMIT 1)"`. Open the project and the Source: the page opens; that Artifact shows the Source type's icon tile. Click it: the page says the file cannot be opened. Rename the Artifact: it saves with no error.
2. Attach a file to another Artifact; open the Source's history: one entry for the attach.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A suite counts `create_file` or `reuse_file` revisions after an attach | §8 names the likely suites; a count that changes because the attach is one revision is updated in the same step, with the reason in the commit |
| Effects of the attach now include a File change the client does not expect | `writeEffectsProto` reports entities through `effects`; `files` has no list patch, so the client reloads only what the Artifact's update already reloads |

**Stop and report if:**

- `observations.StagedFile` must change for `FileTx` to work (D-8 says it does not).
- `latestRevisionTypes` after an ingest shows any change beside `file` and `artifact` (an audit scope or effect the plan did not name).
- A test outside §8 fails because a damaged row now reads as no path where it expected an error, and the expectation was not about a damaged row.
- `TestEveryAuditedWriteReturnsEffects` fails on `IngestArtifactFile`.

## 12. Open questions

None.

## 13. PR

**Title:** S20-03 — A damaged File row never hides a page
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-03-damaged-file-row.md`.
