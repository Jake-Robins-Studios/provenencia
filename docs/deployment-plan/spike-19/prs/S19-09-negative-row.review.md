# Review — S19-09 A negative row

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- Should the switch stay beside the checkbox? **Answered (2026-12-11):** no, get rid of the switch (D-1).
- Should Negative take Tab only with Keyboard navigation on? **Answered (2026-12-11):** always (D-2).
- M-3: should choosing another Property uncheck Negative in the shared row code, which changes the composer too? **Answered (2026-12-11):** card only (D-7).

## Writer's own calls

- The negative saved row follows `cd-8`: the pill, and the value back to the positive row's font and colour. The italic danger value goes, on bridge rows too (D-10).
- While a row saves, the checkbox hides and "Saving" shows in its place (D-9).
- Negative is set before a term pick, because a pick saves at once (D-8).
- With no value-type rules loaded, a yes-or-no row shows Negative, as the composer does (D-4, Edges).
- The error icon moves from y 21 to y 26 to clear the checkbox (D-5).
- The card has its own strings and does not borrow the composer's (D-11).

## Round 1

### M-1 · blocker · D-3 bakes the box's look into the kit; the working rule says the card passes it
**Answer:** Fixed. `GraphCanvasCheckboxStyle` holds the box's and the label's look. The card's values are `EvidenceCardOpenRowLayout.negativeStyle` (D-1, D-3, Codebase fit).

### M-2 · major · The label is specified in two places; a sixth `kern: 0.7`
**Answer:** Fixed. One `negativeStyle` read by the layout and the live view (D-3). `EvidenceCardFonts.rowLabelKern` replaces the five literals (STEP-2).

### M-3 · major · The polarity reset belongs in `ObservationRowValues.setProperty`
**Answer:** To user, answered "card only" (2026-12-11). D-7 keeps it in the controller and cites the answer.

### M-4 · major · `PVSwitch`'s comment points at the deleted kit toggle
**Answer:** Fixed. The comment is in Deletes and STEP-1. The statics stay, since `PVSwitch` itself reads them.

### M-5 · major · The sweep misses the gallery names and `design-system-layers.md`
**Answer:** Fixed. The gallery types are renamed (Codebase fit). The layer doc is in STEP-1 and the DoD. The sweep lists the gallery types and adds an `rg -i toggle`.

### M-6 · minor · The accessibility label repeats the visible label
**Answer:** Fixed. `init(isOn:label:style:accessibilityHelp:)` speaks its label.

### M-7 · minor · `openRowFrames` grows per slot
**Answer:** Fixed. `EvidenceCardLayout.openRow` returns the placed layout, and `place(_:)` takes it.

### M-8 · minor · Check colour `surfaceCard` vs `accentForeground`
**Answer:** Fixed (D-3).

### M-9 · minor · New keys copy the composer's text
**Answer:** Declined. S19-16 deletes the composer's Negative strings with its authoring (Scope, Out row 3), so the card's own keys are the ones that stay. S19-08's New term sheet did the same.

### M-10 · minor · D-8 restated current behaviour
**Answer:** Fixed. The Decision is gone; T-5 pins "Negative alone is not dirty".

### X-1 · blocker · The checkbox frame, the 3 pt ring margin and `cd-8` disagree
**Answer:** Fixed. D-5 places the box at top 10 and the label's end at 12 pt from the edge. The frame spans y 7 to 25. The error icon sits at y 26. T-4 gives the numbers it compares.

### X-2 · blocker · The pill geometry is not specified
**Answer:** Fixed. D-10 gives the rect, height, width, text inset, case and type. STEP-2 updates `rowHeightFollowsItsValue` line 36.

### X-3 · blocker · The tests cannot observe a negative write; the fixture lacks the term
**Answer:** Fixed. T-5 and T-6 read `store.observationsByGraph` (Precedent). The term case binds Role ("witness") to the Person.

