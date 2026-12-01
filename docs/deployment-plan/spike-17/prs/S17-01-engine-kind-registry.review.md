# Review — S17-01 Engine kind registry

**Verdict:** Fits with changes — Ready with changes, both answered.
**Rounds:** 1. **Reviewers:** maintainability (pr-reviewer), executability (pr-reviewer).

## To user

None.

## Writer's own calls

- The map's "kinds are data" rule is reworded to the mechanism this plan builds: one declared kind list in `vocabkey`, one table per layer with a guard and never a `switch`, and plain facts such as S17-16's title Property in the declared list. The planner wrote the earlier wording ("one kind registry … one registration"); the principle the user set is unchanged.
- `vocabkeytest.Unbuilt` (D-3): a test-helper list of the layers a primary kind still lacks. It lets S17-04 make organization primary while S17-08 and S17-10 build its layers, and it is empty when the spike closes.
- Rows are keyed by kind, then id (D-4), not by id alone.
- Nav counts send sections, not kinds (D-12).
- Summaries and wire for organization land in S17-08, with the page, not S17-09. The map's scope entries were updated to match.
- `NewSummaries(ps, es, pl)` stays positional; S17-11 decides whether `persondetail` needs organization rows in it.

## Round 1

### M-1 · blocker · Equality guards make S17-04 add every organization entry at once

**Answer:** Fixed. D-3 adds `vocabkeytest.Unbuilt` and `Built(layer)`, and the guards compare against `Built`. In production, a kind with no entry in a layer is left out of that layer (AC-1.3, T-8). Next adds is a table naming which PR adds each entry; the map's S17-04, S17-08 and S17-10 scopes say so.

### M-2 · blocker · D-1 bends the map's "one kind registry" rule and leaves S17-16's title Property without a home

**Answer:** Fixed. D-1 keeps the function tables per layer. Plain kind facts join a declared list in `vocabkey` when S17-16 adds the first one. The map's working rule and its S17-04 scope are reworded in this planning commit, and STEP-9 checks them.

### M-3 · blocker · `attachPictures` keeps a per-kind block, and each `attach` repeats the read and the wire

**Answer:** Fixed. D-9 and D-11: `attachSummary` reads the row through `ByIDs` and `Row`, runs the kind's optional `prepare`, and returns the row. `attachPictures` wires it once with its paths. The three `Get…()` blocks are in Deletes.

### M-4 · major · Swift parses sections with `init(rawValue:)`, with no parity test

**Answer:** Fixed. D-13 uses `WorkspaceSection(id:)`, and T-10 adds a "workspace sections" parity row.

### M-5 · major · The table-plus-guard pattern is written down only in a spike map

**Answer:** Fixed. STEP-9 adds an "Adding a primary kind" note to `add-seeded-vocabulary` step 3.

### M-6 · minor · D-7 adds a second test for "this kind has a location"

**Answer:** Fixed. D-8: `locationFor` reads `workspacelocation.Conclusion`'s `ok`.

### M-7 · minor · `WantOf` is a production export only tests use

**Answer:** Fixed. D-5: `conclusionsummariestest.Want`, which `Rows` and `want` reuse.

### M-8 · minor · `Summaries` keeps per-kind shapes: positional `NewSummaries`, `any` rows

**Answer:** Partly fixed. Rows are the sealed interface `Row` (D-4). `NewSummaries` stays positional: its 14 callers are person- and event-specific `persondetail` code and tests. Whether organization rows ever go through it is S17-11's call (Out).

### M-9 · nit · Four unrelated table names

**Answer:** Fixed. The tables are `sectionByKind`, `readerByKind`, `matcherByKind` and `summaryByKind`.

### X-1 · blocker · One summary map breaks `TestMatchTextListsEachAlternateOnce`, which gives a person and a place one id

**Answer:** Fixed by D-4: rows are keyed by kind, then id, so the fixture stays as it is. STEP-2's check now runs `./core/database/...`, and the Stop list qualifies both test paths.

### X-2 · major · T-1 cannot read the unexported table from an external test package

**Answer:** Fixed. T-1 is in `workspacelocation_test.go` (package `workspacelocation`).

### X-3 · minor · New test files and their packages are not named

**Answer:** Fixed. T-2 and T-3 are in `kinds_internal_test.go` *(new)*, in package `conclusionsummaries`. T-4 is in `searchindex_test.go`.

### X-4 · minor · `wire` when kind and row disagree

**Answer:** Fixed. D-10, with T-8.

### X-5 · minor · STEP-2's `rg` cannot come back empty

**Answer:** Fixed. STEP-3 uses a qualified pattern.

### X-6 · minor · Kind order over a map is random

**Answer:** Fixed. D-3: loops run in `PrimaryKinds()` order.

### X-7 · minor · `init(rawValue:)`

**Answer:** Fixed. D-13.

### X-8 · minor · `attachPictures`' per-kind block is neither In nor Out

**Answer:** Fixed with M-3.

### X-9 · minor · STEP-2 is about a dozen changes, and `check` is split

**Answer:** Fixed. Rows (STEP-2), `Want` (STEP-3) and the check (STEP-4) are separate steps, and STEP-2 says `read` only.

### X-10 · nit · AC-1.2 has no assertion

**Answer:** Fixed. T-9.

### X-11 · nit · T-7 repeats a test; the skip and no-badge paths are untested

**Answer:** Fixed. T-7 extends `refreshAllCountsPromotedPersons`, and `FakeStore.workspaceNavSectionsDropped` reaches the no-badge path.

### X-12 · nit · T-6's fixture is not named

**Answer:** Fixed. `promotableSubject` and `promoteInDir`.

## Cost

Plan: 3,787 words at round 1; about 4,350 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | pr-reviewer | 118k |
| 1 | executability | pr-reviewer | 121k |
