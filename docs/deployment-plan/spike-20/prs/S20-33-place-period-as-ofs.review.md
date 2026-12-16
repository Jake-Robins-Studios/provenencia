# Review — S20-33 A Place's period reads its as-ofs

**Verdict:** round 1 Fits with changes (maintainability), Not ready (executability); every finding answered; round 2 (both lenses, one reviewer) Fits with changes, its one blocker Fixed. No blocker open. Board agreed 2026-12-16; the plan is `Planned`.
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- Agree the S20-D6 board — answered 2026-12-16: the Places Detail board, section 5, frames `pp-1a`, `pp-1b`, `pp-2`. Its one-as-of variant draws no lines (the field's own row, as the Event Date row does today), so AC-1.1 and manual check 1 now say so.
- Asked and answered 2026-12-16: the dating keys move to a `vocabkey` table, not a skipped match-registry entry (D-1); As of, Start date and End date are reworded (D-11); the dating types are renamed in this PR (M-4 → D-2); a membership's unreadable side opens too (M-2 → D-4, US-5).

## Writer's own calls
- A related place's dating: succession shows the other place's dating, part of and contains the membership span as a plain span (D-6).
- `HandleDating` takes the kind (D-7); `DatingKeysOf` takes a string kind, as `TitleProperty` does.
- `as_of` at sort 3 on Place, the picture at 4 (D-10).
- The dogfood script's shape and its expected change list (D-12, STEP-7).
- `DateRowDisplay.period` becomes private (D-13).
- Version 0.86.1 → 0.87.0.

## Round 1

### M-1 · blocker · The place-relationship link's dates skip the dating table
`assocDatesOf` reads `start_date`/`end_date` as literals for `place_relationship`.
**Answer:** Fixed — a `place_relationship` row (AC-4.1); `placeLink` holds a `Dating` read through `datingOf` (D-6); `assocDatesOf` goes (Deletes).

### M-2 · blocker · A third way to turn a Dating into a Window
**Answer:** Fixed — `PeriodWindow`/`PeriodEnds` in `order.go` beside `DatingWindow` (D-4, D-5). Adopting it in `membershipWindow` changes a membership with a phrase side; asked the user, who chose the same rule (US-5, working rule added to Batch 13).

### M-3 · major · The guard test belongs beside `TestTitlePropertiesAreBound`
**Answer:** Fixed — T-2 in `subjectvocab/vocabkey_test.go`.

### M-4 · major · Wire and Swift types named "Event…" date three kinds
**Answer:** To user → Fixed: the user chose the rename in this PR (D-2, STEP-1); the Out line is removed.

### M-5 · minor · `vocabkey.Dating` reuses a word; `Samples` is matching's
**Answer:** Fixed — `DatingKeys{…, AsOf}`, `DatingKeysOf(kind string)`; `matchregistry` maps `AsOf` to `Samples` (D-1).

### M-6 · minor · `lifeDate` and stale comments
**Answer:** Fixed — §4, STEP-2, Go core rows; the sweep covers Go comments.

### M-7 · minor · `DateRowDisplay.period`'s `joined` goes unused
**Answer:** Fixed — D-13.

### M-8 · minor · Start date and End date descriptions name only an event
**Answer:** To user → Fixed: reworded (D-11), in the script's expected changes.

### M-9 · nit · Brief inventory layers
**Answer:** Fixed in the brief.

### X-1 · blocker · STEP-5 deleted Swift fields STEP-6 still read
**Answer:** Fixed — STEP-5 adds the Swift fields beside the old; STEP-6 deletes the old with their readers; every step builds.

### X-2 · blocker · Broken review link; board not agreed
**Answer:** Fixed — this log exists; the plan stays Blocked until the board is agreed (To user).

### X-3 · major · T-14 and STEP-1's check
**Answer:** Fixed — STEP-2's check names its expected test edits; the Place row and T-14's place case land in STEP-3.

### X-4 · major · Open choices in the shared row
**Answer:** Fixed — D-9 (face `.date`, `lines` private, both empty guards).

### X-5 · major · `PeriodEnds`, empty keys, membership-date tests, D-7 shape
**Answer:** Fixed — D-5, D-3 ("a key the row leaves empty is not read"), T-8 inputs, D-8.

### X-6 · major · Step order, T-1's file, the script's procedure
**Answer:** Fixed — STEP-5 carries Go, wire and the Swift model together; T-1 names its file; STEP-7 says how to make the old project, the `writes.Op`, the output, and that the script must vet and leave the tree.

### X-7 · minor · Paths and wording
**Answer:** Fixed — `spike-20/completed.md`; §3.3 wording in STEP-3; `EventPeriod`'s comment in STEP-2; tests found by `rg`; AC-1.4 and T-10 cover "as of 1850, until 1901".

## Round 2

### R2-1 · blocker · AC-4.4's `rg` cannot come up empty
Three `core/database/conclusionsummaries/conclusionsummaries_test.go` tests (`TestEventDatingProperties`, `TestEventDatingInSummaries`, `TestEventDatingManyAsOfsPerf`) test Event datings and keep their names, so the broad `rg` always hits.
**Answer:** Fixed — §10 check 9 searches the renamed identifiers only (generated files excluded); AC-4.4 and STEP-1's check point at it; STEP-1 renames the two handler tests after the functions they test.

### Note · D-13 and `DateRowDisplayTests`
`DateRowDisplayTests.swift` calls `DateRowDisplay.period`, which D-13 makes private; its four asserts repeat the `span` ones.
**Answer:** Fixed — STEP-6 deletes them.

## Cost
Plan: 5,244 words at round 1; 5,443 at round 2.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 160k |
| 1 | executability | sonnet | 154k |
| 2 | both | opus | 190k |
