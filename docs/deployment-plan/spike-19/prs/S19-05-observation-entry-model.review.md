# Review — S19-05 One Observation entry model

**Plan:** [`S19-05-observation-entry-model.md`](S19-05-observation-entry-model.md)
**Verdict:** Fits with changes — Ready with changes; no open blocker after round 2. The To user item is answered; the plan is Planned.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **The working rule names `beginBridgeDraft` and `swapBridgeEnds` among what leaves the composer.** Round 1 showed they are dialog chrome: they open the composer's dialog and swap its two ends. S19-15's Connect has fixed ends and saves at once, so it would not use them. The plan keeps them, and the composer's `CitationBridgeDraft`, with the composer until S19-16 removes the dialog. Only the bridge rules and the write move (D-6, D-7). Recommendation: reword the rule to "the bridge rules and writes leave; the composer's dialog drafts stay until S19-16". **Answered (user, 2026-12-08): yes.** The working rule is reworded in the map.

## Writer's own calls

- The home is `Features/Catalog/ObservationEntry/` (D-1), beside `Unpromote/`.
- `CitationComposerVocabulary`, `GraphSubjectOption` and `CitationObservationValue` are renamed (`ObservationVocabulary`, `ObservationVocabulary.Subject`, `ObservationValueInput`), so the card reads no composer-named type.
- Rules live on value types; the model holds only the vocabulary read and the writes (D-2, D-3). A save is a pure check, then the write (D-4).
- No L10n key moves in this PR (D-5).
- Unused-first ordering is added now with a default that keeps the composer's order (D-8).
- The dead pending-connection save in `CitationConnections` is deleted (D-10).
- Map: the S19-05 scope entry, the working rule's first sentence and the feature doc line no longer name "duplicate checks" or "creating a property". Neither exists in the composer's code. A Property made from the card's picker is S19-08's question for the user.

## Round 1

### M-1 · blocker · The shared bridge pair carries the composer's dialog chrome
`CitationReadyBridge` holds titles, sentence pieces and hint copy, built from `BridgeComposerWording`.
**Answer:** Fixed. D-6: `ObservationBridgePair` is facts only (`.incomplete`, `.refused`, `.ready(rule:termProperty:)`). `resolvePair` and `CitationReadyBridge` stay in the composer and build on it. `ObservationBridgeWrite` drops `ready`.

### M-2 · blocker · ObservationBridgeDraft moves the dialog draft, not the bridge values
**Answer:** Fixed. D-7: the shared type is `ObservationBridgeValues { endA, endB, termID }`; `CitationBridgeDraft` stays and gains `values`. This bends the working rule's list, so it is To user.

### M-3 · blocker · The load and update conversions stay on the composer's row type
**Answer:** Fixed. Codebase fit adds `ObservationRowValues.init(saved:)` and `updated(id:ref:property:vocabulary:)`. `ObservationRow.loaded`, `asCatalogObservation` and `performCommitRole` use them, and the role literal is deleted. T-4 tests them.

### M-4 · blocker · Two derivations of the term-valued Properties
**Answer:** Fixed. One private `termPropertyIDs(in:)` in the model feeds the derived inputs and `warmTerms()`.

### M-5 · major · ObservationVocabulary still builds the composer's New subject menu
**Answer:** Fixed. The vocabulary keeps the graph's Subjects only, and `CitationComposerModel.subjectOptions` appends the New subject rows (STEP-1; §10 step 3 checks them).

### M-6 · major · ObservationEntryRefusal is typed in name only
**Answer:** Fixed. Cases are `subjectRequired` and `value(ObservationValueInput.Failure)` (AC-1.3).

### M-7 · major · The graph's Connect keeps its own pair rule
**Answer:** Fixed. There is an Out row to S19-15, and Next adds names `completeConnectPair`.

### M-8 · major · The new fixture is the third hand-built vocabulary
**Answer:** Fixed. `ObservationEntryFixtures` takes `BridgeKindDescriptorTests`' builders (D-11, STEP-1). `termVocabulary` and `makeStore` have an Out row to S19-16.

### M-9 · minor · `isDialogValid` keeps a dialog name
**Answer:** Fixed. It is renamed `isComplete(valueType:fields:)`.

### M-10 · minor · The sweep misses stale guidance
**Answer:** Fixed. The DoD sweep covers `docs/**/*.md`. STEP-4 rewrites the `applyWrite` comment, and STEP-5 rewords the `Features/Catalog/` row and fixes `ideas/properties-and-terms.md:26`.

### M-11 · minor · T-8 and T-9 need FakeStore recordings
**Answer:** Declined. `macos/App/Platform/FakeStore.swift` already records all three: `createCitedBridge citationID=` (:2518), `addObservationsToCitation citationID=` (:2744) and `updateObservation id=` (:2801).

