# Review — S15-42 The Source date can be unknown, supplied or flagged

**Verdict:** Fits with changes — Ready with changes; every blocker of both rounds Fixed; nothing open
**Rounds:** 2 (round 2 after the board, 2026-11-30). **Reviewers:** maintainability (opus), executability (sonnet)

Reviewed with the brief [S15-D23](../design/archive/S15-D23-source-date-marks.md).

## To user
- None open. Product calls answered before review (user, 2026-11-30): the date form's strings move to their own PR, S15-75; the sheets get the control but not the flag (idea file); the header reads a marked date as the engine prints it.
- Answered after the board (user, 2026-11-30): the board's two checkboxes stand, and the Spike 15 working rule is amended for them; the first box reads "Published date unknown", not the board's "Publication date unknown".

## Writer's own calls
- The round-1 calls on the "Mark" menu, its caption and "Mark beside Clear date" are superseded by the board's checkboxes.
- Under a ticked Unknown the typed date is neither sent nor validated (D-5), in the dialog and the sheets.
- A focused checkbox does not take Return (D-7): Space toggles it, Return stays the sheet's confirm.
- `Source.date_display_text` and `citationformat.DisplayBuiltin` (D-1, D-2): a small Go change in a PR the map called Swift-only.
- Clear date drops the held mark (D-5): the researcher's choice to remove the date, like Remove mark, not a settle from typed text.
- Clear date now shows only while the dialog's form holds a date (D-5), as on the sheets; today it shows whenever the Source had a date on open.
- The control is a labelled ghost "Mark" button, not the boards' "⋮" (D-7); the board may change it.
- `MetadataBoardMarkKind` moves to `Platform/` without a rename (D-8).

## Round 1

### X-1 · blocker · Not buildable: Blocked on the board
**Answer:** Declined as a plan defect: the status says so. The plan goes Planned only once the board is agreed (To user).

### X-2 · blocker · D-6 `canSave` contradicts AC-1.4
**Answer:** Fixed — D-6: a blank draft whose shown mark differs from the opening, and is not `.supplied`, can save; Save sends date nil whenever the draft is blank.

### X-3 · blocker · Clear date visibility contradicts AC-1.2
**Answer:** Fixed — D-5: Clear date shows while the draft is not blank, in the dialog as in the sheets; STEP-5 changes `clearAction`.

### X-4 · blocker · Strings created after the steps that use them
**Answer:** Fixed — Strings moved into STEP-3.

### X-5 · blocker · Checks cannot run on Linux
**Answer:** Fixed — STEP-1 says to work on a macOS host with Xcode and `protoc`, and names the generated files.

### X-6 · major · Fake requirement key and wiring
**Answer:** Fixed — D-11: `dateRequirementBySource`, read by `getSourceWorkspace`.

### X-7 · major · No test for AC-3.4
**Answer:** Fixed — T-10 gains the type-change case.

### X-8 · major · Non-nil date with an empty line
**Answer:** Fixed — D-9: `answered` reads `line(date) != nil`; the header branches on `shown(s) != nil`.

### X-9 · major · Fallback "Unknown" with no engine text
**Answer:** Fixed — D-11 says fixtures set `dateDisplayText`; without it the boards' "Unknown" shows.

### X-10 · minor · Store write row
**Answer:** No change needed (the reviewer confirmed the row).

### X-11 · minor · `completed.md` path; review link
**Answer:** Fixed — full path in STEP-10; this log now exists.

### X-12 · minor · Smaller choices
**Answer:** Fixed — supplied reads in today's secondary ink, upright; identifiers on the editor's prefix; no focus handle for Mark in the dialog; focus after a choice is `PVMenuButton`'s; Create is not disabled by a waiting Supplied (D-5). `didSet` is gone (M-1).

### X-13 · minor · Brief frames missing
**Answer:** Fixed — D23-11 (the amber ring) and D23-12 (a sheet with a date, Mark beside Clear date).

### M-1 · blocker · `SourceDateMarks.kept` is a Swift copy of `valuemark.Settle`
**Answer:** Fixed — the draft holds the mark chosen and sends it; `shown(mark:date:)` is display only; `kept` and the `Draft.date` `didSet` are gone (D-5, Codebase fit, T-3, T-8). No rule is bent.

### M-2 · blocker · Two spoken strings duplicate board ones
**Answer:** Fixed — `spokenHeader` uses `metadataMarkedValueAccessibility` (with a `MetadataDisplayText.spoken` overload), the flag uses `metadataRequirementName`; the two keys are gone; brief § 2.1 now reads "Published date, unknown: n.d." and "Add published date, required for citation".

