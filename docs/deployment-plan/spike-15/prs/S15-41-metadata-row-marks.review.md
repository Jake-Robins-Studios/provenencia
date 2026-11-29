# Review — S15-41 A metadata row can be marked unknown or supplied

**Verdict:** Fits with changes — Not ready (round 1); every finding Fixed. Round 2 runs when the S15-D22 board is agreed and the plan is refreshed from its frames
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet). Both read the plan and the S15-D22 brief

## To user

- None. The user answered the product calls before the review (2026-11-29): both marks on every row; a draft row shows the engine's settled mark; the board reaches the implementer through Claude Design links.

## Writer's own calls

- The control is a ghost **Mark** button opening an action menu, not a segmented control or a select (brief inventory, plan D-1).
- A marked value reads as the engine prints it, on every board and in the Source page's rows: "n.p." italic, "[Topeka]", no Badge. This adds one wire field, `MetadataWorkspaceEntry.display_text` (M-1, M-2).
- A kit `PVMenuButton` replaces the composer's hand-written Clear menu trigger and serves the new control (M-4).
- Unknown over unsaved typing drops the typing with no confirm; over saved text it confirms on the Source page only (D-5).
- The control is drawn at rest only; a row in edit shows Save and Cancel (D-12).
- The Source page's Artifact and graph rows' read-only details are in this PR and brief (VM-10), because they draw the same values and would draw an unknown one blank.

## Round 1

### M-1 · blocker · Swift recomputes how a marked value reads, next to the engine's `citationformat.Display`
`core/citationformat/render.go` `Display` already prints a marked value for a board, and `inheritedProto` sends it for inherited values. The plan would have rebuilt it in Swift from a mapped `unknownText`.
**Answer:** Fixed. D-8 now has `metadataEntryProto` send `display_text` (field 14) for a marked own value. `copySettled` copies it (D-7). One `MetadataDisplayText.shown` rule serves own and inherited values. `CatalogMetadataField.unknownText` is dropped, so its mapping moves to S15-46 (Out). STEP-1 adds the Go side; T-1 covers it.

### M-2 · major · VM-5's Badge option gives a supplied value two readings on one board
**Answer:** Fixed. The brief's VM-4 and VM-5 read as printed, with no Badge. Plan D-8 says the same, and `metadataSupplied` and the Badge branch are gone.

### M-3 · major · D-10 puts off `.value(fieldID)`
**Answer:** Fixed. D-9 adds `MetadataBoardFocus.value` and `.valueMark`. The empty row's `PVInput` takes the board's handle, and its own `@FocusState` goes (listed in Deletes).

### M-4 · major · The button-opens-a-menu trigger is copied, not shared
The menu modifiers cannot take over a button's own action, so the shared piece is a component, not a modifier.
**Answer:** Fixed. `PVMenuButton` is a new kit component with two call sites: `clearMenuButton` and `PVValueMarkMenu`. It is in the brief's inventory as New with its second call site, and covered by STEP-7, Deletes, and manual check step 9.

### M-5 · minor · `suppliedWaiting` is a second per-field buffer
**Answer:** Fixed. D-4 now uses `markDrafts` beside `drafts`. `save` sends `markDrafts[id] ?? entry.mark`, and the buffer is cleared at the same points as `drafts`.

### M-6 · minor · D-6 gives the confirm decision two sources
**Answer:** Fixed. `onConfirm` is non-optional, and `confirmsClear` is the one signal. `DraftMetadataBoardField`'s closure calls `assertionFailure`.

### M-7 · minor · "Mark" already means the status dot on this board
**Answer:** Fixed. The new members are named `valueMark` (`.valueMark(fieldID)`, `shownValueMark`, `requestValueMark`, `dropValueMarkDraft`, identifiers `.valueMark`). The map rule's `.mark(fieldID)` is updated.

### M-8 · minor · `copySettled` copies the mark but not the engine's link
**Answer:** Fixed. D-7 copies the requirement, mark, `displayText` and `openHref`. T-3 covers it.

### M-9 · minor · Written once
**Answer:** Fixed. The renames now appear only in Deletes, which D-6, STEP-6 and the DoD point to. The review ID is gone from Scope, and D-1 no longer repeats the inventory.

