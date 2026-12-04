# Review — S17-15 Working label on Promote

**Verdict:** Fits with changes — every finding answered; no open blocker. Refreshed 2026-12-04 for S17-19 and the agreed board
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet). The brief S17-D10 was reviewed with the plan.

## To user

- S17-15 now depends on S17-19 (map row, parallel note and dependency line changed). The map already runs S17-19 first in slice 6; this makes it binding, so the flag reads S17-19's event title inputs instead of today's.

## Writer's own calls

- D-2: a Subject titles its handle by a positive value of its kind's title Property, or for an Event by a graph title that is not the ref once the card label is left out. The card label never counts.
- D-4: a Promote label never replaces a research label a handle already has; that row's label is dropped without an error.
- D-7: typing a label is unsaved work but does not decide the row; the leave copy stays "N Promote decisions".
- The field starts empty and has no dismiss (working-labels.md § Shape 2, § Decided 3).

## Round 1

### M-1 · blocker · `namingSubjects` is a second "does a title value name" rule
**Answer:** Fixed, in part — D-1 adds `conclusiontitle.Names`, called by `keptName`, `keptTexts` and the Subject side, so the prompt and the summary read one predicate. Declined for reading `evidencelayer` values: their text is `NormalizeForm`ed for matching (`core/valuecompare/valuecompare.go` `Value.Text`: "present when NormalizeForm leaves a word"), so a toponym of punctuation would title the record yet read as missing. Rejected column of D-2 says so. The Swift `EvidenceGraphSnapshot.namingValue` copy is the graph card's own rule (card label included), not the record's; not logged.

### M-2 · blocker · The unsaved count and the dirty flag can disagree
**Answer:** Fixed — D-7: `hasUnsavedDecisions` is `manual && unsavedCount > 0`; T-6 extends `hasUnsavedDecisionsOnlyAfterAChange`.

### M-3 · major · Done-only `label` on the proposal's Swift type
**Answer:** Fixed — D-5: `CatalogPromoteBatchRow { fixed; label }`, the slot for the provisional-claims `status`.

### M-4 · major · The label write split across `fileSubject` and `applyRow`
**Answer:** Fixed — D-4: `fileSubject` owns mint and join, using the entity `joinTarget` read.

### M-5 · major · D-1's event branch is written against today's `eventtitle`
**Answer:** Fixed — Depends on S17-19 (map changed, To user); D-2 reads `grapheventtitles` as S17-19 lands it; Open questions and Stop conditions say to recheck on landing.

### M-6 · minor · One concept, two names
**Answer:** Fixed — "titled by ref" throughout: `promotealign.TitledByRef`, `TitledByRefRows`, `PromoteFlow.TitledByRef`; the view's predicate is `offersLabel`.

### M-7 · minor · Written once
**Answer:** Fixed — Go core and Codebase fit point at the Decisions.

### M-8 · nit · Placeholder copy
**Answer:** Declined — copy is the board's (D-8); the brief proposes "Research label".

### X-1 · blocker · STEP-8 says both "What's missing" lines are done
**Answer:** Fixed — STEP-8 says the bridge mint stays label-less, since bridges are not rows.

### X-2 · major · Does typing a label decide the row?
**Answer:** Fixed — D-7: no.

### X-3 · major · A typed label must survive the undecided path of `makeRow`
**Answer:** Fixed — D-6, T-6 covers decided and undecided rows.

### X-4 · major · Anchor rows and unset rows
**Answer:** Fixed — D-3 skips anchors (graph `Members`); D-6 never shows the field on anchors, unset or Skip; T-2 and T-6 cover them.

### X-5 · major · `FromStored` takes different map types
**Answer:** Fixed — `grapheventtitles.FromVocabulary` *(new)*; `ListEvidenceGraphEventTitles` calls it (Deletes).

