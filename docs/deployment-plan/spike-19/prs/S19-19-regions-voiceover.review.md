# S19-19 — review log

**Plan:** [`S19-19-regions-voiceover.md`](S19-19-regions-voiceover.md)
**Lint:** `scripts/check-plan-docs.py`: no errors; over the word budget by the user's one-PR choice (2026-12-18); `PVFocusRegion.swift` is S19-27's file.

## Round 1 (2026-12-18)

**Maintainability verdict:** Fits with changes. **Executability verdict:** Ready with changes.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | A third hand copy of the sidebar's one-stop stack (container, entry, `PVListKeyboard`, ring, announce, scroll) for the toolbar and the list | Fixed — D-4, D-5, STEP-3: kit `pvKeyboardCursor` and pure `PVKeyboardCursor`; the sidebar moves onto it; `PVSidebarNav.entryRow` deleted |
| M-2 | blocker | A palette item enum beside `EvidenceGraphTool`, and three toggles | Fixed — D-6: items are `EvidenceGraphTool.paletteOrder(kinds:)`; one `toggle(_:)`; the three toggles deleted |
| M-3 | blocker | A second parts list in the kit for VoiceOver children beside the hit targets | Fixed — D-10, D-12: `GraphCanvasActionTarget.accessibilityLabel`; the item layer builds elements from `pointer.hitTargets`; `items.accessibilityActions`; `GraphCanvasLive.standsIn` |
| M-4 | major | VoiceOver focus fed by a second observer of the card focus | Fixed — D-13: `GraphCanvasItemView.accessibilityFocus` set from `card.state.focus` in `apply(card:)` |
| M-5 | major | Spoken names by a switch over action ids | Fixed — D-9: `EvidenceCardPart.name`, `isSpoken`; `EvidenceGraphText.spoken` |
| M-6 | major | The section step beside S19-27's region walk | Declined in part — S19-27's walk tries candidates and checks where each lands; the graph's sections are a fixed ring. D-1 reuses `GraphCanvasFocus.wrapped` and `Step` instead |
| M-7 | minor | A ⌃Tab handler per float | Fixed — D-3: one `.onKeyPress` on `EvidenceGraphContent` |
| M-8 | minor | STEP-10 misses `docs/ideas/graph-canvas-second-host.md` | Fixed — STEP-9 lists it |
| M-9 | nit | Facts in two sections | Fixed — rewritten once |
| X-1 | major | Who sets the toolbar and list cursors on a click | Fixed — D-6 (`toggle` sets `toolbarCursor`), D-7 (`selectCitation` sets `listCursor`); T-6, T-7 |
| X-2 | major | `takeKeys` and `becomeFirstResponder` could both report | Fixed — STEP-2: one report; D-2: the model never calls `keysChanged` for a request |
| X-3 | minor | `hasCitations` undefined | Fixed — D-1: `citations.artifactRows` non-empty |
| X-4 | minor | Element frames under pan and zoom | Fixed — Codebase fit: frame read each time through `NSAccessibility.screenRect(fromView:rect:)` |
| X-5 | minor | `listed` type | Moot — the kit modifier takes `ids: [ID]` |
| X-6 | minor | Tests build `EvidenceCardView(card:actions: [])` | Moot — `init(card:actions:)` stays (M-3) |
| X-7 | minor | How a row's menu target is found | Fixed — D-11: `menuTarget(subjectID:actionID:)`, the rule `openRowMenu` calls |
| X-8 | minor | `namedActions`' order changes | Fixed — D-11: the parts' order, intended |
| X-9 | minor | `.onKeyPress` modifiers | Fixed — D-3 |
| X-10 | minor | Which view a FocusClaim lands on from AppKit | Declined — the key loop decides; Risks row and Manual check 1; a Stop condition covers a miss |
| X-11 | minor | Map line 160 says a ring needs a brief | Fixed — the map now says the kit's `pvFocusRing` on an existing row is not one (user, 2026-12-17, 2026-12-18) |
| X-12 | minor | A stale `focus` makes a later claim already done | Fixed — D-3: `focus = nil` when the canvas gains the keys |

Full paths for `L10n.swift`, `Localizable.xcstrings` and `completed.md` were added (X, no ID). Words: 5,544 before the answers → 5,403 after (−3%).

## Round 2 (2026-12-18)

