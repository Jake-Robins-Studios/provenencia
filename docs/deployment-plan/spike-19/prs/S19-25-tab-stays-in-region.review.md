# Review — S19-25 Tab stays in its region

**Verdict:** Fits — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None. The two product calls were asked before the review (user, 2026-12-17): the sidebar ring is the kit's standard `pvFocusRing` with no board, and Return opens a row exactly as a click does.

## Writer's own calls

- D-1: the sidebar stays on `PVSidebarNav`; no native `List` (a native list redraws the sidebar).
- D-3: the one stop is gated by `.focusable(interactions: .activate)`, not by reading the keyboard-navigation setting.
- D-6: the toolbar is one region, omnibar included.
- D-7: the toasts belong to the "Page" region.
- D-8: page titles get the header trait at five call sites; `PVTitleText`'s row styles are left alone.
- After M-1: the sidebar takes the kit's whole list-key set (Home, End, ⌥↑ / ⌥↓, Page Up / Down), not only ↑ ↓. Type-to-select stays out.

## Round 1

### M-1 · blocker · `PVSidebarNavCursor` is a second arrow-key mover beside `PVListKeyboard` and `PVFloatingMenuSelection`
The plan added its own `Key` / `Outcome` enums repeating `PVListKeyboard.action` / `PVListKeyAction` (`macos/App/DesignSystem/Components/List/PVList.swift`); `DesignSystem/README.md` says not to write another mover. Better: keep only the row order in the kit and run the keys through `PVListKeyboard.action`.
**Answer:** Fixed — `PVSidebarNavCursor` is gone. Codebase fit now adds `PVSidebarNav.rowIDs` and `entryRow`; D-5 routes the keys through `PVListKeyboard.action`; T-1/T-2 test only the order and the entry row; the Out line for Home / End is gone (they come with the kit rule) and AC-1.5 says so.

### M-2 · minor · Page titles get the header trait one call site at a time
No shared page-title type exists; extraction is not due. Asked for the rule in the patterns doc and a note in `kit-layering.md`.
**Answer:** Fixed — STEP-6 adds the header-trait rule to the `macos-client-patterns.md` paragraph and a line to `docs/ideas/kit-layering.md`.

### M-3 · minor · The Precedent paragraph repeats D-4, D-5 and Codebase fit
**Answer:** Fixed — §4 Precedent is one sentence naming `SourceTypeIconGrid` and `PVTable`'s key handler.

### X-1 · blocker · `.focusSection()` ordering Tab on macOS is never checked before the work depends on it
**Answer:** Fixed — the regions are now STEP-1, whose check is the reported bug (Tab from Persons must not land on the Person page), and the first Stop condition covers its failure.

### X-2 · major · The sidebar's open action has no named shape
**Answer:** Fixed — `WorkspaceSidebar.open(_:)` (private, Codebase fit); `nav(_:)` and the key handler both call it (STEP-3).

### X-3 · major · The container's structure is under-specified, and it sits in a scroll view
**Answer:** Fixed — §6 macOS names the container's contents (both `ForEach`es with their rules, the `Spacer`), its `VStack(spacing: 0)` and `.frame(maxHeight: .infinity)`, keeps `minHeight` on the outer `VStack`, and scrolls the cursor row into view with `pvScrollsRowIntoView(cursor)` over rows tagged `.id(item.id)`; AC-1.9 and manual step 1 check a short window.

### X-4 · major · The key handling is left to guesswork
**Answer:** Fixed — D-5 gives the keys, the modifier rule (⌘, ⌃ or ⇧ → ignored), the return values, and D-2 the cursor on focus loss; a Stop condition covers `.activate` taking Return or Space.

### X-5 · major · D-9 nests sections without saying so
**Answer:** Fixed — D-9 says sections do not nest and are put on one view each: the `PVPageColumnsBandLayout`, not `header()`; `ConclusionDetailPage` adds none (its band is the header slot). Current state's Person header row and the Scope row follow.

### X-6 · minor · Placement choices left open
**Answer:** Fixed — §6 macOS places the region modifiers after frame, background and overlay and before the identifier; STEP-4 the slot sections after `.background` and `.frame`; the ring after `.buttonStyle(...)`. The xcstrings format is the `add-localized-string` skill's.

### X-7 · minor · Tests and the docs step
**Answer:** Fixed — T-1 says to build `CatalogCounts` as `WorkspaceSidebarSectionsTests.counts` does; STEP-6 moves the open questions under **Settled for Spike 19**; the header names 0.93.1 → 0.94.0.

### X-8 · minor · Checks that cannot run here
**Answer:** Declined — the plan is implemented on a Mac (`scripts/test.sh swift`, the manual check); D-3's premise has its Stop condition, and the ring's look is a manual check by design (`add-swift-test` "No committed look tests").

## Round 2

No new blockers. Both reviewers confirmed the round-1 answers against the code.

### M2-1 · minor · `rowIDs` should be fed the groups in drawn order
**Answer:** Fixed — §6 macOS: `rowIDs` is fed the same top-then-bottom groups the body draws.

### X2-1 · major · The cursor's lifecycle has no named mechanism
**Answer:** Fixed — §6 macOS: `.onChange(of: navFocused)` sets the cursor to `entryRow(…)` or nil.

### X2-2 · minor · The T-1 fixture and the `rowIDs` call leave small choices
**Answer:** Fixed — T-1 names the fixture; the feed is the drawn order (M2-1).

### X2-3 · minor · `PVSidebarNavButton` as the one place for `.id`, the ring and `.focusable(false)`
**Answer:** Fixed — STEP-3 says so.

### X2-4 · minor · AC order and US-1 wording
**Answer:** Fixed — AC-1.9 after AC-1.8; US-1 reworded.

### X2-5 · minor · Manual-only checks
**Answer:** Declined — as round-1 X-8.

## Cost

Plan: 4,145 words at round 1, about 4,400 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | — |
| 1 | executability | sonnet | — |
| 2 | maintainability | opus | — |
| 2 | executability | sonnet | — |
