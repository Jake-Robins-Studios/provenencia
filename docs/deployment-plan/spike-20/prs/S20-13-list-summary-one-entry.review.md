# Review — S20-13 A kind's list summary is one entry

**Verdict:** Fits — Ready with changes (round 2's changes applied)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- `RowHead` is an exported embedded struct (D-3). Its cost is 21 composite literals rewritten, 17 of them in tests. A head interface would keep the copies.
- `PrimaryKind`, `LeadPicture` and `TitleSource` stay on each kind (D-4). The map row said "the row methods repeated in four files go"; only the four whose body is the same go. The scope entry now says so.
- `PlacesByIDs` moves to `export_test.go` instead of being deleted (D-6). The map allowed either.
- The kind table moves to a new `kinds.go` (D-7).
- A list read still keys each row twice (D-2, Out). The rule "these PRs change how kinds are listed, not what the app does" keeps that as it is.

## Round 1

### M-1 · blocker · `EventSummary.OwnTitleSource` works out the naming matrix's first step a second time
D-5 put `Choose(EventName != "", Label)` on the row. `eventtitle.Choose` already makes that choice and stores it in `Plan.Rule`, and `finishEvent` puts the plan on every row as `Title`. Suggested shape: a method in `eventtitle`.
**Answer:** Fixed. D-5 adds `eventtitle.Plan.OwnTitleSource()`, and the Event row reads `t.Title.OwnTitleSource()`. The method is on `Plan`, not on `Rule`, because `RuleLabel` also fires for a card label on the graph path (`eventtitle.go:41`), and only `Plan.Parts` can tell the two apart. T-5 is added. The trim in `Choose` changes no result, since `keptText` already trims (Edges).

### M-2 · major · The kind-recipe skills still say "Go needs only the `readerByKind` entry"
**Answer:** Fixed. STEP-7 rewrites the `LayerSummaries` row and both sentences (`add-seeded-vocabulary`, `add-workspace-place:183`). The "Next adds" text now points at those lines instead of carrying its own copy. The map's shared-file list names S20-13 for both skills.

### M-3 · minor · `byKind` and `kindReader.kind` depart from the sibling kind tables, and T-1 then checks nothing
**Answer:** Fixed. D-9: `readerByKind` stays a literal map like `summaryByKind`, `matcherByKind` and `sectionByKind`. `readerOf` sets `kind`, so T-1's `r.kind == key` can fail. `byKind` is gone.

### M-4 · minor · Per-kind `XsByIDs` wrappers stay; `PlacesByIDs` is moved, not removed
**Answer:** Declined. The map allows "goes or moves", and moving it leaves fifteen test sites untouched. The other wrappers have production callers (9). A generic `RowsByIDs` is listed as not planned in §3 Out.

### M-5 · minor · The list still keys every row twice
**Answer:** Declined. That is today's behavior (`persons` loads the profile and sorts, then `listOf` keys again), and Batch 6's rule is that these PRs change how kinds are listed, not what the app does. AC-2.4 measures it. The Out line now says the name profile is also loaded twice.

### M-6 · minor · Facts written more than once
**Answer:** Fixed. §1 now says four row methods. The `rowPtr` restatement is gone from Codebase fit. The Design prose under the sketch was rewritten. The precedent line no longer repeats D-1.

### X-1 · blocker · The shape of `kindRead`, `readKind` and `listOf`, and the keyer, are undecided
**Answer:** Fixed. Design sketches the `readKind` body, its order of calls and `readerOf`'s assembly. `kindRead` keeps its signature. `checkFunc` keeps `check`'s signature, so `checkDisplay`, `readByIDs`, `typedRows` and `RowsForSearch` do not change. D-2 says the keyer runs once in `readKind` and once in `listOf`. The inference of `P` was compiled at planning; the explicit type arguments are the fallback.

### X-2 · blocker · How `readerOf` gets a zero value
**Answer:** Fixed. The sketch uses `var zero H`, as `RowOf` does. `byKind` is gone (M-3).

### X-3 · major · The Out row's `handles.go` lines are not a type switch
**Answer:** Fixed. The Out row now names `matcherByKind` (`handles.go:221`).

### X-4 · major · The `PlacesByIDs` count
**Answer:** No change. Fifteen is right, as the reviewer found. D-6 now says the function keeps its name and that `TestPlacesByIDs` stays.

### X-5 · major · `go build` does not compile tests
**Answer:** Fixed. STEP-3 runs `go vet -tags fts5 ./core/... ./api/...`, and says an `Entity:` key in a literal of another type stays.

### X-6 · major · Field writes outside literals
**Answer:** No change. Promoted fields keep them compiling (D-3). STEP-3 now says a literal's other fields stay where they are.

### X-7 · major · A blank-name case for Place and Organization
**Answer:** Fixed differently. A blank name never reaches a row, because `keptTexts` drops it, so that case is the "label only" case. Edges now says so, and AC-2.2 stays at three cases per kind.

### X-8 · major · The rule T-2 uses for a composed Event title
**Answer:** Fixed. T-2 builds the Event's `Title` with `eventtitle.Choose` from one subject (`RuleSubject`).

### X-9 · major · The benchmark threshold and the base
**Answer:** Fixed. There is one threshold, a median at most 10% above STEP-1's. STEP-1 runs on the new branch before any edit.

### X-10 · major · T-1 cannot fail under `byKind`
**Answer:** Fixed by M-3.

### X-11 · minor · AC-1.2 misses `setList`
**Answer:** Fixed.

### X-12 · minor · `rg` syntax
**Answer:** No change. Rust regex accepts it, as the reviewer found.

### X-13 · minor · Sweep scope
**Answer:** Fixed. The DoD says `docs/deployment-plan/` is not swept and that Swift's own `withList` is unrelated.

### X-14 · minor · Temptations: `readByIDs`, list keys, where `Row` goes
**Answer:** Fixed. D-7 moves `Row` with the table and keeps the list key functions where they are. The Design note says `readByIDs`, `typedRows` and `RowsForSearch` do not change.

### X-15 · minor · Version bump files
**Answer:** Fixed. STEP-7 lists the bump files and gives the bump its own commit.

## Round 2

Maintainability: **Fits**. Every round-1 answer was checked against the code and holds; no new blocker. Logged, not answered: three kinds' `OwnTitleSource` forwards to `TitleSource`; `Plan.OwnTitleSource` could call `conclusiontitle.Choose` on the parts (either shape lives in `eventtitle`); Decision IDs were out of order (fixed).

### X-16 · blocker · STEP-2 needs `RowHead` and `rowPtr`, which STEP-3 adds
**Answer:** Fixed — the row head is now STEP-2 (it creates `kinds.go` and moves `Row` and the table), and the shared read is STEP-3.

### X-17 · major · The benchmark runs raw `go test`, without the repo's test environment
**Answer:** Fixed — STEP-1 runs it through `scripts/test.sh go … -timeout 60m`, as `.cursor/rules/go-tests.mdc` requires.

### X-18 · major · Two timing thresholds
**Answer:** Fixed — AC-2.4 is the 10% median rule; the stop condition allows one re-run of both on the same machine.

### X-19 · minor · `Row` has six methods, not seven
**Answer:** Fixed — the Current state row says six on `Row` and `withList` on `listRow`.

### X-20 · minor · Details
**Answer:** Fixed — `SortPersons(rows, profile)` keeps its signature; T-1 keeps the nil checks; the bump is 0.81.0 → 0.81.1 with `MARKETING_VERSION` in Debug and Release; T-5 is in package `eventtitle_test`.

## Cost
Plan: 3,577 words at round 1, 4,104 at the verdict (check-plan-docs info line), 15% more. The growth is the read sketch, the `eventtitle` method and the skill text the findings asked for; a duplicate Current state row was cut. It stays under the 4,500 budget.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 142k |
| 1 | executability | sonnet | 110k |
| 2 | maintainability | opus | 130k |
| 2 | executability | sonnet | 134k |
