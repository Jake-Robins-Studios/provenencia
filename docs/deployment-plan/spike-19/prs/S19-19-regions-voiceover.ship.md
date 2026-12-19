# Ship log — S19-19 Regions and VoiceOver groups

**Plan:** [`S19-19-regions-voiceover.md`](S19-19-regions-voiceover.md) · **Branch:** `s19-19-tab-leaves-cards` · **PR:** #1345
**State:** review 1

Re-planned 2026-12-18 on Tab leaving the cards; the first attempt (#1342, branch `s19-19-regions-voiceover`, closed unmerged) and its ship log stay on that branch. This log starts fresh.

## Round 0 — implement (stopped)
Head `fd501a339` (local, not pushed): STEP-1 to STEP-4 committed, each step's tests green; STEP-5 uncommitted in the working tree. Lint PASS. T-1/T-4 written beside the change, not run red first.
**Stopped on** STEP-5's stop condition: T-3 `goToCardsFromAFloatKeepsTheCanvasKeys` ends with the window first responder. Trace: Go to Cards → `takeKeys` → canvas first responder → `keysChanged(.gained)` with `focus` still `.palette` → D-8 writes `focus = nil` → SwiftUI resigns the current first responder (the canvas) → `.lost`. With only D-8's clear commented out, T-3 passes. After a plain Tab, `focus` is already nil at `.gained`, so the clear is a no-op there.
Deviations so far: STEP-4 `listShowsRows` read by `citationList` and `goTo` only (the cursor entry's selected-Citation fallback already covers it); STEP-3 renamed `inputModeProjectsToolShiftAndSheet` → `inputModeProjectsToolAndSheet`.
Reading: D-8 writes SwiftUI focus from an AppKit event, the same SwiftUI↔AppKit hand-off the re-plan set out to remove. To user: drop D-8 (SwiftUI's focus follows the key view on its own; never write it from an AppKit event), proved by tests that after Go to Cards from a float the canvas keeps the keys, keys reach the cards not the palette, and a later Go to Add Cards still lands on the toolbar; or drop Go to Cards.
User (2026-12-19) asked whether AppKit floats would remove the boundary (yes, at the cost of an AppKit copy of the Citations control's kit pieces; S19-21's keyboard placement needs the same panel→canvas move, so dropping Go to Cards only postpones it). Experiment first: D-8's clear removed, uncommitted, Debug build OK; the user runs a three-step real-app check (Go to Add Cards → Go to Cards lands on a card; arrows move the card ring, not the toolbar; Go to Add Cards again reaches the toolbar). Holds → amend D-8 and resume at STEP-5. Fails → AppKit floats become a preparatory PR.
User's check (2026-12-19): all three hold; arrows on a focused card do nothing, as planned (moving a card is S19-20), and Tab moves between cards, so the keys are on the canvas. D-8 amended in the plan (review log "Amendment during the ship"); implementer resumed at STEP-5.
Round 0 done: head `b39bb0854`, draft #1345. Lint PASS but for this log's review-file trailing blank (mine, fixed). Deviations: T-1/T-4 not run red first; `listShowsRows` not read by the cursor entry (its selected-Citation fallback covers it); `inputModeProjectsToolShiftAndSheet` → `inputModeProjectsToolAndSheet`; `controlTabLeavesTheCanvas` → `aControlTabLeavesTheCanvas` (DoD rg); render-count test comment no longer cites the closed branch. Plan Landed note left to the orchestrator.

## Cost
Plan: 5,400 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer (stopped STEP-5) | default | 266k |
