# Review — S19-D3 The Subject and bridge card

**Verdict:** Fits — Ready
**Rounds:** 2. **Reviewers:** maintainability + executability, combined (opus); round 2 combined with the S19-08 plan (opus)

## To user
- None.

## Writer's own calls
- The row menu takes `PVActionMenu`'s look, presented from the canvas at the pointer, like the Citation menu (S19-07), not an `NSMenu` (CD-22).
- The bridge loses its citation pencil, and the uncited bridge no longer occurs (CD-23).
- The header's Edit icon is not a Tab stop inside a card (CD-25).

## Round 1

### M-1 · blocker · The row's Delete skips DeleteImpact
**Answer:** Fixed — the inventory row is now the Delete Impact recipe; the copy row takes the recipe's own words; CD-22 and `cd-11` draw the confirm and the blocked notice on a bridge's edge row.

### M-2 · blocker · CD-21 is drawn for S19-11, which this brief does not gate
**Answer:** Fixed — § 4.4 now points to S19-D4 and S19-D5; CD-21, `cd-10`, the gate row and the copy row are gone.

### M-3 · major · The New term sheet repeats the composer's dialog with different words
**Answer:** Fixed — the inventory says the composer's dialog keeps its words until S19-16 removes it, and this sheet's words are the app's from then. The S19-08 plan shares the rules (`ObservationNewTermDraft`).

### M-4 · minor · Polarity copy is new wording
**Answer:** Fixed — the copy now uses `negativeDescription` ("The record says this is not so"), `negatedPrefix` ("Not", in micro-caps) and the spoken "Negated".

### M-5 · minor · Two "Ship" rows need extending
**Answer:** Fixed — the term field is Extend, with a pinned last option; the header is Rethink.

### X-1 · major · § 4.9 names no PR
**Answer:** Fixed — the VoiceOver table has CD-A1 (S19-08) and CD-A2 (S19-09); grouping is left to S19-19; the gate table lists them.

### X-2 · major · The row menu's home is a SwiftUI modifier
**Answer:** Fixed — CD-22 and the inventory name `PVActionMenu`'s look, presented from the canvas.

### X-3 · major · CD-7 misses the no-Artifact state
**Answer:** Fixed — CD-7 has both cases; a copy row and `cd-6` add the no-Artifact state.

### X-4 · major · The saved row's pencil is not settled
**Answer:** Fixed — CD-4: S19-08's row keeps the pencil at its trailing edge; CD-20 (S19-10) removes it.

### X-5 · minor · The bridge's citation pencil and the uncited bridge
**Answer:** Fixed — CD-23: the citation pencil goes, and the uncited bridge no longer occurs.

### X-6 · minor · The error copy disagrees with itself
**Answer:** Fixed — CD-11 and CD-A1 quote § 2.1; the failed-save sample is a real error sentence.

### X-7 · minor · The term list's states
**Answer:** Fixed — New term… shows with or without matches, prefilled with the query, so the term list needs no empty line.

### X-8 · minor · Where the open row sits beside Add property
**Answer:** Fixed — CD-9: while a card is live, its open row replaces the Add property row.

### X-9 · minor · CD-25's Tab stops differ from feature § 7
**Answer:** Fixed — CD-25 follows § 7; the header's Edit is not a stop.

### X-10 · nit · Feature § 3b is stale
**Answer:** Fixed — `evidence-entry-on-cards.md` § 3b updated (the sheets' rows, the menu, the empty and uncited states).

## Round 2

### R2-9 · minor · CD-A1's value step names only the text field
**Answer:** Fixed — CD-A1 gives the spoken text for each kind of value step.

## Cost

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability + executability | opus | 173k |
| 2 | combined with the S19-08 plan | opus | (in the plan's log) |
