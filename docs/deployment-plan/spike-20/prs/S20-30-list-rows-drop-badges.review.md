# Review — S20-30 Conclusion list rows drop their +N badges

Covers the plan and its briefs S20-D2 and S20-D5.

**Verdict:** Fits with changes — Ready with changes (every finding answered; no blocker open)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- The Timeline event row on the Person page loses its +N too? **Answered 2026-12-11: yes** (D-1).
- One brief or two? **Answered 2026-12-11: two, S20-D5 for the Timeline row** (D-6).
- How the board reaches the implementer? **Answered 2026-12-11: the board link only.** The plan stays Blocked until the user agrees both boards and writes their links.
- M-2: the engine's three summary counts that existed only for "the list's +N" are parked in a new idea file, `docs/ideas/summary-wire-counts.md`, rather than fixed here (a proto, Go and Swift PR). Recommendation: keep it parked.

## Writer's own calls

- D-4: `KeptNames` keeps `first` alone, and `PlaceChainDisplay.placeLine` calls it in place of its copy (from M-3, M-9).
- D-5: the look tests that render a `PVTitleText` or `PVDatePlaceLine` view go; the compact-card italic test (a bare `Text`) and the 38pt fit test stay.
- `EventsList.placeTail` is deleted (from M-4).
- Version 0.83.2, a patch.

## Round 1

### M-1 · major · Comments the PR makes false are not named
**Answer:** Fixed — §4 Stale comments row; STEP-2, STEP-3 and STEP-4 reword each, with the `DerivedPlace.extra` and `moreCount` text given; STEP-4's check adds `rg '\+N'` with its expected hits.

### M-2 · major · The engine's +N wire counts lose their only purpose
**Answer:** Fixed as an Out row with a home: `docs/ideas/summary-wire-counts.md` (new). To user to confirm.

### M-3 · minor · `KeptNames` shrinks to one function with one caller
**Answer:** Fixed, then reshaped in round 2 (M-9): D-4, STEP-1, Deletes.

### M-4 · minor · `placeTail` becomes a forwarder
**Answer:** Fixed — STEP-3 and Deletes.

### M-5 · minor · Row-label keys repeat `spokenJoin`
**Answer:** Declined — `add-localized-string` prefers one translatable format per sentence, so a translator can reorder a row's label; logged as an Out row (not planned).

### M-6 · minor · D-4 named an argument `eventLine` does not have, and repeated Deletes
**Answer:** Fixed — that Decision is gone; STEP-3 keeps the one fact (`lifeLines` still reads `DerivedPlace.name`).

### M-7 · nit · "Extend" for a component that loses a part
**Answer:** Fixed — both briefs say "Ship (loses its trailing +N)".

### X-1 · blocker · STEP-1 breaks the test target; STEP-3's check skips `ConclusionListKindTests`
**Answer:** Fixed — STEP-1 deletes `onlyPlacesBadgeNames`; STEP-1 and STEP-3 checks run `ConclusionListKindTests`.

### X-2 · major · Checks that do not build the tests; unnamed test callers
**Answer:** Fixed — STEP-2's check is a `scripts/test.sh swift` run (it builds both targets); STEP-3 names `PersonsListTests` lines 174, 177, 180.

### X-3 · major · The look-test list contradicts its rule
**Answer:** Fixed — the compact-card test (a bare `Text` through the untouched static) moves to Out; D-5 says why the fit test stays; §4 says the deleted ones render a view whose `body` changes.

### X-4 · major · No test of the Timeline row with competing places
**Answer:** Fixed — T-8 (new) on `PersonTimelineContentTests`; T-4 now covers D-2 only.

### X-5 · major · Stale "+N" wording not named
**Answer:** Fixed with M-1.

### X-6 · major · Status Blocked, Board empty
**Answer:** Declined as a plan defect — the gate is intended; the plan goes Planned when the user agrees the boards and writes their links on the Board line.

### X-7 · minor · Choices left open
**Answer:** Fixed — version 0.83.2 and the pbxproj path; T-3's literal "more place" and `spokenLine` arguments; renamed tests named in the DoD Sweep; STEP-2's modifier order; STEP-4's sentences. T-1's fixture is the existing `summary` helper.

### X-8 · minor · Briefs' inventories miss the line snowflakes; one Wide frame
**Answer:** Fixed for the inventories (both briefs). Declined for one Wide frame per kind: the four lists are one page (`ConclusionListPage`) and CL-W1 says each arranges as Places does.

### X-9 · nit
Logged.

## Round 2

### X-9 · blocker · The place-less Events row label would end in ", "
**Answer:** Fixed — STEP-3 names `spokenJoin([head, line.place]) ?? head`; T-3 adds an Event with no place.

### X-10 · minor · D-5 deletes heading and display look tests whose branch does not change
**Answer:** Declined — the rule is the view: both render a `PVTitleText` whose `body` this PR edits (`add-swift-test` "No committed look tests"); the deletion is intended.

### X-11 · nit · `moreCount` doc names the tooltip
**Answer:** Fixed — STEP-4's sentence names the graph line's label.

### M-8 · blocker · The place-less Events row label would end in ", "
**Answer:** Fixed with X-9; Deletes names the array form of `spokenJoin`.

### M-9 · blocker · D-4 made the first-kept-name rule private beside an inline copy in `PlaceChainDisplay.placeLine`
**Answer:** Fixed — D-4: `KeptNames` keeps `first`; `placeLine` calls it; STEP-1 adds `PlaceChainDisplay.swift` and `DerivedPlaceTests` to its check; the map's scope entry says so.

### Round-2 notes logged
- M-2's idea file now lists the fourth count, `EventSubject.name_value_count`.
- STEP-4's expected `+N` hits no longer list `SourcePageArtifactRow.swift`.
- `DerivedPlace.extra` read as `> 0` in two places (mixed rule written twice): seen, not raised; not planned here.

## Cost

Plan: 2,999 words at round 1, 3,304 words at the verdict (10% up), trimmed back after round 2's fixes.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 173k |
| 1 | executability | sonnet | 155k |
| 2 | maintainability | opus | 162k |
| 2 | executability | sonnet | 123k |
