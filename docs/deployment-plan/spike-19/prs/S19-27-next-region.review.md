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

---

# Refresh 2026-12-18 — landing replaced after USR-1

The manual check found `resetFocus(in:)` moves nothing (ship log USR-1). A hosted probe (throwaway, deleted) confirmed it with and without `prefersDefaultFocus`, and that a `@FocusState` write lands, through the environment, beside a view's own `.focused`, and that a write to an unmarked value leaves focus where it was. The user chose: pages mark their entry stop, with a lint check and a skill step so a new view cannot forget (2026-12-18); no AppKit landing.

**Verdict:** Fits with changes — Ready with changes (all answered)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1: mark the Citation composer's entry now, or leave it passed over until its redesign? Recommended: mark it now. **User (2026-12-18): mark it now.**

## Writer's own calls
- Ranks 0–2 per region, tried in order, a region-level `isDone` (D-3).
- One mark, `.pvRegionEntry(rank:)`, read at the kit's existing focus points (D-5).
- Toolbar entry Back → Forward → search field; breadcrumbs left out (D-6).
- No hosted walk test: making the test app active would take the keyboard during gate runs (D-10).
- ⌘K folds into the region navigator as a direct entry request; `OmnibarFocusCoordinator` goes (D-12, answering M-8 as Fixed under "infrastructure over band-aids").
- The composer's entry is the Citation label field, not the viewer toolbar's first button: the form is where its work starts, and the field takes the keyboard with keyboard navigation off (D-11).

## Round 1

### X-1 · blocker · Back and Forward draw no focus ring
**Answer:** Fixed — Current state now says Back/Forward are plain-style `Button`s with the system focus effect (no `.focusEffectDisabled`), the stop S19-25's Tab already reaches and its manual check signed off; a stop condition covers "no ring" (a ring would be chrome, a brief).

### X-2 · blocker · Which Promote row is "row 0"
**Answer:** Fixed — D-8: `PromoteAlignmentRow.isEntry`, true for the first row of the first section; rank 1 Map rest (absent when not offered, then the page is passed over).

### X-3 · major · Outer mark on `HistoryNavControl`
**Answer:** Fixed — STEP-3: the mark and `.pvRegionEntryPoint()` go on its inner `Button`, rank passed by the call site.

### X-4 · major · `ENTRY_FILES` incomplete
**Answer:** Fixed — D-9's `ENTRY_FILES` printed in full; Metadata maps to `VocabularyListPane.swift` (its table's mark).

### X-5 · major · Arm parsing
**Answer:** Fixed — D-9 names the start line, the end line and the arm-name rule.

### X-6 · major · Deletes and sweep name text that does not exist
**Answer:** Fixed — Deletes names `macos-client-patterns.md` and the map's scope entry; STEP-6 gives each replacement sentence, `keyboard-regions.md` and `completed.md` included.

### X-7 · major · Walk timing
**Answer:** Fixed — Edges states the bound (six attempts, three turns each) and accepts a key typed meanwhile losing.

### X-8 · minor · Details
**Answer:** Fixed — STEP-2 keeps `WorkspaceView.swift` unchanged; `pvRegionEntryPoint` uses `if let`; the manual toast step names the save. No parameters left to place.

### M-1 · major · The Citation composer page has no entry stop, and the check cannot see it
**Answer:** To user → mark it now (user, 2026-12-18). Fixed — D-11 composer row; `CitationComposerEvidenceColumn.swift` in `sourceGraph`'s `ENTRY_FILES`; the check reads every listed file, so a second page of a place is checked; the skill says "every page of a place".

### M-2 · major · Two ways to mark an entry stop
**Answer:** Fixed — D-5: one mark, `.pvRegionEntry(rank:)`, read by `.pvRegionEntryPoint()` at the kit's focus points (`pvFieldFocus`, `PVFieldFocusModifier`, `PVIconButton`, `PVTable`, `PVNativeListBehavior`); `PVInlineEdit` clears it for its editor; the `regionEntryRank:` parameters are gone.

### M-3 · minor · `PVListPageHeader` takes rank 0 invisibly
**Answer:** Fixed — D-8 and Codebase fit: a doc comment on `Add`, and the skill says a page with Add starts at rank 1.

### M-4 · minor · A second place in the skill
**Answer:** Fixed — the skill's "Page layout" line and "Keyboard regions and title" paragraph are extended; no new subsection.

### M-5 · minor · Two menu-to-focus bridges
**Answer:** Logged — Next adds names folding ⌘K into the navigator later.

### M-6 · minor · Stops listed three times
**Answer:** Fixed — the by-file paragraph is gone; D-11's table and `ENTRY_FILES` hold them.

## Round 2

Round-1 answers checked: X-1–X-8, M-1–M-4, M-6 hold; X-6 held in part (three more stale lines, fixed below); M-5 "Logged" did not meet the Floors (M-8).

### X-1 · blocker · `pvFieldFocus` with no handle never applies the entry point
**Answer:** Fixed — D-5: the nil-handle path applies the point only, adding no `.focusable()`.

### X-2 · major · `PVTableTests` is not a suite
**Answer:** Fixed — STEP-1 runs `PVTableSelectionTests`.

### X-3 · major · T-4 compares tuples
**Answer:** Fixed — `WorkspaceRegion.Attempt: Equatable`; T-4 and the navigator use it.

### X-4 · minor · Choices left unmade
**Answer:** Fixed — `HistoryNavControl.entryRank`; `PVInlineEdit` clears the rank for its whole editing branch; where a list is marked; Properties search is `listToolbar`'s; STEP-4 lists `SourceTypePageView.swift`; `completed.md` path; "do not build" on the break test.

### M-7 · blocker · Nothing guards the kit's focus points
**Answer:** Fixed — D-9's kit half (`KIT_EXEMPT` for the two sheets); D-5 adds `PVHelpIcon`, `PVShowMoreRow`, `PVRetryCallout`, `pvReturnActivation`; `add-ui-component` and the README's Interaction state carry the rule.

### M-8 · blocker · ⌘K is a second mechanism (M-5 Logged)
**Answer:** Fixed — D-12: ⌘K is a `.entry(.searchField)` request to the navigator; `OmnibarFocusCoordinator` and the `omnibarFocused` write go; AC-1.12 and manual step 8 keep ⌘K's behavior.

### X-6 (round 2) · major · Three more stale lines
**Answer:** Fixed — STEP-6: the map's Ships line, `keyboard-regions.md` line 28, `OmnibarFocusCoordinator` mentions; STEP-2: the `workspaceRegion(_:)` doc comment.

Nits (logged): naming — `PVRegionStop` renamed `PVRegionEntry`, so the concept is "entry" throughout.

## Cost
Plan: 4,107 words at round 1, 4,923 at the verdict (+20%: the composer entry, the kit guard and ⌘K joining the navigator are new scope the user or the Floors asked for, not restated text; Decisions trimmed by about 200 words).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| R1 | maintainability | opus | 143k |
| R1 | executability | sonnet | 115k |
| R2 | maintainability | opus | 142k |
| R2 | executability | sonnet | 133k |
