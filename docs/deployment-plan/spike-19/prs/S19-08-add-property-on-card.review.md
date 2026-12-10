# Review — S19-08 Add property on the card

**Verdict:** Fits with changes — Ready with changes. Round 2's two blockers are Fixed in the plan; no third round checked those fixes (the loop's cap), so the refresh after the board re-reads D-5, D-7, D-14 and D-15 against the code.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet); round 2 combined (opus)

## To user
- None.

## Writer's own calls
- D-2: `adoptLive` in `GraphCanvasItemView`, with the built size following an adopted model.
- D-4: an Add slot (`EvidenceCardAddSlot`) on both card kinds now, so S19-15 passes `.open`; the saved-row slot waits for S19-10.
- D-8: picking a term saves at once (no second Return).
- D-9: trimming is the card's (`ObservationRowValues.trimmedValue()`); the composer's `apply` is left untrimmed.
- D-12: the row closes on any selection that is not the open Subject alone, on arming a tool, and before another card action.
- D-14, D-15: New term… is a pinned kit option and a case on `EvidenceGraphSheet`; the term rules move to `ObservationNewTermDraft`, shared with the composer.
- D-16: `EvidenceAddPropertyAvailability` replaces `canCite` on the cards; a Citation list not loaded or failed reads `ready`.
- D-7: the kit picker reports `.submit` when Return picks nothing, so Return on a kept Property or a chosen term reaches the row (AC-2.1 and AC-4.2 kept as written).

## After review
- The user changed the yes-or-no value step from a switch to the term picker with Yes and No, nothing chosen until picked (2026-12-10): D-8, D-13, D-20, AC-1.7, T-7, T-10, T-12, T-15; the map's key-flow rule and feature §3. X-3's switch-focus fix went with the switch.

## After the board (2026-12-10)
- The board was agreed with the user's changes: the uncited look stays; the kind mark's badge goes from every card; the board's flat field, drawer list and error panel are canvas kit pieces built here (the Negative checkbox in S19-09). The plan took the board: D-3 (a 56 pt open row; the error in a floating panel), STEP-4 (the kit pieces), Deletes (the pencil, the badge), T-4, the manual check. Planning base moved to `ac675ca` (no change under `EvidenceGraph/`, `GraphCanvas/` or `ObservationEntry/`). Status `Planned`.

## Round 1

### M-1 · blocker · The New term sheet copies the composer's custom-term rules
The plan added a card-only draft beside `CitationComposerModel.CustomTermDraft`, against the working rule "One Observation entry model, not a copy".
**Answer:** Fixed — D-15 adds `ObservationNewTermDraft` in `ObservationEntry/`; the composer's `CustomTermDraft` holds one and keeps `applyToEdit`; STEP-7, T-8.

### M-2 · blocker · A second sheet enum beside `EvidenceGraphSheet`
**Answer:** Fixed — D-14: `EvidenceGraphSheet.newTerm(ObservationNewTermDraft)`; `EvidenceCardEntrySheet` is gone.

### M-3 · blocker · The step rule re-implements the kit picker's Escape
**Answer:** Fixed — D-7: `move(for:) -> EvidenceCardRowMove` with no query parameter; T-6 drops the clear case; T-15 covers the clear through the real picker.

### M-4 · blocker · The open row is wired only into the subject stack's Add slot
**Answer:** Fixed — D-4: `EvidenceCardAddSlot` taken by both kinds' `stack` and `restacked`; `restacked` stays; T-5 gains a bridge case. The saved-row slot is named for S19-10 under Next adds.

### M-5 · blocker · Two layout-recording paths; canvas plumbing in the controller
**Answer:** Fixed — D-18: one `record` closure from `cardView(for:)`, called at build and on adopt; `pushItems` sets `items.live`; `entry.place` is gone; D-6 says the controller holds no canvas or layout store.

### M-6 · blocker · `adoptLive` breaks "return to built size"
**Answer:** Fixed — D-2: `adopt(contentSize:)` sets `builtContentSize` (`private(set) var`); adopting hosts pass `height: nil`; Edges names the assumption; T-3 gains grow, shrink and leave-after-adopt cases.

### M-7 · major · Three states as two Bools
**Answer:** Fixed — D-16: `EvidenceAddPropertyAvailability` replaces `canCite` on the cards.

### M-8 · major · Add property written twice (pointer and VoiceOver)
**Answer:** Fixed — D-17: `namedActions` runs `performCardAction`.

### M-9 · major · Another per-type switch
**Answer:** Fixed — D-13: `ObservationValueEditor` with `init?(_: PropertyValueType)`, `.subject` → nil; the filter and the live view both read it.

### M-10 · major · "Never filtered" has no kit slot
**Answer:** Fixed — `GraphCanvasPickerView.pinnedOption` (Codebase fit, STEP-4, T-4); the brief marks the term field Extend.

### M-11 · minor · `differs` belongs on `ObservationRowValues`
**Answer:** Fixed — `valueDiffers(from:)` and `trimmedValue()` on `ObservationRowValues` (D-5, D-9).

### M-12 · minor · Value-error copy lives in the composer's namespace
**Answer:** Declined — no copy moves in this PR. `ObservationValueInput.message(for:)` and `ObservationEntryRefusal.message` already put the keys behind S19-05's shared types, so the card never names `L10n.CitationComposer`. If S19-16 deletes a key these types still read, the build fails; nothing is lost silently.

