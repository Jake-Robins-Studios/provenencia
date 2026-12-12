# Review — S19-15 Connect onto the selected Citation

**Verdict:** (round 2 running)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- None. The plan stays `Blocked — on board S19-D7` until the board is drawn and agreed; that is the brief's gate, not a review question.

## Writer's own calls

- D-2: a rule whose term Property is not loaded resolves `.incomplete` (nothing happens) rather than saving a connection without its term.
- D-7: no Citation → danger toast, first pick kept; Connect does not navigate to New Citation as Add property does.
- D-9: the user's "edit button on the card's title menu" is read as Edit on the connection sentence's right-click menu (the sentence is the connection card's title); Edit shows only when the type has a term.
- D-10: a connection write keeps the full reload; no Subject patch.
- D-13: one `PVKindColors.bridge` token for the bridge card and its open row.
- D-16: the sheet asks "Discard changes?" only when New term text is typed.
- The Citation line reads the ref alone when the Citation has no label (the brief's rule), not the first transcription line.
- Editing a connection shows no toast.
- An uncited connection card's stored label can no longer be edited (its sheet goes); Out, not planned.

## Round 1

### Maintainability (opus): Fits with changes

**M-1 · blocker · The combo box's pinned row would get a second meaning.** D-6 committed the pinned row "like a row"; the canvas kit's (`GraphCanvasPickerState.pick`) is an action that keeps the typed text, never `selection`, skipped by Tab.
**Answer:** Fixed — D-6 now takes the kit's rules; Codebase fit adds `onPinned: (String) -> Void` and `PVComboBoxMatch.filter(_:query:pinned:)`, which `GraphCanvasPickerView.refilter` also calls (STEP-2); T-13 asserts `selection` untouched and Tab skipping; brief CN-4 and its inventory row say the box keeps its placeholder or last term; STEP-10 updates both READMEs.

**M-2 · blocker · `EvidenceConnectDraft` re-builds the new-term draft and the bridge values.**
**Answer:** Fixed — the draft holds `values: ObservationBridgeValues` and `newTerm: ObservationNewTermDraft?`; Confirm uses `beginConfirm()`/`fail()`; `ObservationNewTermField` is extracted from `EvidenceGraphNewTermForm` (STEP-3) and named in the brief's inventory.

**M-3 · blocker · A second "can this graph cite now" check beside `addPropertyAvailability`.**
**Answer:** Fixed — D-7 reads `citeAvailability` (renamed with `EvidenceCiteAvailability`); the write's nil-Citation guard is the one `submitAdd` already has. No new case was needed.

**M-4 · blocker · `cardObservations(id:)` copies `savedRow`'s scope rule.**
**Answer:** Fixed — `savedRow` reads `cardObservations`; both `savedObservation` forwarders are in Deletes; `EvidenceCardPictureSheet` reads `snapshot.savedRow` (STEP-9).

**M-5 · blocker · `EvidenceGraphSheet`'s parallel lists get a third draft case.**
**Answer:** Fixed — D-17: `EvidenceGraphSheetDraft` protocol; `width` and `identifierPrefix` become exhaustive switches (STEP-3).

**M-6 · major · The bridge's colors belong to the kind-color tokens.**
**Answer:** Fixed — D-13: `PVKindColors.bridge`; the controller exposes `onBridge` and owns no colors.

**M-7 · major · Dead `kind`/`label` parameters and `fields`.**
**Answer:** Fixed — `completeConnectPair(originID:targetID:)`; the three-argument `handleConnectPick`, `fields` and its guard are in Deletes; D-14 reworded.

**M-8 · minor · Wording a refused pair twice.**
**Answer:** Fixed — `ConnectRefusalCopy.copy(for:fallbackMessage:)`, called by the graph and the composer (STEP-1); same Subject covered under Edges.

**M-9 · minor · Two new keys repeat existing text.**
**Answer:** Fixed for `rowNewTerm` and `rowMenuEdit` (reused). Declined for the New term field: `newTermField` reads "Term", which beside a field labeled Role reads as a second term; `connectNewTermField` stays ("New term"), reason in Strings.

**M-10 · minor · Where `writeBridgeTerm` lives.**
**Answer:** Fixed — D-11: `ObservationBridgeTermRow.make` builds the row (pure, `Result`); callers write with `updateObservation` / `addObservations`.

**M-11 · minor · Facts stated twice.**
**Answer:** Fixed — D-6, D-11, D-13, D-14, D-15 now state the choice and point at Codebase fit or Deletes.

### Executability (sonnet): Not ready

**X-1 · blocker · Header mixed; board undrawn.**
**Answer:** Fixed — **Review:** links this log; status stays `Blocked — on board S19-D7`; **Planned:** is the planning base the template asks for.

**X-2 · blocker · Citation line source undecided; edit mode's Citation may be on another Artifact.**
**Answer:** Fixed — Design "Citation line": `rowCitation(id:)` (as `openMove`) for both modes, worded ref · description or the ref alone; the draft holds `citationLine`, fixed at open.

**X-3 · blocker · The no-term path: double write, failure, selection timing, toast ref, kind, missing term Property.**
**Answer:** Fixed — Design "No-term write" (isSaving, failure toast with the pick kept, `selectSubject(id:)` before the reload, toast with `bridge.ref`); `bridgeKind` from `EvidenceBridgeKind(rawValue: rule.bridgeTypeKey)`; D-2's `resolve` change (T-10); Reach row for a second click.

**X-4 · major · Pinned row glue.**
**Answer:** Fixed — `onPinned` passes the typed query (no remote mode needed); `chooseConnectTerm` clears `newTerm`; Return or a click runs the row and Tab skips it (D-6); the field focuses when it appears.

**X-5 · major · Signatures undecided.**
**Answer:** Fixed — Codebase fit gives `ObservationBridgeTermRow.make`, `EvidenceCardRowSlot.placing`, `cardObservations(id:)` (nil for no card), `onBridge`, and the `+Connect` signatures; the draft's `citationID` is filled at open from the selected Citation (new) or the term row's or sentence's Citation (edit).

**X-6 · major · STEP-7/8 too compressed.**
**Answer:** Fixed — STEP-8 names the uncited add slot, `restacked`, the hit map and the colors; STEP-9 names `propertyOptions` (the card's type key), `revealOpenRow` with `EvidenceBridgeCard.contentFrame`, `adoptLive` and the picture sheet. Kept as two steps.

**X-7 · major · FakeStore has no `createCitedBridge` error hook.**
**Answer:** Fixed — `createCitedBridgeError` (Codebase fit, STEP-1, T-4); §8 notes the fixtures already used.

**X-8 · major · Exhaustive switches, confirm label, Cancel, `editsTerm`, uncited label, test lines.**
**Answer:** Fixed — D-17 and STEP-5 ("every switch"); Save is `editConfirm`; Cancel flow in Design; `editsTerm` = `bridge.rule?.termPropertyKey != nil` (STEP-6); the uncited label is an Out line; the composer-location tests are found by `rg`, not line numbers.

**X-9 · minor · Check names, README.**
**Answer:** Fixed — STEP-3 checks `EvidenceGraphModelTests`; STEP-10 names both READMEs.

## Cost

Plan: 5,798 words at round 1, 6,346 at round 1's answers (+9%; trimmed the Objective, Decisions, Reach and Edges after the fixes).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 213k |
| 1 | executability | sonnet | 161k |
