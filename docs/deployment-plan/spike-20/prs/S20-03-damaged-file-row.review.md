# Review — S20-03 A damaged File row never hides a page

**Verdict:** pending round 2
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- A missing File row gives the Artifact a file ref holding only its id, so it reads like a file off the allowlist (plain tile; Open says it cannot be opened) and Add file is not offered (D-3).
- The attach revision keeps the action name `update_artifact`; the fixtures' `ingest.File` keeps `create_file`, also for a reuse (D-10, D-11).
- `artifacts.Update` no longer attaches: `AttachFile` is the one attach path, and a rename never checks the File row (D-8, D-9). This came from X-1 and M-3.
- A damaged original gets no thumbnail on the Source page even when one is stored, through `derivatives.Plan`. The Source's cover still reads its stored thumbnail, because cover reads never go through `Plan` (D-4, Out).
- `ingest.SetFilename` and `lookupFile` have no production caller (M-7). The plan leaves them alone. Deleting them is a small quick PR if you want it.

## Round 1

### X-1 · blocker · `UpdateArtifact` on a missing File row is refused by `artifacts.Update`
`core/database/artifacts/artifacts.go:181-185`: `Update` calls `requireFile` whenever `FileID` is set, so AC-1.3's missing-row case cannot pass.
**Answer:** Fixed. D-9: `Update` no longer changes `file_id` and drops `requireFile`; the attach moves to `AttachFile` (D-8, after M-3). T-5 and T-11 pin it; STEP-5 moves `sourcemove_test.go`'s attach.

### X-2 · major · STEP-3 Files omits `search_catalog_test.go` and `cover_test.go`
**Answer:** Fixed — STEP-3 Files.

### X-3 · major · How the cover and `SetSourceCover` damage is made
**Answer:** Fixed. T-6 names each statement and row. `derivatives.Refused` counts `ErrUnprocessable`, so `need` returns nil (D-4's Why). With D-4 moving the path check ahead of the link lookup, AC-1.5 keeps the thumbnail link.

### X-4 · major · STEP-1 leaves the handlers not building
**Answer:** Fixed — STEP-1 names the four other callers and runs `go build ./...`.

### X-5 · major · `reuseChange` and a second `FileTx`
**Answer:** Fixed — Go core: same name still records the change; a second `FileTx` returns the same `Result` and no changes.

### X-6 · minor · `RunChanges` does not return the `Result`
**Answer:** Fixed — `writes.Run[ingest.Result]` (D-10, FFI table).

### X-7 · minor · T-9 order and line 78
**Answer:** Fixed — T-9 gives the exact slice and names the `create_file` assert.

### X-8 · minor · Sweep coverage
**Answer:** Logged; STEP-4 clears the tests before STEP-5's `rg`.

### M-1 · blocker · The no-preview rule sits in a handler, not in `derivatives.Plan`
`Plan` returns an existing link before reading the source's path; D-4 guarded only `artifactProto`, and `SetSourceCover` also calls `need`.
**Answer:** Fixed. D-4 now moves the path read in `Plan` ahead of the link lookup; the `artifactProto` guard is gone; a `core/derivatives` row in STEP-2.

### M-2 · major · The reuse rule lives in `FileTx` only
**Answer:** Fixed. D-6: `InsertTx` appends `reuseChange` for a stage with a filename. `FileTx` is `InsertTx` plus `Result` (D-7). This matches the map's scope entry.

### M-3 · major · The attach keeps a preflight outside its single write
`IngestArtifactFile`'s `artifacts.Get` preflight and `Update`'s in-write check give different answers for the same bytes.
**Answer:** Fixed. `artifacts.AttachFile` (D-8) holds the rule inside the write; the preflight and the hand-built Artifact go (Deletes).

### M-4 · major · The domain docs keep the allowlist-only rule
**Answer:** Fixed — STEP-6 rewrites `docs/application-stack.md` "Read path" and two paragraphs of `docs/source-layer-data-model.md`.

### M-5 · minor · `files.Read` beside `files.Lookup`
**Answer:** Fixed — renamed `files.LookupWithPath`; its doc names `RelPaths` as the many-row form.

### M-6 · minor · One File read per Artifact on the Source page
**Answer:** Logged — older than this PR; a new section in [`ideas/performance-possibilities.md`](../../../ideas/performance-possibilities.md) and an Out row.

### M-7 · minor · `SetFilename` and `lookupFile` have no production caller; the package doc promises keep/overwrite
**Answer:** Fixed for the doc sentence (STEP-6, Deletes). The dead pair is logged here for the user (Writer's own calls).

### M-8 · nit · A reuse through `ingest.File` is a `create_file` revision
**Answer:** Logged; tests and fixtures only (D-11).

## Cost

Plan: 4,127 words at round 1; 4,553 after the answers (10.3% more, after a trim).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 155k |
| 1 | executability | sonnet | 110k |
