# S19-27 — Next Region

**Status:** Landed in #1333 (2026-12-18)
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: two menu bar items, the focus ring the landed stop already draws, and a spoken name; nothing is drawn around a region (user, 2026-12-16; S19-D11 descoped))
**Board:** —
**Depends on:** S19-25 (landed [#1324](https://github.com/Jake-Robins-Studios/provenencia/pull/1324))
**Blocks:** —
**Branch:** `s19-27-next-region`
**Version bump:** minor (0.96.0 → 0.97.0 at planning) — two new commands in the menu bar ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "The window has three keyboard regions, moved between with ⌃`"; [keyboard regions § Settled](../keyboard-regions.md#settled-for-spike-19); [`macos-client-patterns.md`](../../../macos-client-patterns.md) "Keyboard regions (S19-25)"; [S19-25 plan](S19-25-tab-stays-in-region.md) (D-2, D-3, D-7)
**Planned:** 2026-12-18 against `main` @ `d9e9019`
**Landed:** `main` was 0.97.3, so the bump is 0.97.3 to 0.98.0 (the header's 0.96.0 to 0.97.0 was stale). `PVFieldFocusTests` gets a separate three-turn helper (`readsAfterThreeTurns`) beside the two-turn one, not a changed one. Otherwise none. The key moves and the macOS checks (STEP-5) are the PR's manual check, not yet run.
**Review:** [`S19-27-next-region.review.md`](S19-27-next-region.review.md) — Fits; Ready with changes (2 rounds)

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

The View menu gains **Next Region** (⌃`) and **Previous Region** (⌃⇧`). Each moves the keyboard sidebar → toolbar → page and round (or the other way), landing on the region's first stop that takes the keyboard: the sidebar's selected row, the toolbar's Back button (Forward, the breadcrumbs or the search field when Back is off), the page's first control. The stop shows the focus ring it already draws, and VoiceOver says the region's name ("Navigation", "Toolbar", "Page"). A region with nothing that can take the keyboard is passed over (user, 2026-12-18).

**Why now.** Bar 11's second clause. On a long page form Tab has many stops before it leaves the page; one key gets out ([keyboard regions](../keyboard-regions.md#choosing-a-shortcut-notes-2026-12-05-undecided)).

**What stays.** Tab order, the sidebar's one stop and its cursor, ⌘K, ⌘[ and ⌘], and every page look as they are. ⌃Tab is not bound.

## 2. User stories

**US-1.** As a researcher using the keyboard, I press ⌃` to reach the next part of the window, so that I leave a long page in one key.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Keyboard navigation on; Sources list open, keyboard on a list row; ⌃` | Ring on the Sources row, the selected one, in the sidebar (wrap from Page to Navigation); the page still shows Sources |
| AC-1.2 | Ring in the sidebar, with history to go back to; ⌃` | Ring on Back in the toolbar |
| AC-1.10 | Project just opened (Back and Forward off); ring in the sidebar; ⌃` | Ring on the first breadcrumb (the search field when no crumb takes the keyboard) |
| AC-1.3 | Ring anywhere in the toolbar (the search field included); ⌃` | Keyboard on the page's first stop (on the Sources list, the list header's first button) |
| AC-1.4 | Keyboard on the page; ⌃⇧` | Ring on the toolbar's first stop (AC-1.2, AC-1.10); again ⌃⇧` → the sidebar's selected row; again → the page's first stop |
| AC-1.5 | Nothing has the keyboard (window just opened, or after a click on empty page space); ⌃` / ⌃⇧` | ⌃` → the sidebar's selected row; ⌃⇧` → the page's first stop |
| AC-1.6 | View menu | "Next Region ⌃`" and "Previous Region ⌃⇧`" after "Focus Search" |
| AC-1.7 | A sheet is up (a Person's provenance sheet, the Name sheet on a card); ⌃` | Nothing moves; the sheet keeps the keyboard |
| AC-1.8 | Choose file screen (no project open); ⌃` | Nothing happens |
| AC-1.9 | Keyboard in a page's text area (a Source's Notes) or on the Evidence graph's cards; ⌃⇧` | Ring on the toolbar's first stop (AC-1.2): the page counts as the region holding the keyboard |

**US-2.** As a researcher with keyboard navigation off, ⌃` still gets me somewhere useful.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Keyboard navigation off; keyboard on a Sources list row; ⌃` | The sidebar is passed over; the search field takes the keyboard |
| AC-2.2 | Keyboard navigation off; keyboard in the search field; ⌃` | The page's first stop that takes the keyboard (the Sources list) |
| AC-2.3 | Keyboard navigation off; a page with no field or list that takes the keyboard (record which page in the PR body: a Source's Overview with no field open is the first to try); keyboard in the search field; ⌃` | Page and sidebar are passed over; the keyboard stays in the search field, nothing is spoken |

**US-3.** As a VoiceOver user, I hear which region I reached.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | VoiceOver on; ⌃` lands in the toolbar | "Toolbar" is spoken (its order against VoiceOver's own reading of the stop is the system's) |
| AC-3.2 | A region passed over (US-2) | Only the region reached is spoken; none when nothing was reached |

## 3. Scope

| In | Covered by |
| --- | --- |
| `WorkspaceRegion`, its order rule and its reading of the region that holds the keyboard | STEP-1, T-1, T-2 |
| `FocusClaim` reports a claim that did not land | STEP-1, T-3 |
| A kit focus-region modifier (section, group, name) and the window's `workspaceRegion(_:)` on it; the three S19-25 sites move onto it | STEP-2, AC-1.1–1.5 |
| The navigator on `WorkspaceView`: reads the region, lands, passes over, speaks; nothing while a sheet is up | STEP-3, AC-1.1–1.5, AC-1.7, AC-1.9, AC-2.1–2.3, AC-3.1–3.2 |
| `WorkspaceRegionCoordinator` and the two View menu items | STEP-4, AC-1.6, AC-1.8 |
| ⌃` and ⌃⇧` checked on a Mac against macOS's own shortcuts | STEP-5 |
| Docs: patterns paragraph, `keyboard-regions.md`, the map's scope entry | STEP-6 |

| Out | Home |
| --- | --- |
| A window region remembering the control it last had | not planned (user, 2026-12-18); the graph's inner regions remember theirs in S19-19 |
| The graph page's inner sections, ⌃Tab | S19-19 (on the kit focus-region modifier) |
| A drawn cue around a region | not planned (user, 2026-12-16) |
| A "Regions" VoiceOver rotor | not planned ([keyboard regions](../keyboard-regions.md#how-macos-does-this-the-idiomatic-shape): groups suffice) |
| A sheet guard on ⌘[, ⌘] and ⌘K | not planned (with a sheet up, navigation already goes through the leave check, which every `pvSheet` answers: `macos-client-patterns.md` "Unsaved work and row commits") |
| Rebinding the keys in the app | not planned (System Settings › Keyboard › App Shortcuts rebinds a menu item) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Sidebar region | `macos/App/Features/Workspace/WorkspaceSidebar.swift` `WorkspaceSidebar.body` | `.focusSection()`, `.accessibilityElement(children: .contain)`, `.accessibilityLabel(Text(L10n.Workspace.regionNavigation))` written by hand, directly before `.accessibilityIdentifier`; no way in from a command |
| Sidebar stop | same, `navContainer`, `navFocused`, `cursor` | `.focusable(interactions: .activate)` container, the sidebar's first stop (`brandHeader` has none); the cursor starts on `PVSidebarNav.entryRow` when it gains focus. The footer's collapse toggle is the only stop after it |
| Toolbar region | `macos/App/Features/Workspace/WorkspaceToolbar.swift` `WorkspaceToolbar.body` | The same three by hand, with `regionToolbar`. First stop: Back (`HistoryNavControl`), which is `.disabled(!enabled)` with no history, so then Forward, the breadcrumbs, the search field |
| Page region | `macos/App/Features/Workspace/WorkspaceContent.swift` `WorkspaceContent.body` | The same three on the destination host and its toast overlay, with `regionPage` |
| Kit sections | `PVPageColumns.swift`, `PVListPage.swift`, `ConclusionPinnedSideColumn.swift` | Bare `.focusSection()` on slots, no name: not regions, unchanged |
| Omnibar command | `macos/App/Platform/OmnibarFocusCoordinator.swift` `OmnibarFocusCoordinator`; `WorkspaceToolbar` `.onChange(of: omnibarFocus.focusGeneration)` | ⌘K's bridge from the menu to a view; the shape this PR copies |
| Window coordinators | `macos/App/App/WindowCoordinators.swift` `WindowCoordinators`, `View.environment(_ coordinators:)` | Holds `omnibarFocus`, `navigation`, `leaveCommands`, `leaveCheck` |
| Menu | `macos/App/App/ProvenenciaApp.swift` `CommandGroup(after: .sidebar)` | Back ⌘[, Forward ⌘], Focus Search ⌘K; never `.disabled` (the comment there) |
| Two-turn write | `macos/App/Platform/FocusClaim.swift` `FocusClaim.claim(write:isDone:then:)` | "The one two-turn write"; says nothing when the target never takes the keyboard |
| Sheet check | `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift` `windowShowsSheet` | Private closure, default `NSApp.windows.contains { $0.attachedSheet != nil }`; tests inject it (`LeaveCheckFixtures`) |
| Focused value precedent | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `conclusionSectionsFocused` | A container's `.focusedValue` read with `@FocusedValue` elsewhere in the window |
| AppKit stops on pages | `PVTextArea.swift`, `PVSelect.swift`, `GraphCanvasScrollView.swift`, `ArtifactPDFViewport.swift` | First responders SwiftUI may not report as focused; none in the sidebar or toolbar |
| Speech | `macos/App/Platform/AccessibilityAnnouncement.swift` `post(_:priority:)` | One call to speak |
| Strings | `macos/App/Platform/L10n.swift` `L10n.Workspace.regionNavigation`, `regionToolbar`, `regionPage`, `focusOmnibar` | Region names exist (S19-25); no region commands |
| Tests | `PVSidebarNavTests.swift`, `LeaveCommandsTests.swift`, `PVFieldFocusTests.swift` `focusClaimWritesOnTheNextTurn` | No region test; FocusClaim's two writes tested |

**Precedent.** ⌘K: `OmnibarFocusCoordinator` in `WindowCoordinators`, a menu `Button` calling it, the view observing a counter. Copy that bridge.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The region holding the keyboard is the focused value each window region sets (`FocusedValues.workspaceRegion`), as `conclusionSectionsFocused` does. When that is nil and the window's first responder is an `NSView` other than the window's `contentView`, it is `.page`; otherwise nil (Next starts at Navigation, Previous at Page). | AppKit stops live only on pages (§4); one rule covers the graph and text areas. | The coordinator remembering its own last landing — stale after Tab or a click. |
| D-2 | A region is entered by `resetFocus(in:)` on its `.focusScope`; it takes the scope's first stop. The navigator declares the three namespaces and passes them down as `WorkspaceRegionScopes`; the region modifier applies its own. | One mechanism for three regions, one owner of the write; no page names a stop (user, 2026-12-18). | A named `@FocusState` stop per region — every page would publish one. |
| D-3 | The navigator writes through `FocusClaim.claim(write:isDone:settled:)`: `isDone` is `holding(focused: focusedRegion, appKitResponder:)` equal to the target, evaluated fresh; `settled(true)` speaks (D-5), `settled(false)` tries the next candidate; after the last, nothing changes and nothing is spoken. A newer request ends an older walk. | FocusClaim stays the one two-turn writer; passes over a region with no stop (user, 2026-12-18) without reading the keyboard-navigation flag (S19-25 D-3). | Reading `NSApp.isFullKeyboardAccessEnabled` — misses a page with no stop. |
| D-4 | Candidates: the other two regions in step order; from nil, all three. | A region is not "moved to" from itself. | Re-entering the current region at its first stop. |
| D-5 | The navigator mirrors the raw `@FocusedValue(\.workspaceRegion)` into `@State focusedRegion` (`.onChange(of:initial: true)`), read by `isDone` and for the walk's start; a landing is spoken from `settled(true)` with `AccessibilityAnnouncement.post(L10n.string(region.label))`. | A `@State` read from FocusClaim's closures is live, a captured `@FocusedValue` is not; `settled` also sees an AppKit landing, which no `onChange` would. | `pvAnnounce(changesOf:)` on the region — speaks on every Tab across a region line. |
| D-6 | A request does nothing while `WorkspaceLeaveCheck.showsSheet` is true. | The sheet owns the keyboard; the leave check is the window's one sheet test. | A second `NSApp.windows` test. |
| D-7 | The items sit in `CommandGroup(after: .sidebar)` after Focus Search, never `.disabled`, as ⌘K is; with no workspace, nobody observes the request (AC-1.8). | The comment there: Scene commands keep their first enabled state. | A Window menu group. |
| D-8 | Keys: `.keyboardShortcut("`", modifiers: .control)` and `.keyboardShortcut("`", modifiers: [.control, .shift])`. | Settled 2026-12-07. | — |
| D-9 | A named region is the kit's `pvFocusRegion(_:)`; the window's `workspaceRegion(_:)` composes it (Codebase fit). | Working rule: one region mechanism; S19-19 is its second caller. | One window-only modifier — S19-19 would fork it. |
| D-10 | No hosted focus test; the rules are pure or FocusClaim-level and unit-tested; the key moves are the manual check. | As S19-25 D-11: hosted windows cannot turn keyboard navigation on. | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/Features/Workspace/WorkspaceRegion.swift` *(new)* | file | `WorkspaceSidebarSections.swift` | Holds the region enum, its rules, the window modifier and the navigator |
| `WorkspaceRegion` *(new)* `enum: CaseIterable { case navigation, toolbar, page }`, `var label: LocalizedStringResource` (the S19-25 keys) | type | `WorkspaceSection` | Sections are pages, not window parts |
| `WorkspaceRegion.Step` *(new)* `enum { case next, previous }` | type | `HistoryJumpMenuSide` | That names a history menu side |
| `static func candidates(from: WorkspaceRegion?, step: Step) -> [WorkspaceRegion]` *(new)* | func | — | D-4 |
| `static func holding(focused: WorkspaceRegion?, appKitResponder: Bool) -> WorkspaceRegion?` *(new)* | func | — | D-1; `appKitResponder` is `NSApp.keyWindow?.firstResponder` being an `NSView` other than that window's `contentView`; false with no key window |
| `FocusedValues.workspaceRegion: WorkspaceRegion?` *(new)* | key | `conclusionSectionsFocused` | Different value |
| `WorkspaceRegionScopes` *(new)* `struct { navigation, toolbar, page: Namespace.ID; subscript(WorkspaceRegion) -> Namespace.ID }`, `EnvironmentValues.workspaceRegionScopes: WorkspaceRegionScopes?` | type, env | — | D-2 |
| `View.workspaceRegion(_ region: WorkspaceRegion) -> some View` *(new)* | modifier | the hand stacks in §4 | `pvFocusRegion(region.label)`, then `.focusedValue(\.workspaceRegion, region)` and `.focusScope(scopes[region])` when scopes are set |
| `View.workspaceRegionNavigator() -> some View` *(new)*, private `WorkspaceRegionNavigator` | modifier | `WorkspaceToolbar`'s `.onChange(of: omnibarFocus.focusGeneration)` | D-1 to D-6 |
| `macos/App/DesignSystem/Components/FocusRegion/PVFocusRegion.swift` *(new)* `View.pvFocusRegion(_ label: LocalizedStringResource) -> some View` | kit modifier | the hand stacks; bare `.focusSection()` in kit layouts | `.focusSection()`, `.accessibilityElement(children: .contain)`, `.accessibilityLabel(Text(label))`; named-region callers only, the kit's unnamed slot sections stay bare |
| `FocusClaim.claim(write:isDone:then:settled:)` — `settled: (@MainActor (Bool) -> Void)? = nil` *(new parameter, passed by label)* | func | `FocusClaim.claim(write:isDone:then:)` | Extended: on the turn after the re-write turn (the third), runs `settled(isDone())` once |
| `macos/App/Features/Workspace/WorkspaceRegionCoordinator.swift` *(new)* `WorkspaceRegionCoordinator` `@MainActor @Observable`, `private(set) var request: Request?`, `struct Request: Equatable { let step: WorkspaceRegion.Step; let generation: Int }`, `func move(_ step:)` (generation + 1 each call; never cleared) | type | `OmnibarFocusCoordinator` (`Platform/`) | That carries no step; beside `WorkspaceRegion`, whose `Step` it holds |
| `WindowCoordinators.regionFocus` *(new)* | property | `omnibarFocus` | Injected the same way |
| `WorkspaceLeaveCheck.showsSheet: Bool` *(new, `windowShowsSheet()`)* | property | `windowShowsSheet` (private) | D-6 |
| `L10n.Workspace.nextRegion`, `previousRegion` *(new)* | keys | `focusOmnibar` | Menu titles |
| `macos/ProvenenciaTests/WorkspaceRegionTests.swift` *(new)* | test suite | `PVSidebarNavTests` | No region suite |

**Builds on.** ⌘K's coordinator bridge; FocusClaim; S19-25's sections and names; `conclusionSectionsFocused`; `AccessibilityAnnouncement`; the leave check's sheet test; `add-ui-component` (a kit modifier with its README row).
**Deletes.** The hand-written section, group and label stacks in `WorkspaceSidebar.body`, `WorkspaceToolbar.body` and `WorkspaceContent.body`.
**Next adds.** S19-19 names the graph's add-card toolbar and Citations control with `pvFocusRegion(_:)`; a fourth window region is one case in `WorkspaceRegion`, its `WorkspaceRegionScopes` field and namespace, and one more window-modifier call. S19-22's Graph menu reads focused values the same way.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A command lands in the sidebar | `WorkspaceSidebar.navContainer` gains focus | Its `.onChange(of: navFocused)` sets the cursor to the selected row, as a Tab in does |
| A command lands on a page mid-load (spinner, no stops) | page region | No stop: `settled(false)`, passed over (D-3) |
| A page swapped during a walk | `WorkspaceDestinationHost` | `isDone` reads the region, not a view; a new page's first stop counts |

### Scale

None — three regions, no list or write.

### Edges

- **Assumptions.** `candidates` never contains the current region and never repeats (T-1). `holding` returns the focused value whenever it is set, `.page` for an AppKit responder only when it is nil (T-2). `settled` runs once, on the third turn, with `isDone()` then (T-3).
- **Neighbors.** From each region and from nil, both steps (T-1). An AppKit stop on a page: the text area and the graph's cards (AC-1.9). The window itself as first responder: nil, not page (T-2).
- **Removed inputs.** None — no input is decided or deleted.
- **Real data.** None — no table drives the rule.
- **Untrusted size.** None — the regions are the app's.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — no RPC.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Named region | `pvFocusRegion(_:)` | `macos/App/DesignSystem/Components/FocusRegion/PVFocusRegion.swift` *(new)* | Component layer (draws nothing, as `Components/Announce`); a row in `DesignSystem/README.md` "What's built vs. not yet", after FocusRingButton |
| Window region | `.workspaceRegion(.navigation / .toolbar / .page)` | `WorkspaceSidebar`, `WorkspaceToolbar`, `WorkspaceContent` | Exactly where each hand stack stood |
| Navigator | `.workspaceRegionNavigator()` | `WorkspaceView.body`, after `.environment(session)` | Declares three `@Namespace`s and sets `.environment(\.workspaceRegionScopes, …)` on its content; `@Environment(\.resetFocus)`, `@Environment(WorkspaceRegionCoordinator.self)`, `@Environment(WorkspaceLeaveCheck.self)`; `@State focusedRegion` (D-5), `@State walkGeneration: Int?`. On `request` change: set `walkGeneration` to the request's generation (ending any older walk), then return if `showsSheet`, else call `advance(candidates(from: holding(focused: focusedRegion, appKitResponder:), step:)[...], generation:)`. Private `advance(_ rest: ArraySlice<WorkspaceRegion>, generation: Int)`: return if `walkGeneration != generation`; with `rest` empty set `walkGeneration = nil` and return; else `FocusClaim.claim(write: { resetFocus(in: scopes[target]) }, isDone: { holding(…) == target }, settled: { reached in reached ? speak and clear : advance(rest.dropFirst(), generation:) })` with `target = rest.first` |
| Menu | two `Button`s | `ProvenenciaApp` `CommandGroup(after: .sidebar)` | `appDelegate.coordinators.regionFocus.move(.next / .previous)`; D-8 keys |

States: no workspace, no observer (AC-1.8). Accessibility: D-5.

### Strings

L10n keys *(new)*, `L10n.Workspace`, with `Localizable.xcstrings` entries:
- `workspace.navigation.nextRegion` = "Next Region" — View menu command that moves the keyboard to the window's next region (⌃`)
- `workspace.navigation.previousRegion` = "Previous Region" — View menu command that moves the keyboard to the window's previous region (⌃⇧`)

Removed: none.

## 7. Steps

**STEP-1 — The rules and FocusClaim's miss**
Files: `macos/App/Features/Workspace/WorkspaceRegion.swift` *(new)*, `macos/App/Platform/FocusClaim.swift`, `macos/ProvenenciaTests/WorkspaceRegionTests.swift` *(new)*, `macos/ProvenenciaTests/PVFieldFocusTests.swift`. Skill: `add-swift-test`.
Do: `WorkspaceRegion`, `Step`, `candidates`, `holding`; the `settled` parameter (doc comment says when it runs); T-1 to T-3.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceRegionTests -only-testing:ProvenenciaTests/PVFieldFocusTests` passes.

**STEP-2 — The region modifiers**
Files: `PVFocusRegion.swift` *(new)*, `macos/App/DesignSystem/README.md`, `WorkspaceRegion.swift`, `WorkspaceSidebar.swift`, `WorkspaceToolbar.swift`, `WorkspaceContent.swift`. Skill: `add-ui-component`.
Do: `pvFocusRegion(_:)` and its README row; the focused value key, `WorkspaceRegionScopes`, its environment key and `workspaceRegion(_:)`; replace each hand stack (Deletes).
Check: builds only (D-10); STEP-4's manual check covers it.

**STEP-3 — The navigator and coordinator**
Files: `WorkspaceRegion.swift`, `macos/App/Features/Workspace/WorkspaceRegionCoordinator.swift` *(new)*, `macos/App/App/WindowCoordinators.swift`, `macos/App/Features/Workspace/WorkspaceLeaveCheck.swift`, `macos/App/Features/Workspace/WorkspaceView.swift`.
Do: the coordinator; `regionFocus` in `WindowCoordinators` and in `environment(_ coordinators:)` (its doc comment's "four objects" becomes five); `showsSheet`; `workspaceRegionNavigator()` on `WorkspaceView` (§6 macOS).
Check: builds; `scripts/test.sh swift -only-testing:ProvenenciaTests/AppLaunchTests -only-testing:ProvenenciaTests/LeaveCommandsTests` still passes (the `WindowCoordinators` and leave-check inits).

**STEP-4 — The menu items**
Files: `macos/App/App/ProvenenciaApp.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: the two keys (Strings); the two buttons (D-7, D-8).
Check: builds; manual check steps 1–4 (keyboard navigation on).

**STEP-5 — On a Mac: keys and keyboard navigation off**
Files: none.
Do: confirm ⌃` and ⌃⇧` reach the items with no System Settings › Keyboard › Keyboard Shortcuts entry taking them (record the macOS version in the PR body); manual check steps 5–6.
Check: each AC line in the PR body.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md`, `docs/deployment-plan/spike-19/keyboard-regions.md`, `deployment-plan.md`, `completed.md`, this plan.
Do: in the **Keyboard regions (S19-25)** paragraph, add: a named region is `pvFocusRegion(_:)`, a window region `workspaceRegion(_:)`; Next and Previous Region (⌃`, ⌃⇧`) go through `WorkspaceRegionCoordinator` and the navigator on `WorkspaceView`, land on the region's first stop by `resetFocus` through `FocusClaim`, pass over a region that does not take the keyboard, count an AppKit first responder as the page, and speak the region's name. In `keyboard-regions.md` **Settled for Spike 19**, add: a region is entered at its first stop, nothing remembered; a region that cannot take the keyboard is passed over (user, 2026-12-18). Then per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-27-next-region.md` reports no errors; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Move the keyboard between the window's regions with Control-backtick."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `macos/ProvenenciaTests/WorkspaceRegionTests.swift` `candidatesSkipTheCurrentRegionAndWrap` *(new)* | `(.page, .next)` → `[.navigation, .toolbar]`; `(.navigation, .next)` → `[.toolbar, .page]`; `(.navigation, .previous)` → `[.page, .toolbar]`; `(.toolbar, .previous)` → `[.navigation, .page]`; `(nil, .next)` → `[.navigation, .toolbar, .page]`; `(nil, .previous)` → `[.page, .toolbar, .navigation]` | AC-1.1–1.5, D-4 |
| T-2 | Swift | same · `holdingFallsBackToThePageForAnAppKitResponder` *(new)* | `(.toolbar, true)` → `.toolbar`; `(nil, true)` → `.page`; `(nil, false)` → nil | AC-1.9, D-1 |
| T-3 | Swift | `macos/ProvenenciaTests/PVFieldFocusTests.swift` `focusClaimReportsHowItSettled` *(new)*; the file's turn helper reads a third turn | `isDone` always false → two writes, then `settled(false)` once on turn 3; false through turn 2, true on turn 3 → `settled(true)`; true from turn 1 → `settled(true)`, one write; no `settled` passed → as `focusClaimWritesOnTheNextTurn` | AC-2.1–2.3, D-3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PVFieldFocusTests`, `PVSidebarNavTests`, `LeaveCommandsTests`, `AppLaunchTests`, `FocusKeeperTests`, `SourcesOutlineHostedTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no brief; the one kit addition is `pvFocusRegion`, which draws nothing
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together), from main's version at landing
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md Keyboard regions paragraph; keyboard-regions.md Settled
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Keyboard navigation on unless a step says off. Use the dogfood project.

1. Open a Source and go Back, so Back has history. Open Sources and put the keyboard on a list row. ⌃`: ring on the Sources row in the sidebar (AC-1.1). ⌃`: Back (AC-1.2). ⌃`: the list header's first button (AC-1.3). ⌃⇧` three times: Back, the sidebar row, the page (AC-1.4).
2. Quit and reopen; before any key, ⌃` (AC-1.5, Next); reopen again, ⌃⇧` (Previous). The View menu lists both items with their keys (AC-1.6).
3. Open a Person's provenance sheet; ⌃`: nothing moves (AC-1.7). Close the project; on Choose file, ⌃`: nothing (AC-1.8).
4. Open a Person page and an Evidence graph; ⌃` round both. Put the keyboard in a Source's Notes, then on the graph's cards; ⌃⇧` from each: Back (AC-1.9). Close and reopen the project, ring in the sidebar, ⌃`: AC-1.10.
5. Keyboard navigation off: AC-2.1, AC-2.2, AC-2.3.
6. VoiceOver on: AC-3.1, AC-3.2.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `resetFocus` lands after FocusClaim's re-write turn, so a reached region counts as not reached | Manual steps 1 and 5; stop condition below |
| `.focusScope` on a region changes Tab order inside it | Manual step 1 Tab check |
| ⌃⇧` arrives as ⌃~ on a US layout and never matches | STEP-5; stop condition below |

**Stop and report if:**

- `resetFocus(in:)` called from the navigator does not move the keyboard into a region's scope on this macOS, or lands only after `settled(false)` has run, so AC-1.2 or AC-1.3 fails (D-2, D-3).
- `@FocusedValue(\.workspaceRegion)` read in the navigator stays nil with the keyboard on a sidebar row, Back or a Sources list row (D-1).
- With nothing focused, the window's first responder is an `NSView` other than its `contentView`, so AC-1.5's ⌃⇧` lands on the toolbar (D-1).
- ⌃⇧` does not reach Previous Region with `.keyboardShortcut("`", modifiers: [.control, .shift])`, or System Settings › Keyboard › Keyboard Shortcuts takes ⌃` or ⌃⇧` by default (D-8).
- With keyboard navigation off, ⌃` into the sidebar lands on the footer's collapse toggle instead of being passed over (AC-2.1).
- With nothing able to take the keyboard, `resetFocus` clears the keyboard from where it was (AC-2.3).
- Moving the hand stacks onto `workspaceRegion(_:)` changes Tab order or the VoiceOver groups (D-9).

## 12. Open questions

None.

## 13. PR

**Title:** S19-27 — Next Region
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the macOS version STEP-5 ran on; `Plan: docs/deployment-plan/spike-19/prs/S19-27-next-region.md`.
