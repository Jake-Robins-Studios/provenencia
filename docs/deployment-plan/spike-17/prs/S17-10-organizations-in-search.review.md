# Review — S17-10 Organizations in search

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- D-3: the organization type is not match text ("household" would match every household).
- D-4 / D-2: each matcher gets its kind's title Property values (`vocabkey.kindFacts`) from the graph cache; the second SQL read of the values is deleted.
- D-5: organization's search priority is 2, equal to place; on equal text organization sorts first (kind name).
- D-9: one generic `RowOf[H]` summary accessor and `NewSummaries(...[]Row)`; the three existing accessors stay as one-line wrappers.

## Round 1

### M-1 · blocker · A fourth copied `Summaries.<Kind>` accessor while the constructor still takes one argument per kind
`Summaries.Person/Event/Place` are three 8-line copies; `NewSummaries(ps, es, pl)` cannot hold an organization row, so T-3 could not test the summary path. Proposed a generic `RowOf[H Row]` and a kind-free constructor.
**Answer:** Fixed — D-9; STEP-1 adds `RowOf`, exports `RowsOf`, makes the three accessors one-line calls, and `NewSummaries(lists ...[]Row)`; T-3 adds a row with a summary. Retiring the three accessors (20 callers) is left out of scope.

### M-2 · major · D-4 leaves the per-kind key list in the matchers
The SQL read title Properties from `kindFacts` while each matcher still picked a literal key from `v`.
**Answer:** Fixed — D-2: matchers take `cached []string`, the head's title Property values; `handleValues` no longer reaches the matchers.

### M-3 · minor · `engine.proto` comments list three handle kinds
**Answer:** Fixed — §6 FFI and STEP-5 edit the `kinds`, `member_count` and `summary` comments and regenerate; the DoD sweep covers `api/proto/`.

### M-4 · minor · `keptNamesMatch` returns a redundant value and leaves out person
**Answer:** Fixed differently — the helper is dropped. `distinctAlternates` + `tagged` already are the shared rule; organization calls them as person and place do.

### M-5 · minor · The same facts in several sections
**Answer:** Fixed — the `keptNamesMatch` copies went with M-4; the values query is described once in §6 Go core, which D-4 and STEP-2 point to.

### X-1 · blocker · D-4 changes a `const` into dynamically built SQL without saying how
**Answer:** Fixed — §6 Go core gives `sqlHandleValuesHead`, the key placeholders, the argument order (keys first) and the unchanged `loadHandleValues` signature; `handleValueKeys` is a func.

### X-2 · major · T-1 label-only fixture is under-specified
The reviewer could not find a `SetResearchLabel` handler; it exists at `api/ffi/handlers/conclusion_detail.go`.
**Answer:** Fixed — T-1 names `f.organization()` with no names, then `writes.RunChanges` with `writes.Op{Action: "set_research_label", UserID: f.user}` and `canonicalentities.SetLabel`, and the test that shows the label reaches search (`TestSetResearchLabel`). `evidencelayertest.Records.Organization` cites one name; the fixture needs several, so `handleFixture.organization` is kept (Codebase fit says so).

### X-3 · major · AC-3.1 and T-5 disagree
**Answer:** Fixed — T-5 starts from stored version 13 and asserts the stored version is `searchindex.ProjectionVersion`.

### X-4 · major · AC-1.3, AC-2.1 and AC-2.2 have no automated test
**Answer:** Fixed — §8 says they are manual (§10 steps 3 and 6) and why: generic navigation and picking code this PR does not change.

### X-5 · major · STEP-4 and STEP-5 checks are circular; no Xcode command
**Answer:** Fixed — the Swift step is STEP-4, FFI is STEP-5; Xcode tests run through `scripts/check-pr.sh`'s `xcode-test` stage.

### X-6 · minor · `keptNamesMatch` contract edges
**Answer:** Fixed — the helper is gone (M-4).

### X-7 · minor · GenealogyStore comment text in Current state
**Answer:** Fixed — the row quotes the two comments.

### X-8 · minor · `kindLabel`'s shared arm is a `preconditionFailure`
**Answer:** Fixed — Current state and STEP-4 say so.

### X-9 · minor · Smaller choices
**Answer:** Fixed — the version bump is in STEP-6; T-3 now exercises the organization summary path (M-1). The rest needed no change.

## Round 2 — maintainability (Fits with changes)

Round-1 answers M-1 to M-5 hold against the code. The two stale comments it noted (`registry.go` `init`, `inputs.go`) were already added under X-2.

### M-6 · blocker · D-4 rebuilt a second read of `auto_reconciler_values` the graph already holds
`graphcache.Graph.StoredValues` is "the one read of stored rows"; `RowsForSearch` has already loaded the batch's nodes into the same `g`.
**Answer:** Fixed — D-4 now reads each head's title Property rows from `g` through `titleValues` (Codebase fit, §6 Go core), as `gallery.Of` reads node values. `sqlHandleValues`, `loadHandleValues` and `handleValues` are deleted; the dynamic SQL and the unused `event_name` rows are gone. Checked: `inputRecorder` is set only by `SetInputRecorderForTest`, so reading `g.Node` adds no summary inputs.

## Cost
Plan: 3,705 words at round 1, 4,230 at the verdict (check-plan-docs info line); within the 4,500 budget.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 146k |
| 1 | executability | sonnet | 107k |
| 2 | maintainability | opus | 138k |
| 2 | executability | sonnet | 116k |

## Round 2 — executability (Ready with changes, no blocker)

### X-1 · major · STEP-4's check never runs the Swift tests on a non-macOS runner
**Answer:** Fixed — STEP-4 says to report T-7, T-8 and the Swift warning check as not run there, and say so in the PR body.

### X-2 · minor · Two more three-kind comments (registry `init`, `inputs.go`)
**Answer:** Fixed — STEP-3 names both.

### X-3 · minor · `SearchHit.kind`'s comment in `engine.proto`
**Answer:** Fixed — added to §6 FFI's comment list.

### X-4 · minor · Matcher-input plumbing
**Answer:** Fixed — D-2 says `handleDocument` and `matchText` take `cached`, the `string(key)` conversion, and that the bool needs no branch; `handleValueKeys` returns strings.

### X-5 · minor · Paths in STEP-6
**Answer:** Fixed — full paths, version files included.

### X-6 · minor · A red commit between STEP-3 and STEP-4
**Answer:** Fixed — the two steps are one commit.

### X-7 · nit
Logged.
