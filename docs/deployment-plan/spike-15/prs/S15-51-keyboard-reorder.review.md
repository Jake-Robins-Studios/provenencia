# Review — S15-51 Board rows reorder by keyboard and VoiceOver

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **Move timing (M-9).** The rule said "a move waits for the board's previous reorder write"; the plan moves the row at once and makes only its write wait. Writer's recommendation: the row moves now. **Answer (user, 2026-12-01):** "Stick as close as you can to idiomatic Swift patterns." SwiftUI's `onMove` mutates the backing array at once, so the row moves now; the rule, the map row and scope entry, and `keyboard-reorder.md` are reworded in this planning PR, and D-7 builds the queue as a plain `Task` chain.

## Writer's own calls

- VoiceOver reads the grip as "Reorder <field>" (D-5); "Drag to reorder" is deleted.
- Drags stay silent; only keyboard and VoiceOver moves announce (D-6).
- Version bump is minor (a new capability).

## Round 1

### M-1 · blocker · The reorder write queue is a second ordered-write mechanism, private to one model
`LatestCall` and `EvidenceGraphModel`'s position writes already hold the shape; the Properties-page reorder in `docs/ideas/properties-and-terms.md` will need it again.
**Answer:** Fixed — D-7 adds `OrderedWrites` in `Platform/` beside `LatestCall`, with `settle()`; the model holds one (D-8). EvidenceGraph's migration is an Out row with a home in `ideas/evidence-graph-followups.md` (STEP-6); `docs/macos-client-patterns.md` gains the rule (STEP-5).

### M-2 · blocker · Queue replies push an unconfirmed order into the session cache through `didWrite`
**Answer:** Fixed — D-9: `didWrite` runs only for the newest reply, once `entries` holds it; D-10: a failure sets `entries` to the last success and runs its `didWrite`, so the page and the cache agree. No protocol change: the protocol already says effects apply once `entries` is patched. T-4, T-5 pin it.

### M-3 · major · The handle-outside-a-list branch and "Drag to reorder" have no caller
**Answer:** Fixed — D-5: with no moves the grip is hidden from VoiceOver and not focusable; `reorderHandle` is deleted (Deletes, Strings, DoD sweep).

### M-4 · minor · The reorder key mapping belongs beside `PVListKeyboard`
**Answer:** Fixed — D-2 is `PVListKeyboard.reorderOffsets`; T-1 moves into `PVListTests`.

### M-5 · minor · The list could draw the grip itself
**Answer:** Declined — `MetadataBoardView.savedRow` places the grip inside its own `.padding(.vertical, PVSpacing.space3)` / `.padding(.horizontal, PVSpacing.space4)` with `.padding(.top, 6)`, and the suggestion and inherited rows line up with it through `PVReorderHandle.width`; moving the grip into the list changes that layout, which is chrome and needs a brief. Out row added.

### M-6 · minor · Kit doc comments the PR makes false
**Answer:** Fixed — STEP-3 rewrites both comments.

### M-7 · minor · Written twice; review ID in the Objective
**Answer:** Fixed — D-10 folded into D-1; "UX-4" dropped.

### X-1 · blocker · `MetadataDraftHost.reorder` overwrites the screen mid-queue
**Answer:** Fixed — D-9: a reply that is not the newest sets `host.entries` back to the newest move's rows; AC-3.3 and T-7 check every intermediate state.

### X-2 · blocker · Five other `await board.moveSaved` call sites
**Answer:** Fixed — Current state row and STEP-4 name all four test files; each call becomes `moveSaved` then `await settleReorders()`.

### X-3 · major · The fake host cannot express T-3 to T-5
**Answer:** Fixed — STEP-4 names `holdsReorders` and `reorderFailsOnCall`; with D-9, `entriesAtDidWrite` records the reply rows.

### X-4 · major · Queue mechanics left open
**Answer:** Fixed — D-7 states the queue's contract; D-8 says `clearFailure` runs per move and the revert base is taken when idle; T-3 and T-8 cover a move after a failure.

### X-5 · major · `press.modifiers == .option` may never match
**Answer:** Fixed — D-2: contains `.option` and none of shift, control, command; T-1 has a numeric-pad case.

### X-6 · major · `add-ui-component` has no kit inventory
**Answer:** Fixed — STEP-5 gives the exact Checklist line.

### X-7 · minor · Handle details open
**Answer:** Fixed — D-3 gives the modifier order and the ring's boolean; D-5 the element, actions and no trait; `label:` is required (Codebase fit); `moves(for:)` builds the moves and re-asserts focus (D-1, D-3).

### X-8 · minor · Manual-only checks; brief line; STEP-2 check
**Answer:** Fixed — DoD says n/a for the brief; STEP-3's check is manual steps 1 and 4 only. The key handler stays manual: `KeyPress` has no test initialiser (`PVFieldFocus.claimTab` notes the same).

## Round 2

Round-1 answers checked: M-2 – M-7, X-2, X-3, X-5, X-6, X-8 hold; M-1, X-4, X-7 partly, raised again below.

### M-8 · blocker · `OrderedWrites` cannot hold the graph's per-subject position writes the plan named as its next caller
**Answer:** Fixed, option (b) — the graph's Out row is "not planned" with the reason, STEP-6 writes no idea section, D-7's doc comment says it serves whole-value writes. The keyed variant (a) would design for a caller no map row has.

### M-9 · blocker · D-8 read the working rule against its words
**Answer:** To user, answered (above). Rule, map row, scope entry and `keyboard-reorder.md` reworded; Rules this plan bends: None.

### M-note · `LatestCallTests.swift` exists
**Answer:** Fixed — Codebase fit row and STEP-2 point at its `Gate`.

### X-9 · blocker · The handle cannot call `reorderOffsets`; nil meant two things
**Answer:** Fixed — D-2 splits `reorderDelta(for:modifiers:)` (the key) from `reorderOffsets(index:delta:count:)` (the end); D-4 reads the first, `moves(for:)` builds the closures from the second.

### X-10 · blocker · When a write starts
**Answer:** Fixed — D-7: `enqueue` always starts work on a new `Task`; STEP-4 names `heldReorder()` / `releaseReorder()`; STEP-2 holds work on a `Gate`.

### X-11 · major · Model state and signatures unnamed
**Answer:** Fixed — D-7 gives the full signature; D-8 names `reorders`, `reorderBase`, `newestOrder` and the `Value` type.

### X-12 · major · Version bump in no step
**Answer:** Fixed — STEP-6 bumps with an `rg` check.

### X-13 · minor · Smaller choices
**Answer:** Fixed — STEP-3 says the direct call lands in STEP-4; D-1 names where the environment is applied; D-6 accepts announcing before the write ends; a stop line covers AC-1.5. The S15-09 history hits for `reorderHandle` are outside the sweep by design.

## Cost
Plan: 3,830 words at round 1, 4,436 at the verdict (+16%: `OrderedWrites`' contract, the named test files and hooks; no section duplicates another).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 149k |
| 1 | executability | sonnet | 134k |
| 2 | maintainability | opus | 130k |
| 2 | executability | sonnet | 122k |