### X-1 · blocker · The control is not on screen while a row is in edit
**Answer:** Fixed. D-12 draws the control at rest only. The plan's choice table has no in-edit row, and T-7 (in edit) is gone. A wait's caption reaches the editor through `MetadataBoardTextEditor` `caption:`. In the brief, VM-1, VM-6, § 2 "At rest only", and frame D22-7 cover it.

### X-2 · blocker · STEP order: later copy is needed earlier
**Answer:** Fixed. Copy is now STEP-4, before the model, confirm and view steps.

### X-3 · major · STEP-4's `rg` check cannot give the stated result
**Answer:** Fixed. STEP-6's check now searches qualified names (`metadataDialogs\.pendingDelete`, `\.confirmClear\(`, …) and the `MetadataBoardView(` call sites.

### X-4 · blocker · What a choice returns and how the view moves focus
**Answer:** Fixed. D-3 names `MetadataBoardValueMarkOutcome` (`confirm`, `wrote`, `waits`, `unchanged`, `failed`) and gives the view's follow-up for each. The choice table gives each cell's outcome. D-9 says how the input and the edit take focus.

### X-5 · major · Where the waiting caption lives in the edit and inherited rows
**Answer:** Fixed. `MetadataBoardTextEditor` takes `caption: String?` (D-12), and the inherited row's wait opens its override edit (§ 6 macOS table).

### X-6 · major · D-4's reset rule contradicts the choice table
**Answer:** Fixed. D-4's rule is stated by the field's own state: an edit ending (`cancelEdit`, `resetDrafts`) ends its wait, and `syncDrafts` drops fields that have left the board. T-5 is updated.

### X-7 · major · Failure and typed-text behaviour of `markUnknown`
**Answer:** Fixed. D-5 says a failed write keeps the typed flag and the wait. `markUnknown` clears both only on success. Escape calls `dropValueMarkDraft` (§ 6 macOS, empty row).

### X-8 · major · Tests leave assertions open; seams unnamed
**Answer:** Fixed. T-1's uncertain draft case is dropped and every case has its expected value. T-8 names `items(shown:identifierPrefix:onChoose:)` and compares through `L10n.string`. `PVMenuButton` owns the menu state and anchor (§ 6 macOS). The tests script `setResult` with the engine's reply (§ 6 macOS, last line).

### X-9 · major · D-9 against the engine's bracketed inherited text
**Answer:** Fixed by M-1 and M-2: brackets everywhere, from the engine.

### X-10 · minor · `markMetadataUnknownKeep` duplicates `deleteMetadataKeep`
**Answer:** Fixed. The confirm reuses `deleteMetadataKeep`.

### X-11 · minor · Choices left in the rows
**Answer:** Fixed. D-11 sets the identifiers and the control's place before the trash or ✕. `MetadataBoardConfirmItem`'s `==` compares `action`, `onConfirm`'s second argument is named `fieldID`, and `ask` keeps `askClear`'s guard (Deletes, T-7).

### X-12 · minor · Wording of the Engine Current state row
**Answer:** Fixed. The row now says `TestMetadataDraftMarks` reads through `UpdateArtifact`.

### X-13 · minor · DoD sweep and docs
**Answer:** Fixed. The DoD sweep exempts landed plans. This log now exists, so the brief's link resolves. STEP-9 checks the map for S15-73 first.

### X-14 · minor · STEP-6 hides about six changes
**Answer:** Fixed. The value reading (STEP-8) and the rows' control (STEP-9) are separate steps, and the version bump folds into the docs step, keeping ten steps.

### X-15 · blocker (brief) · No Wide frames for the sheets; no Add-mode frames
**Answer:** Fixed. Each fixed-width sheet gets one Wide frame (D22-9b, D22-13b), and Add mode has D22-12 and D22-14. § 5's lead says the rest are drawn at Regular because the sheets do not change.

### X-16 · blocker (brief) · States the board cannot draw
**Answer:** Fixed. New frames cover the edit and waiting states and the inherited cases: D22-7, D22-10, D22-11. § 2 gives a width budget (icon-only allowed, the label column never shrinks, details truncate at the value). Frame numbering is in order.

### X-17 · major (brief) · Kit mapping
**Answer:** Fixed. The inventory names the Menu button over the ContextMenu kit's action menu. VM-1 says the disabled item is the kit's disabled menu row. No Badge is used (M-2).

## Cost

Plan: 5,796 words at round 1, 6,256 at the answer (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 206k |
| 1 | executability | sonnet | 184k |