**Maintainability verdict:** Fits with changes; every round-1 answer holds, M-6's decline included. **Executability verdict:** Ready with changes; every round-1 answer holds and every Current state row is true at `311bf62`.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-10 | blocker | The card's own VoiceOver actions stay a hand route (`namedActions`, the `actions:` init) beside the kit's elements | Fixed — D-10, D-11: `GraphCanvasActionTarget.isItemAction`; the kit gives the item view its actions from its labelled targets; `namedActions`, `accessibilityActions(for:)`, `addPropertyActionName` and the `actions:` parameter in Deletes; T-10, T-11 |
| X-13 | blocker | `EvidenceGraphTool` is not `Hashable`; connect carries an origin; which armed test a row uses | Fixed — D-6: `Hashable`, `paletteItem` (connect with no origin); the armed tests and identifiers stay in the palette's builders; T-6 |
| X-14 | blocker | ⌃Tab from a Citations control outside `EvidenceGraphFocus` | Fixed — D-3: one `onControlTab(from:)` modifier on each float's region, so any control inside counts |
| X-15 | major | The sidebar clears its cursor on leaving and is silent on entry | Fixed — D-5: leaving keeps the cursor (the ring draws only while focused); the kit announces key moves, never an entry |
| X-16 | major | `spoken`'s inputs undefined | Fixed — D-9: `spoken(_:cardID:observations:)` on `EvidenceGraphText`, its own orders; where the observations come from |
| X-17 | major | AC-4.2's names are not the shipped strings | Fixed — AC-4.2 names the sources; T-9 reads them, not literals |
| X-18 | major | What a VoiceOver press does on a non-click part | Fixed — D-10: a press only for a part that `isStop`, as its trigger (a row: Edit property); none otherwise |
| X-19 | major | Where each tool's look lives | Fixed — D-6: the palette's builders keep it |
| X-20 | minor | `keysRequest`'s start value | Fixed — Codebase fit: optional, nil until the first request; STEP-2 |
| X-21 | minor | STEP-6 and STEP-7 are large | Fixed in part — STEP-6 commits once T-9 passes; the steps stay as they are |
| X-22 | minor | Which object gets `.focusedUIElementChanged` | Fixed — D-13: the object it marks |

Checks no reviewer could run: the Swift tests and Manual checks need a Mac.

**Verdict:** no open blocker after round 2. The plan stays `Blocked — on S19-27` and is redone at §4 when S19-27 lands. Words: 5,544 at round 1 → 5,639 (+2%), under the 10% trim line; over the 4,500 budget by the user's one-PR choice (2026-12-18).

## Refresh (2026-12-18, S19-27 landed in #1333; `main` @ `6c707b4`)

§4 redone against what landed: the Region row now names `pvFocusRegion(_:)`, `pvRegionEntryPoint()` and `check-region-entries.py`; the sidebar row its S19-27 marks. Status Blocked → Planned.

**Maintainability verdict:** Fits with changes. **Executability verdict:** Ready with changes; every Current state row true, S19-27's code used as landed.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-11 | major | The caller's `.focused` outside the kit cursor reverses the sidebar's shipped chain order | Fixed — D-4, Codebase fit: `pvKeyboardCursor` takes `focus:equals:` and applies `.focusable`, `.focused`, `pvRegionEntryPoint()` in the sidebar's order; the Stop condition names the shipped order |
| M-12 | minor | D-4 names no helper for speaking and scrolling | Fixed — D-4: `pvAnnounce(changesOf:)`, `pvScrollsRowIntoView(_:)` |
| M-13 | minor | The graph's `.toolbar` clashes with `WorkspaceRegion.toolbar` | Fixed — the section and focus cases are `.palette`; `paletteCursor` |
| M-14 | nit | Cite S19-27's evidence in the FocusClaim risk | Fixed — Risks row 1 |
| X-1 (refresh) | major | `GraphCanvasActionTarget` has no `isStop` | Fixed — Codebase fit: `isStop`, copied from the part |
| X-2 (refresh) | minor | Unpromote and bridge action coverage lost with the deleted tests | Fixed — T-10 carries both |
| X-3 (refresh) | minor | Where the sidebar's rank mark goes | Fixed — STEP-3: after `.pvKeyboardCursor(…)`; Manual check 3 checks ⌃` lands |
| X-4 (refresh) | minor | Map row still Blocked; "S19-27's FocusClaim" | Fixed — map row Planned; Builds on names `FocusClaim.claim(_:_:)` |

**Verdict:** no open blocker; the plan is Planned. Over the word budget by the user's one-PR choice.
