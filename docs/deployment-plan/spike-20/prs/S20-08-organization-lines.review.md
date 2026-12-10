# Review — S20-08 Organization lines say what they mean

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
None. Three product calls were asked before the review and answered (2026-12-10): the Promote hint says "subject"; the discard confirm counts Promote decisions and research labels apart; Place period rows read "from" and "until".

## Writer's own calls
- One rule for every period row (`DateRowDisplay.period`); every caller of `line(dating:)` changes, the Evidence graph card and Promote rows included.
- The Event page's Date row with one field behind a span words that field's values by role, as the as-of row does, and keeps its badge and other values.
- A life span keeps its dash: a birth and a death are not a period's ends.
- The via line splits "via %@" around the title so `PVTitleText` keeps its faces.
- Promote reports its decisions and its research labels as two unsaved entries, as the Source page does with its drafts.
- Promote's ref and "no name" are joined by the existing facts-join format, drawn in two fonts.
- Version: patch (0.77.4).

## Round 1

### X-1 · blocker · No step bumps the version, though the DoD requires it
**Answer:** Fixed — STEP-8 bumps 0.77.3 → 0.77.4 in `VERSION`, `core/version.go` and `MARKETING_VERSION`, and the `completed.md` paragraph ends with it.

### X-2 · major · The edge in D-3 where the Date row's field has several values is not decided
**Answer:** Fixed — with M-2: D-3 sets `listedValues` through `lines(_:role:locale:)`, which covers a multiple field; T-4 has the case.

### X-3 · major · `period`'s signature in D-1 and the tests disagree
**Answer:** Fixed — D-1 writes the full signature (locale default, closure type); STEP-1 calls it with named arguments.

### X-4 · major · `L10n.Promote.unsavedWork` has no stated behaviour or shape for the edge cases
**Answer:** Fixed — superseded by M-3: `unsavedWork` is gone; `PromoteFlow.unsavedNames` returns `[]` when nothing is unsaved (T-9); `unsavedDecisions(count:)` stays.

### X-5 · minor · The comment on `promote.unsaved.decisions` says "chosen by hand", but `decided` also counts fixed rows
**Answer:** Fixed — the comment reads "rows with a decided target".

### X-6 · minor · AC-2.3 has no test; T-3's Event case has no construction
**Answer:** Fixed — T-3 names the inline `CatalogEventSummary`; D-6 and D-7 are fixed copy values checked by manual check 5, said in §8.

### X-7 · nit · Row wording and a small ambiguity
**Answer:** Fixed — the role strings row says the comments change; `PersonTimelineContent.swift` left the STEP-4 file list.

### M-1 · blocker · The "from" and "until" formats would be read by two parsers, against `macos-l10n.mdc`
**Answer:** Fixed — D-1: `line(text:role:)` is extracted from `line(date:role:)` and is the one step from a formatted date to its role words; `period` and the `.asOf` arms use it; `rowAsOf(_:)` goes; `timelineViaSpoken` reads through `StyledFormat`. The Precedent line names `NamePartDecoration.format` and says to call `StyledFormat`, not parse.

### M-2 · blocker · D-3 adds a second way for the Date row to show "from 1849"
**Answer:** Fixed — D-3 sets `shown.listedValues = lines(…)` and leaves `lead`; T-4 asserts the listed text.

### M-3 · blocker · D-8 builds a list inside one label that the leave check already lists
**Answer:** Fixed — first as a kit `labels: [String]`, which round 2 (M-9) replaced: Promote installs two entries. `unsavedWork` and `unsavedDecisionCount` dropped; D-9 keeps `manual &&` (T-8 checks it). The Out row for several labels is removed; the composer's own hand join is an Out row (not touched).

### M-4 · major · Promote's " · no name" stays hard-coded
**Answer:** Fixed — D-6: `factsJoinFormat` exposed; `refLine` draws it through `StyledFormat` with two fonts; `factsJoin` reads it plain through `StyledFormat`. Out row removed.

### M-5 · major · The `.asOf` arms keep a bare one-sided date
**Answer:** Fixed — D-1: those arms call `period`; T-2 has the case; Out row removed.

### M-6 · minor · Places join both ends with the Person life-span string
**Answer:** Fixed — Strings row for `conclusions.life.span` (comment names Places); `lifeSpan` gains `locale:`.

### M-7 · minor · Review history and a self-contradiction
**Answer:** Fixed — K-6 references replaced by audit M4's Fix line; "copy its handling" replaced by "call it".

### M-8 · nit · Test IDs out of order
**Answer:** Fixed.

## Round 2

Maintainability: every round-1 answer holds but M-3's first fix, which raised M-9. Two leftovers noted in passing were fixed: `period` takes no locale (nothing in it formats by locale; `joined` captures its own), and two doc comments (`Shown.listedValues`, `PlacePeriodDisplay`) are corrected in STEP-2 and STEP-3.

### M-9 · blocker · D-8 adds a second way for one page to report several kinds of unsaved work
The Source page already reports several kinds of unsaved work as one `PVUnsavedAsked` per kind (`SourcePageModel.unsavedEntries`, installed by `SourcePageView` with the list form of `pvUnsavedWork`). Changing the kit to `labels: [String]` was a second shape.
**Answer:** Fixed — D-8: `PromoteModel.unsavedEntries` holds a decisions entry and a research labels entry, sharing saving, `saveFailed` and Discard; `PromoteView` installs them with the list form. The kit, `WorkspaceLeaveCheck`, the other constructors and their tests stay as they are. STEP-6 and T-9 rewritten; the existing `PromoteModelTests` read the decisions entry.

Executability (round 2, read the plan before M-9's answer): no blocker; every round-1 answer holds; every Current state row true.

### X-8 · major · `refLine` leaves the separator's font and the no-label case undecided
**Answer:** Fixed — D-6: the separator takes the body caption font through `literal:`; a row without `offersLabel` draws the ref alone, as today.

### X-9 · major · T-4 cases without test names; `lifeSpan`'s `locale:` has no step
**Answer:** Fixed — T-4 names `anEndOnlySpanSaysUntil` and `aMultipleStartListsEachValueFrom` with their fixtures; STEP-2 adds the parameter.

### X-10 · minor · AC-1.4 says lead; the `.span` guard is unwritten
**Answer:** Fixed — AC-1.4 says "value line"; STEP-3 states the guard.

### X-11 · minor · `period`'s unused locale; the as-of arms' closure
**Answer:** Fixed — the locale was dropped with M-9's round; D-1 says the as-of arms pass `rowSpan`.

### X-12 · minor · `hasTypedLabel` undefined
**Answer:** Fixed — Codebase fit gives its expression.

### X-13 · minor · T-9 depends on the list formatter's three-item form
**Answer:** Fixed — superseded by M-9's T-9, which asserts the two-item form only.

### X-14 · nit · DoD and STEP-6 disagree about docs; `around` with two arguments
**Answer:** Fixed — the DoD line names the wording edit. Two arguments: logged; `around`'s one caller passes one.

## Cost
Plan: 4,581 words at round 1, 5,052 after the round-1 answers (10% growth, from three blockers' new mechanisms; trimmed from 5,219); 5,054 at the verdict (10% over round 1, after trimming repeated copy values).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 159k |
| 1 | executability | sonnet | 134k |
| 2 | maintainability | opus | 150k |
| 2 | executability | sonnet | 165k |