### M-13 · minor · The step rule's test is in a layout test file
**Answer:** Fixed — T-6 moves to `EvidenceCardRowStepTests`.

### M-14 · minor · The Property or term changes underneath the row
**Answer:** Fixed — Reach rows; D-5's `saved` is nil when the Property leaves the vocabulary; a gone term is refused by the store (AC-3.2); T-13.

### M-15 · minor · Facts written twice
**Answer:** Fixed — the Review line is corrected; `EvidenceCardOpenRow`'s fields are listed once, in Codebase fit; Deletes keeps the `let` → `var` change because D-2 no longer states it.

### X-1 · blocker · "`restacked` (no caller)" is false
**Answer:** Fixed — Current state says it has test callers only; D-4 keeps it; STEP-5 names both layout test files.

### X-2 · blocker · How a live card changes height
**Answer:** Fixed — as M-6; `adoptLive` takes `any Equatable`.

### X-3 · blocker · The yes-or-no field cannot take focus
**Answer:** Fixed — D-20 forces `keyboardNavigation`; D-8 opens the step with `valueBoolean = false`; `valueDiffers` reads a switch left off as not typed; T-15, T-10, T-12.

### X-4 · blocker · Trimming has no owner
**Answer:** Fixed — D-9: `submit` writes `trimmedValue()`; the composer is unchanged.

### X-5 · major · Where D-13's filter runs; capabilities, `used`, term warming, entry model construction
**Answer:** Fixed — D-13 (`rowPropertyOptions`, capabilities all false, `used` from the snapshot, `warmTerms(for:)`), D-6 (construction).

### X-6 · major · `move` has no result type
**Answer:** Fixed — D-7, `EvidenceCardRowMove`.

### X-7 · major · D-12 ambiguous at the edges
**Answer:** Fixed — D-12 rewritten as one selection rule plus tool, card actions, drag and saving; T-14.

### X-8 · major · Controller and model wiring not named
**Answer:** Fixed — the controller API under Codebase fit; D-18 (AC-3.4 through `liveSubjectID`); D-12 (Add property on another card).

### X-9 · major · Gaps in the row's rules
**Answer:** Fixed — New term… is the kit's pinned option (D-14); Return with nothing highlighted does nothing (D-7); refusals show `ObservationEntryRefusal.message` (D-9); saving disables the control (D-20); a failed term add keeps the sheet (D-14, T-8).

### X-10 · major · L10n resource keys and spoken strings
**Answer:** Fixed — Strings gives the resource keys, the comment rule and `rowPropertyAccessibility(subject:)`; the brief's CD-A1 lists the spoken text.

### X-11 · minor · Loose ends
**Answer:** Fixed — the failed list reads `ready` (D-16); `addPropertyNeedsCitation` is a string and a refusal, with the state now `needsCitation`; Add property returns nil for a subject card (D-17); STEP-13 no longer repeats the map and feature edits; the macOS section's Out-of-paint line answers the temptations; Real data now relies on an exhaustive switch plus a listed seed.

## Round 2

### R2-1 · blocker · Return cannot do what AC-2.1 and AC-4.2 ask
The kit drops Return on a closed list; the first Escape clears a term query.
**Answer:** Fixed — D-7: the picker reports `.submit` when Return picks nothing (STEP-4, T-4); `move` takes `hasProperty`/`hasValue` and adds `forward` and `none`; AC-2.1 is a text value and says a term query is cleared first; T-6, T-15.

### R2-2 · blocker · D-5's draft closes the row as soon as it opens
**Answer:** Fixed — D-5: `saved(opened)` keeps the chosen `propertyID` (empty allowed); `choose` calls `draft.begin(with:)`; `valueDiffers` is spelled out; AC-2.5 uses Residence and says an unpicked term query is not typed work; T-12, T-17.

### R2-3 · major · `adoptLive` leaves VoiceOver state stale
**Answer:** Fixed — STEP-6: one `apply(card:)` for `init` and `adoptLive`, with an `actions(for:)` closure; T-15 checks the label after a save.

### R2-4 · major · Plugging `.newTerm` into the graph's one sheet
**Answer:** Fixed — D-14 names each branch of the dialog, `cancelSheet`, `model.beginNewTerm()` / `confirmNewTerm()` and the focus return; STEP-10 adds `+Sheets` and `EvidenceGraphNewTermForm` (Codebase fit).

### R2-5 · major · An async `confirm` on a struct cannot show saving
**Answer:** Fixed — D-15: pure `beginConfirm()` and `fail(_:)`; the host writes back and awaits, as `confirmCustomTerm()` does; T-8.

### R2-6 · minor · The slot's payloads
**Answer:** Fixed — D-4.

### R2-7 · minor · Field size and focus
**Answer:** Fixed — D-3: the field rect takes the kit control's size; `focus(stopAt: 0)` after each step change, save and closed sheet.

### R2-8 · minor · Wrong names
**Answer:** Fixed — D-16 `model.locations.newCitationLocation()` and the `onChange` listener; D-19 `cgColorSpace?.name`.

## Cost
Plan: 5,530 words at round 1, 6,557 at the verdict (+19%). The user agreed to keep one over-budget PR (2026-12-10). Trim back under +10% when the board's frames go in, before `Planned`.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 195k |
| 1 | executability | sonnet | 166k |
| 2 | combined, plan and brief | opus | 192k |