### X-4 · major · The layout init, `openRowFrames` and `place` changes are not specified
**Answer:** Fixed. D-5 gives the init signature, with a default. Codebase fit gives `openRow` and `place(_:)`. `EvidenceSubjectCardLayoutTests` is in Current state.

### X-5 · major · A boolean row without rules loaded
**Answer:** Fixed as a decision. D-4 follows the composer's one rule; Edges states the case.

### X-6 · major · The controller work is unspecified or a no-op
**Answer:** Fixed. The signatures are in Codebase fit, D-8 is dropped, and AC-1.12 and T-5 cover the failed save.

### X-7 · major · Two stores for one fact
**Answer:** Fixed. D-6: the draft holds it; `rebuild()` reads `isNegative`; `onChange` calls `setNegative`.

### X-8 · major · The gallery and test renames; the click target
**Answer:** Fixed. Codebase fit lists the renames. T-2 lists every hosted test. The whole view is the click target (D-1, `clickOnTheLabelFlips`).

### X-9 · major · The version step, the `completed.md` path, the brief lines, the README row
**Answer:** Fixed in STEP-7 and STEP-1.

### X-10 · minor · Smaller choices
**Answer:** Fixed. The check is centred (D-3). Hidden means `isHidden`, disabled and out of `stops` (D-9). AC-1.10 says a Return with no value does nothing. AC-1.3 says the click keeps the cursor. `field` stays. The stop condition gives 100 pt.

### X order · STEP-6 strings came after STEP-5, which uses them
**Answer:** Fixed. Strings are STEP-5 and the live row is STEP-6.

## Round 2

### M-11 · blocker · D-2 contradicts feature §7 ("With it off, Tab reaches only text fields")
**Answer:** Fixed, under the user's answer of 2026-12-11 (always takes Tab). It is a third row in **Rules this plan bends**. The feature doc's §7 now names the row's own controls as the exception. "Toggle" becomes "checkbox" in the feature doc and the map's working rules, in the same commit as this log. The DoD sweep covers `docs/deployment-plan/spike-19/*.md`. The `rg -i toggle` allows Swift's `.toggle()`.

### M round-1 note · `.standard` and `negativeStyle` were two copies
**Answer:** Fixed. D-3: the kit's `.standard` holds `cd-8`'s look, and the card's `negativeStyle` is `.standard` with the card's label font and kern.

### X-11 · blocker · `keyFlow`'s "Tab stays" breaks on Occupation
**Answer:** Fixed. STEP-6 rewrites lines 105–107: Tab goes to the checkbox, Tab goes back to the field.

### X-12 · major · `openRowFrames` is on `EvidenceCardShape`
**Answer:** Fixed (Codebase fit, Current state).

### X-13 · major · The `negatedTag` font was undefined
**Answer:** Fixed. D-10: `PVFont.nsMono(size: 9, weight: PVFontWeight.semibold)`.

### X-14 · major · Two copies of the checkbox's look
**Answer:** Fixed with M's note (D-3). `negativeStyle` is a `static var`.

### X-15 · major · The term fixture
**Answer:** Fixed. T-6 binds Role as the harness binds Age; its term is `entryWitnessTerm`.

### X-16 · minor · 12 vs `paddingX`
**Answer:** Fixed. A literal, `negativeTrailing` (D-5, T-4).

### X-17 · minor · Title width, disabled while saving, painted case
**Answer:** Fixed: the title keeps `fieldWidth` without the checkbox (D-5), and D-9 sets `isEnabled = false`. The painted case is a manual check (manual check 1), not a test, per `add-swift-test` "No committed look tests".

## Cost
Plan: 3,843 words at round 1, 4,215 at the verdict (+9.7%, trimmed from 4,302 after round 2's answers).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 155k |
| 1 | executability | sonnet | 160k |
| 2 | maintainability | opus | 142k |
| 2 | executability | sonnet | 140k |
