# Review — S19-13 Delete from a row's context menu

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

Round 2 was not run: the two blockers (M-1, M-2) were fixed inside this PR's files, with no reshape and no map change.

## To user
- None.

## Writer's own calls
- Control-click opens the same menu as right-click, and neither selects the card.
- A confirmed delete posts the toast "Observation deleted", "OBS-… was deleted.", as Subject and Citation deletes do since S19-07.
- The menu reads "Edit" and "Delete", with no ellipsis and no heading, as the board draws them.
- The confirm's title is the row's spoken words ("Occupation, Farmer").
- Delete closes an open row on the card with no question, as the card's own Delete does.
- The row being edited in place opens no menu.
- The keyboard and VoiceOver routes to the menu wait for S19-18, S19-19 and S19-22.
- The brief's inventory line "Delete only on this board" yields to the board's **Row menu** line (Edit above Delete), which the map already follows.

## Round 1

### M-1 · blocker · Delete goes around the card's one action table
The menu's Delete called `beginDeleteObservation` directly and copied the close-row rule. Route it through `performCardAction` with a `deletePropertyActionID` beside the edit pair.
**Answer:** Fixed. D-5 and D-7: the menu runs action ids; there is a new `deleteProperty` case; `EvidenceRowMenu.items` takes `run(actionID)`. The Codebase fit and Next adds sections were updated. This also settles X-1.

### M-2 · blocker · `rowObservation` is a second lookup of a card's saved row
Add one lookup on `EvidenceGraphSnapshot` that covers primaries and bridges' extra rows, and have the entry's lookup call it.
**Answer:** Fixed. D-12 adds `EvidenceGraphSnapshot.savedRow(_:onCard:)`, which the entry's private static now calls. The entry keeps its primary-only scope. Added T-14.

### M-3 · major · Third copy of the Impact fetch in the graph model
**Answer:** Fixed in this PR's files. D-13 adds a private `askDeleteImpact` that all three graph callers use. The kit-wide `DeleteImpactFlow` overload is Declined for this PR: it would touch Properties, Source types, Metadata and the Source page, which this PR does not touch. Logged here as a candidate for an odds-and-ends PR.

### M-4 · major · Third copy of the delete-then-toast tail
**Answer:** Fixed. D-13 adds `finishDelete(toast:ref:write:)`, used by all three cases.

### M-5 · major · A second copy of the "Control-click is a right-click" rule
**Answer:** Fixed. `PVRightClickCatcherView.isContextClick` is now used by both the catcher and the canvas (D-1). `ArtifactRegionOverlay.rightMouseDown` ignores Control-click; that is logged here and not changed in this PR.

### M-6 · major · Docs and comments this PR makes false or incomplete
**Answer:** Fixed. STEP-6 now covers the README's Coordinate seams section, the pointer header comment, the `PVActionMenu` header comment and `add-ui-component`. The DoD line was updated to match.

### M-7 · minor · `menuRowID` uses a different kind of key from hover
**Answer:** Fixed. It is renamed `State.targetedActionID` and holds the row's action id (D-10).

### M-8 · nit · Precedent paragraph repeats Codebase fit
**Answer:** Fixed. The paragraph is trimmed.

### X-1 · major · Actions struct and closure shapes are not given
**Answer:** Fixed by M-1. The signature is `items(subjectID:observationID:run: (String) -> Void)`. STEP-4 says the view's `run` calls `performCardAction` and `navigation.go`.

### X-2 · major · Edit on a bridge's extra row has no stated outcome
**Answer:** Fixed. D-6 says Edit does what a double-click does. AC-1.5 and T-7 now cover the bridge row, which goes to the composer until S19-15, and the card being selected.

### X-3 · major · The viewPoint conversion is not specified
**Answer:** Fixed. STEP-1 gives the formula. The new pure `GraphCanvasCoordinates.topLeftPoint(_:in:flipped:)` is tested by T-13. With no scroll view there is no report (D-1).

### X-4 · major · Gesture state after a Control-click
**Answer:** Fixed. D-1 says the Control-click returns before `makeFirstResponder`, `setShiftHeld` and `pointer.mouseDown`, and that the `mouseUp` which follows finds no gesture.

### X-5 · minor · Edge-row refusal path
**Answer:** Fixed. D-7 says no card row is an edge Observation, and that an engine refusal would show as `PVDeleteImpact`'s gate notice.

### X-6 · minor · The working-rule edit is not located
**Answer:** Fixed. The rule was already updated in the map with the plan, and "Rules this plan bends" now says so. STEP-6 names the feature §3 edits. The rule's stale clause "the composer's edit until S19-10" is left for S19-99's triage.

### X-7 · minor · Key strings and the comment text
**Answer:** Fixed. The Codebase fit section gives the key strings, and the Strings section gives the comment's new text.

### X-8 · minor · T-8's seam is optional
**Answer:** Fixed. `EvidenceRowMenu.targetedActionID(onCard:)` is a pure function that `state(_:)` calls; T-8 tests it.

### X-9 · minor · Menu dismissal and the targeted row's lifetime
**Answer:** Fixed. D-4 records that `PVContextMenuItem` dismisses the menu before it runs the action, and Current state shows it.

### X-10 · nit · T-3 is hedged
**Answer:** Fixed. T-3 is now `secondaryClickLeavesDoubleClickWorking`.

## Cost
Plan: 4,490 words at round 1, about 4,900 at the verdict. The new Decisions D-12 and D-13 and tests T-13 and T-14 come from blocker and major fixes.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 167k |
| 1 | executability | sonnet | 120k |
