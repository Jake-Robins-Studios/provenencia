# Review — S18-37 A board and its citation fill built-ins from one place

**Verdict:** Fits with changes — Ready with changes (round 1; round 2 below)
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- **M-1: one read per level, or take the Artifact label and graph name from the Citation join?** Answered (user, 2026-12-06): one read per level. D-4 rewritten; renders cost 13 and 19 SELECTs in `TestRenderScale` (10 and 14 today).
- **Planning: does a new Citation's draft board carry the composer's label and locator?** Answered (user, 2026-12-06): no; Go only, composer unchanged (D-6). The map's scope entry carries the answer.

## Writer's own calls
- D-1: `CitationValues.builtins` unexported; `ValuesOf` is the one constructor with built-ins.
- D-3: the renderer reaches a Citation's Source through its Artifact (the type read's `ToSource`), the same row as its graph's by the link and move rules; T-4 pins it.
- D-5: a new Source's board sets no `source.title` (no proto change; `AlwaysSet`).
- D-7: a missing owner is a zero `Path`, not an error.
- Names: `Path` (after `catalogmodel.SourcePath`), not "chain" or "heads", which already mean a format's options and its first option in `sourcemetadata`.

## Round 1

### M-1 · blocker · `readHeadsTx` reads the Artifact label and graph name two ways (D-4)
A Citation join and the per-table reads both answered the same two columns; a new Artifact- or graph-level built-in would need a join column too.
**Answer:** To user → one read per level. D-4, Codebase fit (`citations.GetManyTx`), Deletes (`ListCitedTx`, `Cited`, `sqlListCitedIn`), T-5 and T-6 rewritten.

### M-2 · major · `Chain` repeats `ownerAbove`; `ValuesOf` takes owners and heads apart
**Answer:** Fixed — `ownerAbove` carries `builtins` and builds its `Path` (`path()`); `ValuesOf(rows, p Path, fields)`.

### M-3 · major · "Heads" reuses the package's word "head"; five types for a seven-entry map
**Answer:** Fixed — no heads types; `readBuiltinsTx` sets an unexported built-in map on `ownerAbove` where each column is read. The every-target check moved into T-4 against the database. Named `Path`, not `Chain` ("chain" is the format's option list in `annotation.go`).

### M-4 · major · D-1's guarantee is only a convention while `CitationValues.Builtins` is exported
**Answer:** Fixed — D-1: the field is unexported `builtins`; T-3 updates `annotation_test.go`'s literals.

### M-5 · major · `Cited.SourceID` and its join become dead
**Answer:** Fixed — all of `Cited`, `ListCitedTx` and `sqlListCitedIn` go (Deletes, STEP-5).

### M-6 · minor · `evidencegraphs.GetManyTx` should reuse the column list
**Answer:** Fixed — Codebase fit names `sqlListSelect + " WHERE id IN ("` and `scanGraph`; `citations.GetManyTx` uses `columns("")` and `scanRow`.

### M-7 · minor · SELECT counts written five times; stale scope-entry instruction
**Answer:** Fixed — the counts live in T-5 only; STEP-6 and Rules this plan bends no longer touch the scope entry.

### X-1 · blocker · STEP-3 unexports `OwnersAbove` while `citationrender` still calls it
**Answer:** Fixed — the rename moved to STEP-5; every step's check also runs `go build ./... && go vet -tags fts5 ./core/...`.

### X-2 · major · STEP-6 edits text that is not in the map; the map's Check names a test that does not exist
**Answer:** Fixed — the scope edit is gone from STEP-6; the map's Check line now names `TestCitationBoardBuiltins` (planning commit).

### X-3 · major · T-1's fixture is undefined
**Answer:** Fixed — STEP-4 names the fixture: `newLevelOwner`, then a raw `UPDATE` of label and locator; page 1 is `citationstest.PageLocator`; no page is a `page_label`-only locator. AC-1.3 now uses page 1.

### X-4 · major · How to set and unset `source.date` in T-2
**Answer:** Fixed — T-2: set is `w.setDate` to 1880, unset is undated; the assertion is agreement, plus both true when set.

### X-5 · major · Open choices in the reader and the renderer rewrite
**Answer:** Fixed — `readBuiltinsTx(tx, []ownerAbove) error` sets each board's map in place; type labels by `ownerAbove.typeID`; the Source by the type read; `loadCitations` passes `database.UniqueBlobIDs(ids)`; D-7 says `ErrInvalid` is unreachable from the renderer; STEP-3 spells out the temporary `Path` both callers build until STEP-4/5; `evidencegraphs`' SQL is named.

### X-6 · minor · Scale numbers unverified
**Answer:** Fixed — recounted for D-4 as answered: `ListCitedTx` goes (−1 per 500), the type read and `citations.GetManyTx` come (+1 each per 500), one Artifact and one graph read (+2): 13 and 19. A different count is a stop condition.

### X-7 · minor · Steps without a command; DoD boxes that do not apply
**Answer:** Fixed — STEP-2/4 have `-run` lines; the DoD marks the N/A boxes.

### X-8 · minor · `check-pr.sh` cannot pass off a Mac
**Answer:** Fixed — the DoD says what to report off a Mac.

## Cost
Plan: 3,685 words at round 1.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | — |
| 1 | executability | sonnet | 146k |
