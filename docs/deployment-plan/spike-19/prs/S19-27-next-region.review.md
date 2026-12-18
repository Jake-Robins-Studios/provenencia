# Review — S19-27 Next Region

**Verdict:** Fits — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
None.

## Writer's own calls
- The region holding the keyboard is SwiftUI's focused value, and an AppKit first responder (a text area, the graph's cards) counts as the page (D-1).
- A region is entered by `resetFocus(in:)` on its focus scope, written through `FocusClaim`, which gains a `settled(Bool)` report on the third turn; a miss walks to the next region (D-2, D-3).
- With no history, the toolbar's first stop is Forward, a breadcrumb or the search field, whichever first takes the keyboard (AC-1.10): this follows the user's "first stop" answer.
- A new kit modifier `pvFocusRegion(_:)` (section, group, name) that the window regions compose and S19-19 reuses (D-9).
- No sheet guard is added to ⌘[, ⌘] and ⌘K; only the new command checks `showsSheet` (D-6).
- The items go in the View menu beside Focus Search, never disabled (D-7).

Product calls from the user (2026-12-18): a region is entered at its first stop and nothing is remembered; with keyboard navigation off, a region that cannot take the keyboard is passed over.

## Round 1

### M-1 · blocker · A second "write focus, check a turn later" mechanism, split across two views
The regions wrote `resetFocus` on a broadcast landing and the navigator timed its own check, beside `FocusClaim`, "the one two-turn write". Better: the navigator owns the write and the check through `FocusClaim`, extended with a `missed` continuation; the regions only publish their scopes.
**Answer:** Fixed — D-2, D-3; Codebase fit: `WorkspaceRegionScopes` passed down, `FocusClaim` reports how a claim settled; `WorkspaceRegionLanding` and the landing environment key are gone; T-3 tests the report.

### M-2 · blocker · An AppKit focus reports no region, deferred to S19-19 which doesn't take it
Text areas, selects, the PDF viewport and the canvas are AppKit stops on pages; nil read as "no region" made ⌃⇧` from them land on the page, not the toolbar.
**Answer:** Fixed — D-1: nil with an `NSView` first responder other than the content view is `.page`; `holding(focused:appKitResponder:)`, T-2, AC-1.9, manual step 4, a stop condition.

### M-3 · blocker · The region modifier is window-only, but S19-19 is a named second caller
**Answer:** Fixed — D-9: kit `pvFocusRegion(_:)` (section, group, name); `workspaceRegion(_:)` composes it; Next adds and Out name S19-19 on it.

### M-4 · major · The map's scope entry still says "remembered or default stop"
**Answer:** Fixed — the scope entry is rewritten in this planning commit.

### M-5 · minor · "Region" alone already means a picture region
**Answer:** Fixed — `WorkspaceRegionCoordinator`.

### M-6 · minor · The sheet guard covers only the new command
**Answer:** Declined for this PR — with a sheet up, navigation already goes through the leave check, which every `pvSheet` answers (`macos-client-patterns.md` "Unsaved work and row commits"); the Out line gives that reason.

### M-7 · minor · Facts written twice
**Answer:** Fixed — §1 no longer repeats the Out row; D-9 no longer restates Deletes.

### X-1 · blocker · The landing check cannot read the focused region at check time
**Answer:** Fixed — D-5: the navigator mirrors the focused region into `@State focusedRegion`, which `isDone` reads; speech fires from its `onChange`.

### X-2 · blocker · `WorkspaceRegionLanding`, `Request` and `generation` underspecified
**Answer:** Fixed — the landing type is gone (M-1); `Request` is `{ step, generation }`, generation + 1 per `move`, never cleared; the walk keeps the request's generation and a newer request ends it (§6 macOS Navigator row).

### X-3 · major · Hidden choices in the region modifier
**Answer:** Fixed — namespaces declared in the navigator (D-2); the window modifier goes exactly where each hand stack stood; no `onChange` in the regions.

### X-4 · major · The `brandHeader` reason for `prefersDefaultFocus` is not true
**Answer:** Fixed — `prefersDefaultFocus` dropped; §4 says the nav container is the sidebar's first stop.

### X-5 · major · Step checks that do not test the step
**Answer:** Fixed — STEP-2 says builds only (D-10); STEP-3 names the suites it keeps green; FocusClaim's miss is T-3.

### X-6 · major · Keyboard navigation off and the sidebar footer
**Answer:** Fixed — a stop condition for ⌃` landing on the collapse toggle.

### X-7 · minor · Smaller gaps
**Answer:** Fixed where they bore on the plan: the walk has no landing to reset; the map row's Plan link and status are set in the planning commit; AC-3.1 leaves the speech order to the system; AC-2.3 names how to pick its page; the graph edge is AC-1.9.

## Round 2

Maintainability: every round-1 answer holds; no new blocker; verdict Fits. Its notes below the bar (the kit layer label, the `WindowCoordinators` comment, the fourth-region count in Next adds, the Out row read against S19-19, the hand-stack position in `WorkspaceContent`, one D-9 repeat, M-6's evidence) were all taken.

### X-8 · blocker · Back is `.disabled(!enabled)` with no history
`WorkspaceToolbar.swift` `HistoryNavControl.body` disables Back at the start of history, so "first stop: Back" was false.
**Answer:** Fixed — §1, §4 toolbar row, AC-1.2 (with history), AC-1.10 *(new)* for an empty history, AC-1.4 and AC-1.9 point at the toolbar's first stop, manual steps 1 and 4.

### X-9 · major · `focusedRegion` and D-1 disagreed for an AppKit landing
**Answer:** Fixed — D-3 and D-5: `focusedRegion` mirrors the raw focused value; `isDone` evaluates `holding(…)` fresh; speech comes from `FocusClaim`'s `settled(true)`, which also sees an AppKit landing.

### X-10 · major · The walk read as a loop
**Answer:** Fixed — §6 Navigator row spells out `advance(_:generation:)`, recursive through `settled(false)`, with `walkGeneration` ending older walks.

### X-11 · minor · `missed` timing and T-3 cases
**Answer:** Fixed — the parameter is `settled`, run once on the third turn; T-3 has the false-then-true case and reads a third turn.

### X-12 · minor · Smaller choices
**Answer:** Fixed — README row placed after FocusRingButton; the coordinator moved beside `WorkspaceRegion` in `Features/Workspace`; `settled` passed by label; no key window → `appKitResponder` false.

## Cost
Plan: 3,912 words at round 1, 4,419 at the verdict (within the 4,500 budget; growth from the AppKit fallback, the walk and the no-history case).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 152k |
| 1 | executability | sonnet | 130k |
| 2 | maintainability | opus | 153k |
| 2 | executability | sonnet | 118k |