### X-6 · major · "A name or non-blank text" is ambiguous
**Answer:** Fixed — D-2 names `len(Name) > 0` and `Scalar.Text` through `Names`, provenencia property and type; T-1 builds the negative case with `r.Cite`.

### X-7 · major · A join onto the handle the Subject already belongs to
**Answer:** Fixed — D-4: such a row writes nothing, label included.

### X-8 · minor · Handle read twice
**Answer:** Fixed with M-4.

### X-9 · minor · T-3's fixture
**Answer:** Fixed — T-3 names the fixture: a bare person fixed onto a promoted bare person's handle has no band.

### X-10 · major · Checks not runnable here
**Answer:** Declined — the implementer runs locally with protoc and Xcode (README); FFI names the tools.

### X-11 · minor · Identifier on `PVInput`
**Answer:** Fixed — `.accessibilityIdentifier` on the `PVInput`.

### X-12 · minor · `PromoteAlignmentRow` has no `widthClass`
**Answer:** Fixed — §6 macOS adds the environment value.

### X-13 · minor · PL-6 untested
**Answer:** Fixed — §6 macOS: a failed Done keeps rows, so the text stays; no new code.

### X-14 · minor · Scale text
**Answer:** Fixed — Scale says both reads are graph-cache hits after `Propose`.

### X-15 · minor · Batch order
**Answer:** Fixed — Edges names page row order; T-4 has the two-rows case.

### X-16 · nit · Brief `pl-1a` state
**Answer:** Fixed — the frame says the field is in its typed state.

## Round 2

### X2-1 · blocker · `fileSubject` and `applyRow` cannot reach `SetLabel`
**Answer:** Fixed — Codebase fit names `applyRow(tx *database.Tx, userID, graphID, row)` and `fileSubject(tx *database.Tx, userID, subject, entityID, label)`; §5 `promote` says `SaveBatch` passes them through and `Save` passes `""`. A `*sql.Tx` variant is in Rejected.

### X2-2 · blocker · `proposalProto` has no graph id
**Answer:** Fixed — FFI names `proposalProto(c, graphID, prop)`, the two direct test calls, and no flags for Subjects outside the graph.

### X2-3 · major · No stated call for an event title without the card label
**Answer:** Fixed — D-2 and Open questions say the refresh on S17-19's landing names that call; it is S17-19's API to settle.

### X2-4 · minor · Swift Done-row signature implied
**Answer:** Declined — D-5 and the Wire row name `[CatalogPromoteBatchRow]`; the reviewer found it enough.

### M2-1 · blocker · `Names` leaves three copies of the same check
**Answer:** Fixed — D-1: `keptText`, `observations.FirstText` and `FromStored`'s `usable` call `Names` too; each passes its own name test (summary `Name`, graph `NameID`). Deletes and STEP-1 list them.

### M2-2 · blocker · `titlingSubjects` is a second scan beside `FromStored`
**Answer:** Fixed — `grapheventtitles.NamedSubjects` *(new)* shares `FromStored`'s scan, gaining `organization_name`; `titlingSubjects` is gone; T-1 moves to `grapheventtitles_test.go`.

### M2-3 · blocker · `fileSubject` cannot call `SetLabel`
**Answer:** Fixed with X2-1.

## Refresh — 2026-12-04

S17-19 landed (#1153) and the S17-D10 board was agreed. Writer's changes, no new review round (no Decision reopened beyond what the two blockers named):
- D-2's event part names its call: `NamedSubjects` runs `assemble` with the card label blanked; the graph path never fills `ResearchLabel` (closes X2-3).
- Proto fields move to 27 and 28: S17-19 took 26 (`via_bridge_subject_id`).
- The board moved the field into the row's free slot, added a "Research label" column header, a help icon, "· no …" after the ref and per-kind example placeholders. The brief's PL-1, PL-2 and inventory, and the plan's §6 macOS, Strings, ACs and Stop conditions follow it.
- Out: the row's name in italic when it is a card label (drawn on `pl-1a`, not a requirement).
