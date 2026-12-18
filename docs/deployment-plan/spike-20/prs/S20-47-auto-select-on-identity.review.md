# Review — S20-47 Promote auto-selects only on what identifies a record

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- X-9 (round 2): once a nameless person's birth is no longer auto-selected, nothing suggests a record for the person, since people are looked up by name. Asked 2026-12-18. The user: "I think it's pretty reasonable for nameless people never to have an auto-selected suggestion, so that's fine. But the suggestion list should still have some matches in it, so you should do whatever you need to do to have that." Answered by D-9. The user also asked that a record's research label show in the suggestion list: it already does (`ConclusionSummaryDisplay.titleSource`, `.label`; `PromoteFlowTests` `matchMenusUseConclusionTitles`), so the plan adds only a manual check line. Searching by research label was considered and dropped by the user ("if we had the name, we would put it in there").

## Writer's own calls
- D-4 extends Batch 26 rule 3 to the conflict warning on a decided row ("A stronger match is …"): it names only a rival that could be auto-selected. Raised by M-4; written into the map's rule 3 as open to the user's veto.
- D-9: the suggestion runs once per Subject, from its first popped unmet pair above the bar, and reaches only unplaced, unfixed neighbors. Rejected: seeding a nameless person from its neighbors' shortlist candidates in `promotealign`, a second nominating rule beside `place`.
- AC-2.6: a census residence whose only participant is its household is still auto-selected when the household is placed on its name alone (Batch 3's rule, audit M1). Raised by M-12; it follows from the user's "people or organizations" answer and the parked M1, so it is listed in Edges, not asked.

## Round 1

### M-1 · blocker · `Requires` is a per-kind table with no guard against the primary kinds
**Answer:** Fixed — D-2: every primary kind has a key in both maps (place and organization empty); T-1b adds `TestRequiresKindsAreBuilt` against `vocabkeytest.Built(LayerMatch)`.

### M-2 · major · Mirror `Shortlist{Words, Dated}` instead of a map of structs
**Answer:** Fixed — D-1 and Codebase fit: `Requires{Properties, Links}`, two maps of slices; STEP-1 adds two inventory rows.

### M-3 · major · The proto comment for `duplicate_of_subject_id` still describes the removed check
**Answer:** Fixed — §6 FFI gives the new comment; STEP-3 regenerates; the Sweep greps "score alike" and "would be new records".

### M-4 · major · `SettleMargin`'s rival rule has two readers; the PR changes only one
**Answer:** Fixed — D-4 adds `rival(sk, except, free)` read by `settle` and the conflict flag; AC-3.4 and T-6; the Out row is gone. Writer's call above.

### M-5 · major · `add-match-rule` gets no recipe for the new pattern
**Answer:** Fixed — STEP-5 adds "Add a placement requirement" and the description words.

### M-6 · minor · Work out `met` in `ScoreCandidate`
**Answer:** Declined — `ScoreCandidate` is exported and called from the external test package with a float edge (`align_test.go` around `:756`); taking the unexported `keyedSegment` would need an exported segment type for one caller. `score` stays the one place that sets both.

### M-7 · minor · D-8 copies the lead check in `TestShortlistSection`
**Answer:** Fixed — D-8 lifts it into `checkLead`; T-1b's negative copy is dropped.

### M-8 · minor · T-3 builds organization-participation keys inline
**Answer:** Fixed — `segmentcomparetest.OrgPartKeys` with its `TestKeysMatchSeededBridges` row (Codebase fit, STEP-2).

### M-9 · minor · `DuplicateNote` becomes a one-case enum
**Answer:** Fixed — D-7: a struct; `duplicateTitle(_:)` deleted.

### M-10 · minor · Next adds points to the wrong idea
**Answer:** Fixed — sentence removed.

### M-11 · minor · `UnplacedAlike`'s source text says "could be placed"
**Answer:** Fixed in round 1 by rewording; superseded by M-13, which leaves the text as it was and makes it true.

### M-12 · minor · A household now decides whether its residence is auto-selected
**Answer:** Fixed — AC-2.6 and the Edges Neighbors line. Writer's call above.

### X-1 · major · D-5 and Reach muddled on the band and `Start`
**Answer:** Fixed — D-5 keeps the `>= Bands.Weak` test and adds `&& best.met`; the `Row.Start` doc edit is dropped; Reach says "weak band".

### X-2 · major · D-4 does not say what settle does with an unplaceable rival
**Answer:** Fixed — `rival` skips unplaceable candidates; the first remaining free one decides.

### X-3 · major · T-3 needs organization fixture pieces
**Answer:** Fixed — T-3 names the values, `OrgPartKeys`, `subjectcomparetest.Metas()` and `alignWith`.

### X-4 · minor · T-1b does not name the checker
**Answer:** Fixed — `checkLead` (D-8).

### X-5 · minor · How the key leaves `linkSegment`
**Answer:** Fixed — D-3: the layer link's `link.key`, in `segments`' loop.

### X-6 · minor · Version value and "links resolve"
**Answer:** Fixed — STEP-6 names 0.98.2 at the base and the check command. The PR number is filled at landing, as every plan does.

### X-7 · minor · STEP-5 link wording
**Answer:** Fixed — the word "requirement" carries the link.

### X-8 · minor · T-5 fixture flags
**Answer:** Fixed — rows c and d keep `possibleDuplicate = true`.

## Round 2

Round-1 answers checked by both reviewers; M-1 to M-12 (M-11 aside) and X-1 to X-8 hold. Round 2's executability IDs are renumbered X-9 on to keep them apart from round 1's.

### M-13 · blocker · An unplaced participant counts as lined up on `UnplacedAlike` alone
An unplaced neighbor scores as lined up when its own evidence reaches `segment.UnplacedAlike` (2); only today's weights keep a nameless person under it. A later person weight would line up a nameless person's events: a second meaning of "could be placed".
**Answer:** Fixed — D-1 and §6 Go core: an unplaced segment counts only when its neighbor meets its own kind's `Properties`; `keyedSegment` carries the neighbor's kind and `unplaced`; T-2 adds a row with `UnplacedAlike` lowered to 0.5; `UnplacedAlike`'s text is left alone; map rule 2 says "and meets its own kind's rule".

### X-9 · blocker · A nameless person gets no suggestion in the real app
Only `place` nominates; a nameless person has no shortlist keys, so with its birth unplaced it has no candidates (the in-memory tests offered every handle).
**Answer:** To user, answered (above) — D-9 adds `suggest`. Measured on a prototype with loader-like candidates (none for the person): before D-9, `s-p` had no alternative; with it, `h-p` at 3.350, unplaced. The prototype passed `graphalign` but for the four look-alike tests already in Deletes and `TestPossibleDuplicates`, and `promotealign`, `promote` and `api/ffi/handlers -run 'Promote|Align'`. T-2 sets `canon.Candidates` by hand as the loader would. A `promotealign` test was not added: T-2 reproduces the loader's input at `Align`, the one boundary that matters.

### X-10 · blocker · `TestConflictWithFixedUsesAgreedReachedHandle` does not exist
**Answer:** Fixed — AC-3.4, T-6 and §8 name `TestDecidedRowTheNeighborsContradict` (`align_test.go:1212`).

### X-11 · major · Checks that cannot run here; AC-2.4's names share "Club"
**Answer:** Fixed — §6 FFI: regenerate on the macOS machine STEP-4 needs, never hand-edit generated files. AC-2.4 uses "Medicine Hat Lodge" and states `o` has no target. The §2 scores are covered by the stop condition.

### X-12 · minor · Line and section slips
**Answer:** Fixed — `PromoteView.swift:271`; `promote-graph-alignment.md` §5.

### X-13 · minor · Choices left open
**Answer:** Fixed — STEP-1 lists `rules_test.go` (package `graphalign_test`) and `alignment_test.go`, and the `connectrules` import; D-1: either list suffices, with a T-1 row; `tiedLookAlikeEvents` is renamed `tiedEvents` with its doc given; STEP-2's check names the look-alike tests §4 lists. D-5's `AssessNone` for an unmet unplaced row: `Assessment`'s doc is rewritten (§6 Go core); the handler sends it on a reserved field (`engine.proto:2444`), and Swift reads `Row.Start`'s result only. STEP-2's size is left: one behavior, checked by T-2.

### Taken beside the round-2 bar
- `Row.Assessment`'s doc (§6 Go core), `vocabkeytest.LayerMatch` and `add-seeded-vocabulary`'s table (STEP-5), and `bestNonAssigned`'s dead `except` (Codebase fit) were raised below the bar and fixed.

**Not run here:** the Swift steps and the proto regeneration need macOS; the implementer runs them.

## Cost
Plan: 4,543 words at round 1, 5,113 after round 1's answers, 4,996 at the verdict (+10%: D-9, AC-2.6, AC-3.4 and T-6 are new content; STEP-5 and Current state were trimmed to make room).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 201k |
| 1 | executability | sonnet | 145k |
| 2 | maintainability | opus | 147k |
| 2 | executability | sonnet | 173k |
