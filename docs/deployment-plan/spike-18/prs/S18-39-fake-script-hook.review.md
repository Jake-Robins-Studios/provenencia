# Review — S18-39 One scripting hook for the fake

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- `projectInfo` is wired in this PR, so S18-13 only scripts it (D-8).
- Order inside `enter`: record, hold, throw; the error is read after the hold (D-2).
- Scripted errors persist until cleared, as every `…Error` var does (D-3).
- One ordered call log with typed reads and `resetCalls()` (D-4).
- The `wired` set guard, which stops a test that scripts an unwired method instead of hanging it (D-5).
- The hook gets its own file, `FakeScript.swift`; `FakeHold` stays put (D-7).

## Round 1

### M-1 · major · A second call log beside `recordedCalls`, with no rule for the move
Absence checks on `recordedCalls` (`CitationComposerDepictionTests`, `CitationComposerModelTests`) would pass silently once a method moves.
**Answer:** Fixed — STEP-3's guidance text: a method moves with every test that reads its string (`rg`), and absence checks read both logs until the last move. §4 Call records row names the tests.

### M-2 · major · No way to clear recorded calls
About 25 sites clear `recordedCalls = []`; `resetPreviewCalls()` is the precedent.
**Answer:** Fixed — `resetCalls()` in D-4 and the sketch; AC-1.6; T-2 covers it; Out row removed.

### M-3 · minor · Key by `Provenencia_Engine_V1_Method`, not `Int32`
**Answer:** Declined in part — `add-swift-test` says tests use no generated `engine.pb.swift`, and tests would name the generated enum. The message half is Fixed: D-1 has `FakeScript`'s precondition messages name the method through `Provenencia_Engine_V1_Method(rawValue:)`, inside the App-side fake only.

### M-4 · minor · `wired` guards only one direction
**Answer:** Fixed — D-5 keeps the guard and its doc comment states the limit (a listed method that never calls `enter`).

### M-5 · minor · Current state leaves out delays, `previewCalls`, and holds that record after waiting
**Answer:** Fixed — §4 rows "Call records" and "Holds and delays"; STEP-3's guidance covers delays and the record-order change.

### M-6 · minor · "Move when next touched" stated four times
**Answer:** Fixed — kept in the first Out row; §1, D-8, Deletes and Next adds point at it.

### M-7 · nit · "script" already means seeded answers
**Answer:** Fixed — D-9: the names stay; the doc comment says the hook scripts no answers.

### X-1 · blocker · Swift checks need `xcodebuild`
**Answer:** Declined — `add-swift-test` "Run": Swift tests run on the Mac through `scripts/check-pr.sh`, as for every Swift plan in this spike (S18-34, S18-08). The implementer runs there; a Linux dry run cannot.

### X-2 · major · `arguments` property beside `arguments(as:)`, `calls` beside `calls(_:)`
**Answer:** Fixed — stored `private let payload`; the whole log is `allCalls` (D-4, sketch, AC-1.4, T-2).

### X-3 · major · Error read timing, the test error, the suite shape
**Answer:** Fixed — D-2 reads the error after the hold; STEP-2 names `ScriptBoom`, the non-actor `@Suite struct`, and the `Task` shape.

### X-4 · minor · Status and map row
**Answer:** Fixed — status Planned and the map row linked at wiring.

### X-5 · minor · STEP-3 wording not pinned
**Answer:** Fixed — STEP-3 gives the replacement text verbatim.

### X-6 · nit · `markCatalogSessionHeld` in `projectInfo` is a temptation
**Answer:** Fixed — Out row.

## Cost

Plan: 2,947 words at round 1, 3,166 at the verdict (check-plan-docs info line). The growth is STEP-3's verbatim guidance and the §4 rows.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 116k |
| 1 | executability | sonnet | 84k |
