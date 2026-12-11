# Review — S19-10 Edit a saved row on the card

**Verdict:** (round 2 pending)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None. The four product calls were asked before the review (2026-12-11): which Citation is selected while editing, Add property while editing, the row after a save, and sheet rows.

## Writer's own calls
- D-1: double-click is a canvas-kit trigger on the action target (`.click` / `.doubleClick`), not a recognizer in the Evidence layer. Only a count of exactly 2 runs it.
- D-6: Escape on an edit closes the row (no property step to go back to).
- D-7: Return with nothing changed closes the row with no write.
- D-8: an edit ends another open row with no question, the same as Add property on another card does.
- D-9: the open row takes the saved row's slot, so the bracket keeps its indexes; Add property is nil while editing.
- D-11: a Citation on another Artifact is read with `getCitation` and is selected only if the edit is still open; a failed read leaves the selection as it was.

## Round 1

Findings are condensed; each answer names the section that changed.

### X-1 · blocker · Current state Docs row is false; brief and map text stale
The feature's open question had already been removed. Brief CD-20 says "Clicking", its inventory says "click target for the composer's edit until S19-10", and the map's S19-10 Context links `#open-questions`.
**Answer:** Fixed. The Current state Docs row now names CD-20 and the inventory line. STEP-8 edits both to double-click. The map Context now links feature §3 "The row's key flow".

### X-2 · blocker · Optional `add` not decided
**Answer:** Fixed. D-9: `add` is `EvidenceCardPlaced<EvidenceCardAddSlot>?`, nil while a row is edited, and `stack` puts the footer one hairline under the last slot. STEP-4 tells existing tests to unwrap it.

### X-3 · major · Slot stacking underspecified
This covers the shared `stacked`, `regions(of:)`, the bridge and `paintRows`.
**Answer:** Fixed.
- D-9 stores `slots`, and `rows` is computed as the saved rows.
- `stacked` is generic over `EvidenceCardStackable`.
- The bridge is unchanged and wraps its rows as `.saved` for `paintRows`.
- `restacked(rows:add:)` keeps its signature.

### X-4 · blocker · Test fixture undefined
**Answer:** Fixed. STEP-5 specifies:
- `EvidenceCardEntryHarness` gains `observations:`, held in both the snapshot and the store.
- It adds Mary Hale (`maryID`) and the Citations `cit-1` (selected) and `cit-2`.
- STEP-6 adds a second Artifact for T-11.

### X-5 · major · The draft-type change ripples into tests
**Answer:** Fixed. D-4: the controller keeps its computed reads over `draft.value?.values`, and existing tests read `.values`. STEP-5 lists the files.

### X-6 · major · `selectRowCitation` parameters; the edit's submit guards
**Answer:** Fixed.
- D-11 names the method `selectRowCitation(subjectID:observationID:)`.
- D-7: an edit never reads `selectedCitationID` and opens no fresh row.

### X-7 · minor · `open` on the same Subject while an edit is open
**Answer:** Fixed. D-8: a different target on the same card ends the open row and opens the new one. T-5 covers it.

### X-8 · minor · Click count 3; same-card AC; Page data
**Answer:** Fixed.
- D-1: only a count of exactly 2 runs the action, and T-1 adds count 3.
- The Data line and AC-2.2 now give each Citation's Artifact.

### X-9 · minor · The 68 pt row fixture; T-12's hosted technique
**Answer:** Fixed. T-2 names a two-line text value. T-12 follows `EvidenceCardLiveRowHostedTests`' existing hosted setup.

### M-1 · blocker · `updatedObservations` breaks the FakeScript rule
`.cursor/rules/swift-tests.mdc` moves an existing method to `script.enter` when a PR touches it.
**Answer:** Fixed. Codebase fit wires `CoreMethod.updateObservation`. Deletes removes `updateObservationError` and the `recordedCalls` line, and migrates the 4 test hits. T-6 uses `script.calls` and `script.fail`.

### M-2 · blocker · `differsAsEdit` as a field list
**Answer:** Fixed. D-5: `trimmedValue() != saved.trimmedValue()`, with whole-value equality as the composer has it.

### M-3 · major · Two openers
**Answer:** Fixed. D-8: one `open(_ target: EvidenceCardRowTarget) -> Bool`. The draft stores the target. A private `enterValueStep(propertyID:)` holds the term warm-up.

### M-4 · major · Two select methods on the Citations model
**Answer:** Fixed. D-11: one `selectCitation(_:onArtifact: String? = nil)`.

### M-5 · major · The "inline on a row" rule written twice
**Answer:** Fixed. D-3 adds `ObservationValueEditor.isOnRow`, used by `rowPropertyOptions` and by the edit (STEP-3).

### M-6 · minor · The open row has two homes (slot and add)
**Answer:** Declined. S19-08's Next adds names `EvidenceCardRowSlot` for the edit. A new row has no saved row to replace, and S19-15's bridge open row uses the add slot. One `openRow` accessor reads either.

### M-7 · minor · `restacked` is test-only; do not widen it
**Answer:** Fixed. D-9 keeps its signature.

## Cost
Plan: 4,657 words at round 1, 5,030 after the round-1 answers (+8%).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 211,200 |
| 1 | executability | sonnet | 192,236 |
