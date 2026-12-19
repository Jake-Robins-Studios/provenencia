# Review — S20-49 A dropdown's click does not move the focus

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- `PVSelect` stops writing focus on open rather than claiming it through `FocusClaim` (D-1): the Batch 28 rule says a click moves no focus, and any write on a mouse flow is what starts SwiftUI's fallback.
- The presenter owns the one-turn deferral for a caller's `onKey` (D-3), taking the maintainability reviewer's shape.
- Space is mapped for every popup (D-4); action menus ignore it, so they behave as today.
- The trigger keeps reading characters from `press.characters` (D-5), so type-select with Shift held is unchanged.
- Not logged as idea files: the reviewer's suggestions to give the presenter a highlight-only input (M-2) and to route `PVSelectSession`'s movement through `PVListKeyboard.moveIndex` (M-8), and the one-turn focus write in Promote's record-search hand-back beside `FocusClaim` (M-4). Ideas are filed only on the user's ask; each is named here so the user can place it.

## Round 1

### X-1 · blocker · The version bump is in the header and DoD but in no step
**Answer:** Fixed — STEP-3 bumps main's `VERSION` by one patch in the three files (0.99.1 → 0.99.2 at the planning base).

### X-2 · major · D-5 leaves the character branch of `handleTriggerKey` ambiguous
**Answer:** Fixed — D-5 names the keys that go through `PVSelectKey(press.key)` (Home, End, Escape, Space, Return) and keeps the character branch on `press.characters`.

### X-3 · major · `PVSelectKey.init?` has no placement or case rule
**Answer:** Fixed — Codebase fit gives the extension, the file and the case order, with type-select characters through `PVTypeSelectMatcher.isTypeSelectCharacter`.

### X-4 · major · D-3 and the `onKey` parameter are underspecified
**Answer:** Fixed — Codebase fit gives `onKey`'s type and default; D-3 says the presenter defers, what `PVSelect` returns, and the `isDisabled` guard; Edges covers Shift and Option on arrows (unchanged from action menus).

### X-5 · major · Space reaching `onKey` is checked only for action menus
**Answer:** Fixed — T-2 names its fixture; T-6 adds `.key(.space)` to the decision table. A popup with the default `onKey` passes Space on, as today (Edges).

### X-6 · major · Part of D-6 is not checkable
**Answer:** Fixed — D-6 says `PVSelectKey(.escape)` serves the trigger route only.

### X-7 · major · Tab, a key in the opening turn, a select that closes while presented
**Answer:** Fixed — Edges states each: the opening turn and auto-repeat reach the trigger as today, Tab stays Out, a select disabled while open closes through `syncOptions`.

### X-8 · minor · Several checks cannot show the step is right
**Answer:** Fixed in part — STEP-2's check runs `scripts/test.sh swift`. Declined in part: behaviour is a manual check because a hosted focus test needs a key window (S19-27 D-10); the DoD's brief line is the template's, scoped "(if gated)".

### X-9 · minor · Docs and sweep gaps
**Answer:** Fixed — STEP-3 names every file and comment and the wording to write, and its check greps the old phrasing.

### X-10 · minor · New tests lack setup detail
**Answer:** Fixed — T-2 has its fixture; T-5 is dropped (M-6).

### M-1 · major · Four comments become false and STEP-3 does not list them
**Answer:** Fixed — STEP-3 lists `PVActionMenu.swift` line 17, `PVSelectKey`'s comment, `PVPopupInput.keyEquivalent`'s comment and the README contract; its check greps the old wording across `macos`, `.agents` and `docs`.

### M-2 · major · `keyboard` mirrors one field and `presentMenu` builds dead state
**Answer:** Fixed — D-2: `presentMenu` builds the keyboard with no titles, and it carries only the highlight. The highlight-only input is in Writer's own calls.

### M-3 · minor · A second "act on the next main-queue turn" rule
**Answer:** Fixed — D-3: `onKey` returns the work, the presenter defers it, and `handleKey`'s branches take the same shape.

### M-4 · minor · The Out row's reason on the record-search hand-back is not true
**Answer:** Fixed — the Out row now gives the true reason: the search field held the focus, and the hand-back is a page's own focus handle.

### M-5 · minor · "Rules that bind" is empty
**Answer:** Fixed — the header lists `macos-client.mdc`, `design-system-layers.mdc` and `swift-tests.mdc`.

### M-6 · minor · One fact stated three times; T-5 repeats existing tests
**Answer:** Fixed — D-5 keeps only which branches change; T-5 is dropped, and T-4 covers AC-3.1 with `openArrowsMoveHighlightWithoutCommitting` and `spaceDownReturnCommitsSuffix`.

### M-7 · minor · The map row says Planned while the plan is Draft
**Answer:** Fixed — the map row and the plan move to Planned together, at the verdict.

### M-8 · nit · `PVSelectKey(_:)` is another table of movement keys
**Answer:** Logged — in Writer's own calls.

## Round 2

Executability only: round 1's one blocker (X-1) was executability's; maintainability raised none. Every round-1 answer held against the code.

### X-11 · major · Space is mapped with no modifier rule
**Answer:** Fixed — D-4: Space with ⌘ or ⌃ is nil, as for letters; T-1 adds both rows.

### X-12 · minor · STEP-3's completed.md has no path
**Answer:** Fixed — STEP-3 names `docs/deployment-plan/spike-20/completed.md`.

### X-13 · minor · The presenter's onKey branch leaves two details open
**Answer:** Fixed — D-3: `onKey` is checked before the `keyboard` guard and its work runs in `DispatchQueue.main.async`.

### X-14 · minor · The plan and the map row disagree on status
**Answer:** Fixed — both are Planned at this verdict.

## After the verdict

- The user (2026-12-19) moved Promote's record-search hand-back from Out to In: it is the one focus write in Promote's target cell that still writes once, in the state where `PVSelect`'s write missed. Added: AC-2.4, D-7, STEP-3, manual step 5, a Current state row. It is one line in one file and follows `FocusClaim`'s own overload, so it was not sent for another review round.

## Cost

Plan: 3,196 words at round 1, about 3,460 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 155k |
| 1 | executability | sonnet | 104k |
| 2 | executability | sonnet | 109k |