### M-3 · major · Draft rules spread across models, a view and two captions
**Answer:** Fixed — `SourceDateMarks` owns choose, clear, shown and one `Caption` (with `.clears`); the editor draws the one caption the host passes; `SourcesModel.Draft.clearDate()` takes the rule out of the view.

### M-4 · major · `MetadataBoardMarkKind` in a feature folder
**Answer:** Fixed — the enum and `CatalogCitationRequirement.markKind(hasValue:)` move to `Platform/`; the rename is not done (churn).

### M-5 · major · `add-date-value` and the DesignSystem README go stale
**Answer:** Fixed — both in STEP-10 and the DoD, with an `rg` sweep.

### M-6 · minor · S15-44 reuse that cannot happen
**Answer:** Fixed — clause deleted.

### M-7 · minor · `answered` computed in Swift
**Answer:** Fixed — D-9 says it reads the stored, settled Source as boards read `has_value`; a proto bool rejected.

### M-8 · minor · Out row with no home
**Answer:** Fixed — an entry in `docs/ideas/source-page-followups.md`.

### M-9 · minor · `DisplayBuiltin` fallback has no caller
**Answer:** Fixed — built-in targets only; the case left T-1.

### M-10 · nit · Fixture name
**Answer:** Fixed — `dateRequirementBySource`.

## Round 2

The board was agreed and replaced the menu with two checkboxes; the plan was reworked for it before this round. X-12 and X-13 above describe the superseded menu. M-3's answer is replaced: `SourceDateMarks` now owns `ticked`, `formIsOff`, `waitsForDate`, `sentDate` and `clear`; `Caption` went with the menu.

### X-1 · blocker · `OnboardingModelTests` stub conformer of `setSourceDate`
**Answer:** Fixed — STEP-2 names it.

### X-2 · blocker · Sheet validation under Unknown
**Answer:** Fixed — `formIsOff` (D-5): under Unknown the date is neither sent nor validated; T-6 gains month 13 + Unknown.

### X-3 · major · Tab order and focus with disabled controls
**Answer:** Fixed — the sheets' `order` drops the dead fields while `formIsOff`; the dialog claims Year only when not Unknown; manual check 6 covers Tab with Unknown ticked.

### X-4 · major · `PVButton.focused` is not a recipe
**Answer:** Fixed with M-12 — one `pvFieldFocus` modifier; the checkbox takes no Return.

### X-5 · minor · Header layout details
**Answer:** Fixed — `HStack(spacing: PVSpacing.space2)`, `.help` the shown text.

### X-6 · minor · T-8's re-read under the fake
**Answer:** Fixed — T-8 awaits the workspace reload, else AC-3.4 rests on manual check 5, said in the PR.

### X-7 · minor · Smaller gaps
**Answer:** Fixed — a "Date unknown" `#Preview`; `markKind` is nil where `mark(hasValue:)` is.

### M-11 · blocker · Three answers to "is the typed date in play"
**Answer:** Fixed — `SourceDateMarks.formIsOff` and `waitsForDate` decide it; D-6, `sentDate` and `Draft.validation` read them.

### M-12 · blocker · A third copy of the focus wiring
**Answer:** Fixed — `View.pvFieldFocus(_:returnAction:)` in `PVFieldFocus.swift`; `PVButton` and `PVSegmentedControl` move onto it; S16-84 becomes one call (D-7, STEP-4).

### M-13 · blocker · The Spike 16 rule "Swift carries the marks it reads" is bent unlisted
**Answer:** Fixed — listed under **Rules this plan bends** with the user's 2026-11-29 answer; the Spike 16 rule and its S16-73 – S16-77 row were updated with this plan; the DoD sweep pattern now finds "go back unchanged", "Add Source sends no mark" and "reaches both sheets".

### Smaller notes
**Answer:** Fixed — the idea entry names `markKind(hasValue:)`; the brief's Depends on line; `SourceDateEditor`'s comment under Deletes. `DisplayBuiltin`'s row lookup beside `printed`: logged, shared at a third reader.

## Cost
Plan: 4,517 words at round 1, 4,890 after it, 5,230 at the verdict (check-plan-docs info line). The board's rework added the checkbox rules, the focus modifier and a second bent rule; a trim pass removed duplicated Decisions, the Reach table and two Current state rows. Still 16% over round 1, under the 5,500 warning.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 168k |
| 1 | executability | sonnet | — |
| 2 | maintainability | opus | 162k |
| 2 | executability | sonnet | 154k |
