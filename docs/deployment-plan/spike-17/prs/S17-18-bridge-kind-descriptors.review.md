# Review — S17-18 Bridge kind descriptors

**Verdict:** Fits with changes — Ready with changes (round 2); every finding answered, no blocker open.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **M-10 (the graph's refusal toast is a separate copy path).** Answered (user, 2026-12-02): the graph toast reads the shared refusal table. It is a visible change on the graph, so S17-04 (which has the graph brief) does it; S17-18 builds the table.

## Writer's own calls

- The rule's facts live on `CatalogConnectRule`, and the placed bridge holds its rule (D-1).
- A bridge with no rule shows no extra rows and no conflict mark (AC-1.5).
- The unknown-bridge sentence is "{A}, {B}" (`bridgeEndsReading`) instead of participation's wording (D-4). No plugin bridge exists today.
- The composer row's unread accessibility code and its strings are deleted (D-8).

## Round 1

### M-1 · blocker · `BridgeEnds` was a second orientation rule
**Answer:** Fixed — D-5 builds ends from `ConnectEndpointBinding.bind`.

### M-2 · blocker · `BridgeConnectionKeys` restated rule facts
**Answer:** Fixed — D-1 puts them on `CatalogConnectRule`, and the placed bridge holds its rule; the four copies and `connectRule(bridgeTypeKey:)` read them.

### M-3 · blocker · `termLabel` fed dead code
**Answer:** Fixed — D-8 deletes the unread row accessibility code and strings; there is no term label field.

### M-4 · major · `namesTerm` restated the rule
**Answer:** Fixed — D-3.

### M-5 · major · Two fallbacks for an unknown bridge
**Answer:** Fixed — D-2 `of(bridgeTypeKey:)` and D-4; `kind(bridgeTypeKey:)` is deleted.

### M-6 · minor · Descriptor home and copy grouping
**Answer:** Fixed — `Features/Catalog/Connect/`, `L10n.BridgeKindCopy`.

### M-7 · minor · Refusal rows keyed by strings
**Answer:** Fixed — `Set<EvidencePrimaryKind>`, the lookup through `CatalogConnectRule.match` (D-7).

### M-8 · minor · The map entry would stay wrong
**Answer:** Fixed — STEP-5 rewrites it.

### M-9 · minor · Written twice
**Answer:** Fixed — deletions only in Deletes; the DoD sweep points at it.

### M-10 · minor · The graph toast's own copy
**Answer:** To user → the graph reads the table, in S17-04.

### X-1 · blocker · STEP-1 needed a STEP-3 type
**Answer:** Fixed — STEP-2 creates `BridgeComposerWording.swift` with `.generic`.

### X-2 · blocker · Card-row signatures not given
**Answer:** Fixed — Deletes: `extraObservations(in:sentenceKeys:)`, `sentencePropertyKeys(rules:)` gone; STEP-1 says what `graphHasConflict` reads.

### X-3 · major · `BridgeEnds` edge cases
**Answer:** Fixed — D-5 (`bind` nil → pick order; saved rows from the connection's from and to), D-6 (missing subject → no pieces).

### X-4 · major · Private helpers
**Answer:** Fixed — D-6.

### X-5 · major · `endTitles` direction
**Answer:** Fixed — D-6.

### X-6 · major · Values for location and generic
**Answer:** Fixed — the `BridgeKindCopy` list in §6.

### X-7 · major · Generic pick order
**Answer:** Fixed — D-4, D-5.

### X-8 · major · Refusal table shape
**Answer:** Fixed — D-7.

### X-9 · major · File count, no default, Equatable, AC-2.5
**Answer:** Fixed — §4 names the five files (16 sites); STEP-1 says what each passes; AC-2.5 is `rg 'productMatrix'`. `CatalogConnectRule` is already `Equatable` and `Sendable`.

### X-10 · major · Edge summary change
**Answer:** Fixed — STEP-1.

### X-11 · major · Cold rules flood extras
**Answer:** Fixed — no rule → no extras and no conflict (AC-1.5, T-3).

### X-12 · minor · Unnamed tests, sweep qualification
**Answer:** Fixed — `rowsAreUnique` in STEP-2; Deletes qualifies `ConnectionSentenceRegistry.termProperty(for:)` and keeps `CitationComposerAuthoring.termProperty(for:vocabulary:)`.

### X-13 · minor · Concurrency
**Answer:** Fixed — D-9 and a stop condition.

### X-14 · minor · STEP-5 wording
**Answer:** Fixed — whole replacement text; the D-1 Why no longer cites `macos-client.mdc`.

## Round 2

### X-R2-1 · blocker · Sentence entry points could not reach `.generic`
**Answer:** Fixed — D-3: `sentence`, `phrase`, `reasonRole` and `lookup` take `kind: EvidenceBridgeKind?`; nil reads `.generic` and skips per-term rows; `pendingSentence` passes `EvidenceBridgeKind(rawValue:)`.

### M-11 · blocker · `.generic` had no route through the registry
**Answer:** Fixed — the same D-3 change; STEP-2 names `pendingSentence`.

### X-R2-2 · major · Generic reading and `pendingSentence` with no binding
**Answer:** Fixed — D-4: the generic `readingSentence` returns nil; D-3: `pendingSentence` keeps the phrase when `bind` is nil.

### X-R2-3 · minor · Generic edit title justified by a false claim
**Answer:** Fixed — §6 says it is never shown.

### X-R2-4 · major · Refusal mapping
**Answer:** Fixed — D-7 gives the signature, kind mapping, label order and the folded no-rule branch.

### X-R2-5 · major · Saved rows with no rule
**Answer:** Fixed — D-5: `BridgeEnds` takes an optional rule; saved rows name their lookups.

### X-R2-6 · minor · FakeStore line
**Answer:** Fixed — STEP-1.

### X-R2-7 · minor · Round count in the header
**Answer:** Fixed.

### Below blocker (taken)
- One `extraObservations(of:)` holds the no-rule guard (STEP-1).
- AC-2.4's search also catches `typeA ==`.
- STEP-5 rewrites the map line that named `refusedCopy`.

### Below blocker (logged, not taken)
- `BridgeKindDescriptor` in `Catalog/Connect` names `CitationComposerAuthoringBox.Piece`. Moving `Piece` out of the view is a refactor this PR does not need; the stop condition on naming it stays.
- `CitationComposerAuthoring.termProperty(for:vocabulary:)` and `groupSaved` each resolve the term Property from `rule.termPropertyKey` through the vocabulary: two one-line callers of one fact, not two copies of it.

## Cost

Plan: 3,082 words at round 1, about 3,450 at the verdict (under 10% growth after trimming).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 164k |
| 1 | executability | sonnet | 144k |
| 2 | maintainability | opus | 170k |
| 2 | executability | sonnet | 138k |
