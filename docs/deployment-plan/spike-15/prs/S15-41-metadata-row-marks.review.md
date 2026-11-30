# Review — S15-41 A metadata row can be marked unknown or supplied

**Verdict:** Fits with changes — Ready with changes. Every blocker in both rounds is Fixed; nothing is open
**Rounds:** 2 (round 2 after the board was agreed on 2026-11-30 and the plan refreshed from it). **Reviewers:** maintainability (opus), executability (sonnet). Both read the plan and the S15-D22 brief

## To user

- None.
- Ship round 0 stopped on § 11: SF Symbols has no `ellipsis.vertical`. User (2026-11-30): use the existing `PVSymbol.ellipsis`. D-1, § 5 and § 6 amended; the stop condition removed. `MetadataBoardRowMenu` made internal with a static `items(...)` so T-10 can read it. The user answered the product calls before the review (2026-11-29): both marks on every row; a draft row shows the engine's settled mark; the board reaches the implementer through Claude Design links.

## Writer's own calls

- The control is a button that opens an action menu, not a segmented control or a select (brief inventory, plan D-1). The board then made it an icon-only "⋮" row menu that also holds Dismiss suggestion, replacing the ✕ (2026-11-30).
- The Unknown confirm uses a new kit confirm tone, `PVConfirmTone.removesText`: danger chrome, Return cancels, and no trash icon. This follows the board's "no trash icon" (D-6, round 2 X2-1).
- The board's row menu is a board-private `MetadataBoardRowMenu`; the recipe holds only the mark items, so dismiss and S15-66's Move to Source stay board actions (round 2 M2-1).
- `PVMenuButton` and `PVHelpIcon` place their panels through one `PVContextMenuPlacement` function, on a `HorizontalEdge` (round 2 M2-2).
- A marked value reads as the engine prints it, on every board and in the Source page's rows: "n.p." italic, "[Topeka]", no Badge. This adds one wire field, `MetadataWorkspaceEntry.display_text` (M-1, M-2).
- A kit `PVMenuButton` replaces the composer's hand-written Clear menu trigger and serves the new control (M-4).
- Unknown over unsaved typing drops the typing with no confirm; over saved text it confirms on the Source page only (D-5).
- The control is drawn at rest only; a row in edit shows Save and Cancel (D-12).
- After Dismiss suggestion, focus goes to the next suggestion's "⋮", or nowhere after the last (D-3).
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

## Round 2

Both reviewers read the plan, the brief and this log, after the plan was refreshed from the agreed board.

### M-4 (round 1) · not fully fixed · Three guidance lines still teach `.pvActionMenu` on a button
**Answer:** Fixed. STEP-7 and § 6 macOS "Kit guidance" update `macos/App/DesignSystem/README.md`'s ContextMenu row, `.agents/skills/add-ui-component/SKILL.md`'s action-menu line and `PVActionMenu.swift`'s header comment.

### M2-1 · blocker · The value-mark recipe carries the board's row menu
**Answer:** Fixed. `PVValueMarkMenu` is an enum with `items(shown:identifierPrefix:onChoose:)` for the mark items only. The board-private `MetadataBoardRowMenu` composes `PVMenuButton` with those items and Dismiss suggestion. "More for" and "Dismiss suggestion" are `L10n.Sources` copy, and T-10 tests the board's dismiss item (D-1, D-2, Codebase fit, Strings).

### M2-2 · blocker · `PVMenuButton`'s `.start`/`.end` is a second copy of `PVHelpIcon`'s edge placement
**Answer:** Fixed. `PVContextMenuPlacement.origin(...)` and `PVContextMenuPanel.defaultWidth` are new; `PVHelpIcon.toggle` and `PVMenuButton` both use them. `menuEdge: HorizontalEdge` replaces the planned `Align` enum, and T-9 tests the placement.

### X2-1 · blocker · One `.pvConfirm` cannot be "no trash icon" and keyed per action
`pvConfirm(item:)` takes `tone:` and `accessibilityIdentifierPrefix:` as ordinary arguments, which the page recomputes from `pending` on each render. The kit has no tone that keeps danger chrome and Return-cancels without the trash.
**Answer:** Fixed. D-6 passes both from the pending item's action, and adds `PVConfirmTone.removesText` (no glyph, Return cancels), an extension of an existing kit enum rather than a new component. `.irreversible` was rejected because Return would confirm a text loss.

### X2-2 · major · Status and map still say Blocked; the brief's body still says "Mark" button
**Answer:** Fixed. The plan and map row now say Planned. The brief's VM-1, VM-9, § 2.1, D22-1 and inventory are rewritten to the board.

### X2-3 · major · A new recipe folder needs a DesignSystem README row
**Answer:** Fixed. STEP-7 adds the `Recipes/ValueMark/` row, and its check runs `scripts/check-guidance-names.py`.

### X2-4 · major · Escape and a waiting Supplied inside a sheet
**Answer:** Fixed. In D-9, `.pvSheetInnerEdit` is true while the input is active and holds typed text or a waiting Supplied. The row takes `isWaiting` and `onEscape` (`dropValueMarkDraft`).

### X2-5 · major · The shown-text rule is wrong for a marked value with empty display text
**Answer:** Fixed. In D-8 the rule is `shown(displayText:valueText:mark:)`: the display text, else "Unknown" for an unknown with no text, else the value text. `applySet` blanks `displayText`, so Swift never brackets. T-2 and T-3 cover it.

### X2-6 · minor · Anchor, menu identifier, item prefix, types
**Answer:** Fixed. `PVMenuButton` measures its width and uses the shared origin. The menu identifier is `<identifier>.menu`, which keeps the composer's. D-11 defines `identifierPrefix`. `requestValueMark` takes `CatalogValueMark?`, and the accessibility key's parameters are typed.

### X2-7 · minor · Focus after Dismiss and after the confirm
**Answer:** Fixed in D-3: after Dismiss, focus goes to the next suggestion's "⋮" or nowhere; after the confirm, the sheet restores focus to the "⋮" that opened it.

### X2-8 · minor · Unassigned deletes and step order
**Answer:** Fixed. `dismissMetadataSuggestionLabel` goes in STEP-9 with its last caller, and STEP-3 names `copyRequirements`. The test-side rename is left to the compiler, as the finding noted.

### X2-9 · minor · Test order and write overlap
**Answer:** Fixed. T-1 places its subtest before the "n.p." one and uses `m.extra` for no unknown text. D-3 and T-4 guard on `savingFieldID`. A supplied url is in Reach.

### Notes
- The control is 22pt (`.sm`), not 28pt: the Risks row is corrected.

## Cost

Plan: 5,796 words at round 1, 6,256 at its answer, 7,154 after round 2 (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 206k |
| 1 | executability | sonnet | 184k |
| 2 | maintainability | opus | 217k |
| 2 | executability | sonnet | 245k |
