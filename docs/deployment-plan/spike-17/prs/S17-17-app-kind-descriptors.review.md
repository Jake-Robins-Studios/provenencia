# Review — S17-17 App kind descriptors

**Verdict:** Fits with changes — Ready with changes, answered
**Rounds:** 2. **Reviewers:** maintainability (pr-reviewer, opus), executability (pr-reviewer, sonnet)

## To user

- **The search presentation arm (M-6, X-3).** Keep `kindLabel` and `leadThumbnail` exhaustive, with person, event and place in one shared arm that reads the descriptor. S17-10 then adds `.organization` to that arm, which is literally a fourth case in a person/event/place list, though the arm holds no per-kind logic. The other choice ends the switches in `default`, so a new non-primary search kind compiles silently, which bends `add-searchable-kind`. Recommendation: the shared exhaustive arm. **Answered (user, 2026-12-02): the shared exhaustive arm.**

## Writer's own calls

- `EvidencePrimaryKind` stays an enum, and one exhaustive `descriptor` switch is the registry (as `CatalogQueryKey.Kind.descriptor`).
- `openHandle` titles every kind with the handle's name or label, else the card's name. Event and place handles opened from a graph now carry the handle's title until their page loads.
- The membership reply gains the engine's location (a proto field), so `openHandle` takes the page from the engine instead of a Swift kind → section table (M-1).
- Promote's sections follow the palette order and keep any kind the palette omits.
- The map's scope entry drops `GoStore`'s summary mapping from the switches (per-kind content) and changes the slice Check from "a fourth descriptor" to "a given palette order".

## Round 1

### M-1 · blocker · `detailSection` copies the engine's kind-to-section table
`core/workspacelocation` `sectionByKind` and `Conclusion` already own it; `SubjectMembership` is the one handle reply without a location.
**Answer:** Fixed — D-8: `SubjectMembership.location = 7` from `workspacelocation.Conclusion`; `detailSection` removed; STEP-1, T-8.

### M-2 · blocker · `namingPropertyKey` and `nounPropertyKey` restate `vocabkey.TitleProperty` twice, unguarded
**Answer:** Fixed — D-9 keeps one field; the edge noun's event-only paths read `SeededPropertyKey.eventType`; D-10 adds the "card naming keys" parity subtest.

### M-3 · major · New `bridgeTypeKeys()` helper beside `connectrules.BridgeTypeKeys()`
**Answer:** Fixed — D-10 reads `connectrules.BridgeTypeKeys()`.

### M-4 · major · STEP-6 misses `add-localized-string:153`; the new rule line is false at merge
**Answer:** Fixed — STEP-6 rewrites the example and words the rule line to match the code.

### M-5 · minor · Promote sections belong on `PromoteFlow`
**Answer:** Fixed — D-7 `PromoteFlow.sections(kinds:)`; tests in `PromoteFlowTests`.

### M-6 · minor · `default` arms drop exhaustiveness
**Answer:** To user — answered: shared exhaustive arm (D-5).

### M-7 · minor · `inPaletteOrder` belongs on `PropertiesSnapshot`
**Answer:** Fixed — D-6 `PropertiesSnapshot.primaryKindsInPaletteOrder(_:)`.

### M-8 · minor · The composer's "New %@…" splices the raw type key
**Answer:** Fixed — Out row; STEP-6 logs it in `ideas/international-names.md`.

### X-1 · blocker · Sweep hit in `add-localized-string`
**Answer:** Fixed — as M-4.

### X-2 · major · Search presentation signatures
**Answer:** Fixed — D-5 names `primaryKind: EvidencePrimaryKind?` and what each arm reads; T-4 names the fixture.

### X-3 · major · `default` arm contradicts the guidance
**Answer:** To user — as M-6, answered.

### X-4 · major · `openHandle` construction under-specified
**Answer:** Fixed — D-8: the membership's engine location with `title` set; nil location returns nil (T-6).

### X-5 · major · `inPaletteOrder` and `sectionKinds` have no signature
**Answer:** Fixed — D-6 gives both, the cold behavior and `session.queryHandle`.

### X-6 · minor · `PromoteSection` shape
**Answer:** Fixed — D-7 names the inputs and fields.

### X-7 · minor · No test for the changed title path
**Answer:** Fixed — T-6.

### X-8 · minor · Steps leave the build broken
**Answer:** Fixed — Promote sections move into STEP-2 with the copy.

### X-9 · minor · Smaller choices
**Answer:** Fixed — §6 shows the descriptor statics and their file; D-3 gives a kept-function body; D-9 says what the edge noun reads.

## Round 2

### M-9 · blocker · The M-1 fix moved the kind → section table into `FakeStore`, deferred to S18-38, which does not plan it
**Answer:** Fixed — D-8: `seedPromotion` takes `pageSection:` and stores the location; the fake's promote write stores none; tests seed it (T-5, T-6); the Out row and the table text are gone. D-8's "the one the card footer shows" wording is dropped.

### X-10 · major · "card naming keys": Go's `TitleProperty("event")` is `event_name`, not none
**Answer:** Fixed — AC-2.5 and D-10 say event is named in the test and must be nil in Swift, because Go titles event cards through `eventtitle`.

### X-11 · major · The edge noun's `identityNoun` needs `event_type` for events
**Answer:** Fixed — D-9: `identityObservation(on:key:)`; `noun`'s existing event block passes `eventType`.

### X-12 · major · The Neighbors line read as a new rule
**Answer:** Fixed — it now says "as today".

### X-13 · major · Which file holds `EvidencePrimaryKind.descriptor`
**Answer:** Fixed — Codebase fit: `PrimaryKindDescriptor.swift`; `markKey` stays put.

### X-14 · major · T-6 fixture
**Answer:** Fixed — T-6 seeds through `seedPromotion(pageSection:)` and sets the membership summary as `PromoteFlowTests` builds one.

### X-15 · minor · T-8 fixture
**Answer:** Fixed — T-8 names `TestListSubjectMembershipsCarrySummaries` and `subjectTypeIDByKey`.

### X-16 · minor · Path var for the descriptor file
**Answer:** Fixed — `swiftKindDescriptors`, and the `SeededPropertyKey` resolution is named.

Process: the plan grew from 3,583 to 4,361 words in round 1 and was trimmed to 3,940 (+10%).

## Cost

Plan: 3,583 words at round 1, 3,940 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 126k |
| 1 | executability | sonnet | 96k |
| 2 | maintainability | opus | — |
| 2 | executability | sonnet | — |