### M-12 · minor · Written once
**Answer:** Fixed. Deletes lists only real deletions, and D-9 no longer restates STEP-4's list.

### X-1 · blocker · STEP-2 breaks `CitationComposerDepictionTests` :266
**Answer:** Fixed. The rule takes the Property as an argument (`observation(property:vocabulary:)`), and `asCatalogObservation(property:vocabulary:)` keeps its signature. The test is unchanged.

### X-2 · blocker · Where the bridge wording types live
**Answer:** Fixed by M-1's answer (D-6). The wording stays in the composer, and a stop condition guards D-1.

### X-3 · major · The vocabulary reads the composer's New subject prefix
**Answer:** Fixed by M-5's answer.

### X-4 · major · The version bump is in no step
**Answer:** Fixed. STEP-5 bumps to 0.75.8, or the next patch over `main`.

### X-5 · major · The test fixture's seeds and session are unstated
**Answer:** Fixed. §8 lists the seeds (`valueTypeRules`, `productMatrix`, `term-witness`), and D-11 names the session construction.

### X-6 · minor · `depictionInput`'s default
**Answer:** Fixed. It defaults to `nil` (D-9).

### X-7 · minor · `CitationComposerModel.termsKey` is not in Deletes
**Answer:** Fixed.

### X-8 · minor · Pending-row state left behind
**Answer:** Fixed. There is an Out row to S19-16.

### X-9 · minor · Order and clarity
**Answer:** Fixed. STEP-4 deletes each caller's `applyWrite`, calls `warmTerms()` from `prepare`, and Risks names the role-apply order. STEP-5 gives the full `completed.md` path.

## Round 2

Round-1 answers checked against the code: they hold, apart from M-1 and M-3, which became M-13 and M-14.

### M-13 · blocker · `ObservationBridgePair.refused` carries the composer's copy
S19-15's graph passes its own fallback (`L10n.EvidenceGraph.connectRefusedPairBody`) to `ConnectRefusalCopy`.
**Answer:** Fixed. D-6: `.refused(ObservationBridgeRefusal)` with `.sameSubject` and `.typePair(from:to:)`; `resolvePair` words it as today. AC-1.6 and T-5 assert the cases.

### M-14 · blocker · `performCommitRole`'s add branch still hand-builds the role Observation
**Answer:** Fixed. STEP-4: both branches build role `ObservationRowValues`. The add branch calls `observation(property:vocabulary:)` and `addObservations`. Deletes says "both role literals".

### X-1 · blocker · T-8 to T-10 have no store fixture
**Answer:** Fixed. D-11 and Codebase fit add `observationEntryStore(projectDir:graphID:)`.

### X-2 · blocker · The vocabulary builder cannot build what the tests need
**Answer:** Fixed. The builder takes `connectRules` (default `.productMatrix`) and fills `subjectsByID`, `propertiesByID` and `fields.valueTypeRules`. §8 adds Age (`prop-age`, integer) bound to Person.

### X-3 · major · Is `values` stored or computed?
**Answer:** Fixed. It is computed (D-7).

### X-4 · major · The role add branch, and `citationID` on update
**Answer:** Fixed with M-14. The update sets `citationID` as `performCommit` does, and effects apply on the `rowStateError` path as today.

### X-5 · major · `resolve`'s check order
**Answer:** Fixed. Codebase fit states today's order (empty, same, unknown, match), and T-5 adds a same-id end that is not on the graph.

### X-6 · major · The sweep hits the spike's own docs
**Answer:** Fixed. The sweep names its patterns and skips `docs/deployment-plan/`, whose map and feature doc name the old types as the move's source.

### X-7 · minor · Small choices
**Answer:** Fixed. `warmTerms` is `async`; the model names its three keys; `subjectComboOptions` stays `PVComboBoxOption`; `refusedPair` is `refusedPairBody` (D-5).

### Below blocker, logged
- `DepictionValueDraft` and `CitationLocatorDraft` stay in the composer folder and are reached through `ObservationValueInput.Fields`. The stop condition names them as the known exception until S19-12 moves the depiction draft.
- `ObservationBridge.swift` could sit in `Catalog/Connect/`. Kept in `ObservationEntry/` with the rest of the entry types.
- The Property to `PVComboBoxOption` mapping stays private in `CitationComposerAuthoringBox.propertyOptions`. S19-08's plan decides whether the picker reuses it.

## Cost

Plan: 3,950 words at round 1, 4,380 at the verdict (check-plan-docs info line), 11% growth, within the 4,500 budget.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 196k |
| 1 | executability | sonnet | 147k |
| 2 | maintainability | opus | 189k |
| 2 | executability | sonnet | 145k |
