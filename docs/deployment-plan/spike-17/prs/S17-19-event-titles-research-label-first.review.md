# Review — S17-19 Event titles: research label first

**Verdict:** Fits — Ready (after round 2 answers)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- D-2: `eventtitle.Choose` opens with `conclusiontitle.Choose(recorded name, research label)` and runs the Event's generated matrix where the ref would be. There is no kind-registry slot for a generated fallback, because no second kind has a generated title in the map or ideas. The map asked for this to be weighed against the generic-infrastructure preference.
- D-3: one `RuleLabel` for both labels, with no new wire enum value.
- D-4: the wire `EventTitle.label` now carries only the label that titled, and is empty for every other rule.
- D-8: a new `canonicalentitiestest.SetLabel` test helper. `TestHandleSearchFindsOrganizations` moves onto it. `TestSetLabel` keeps its own calls because it tests the write's errors.

## Logged (outside this PR, for S17-99 triage)
- `core/database/searchindex/handles.go` `eventMatchTitle` `default` branch: a ref-titled Event puts its full ref in `Title`. Every other kind leaves the title empty and lets `DisplayTitle` fall back to the ref (projection rule 16, `searchindex.go`). Fixing it changes search behaviour. (Maintainability, round 1.)
- `core/database/deleteimpact/projectors.go` `projectCanonicalEntity`: an Event with no label is titled by its ref, not its generated title, although working-labels.md lists delete impact as a Conclusion-side reader. This PR does not change it. (Maintainability, round 1.)

## Round 1

### M-1 · blocker · Search's Event matcher keeps a second label-title path
`eventMatchTitle`'s `RuleLabel` branch titles the Event itself. `matchText` already titles every `SourceLabel` row from `h.label` when the matcher leaves the title empty.
**Answer:** Fixed. New D-7: `eventMatchTitle` returns `""` for `RuleLabel`. §6 Go core row; T-6 is now a row in `TestMatchTextLabelFollowsTitleSource`; `Plan.Label()` has one reader (D-4).

### M-2 · major · A third hand-written research-label write in tests
**Answer:** Fixed. New D-8 and Codebase fit row: `canonicalentitiestest.SetLabel`. T-4 and `TestHandleSearchFindsOrganizations` use it. Round 2 (X-10) narrowed this: `TestSetLabel` keeps its direct calls.

### M-3 · minor · T-7 repeats `eachSourceDrawsNameLabelOrRefForEveryKind`
**Answer:** Fixed. T-7 and the Swift step are gone. D-6 cites the existing test and records that the map's two Swift test files need no update.

### M-4 · minor · Two comments become false
**Answer:** Fixed. The Deletes line and STEP-1 rewrite the package-doc sentence. §6 macOS rewrites `EventTitleDisplay`'s doc comment, and the Swift stop condition allows that comment.

### M-5 · minor · Written once
**Answer:** Fixed. §3 In points at the §6 tables. D-1 and D-4 no longer list the callers.

### M-6 · nit · D-2 names the wrong registry
**Answer:** Fixed. Rejected now names the `conclusionsummaries` `readerOf` kind reader table.

### X-1 · major · `TestMatchTextLabelFollowsTitleSource` sets `Parts.Label`
**Answer:** Fixed. STEP-2 deletes that line, because after D-7 search no longer reads it.

### X-2 · minor · The `rg` check misses multi-line literals
**Answer:** Fixed. STEP-2 now uses `rg 'Parts\.Label\b'`, and the compiler finds the literals.

### X-3 · minor · T-2's construction
**Answer:** Fixed. T-2 builds every case through `eventtitle.Choose`.

### X-4 · minor · Shorthand test inputs
**Answer:** Fixed. T-3 and T-6 spell out the `Subjects` literals.

### X-5 · minor · T-4 placement and imports
**Answer:** Fixed. T-4 goes right after "each event's title rule comes from its own parts", imports `canonicalentitiestest`, and restores the label.

### X-6 · minor · The `Rule` and `RuleLabel` comments
**Answer:** Fixed. STEP-1 names both rewrites.

### X-7 · minor · `#N` before a PR exists
**Answer:** Fixed. STEP-3 says `#N` is the draft PR that `implement-pr` opens.

### X-8 · minor · Xcode checks on Linux
**Answer:** Fixed. STEP-3's Check says check-pr runs on macOS.

### X-9 · nit · T-7 fixture
**Answer:** Moot. T-7 is gone (M-3).

## Round 2

### X-10 · major · How `TestSetLabel`'s `set` closure moves onto the helper
Three call sites read `(res, err)`, and the helper calls `t.Fatal` on error.
**Answer:** Fixed. D-8 and Deletes: `TestSetLabel` keeps its own calls. It is the unit test of the write and its errors, so only `TestHandleSearchFindsOrganizations` moves.

### X-11 · minor · Row names in T-1 and T-6
**Answer:** Fixed. T-1 says each row's name states its case. T-6 names its row and its own `baptism` summary.

### X-12 · nit · The sweep and working-labels.md
**Answer:** Fixed. The DoD sweep excepts working-labels.md's problem record.

### Maintainability round 2 (no new blocker; verdict Fits)
- Proto comments go stale (`EventTitleRule` "in precedence order", `EventTitle.label` undocumented). **Answer:** Fixed. §6 FFI rewrites both comments, and STEP-2 regenerates.
- `eventMatchTitle` doc comment is incomplete. **Answer:** Fixed. STEP-2 adds the half-sentence.
- `Plan.Label()` restates "research before card" from `Choose` (nit). **Answer:** Logged. T-2's "both labels" row pins the two together.

## Cost
Plan: 3,114 words at round 1. 3,407 after the round-1 answers, trimmed from 3,604 to stay near 10%. About 3,480 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 145k |
| 1 | executability | sonnet | 106k |
| 2 | maintainability | opus | 131k |
| 2 | executability | sonnet | 111k |
