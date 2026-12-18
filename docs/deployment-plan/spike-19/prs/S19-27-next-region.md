# S19-27 — Next Region

**Status:** Landed in #1333 (2026-12-18)
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: two menu bar items, the focus ring the landed stop already draws, and a spoken name; nothing is drawn around a region (user, 2026-12-16; S19-D11 descoped))
**Board:** —
**Depends on:** S19-25 (landed [#1324](https://github.com/Jake-Robins-Studios/provenencia/pull/1324))
**Blocks:** S19-19 (it reuses `pvFocusRegion(_:)`; user, 2026-12-18)
**Branch:** `s19-27-next-region` (exists, draft [#1333](https://github.com/Jake-Robins-Studios/provenencia/pull/1333); continue on it)
**Version bump:** minor (0.97.3 → 0.98.0, already on the branch) — two new commands in the menu bar ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "The window has three keyboard regions, moved between with ⌃`"; [keyboard regions § Settled](../keyboard-regions.md#settled-for-spike-19); [`macos-client-patterns.md`](../../../macos-client-patterns.md) "Keyboard regions (S19-25)"; [S19-25 plan](S19-25-tab-stays-in-region.md) (D-2, D-3, D-7); ship log [`S19-27-next-region.ship.md`](S19-27-next-region.ship.md) USR-1
**Planned:** 2026-12-18 against branch `s19-27-next-region` @ `659bec448` (`main` @ `d67680c31`)
**Landed:** Differences from the plan: `pvRegionEntry(rank:)` takes an `Int?` (default 0) so Promote's first row marks rank 0 and the others none, and a nil rank marks nothing; `PVInlineEdit` clears the rank for its display and trailing slots as well as its editing branch, so the mark reaches only the pencil; the evidence graph header's hidden measuring copy marks nothing (`marksEntry: false`), so each rank has one view; `scripts/check-region-entries.py` counts a kit file that goes through `pvFieldFocus` or `PVFieldFocusModifier` as applying the point (`PVSelect` applies `.focusable(!isDisabled)` and takes the point through the modifier); the Current state and Deletes rows name the deleted coordinator by file name, since `check-plan-docs.py` fails on a path that no longer exists; `L10n.Workspace.focusOmnibar` (the menu item's string name) stays, so STEP-2's `rg focusOmnibar` finds it; `sourceTypePage` also lists `SourceTypePageView.swift` (its rank-2 Label field, STEP-4).
**Review:** [`S19-27-next-region.review.md`](S19-27-next-region.review.md) — Refresh 2026-12-18: Fits with changes; Ready with changes (2 rounds, all answered)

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

The View menu's **Next Region** (⌃`) and **Previous Region** (⌃⇧`) move the keyboard sidebar → toolbar → page and round (or back), landing on the region's **entry stop**: a control the region marks with the kit's `pvRegionEntry(rank:)`. The stop shows the focus ring it already draws, and VoiceOver says the region's name ("Navigation", "Toolbar", "Page"). A region whose marked stops all refuse the keyboard is passed over (user, 2026-12-18).

**Why now.** Bar 11's second clause: one key leaves a long page ([keyboard regions](../keyboard-regions.md#choosing-a-shortcut-notes-2026-12-05-undecided)). The branch's first landing, `resetFocus(in:)` on each region's focus scope, never moves focus on macOS: the manual check saw focus leave the list row and land nowhere (ship log USR-1), and a hosted probe confirmed that `resetFocus(in:)` moves nothing, with or without `prefersDefaultFocus`, while a `@FocusState` write lands every time. So every region names its entry stop, each page kind included (user, 2026-12-18), and a lint check plus the `add-workspace-place` skill keep a new page from forgetting (user, 2026-12-18).

**What stays.** Tab order, the sidebar's one stop and its cursor, ⌘K, ⌘[ and ⌘], and every page look as they are. ⌃Tab is not bound. The menu items, coordinator, region reading, `FocusClaim`'s `settled`, the announcement and T-1 to T-3 already on the branch stay.

## 2. User stories

**US-1.** As a researcher using the keyboard, I press ⌃` to reach the next part of the window, so that I leave a long page in one key.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Keyboard navigation on; Sources list open, keyboard on a list row; ⌃` | Ring on the sidebar's selected row (the Sources row); the page still shows Sources |
| AC-1.2 | Ring in the sidebar, with history to go back to; ⌃` | Ring on Back |
| AC-1.10 | Project just opened (Back and Forward off); ring in the sidebar; ⌃` | Keyboard in the search field |
| AC-1.3 | Keyboard anywhere in the toolbar (the search field included); ⌃` | Ring on the page's entry stop (D-11); on the Sources list, "Add Source" |
| AC-1.4 | Keyboard on the page; ⌃⇧` | The toolbar's entry (AC-1.2, AC-1.10); again → the sidebar's selected row; again → the page's entry |
| AC-1.5 | Nothing has the keyboard (window just opened, or after a click on empty page space); ⌃` / ⌃⇧` | ⌃` → the sidebar's selected row; ⌃⇧` → the page's entry |
| AC-1.6 | View menu | "Next Region ⌃`" and "Previous Region ⌃⇧`" after "Focus Search" |
| AC-1.7 | A sheet is up (a Person's provenance sheet, the Name sheet on a card); ⌃` | Nothing moves; the sheet keeps the keyboard |
| AC-1.8 | Choose file screen (no project open); ⌃` | Nothing happens |
| AC-1.9 | Keyboard in a page's text area (a Source's Notes) or on the Evidence graph's cards; ⌃⇧` | The toolbar's entry: the page counts as the region holding the keyboard |
| AC-1.12 | ⌘K anywhere, a sheet up included | The search field takes the keyboard, as before this PR; nothing is spoken |
| AC-1.11 | Keyboard navigation on; each page kind in D-11; keyboard in the search field; ⌃` | Ring on that page's rank-0 stop, or its next rank when rank 0 is absent or disabled |

**US-2.** As a researcher with keyboard navigation off, ⌃` still gets me somewhere useful.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Keyboard navigation off; keyboard on a Sources list row; ⌃` | The sidebar is passed over; the search field takes the keyboard |
| AC-2.2 | Keyboard navigation off; keyboard in the search field; ⌃` | The Sources table takes the keyboard (rank 1) |
| AC-2.3 | Keyboard navigation off; a Source page (its entry is a button); keyboard in the search field; ⌃` | Page and sidebar are passed over; the keyboard stays in the search field, nothing is spoken |

**US-3.** As a VoiceOver user, I hear which region I reached.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | VoiceOver on; ⌃` lands in the toolbar | "Toolbar" is spoken (its order against VoiceOver's own reading of the stop is the system's) |
| AC-3.2 | A region passed over (US-2) | Only the region reached is spoken; none when nothing was reached |

**US-4.** As the next developer adding a page, I cannot ship it without an entry stop.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A new `case` arm in `WorkspaceDestinationHost.destination(for:)` with no row in the check's table | `scripts/lint.sh` fails on `region-entries`, naming the arm and the skill step |
| AC-4.2 | A file listed in `ENTRY_FILES` holds no `pvRegionEntry(` | `region-entries` fails, naming the arm and the file |

## 3. Scope

| In | Covered by |
| --- | --- |
| Kit entry mark: `PVRegionEntry`, its environment values, `pvRegionEntry(rank:)`, `pvRegionEntryPoint()` at the kit's focus points; `PVListPageHeader`'s Add marks rank 0 | STEP-1 |
| The navigator lands by writing its `@FocusState` entry through `FocusClaim`, rank by rank; the focus scopes, `WorkspaceRegionScopes` and `resetFocus` go | STEP-2, T-4 |
| ⌘K through the navigator; `OmnibarFocusCoordinator` goes | STEP-2, D-12 |
| Sidebar and toolbar entries | STEP-3, AC-1.1, AC-1.2, AC-1.10, AC-2.1 |
| Every page kind's entries (D-11) | STEP-4, AC-1.3, AC-1.11, AC-2.2, AC-2.3 |
| `scripts/check-region-entries.py` *(new)* in `lint.sh`; the `add-workspace-place` step | STEP-5, AC-4.1, AC-4.2 |
| Docs: patterns paragraph, `keyboard-regions.md`, the map, `completed.md` | STEP-6 |

| Out | Home |
| --- | --- |
| A window region remembering the control it last had | not planned (user, 2026-12-18); S19-19's graph sections remember theirs |
| The graph page's inner sections, ⌃Tab | S19-19 (on `pvFocusRegion(_:)`) |
| The AppKit canvas, a text area or a PDF viewport as an entry stop | not planned: an `@FocusState` mark cannot reach an AppKit responder, and AppKit landing stays out of SwiftUI regions (user, 2026-12-18) |
| A breadcrumb as the toolbar's entry | not planned: Back, Forward and the search field cover every state (AC-1.10) |
| A drawn cue around a region; a "Regions" rotor | not planned (user, 2026-12-16; [keyboard regions](../keyboard-regions.md#how-macos-does-this-the-idiomatic-shape)) |
| A sheet guard on ⌘[, ⌘] and ⌘K; rebinding the keys in the app | not planned (the leave check answers every `pvSheet`; System Settings › Keyboard › App Shortcuts rebinds a menu item) |
| A hosted test that walks the regions | not planned: D-10 |

## 4. Current state

The branch holds the first landing. Rows marked **branch** are on `s19-27-next-region` only.

| Area | Where | Today |
| --- | --- | --- |
| Regions, navigator | **branch** `macos/App/Features/Workspace/WorkspaceRegion.swift` | `WorkspaceRegion`, `candidates`, `holding`, `keyWindowHasAppKitResponder`, `FocusedValues.workspaceRegion`, `WorkspaceRegionScopes` + env key, `WorkspaceRegionModifier` (`.focusScope(scopes[region])`), `WorkspaceRegionNavigator` (`@Namespace` ×3, `@Environment(\.resetFocus)`, `advance` writes `resetFocus(in:)`). The write lands nowhere (USR-1) |
| Kit region | **branch** `macos/App/DesignSystem/Components/FocusRegion/PVFocusRegion.swift` `pvFocusRegion(_:)` | Section, group, name. Stays |
| Coordinator, menu, strings, `showsSheet`, `FocusClaim.settled`, T-1–T-3 | **branch** `WorkspaceRegionCoordinator.swift`, `ProvenenciaApp.swift`, `L10n.swift`, `WorkspaceLeaveCheck.swift`, `FocusClaim.swift`, `WorkspaceRegionTests.swift`, `PVFieldFocusTests.swift` | Correct; stay |
| Sidebar stop | `macos/App/Features/Workspace/WorkspaceSidebar.swift` `navContainer` (`.focusable(interactions: .activate)`), `@FocusState navFocused` | Lands by Tab only |
| Toolbar stops | `macos/App/Features/Workspace/WorkspaceToolbar.swift` `HistoryNavControl` (Back, Forward; `.disabled(!enabled)`), the omnibar `PVInput` (`focused: $omnibarFocused`) | ⌘K writes `omnibarFocused`. Back/Forward: a plain-style `Button` with no focus binding; it draws the system focus effect (no `.focusEffectDisabled`), the stop S19-25's Tab reaches |
| Destinations | `macos/App/Features/Workspace/WorkspaceDestinationHost.swift` `destination(for:)` | Ten arms: `sourcesList`, `sourcePage`, `sourceGraph`, `sourcePromote`, `metadata`, `sourceTypes`, `sourceTypePage`, `properties`, `conclusionList`, `conclusionDetail` |
| Kit focus points | `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift` `pvFieldFocus(_:returnAction:alwaysFocusable:)`, `PVFieldFocusModifier`; `PVIconButton.swift`; `PVTable.swift` (row list `.focusable()`, `.focused($isFocused)`); `PVNativeListBehavior.swift` (`.focused($isFocused)`); `PVInlineEdit.swift` (resting pencil, a `PVIconButton`) | Each applies `.focused` on an inner view, which a mark applied outside cannot reach |
| Page stops | D-11's files | Survey 2026-12-18: each page's first controls, ranked in D-11 |
| ⌘K | `OmnibarFocusCoordinator.swift` `focusOmnibar()`; `ProvenenciaApp` Focus Search; `WorkspaceToolbar` `.onChange(of: omnibarFocus.focusGeneration)` sets `omnibarFocused = true` | A second menu-to-focus bridge beside `WorkspaceRegionCoordinator` |
| Lint | `scripts/lint.sh` `run …` lines; `scripts/route-reviewers.py --check-folders` | Precedent: a check that fails when a new folder is neither routed nor exempt |

**Precedent.** ⌘K: `OmnibarFocusCoordinator` and a `@FocusState` write through `FocusClaim`. The check: `route-reviewers.py --check-folders` (a table in the script, a failure that names what to add).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The region holding the keyboard is unchanged: the focused value, else `.page` for an AppKit first responder, else nil. | Branch code; T-2. | — |
| D-2 | A region is entered by writing the navigator's `@FocusState entry: PVRegionEntry?`; the binding, the region id and the mark's rank reach the kit's focus points through the environment (Codebase fit). | `resetFocus(in:)` moves nothing on macOS; `@FocusState` writes land, through the environment, beside a view's own `.focused` (USR-1; probe 2026-12-18). | AppKit `makeFirstResponder` (user, 2026-12-18). |
| D-3 | The walk tries ranks 0–2 of each candidate region through `FocusClaim.claim(write:isDone:settled:)`, `isDone` = the region holding the keyboard is the target; after the last miss nothing changes or is spoken. A newer request ends an older walk. | A write to an unmarked or refused stop leaves focus put (probe); a region-level `isDone` accepts SwiftUI landing on a neighbor. | One stop per region — no keyboard-navigation-off fallback. |
| D-4 | Candidates, sheet guard, menu, keys, announcement: as on the branch (`candidates`, `showsSheet`, `CommandGroup(after: .sidebar)`, ⌃` / ⌃⇧`, `AccessibilityAnnouncement.post` from `settled(true)`). | Unaffected by USR-1. | — |
| D-5 | One mark, `.pvRegionEntry(rank:)`, on a control at the page's call site. The kit's focus points apply it with `.pvRegionEntryPoint()`: `pvFieldFocus` (its nil-handle path adds the point only, no `.focusable()`), `PVFieldFocusModifier`, `PVIconButton`, `PVTable`'s row list, `PVNativeListBehavior`'s list, `PVHelpIcon`, `PVShowMoreRow`, `PVRetryCallout`, `pvReturnActivation`. A point clears the rank for its subtree; `PVInlineEdit` clears it for its editing branch. A list is marked on `PVTable(…)` or outside `.pvNativeListBehavior(…)`; a feature's bare focusable (`navContainer`, `HistoryNavControl`'s `Button`) applies the point itself. | The kit already applies `.focused` at these points; an outer one cannot reach an inner focusable. | `regionEntryRank:` parameters — a second way to mark. |
| D-6 | Sidebar: `navContainer` rank 0. Toolbar: Back 0, Forward 1, the omnibar `PVInput` 2. | First stop that takes the keyboard in each state, keyboard navigation off included (AC-2.1). | Breadcrumbs (Out). |
| D-7 | The entry types live in the kit, keyed by a `String` region id; `WorkspaceRegion` becomes `String`-backed. | Kit components mark stops and cannot name a Features type. | — |
| D-8 | Mark a control, never a container of two focus points; one mark per rank per page. `PVListPageHeader`'s Add takes rank 0 (doc comment), so such a page marks from rank 1. Promote marks the first row of its first section: `PromoteAlignmentRow.isEntry: Bool` *(new)*, true for `model.flow.sections(kinds: model.sectionKinds).first?.rows.first?.id`. | Two views with one value leave SwiftUI to choose. | — |
| D-9 | `scripts/check-region-entries.py` *(new)*, run by `lint.sh` as `region-entries`. Pages: reads `WorkspaceDestinationHost.swift` from `private func destination(for presentation:` to the next four-space `}`, arm names from `case .<name>` (before `(` or `:`); fails on an arm with no `ENTRY_FILES` row ("<arm>: mark its entry stops with pvRegionEntry(rank:) and add its files to ENTRY_FILES — add-workspace-place, Keyboard regions and title"), a listed file with no `pvRegionEntry(`, or a row with no arm. Kit: fails on a file under `DesignSystem/Components/` applying `.focused(` or `.focusable(` (not `false`) with no `pvRegionEntryPoint`, unless in `KIT_EXEMPT` (`PVConfirm.swift`, `PVFormDialog.swift`: sheets). | The user's ask: neither a new page nor a new control can forget (user, 2026-12-18); the shape of `--check-folders`. | A runtime assertion. |
| D-10 | No hosted region-walk test; T-1–T-3 stay; the key moves are the manual check. | A landing needs a key window, and making the test app active takes the keyboard from the researcher during every gate run. | A hosted test with `NSApp.activate`. |
| D-11 | Page entries: the table below. Rank 1 or 2 is the first stop that takes the keyboard with keyboard navigation off, where the page has one. | Survey of each page's first stops (2026-12-18); the composer is marked under its freeze as work S19-27 needs (user, 2026-12-18). | — |
| D-12 | ⌘K goes through the navigator: `Request.move` is `.step(Step)` or `.entry(PVRegionEntry)`; Focus Search calls `regionFocus.focus(.searchField)` (toolbar, rank 2), written once through `FocusClaim`, with no walk, sheet check or announcement, as ⌘K behaves today. `omnibarFocused` stays the field's own state for its results reader. | One menu-to-focus bridge; S19-22's Graph menu plugs in. | Two coordinators writing one field. |

**D-11 page entries**

| Arm | Rank 0 | Rank 1 | Rank 2 |
| --- | --- | --- | --- |
| `sourcesList` | Add Source (kit header) | the Sources table (`SourcesListView`'s `.pvNativeListBehavior`) | — |
| `sourcePage` | title `PVInlineEdit` (`SourcePageIdentityHeader`) | — | — |
| `sourceGraph` (cards) | Promote all (`EvidenceGraphHeader.promoteAllButton`) | Jump to Source page (`jumpToSourcePageButton`) | — |
| `sourceGraph` (Citation composer) | the Citation label field (`CitationComposerEvidenceColumn.labelField`; passed over while its panel is the closed one) | — | — |
| `sourcePromote` | first row's target `PVSelect` (D-8) | Map rest (`mapRest`) | — |
| `metadata`, `sourceTypes` | Add (kit header) | the `PVTable` in `VocabularyListPane` | — |
| `sourceTypePage` | Copy (`SourceTypePageHeader`) | Delete (same) | Label `PVInput` (`SourceTypePageView`) |
| `properties` | New property (kit header) | search `PVInput` | the `PVTable` |
| `conclusionList` | the `PVList` (`ConclusionListPage`) | — | — |
| `conclusionDetail` | research-label Add or pencil, whichever shows (`ConclusionDetailPage`) | the section switcher (Person only) | — |

**`ENTRY_FILES`**: `sourcesList` → `Features/Sources/SourcesListView.swift`; `sourcePage` → `Features/Sources/SourcePageIdentityHeader.swift`; `sourceGraph` → `Features/EvidenceGraph/EvidenceGraphHeader.swift`, `Features/CitationComposer/CitationComposerEvidenceColumn.swift`; `sourcePromote` → `Features/Promote/PromoteView.swift`; `metadata`, `sourceTypes` → `Features/CatalogVocabulary/VocabularyListPane.swift`; `sourceTypePage` → `Features/SourceTypes/SourceTypePageHeader.swift`; `properties` → `Features/Properties/PropertiesView.swift`; `conclusionList` → `Features/Conclusions/ConclusionListPage.swift`; `conclusionDetail` → `Features/Conclusions/ConclusionDetailPage.swift`.

**Rules this plan bends.** None. The working rule's "sidebar → toolbar → page" stands; its "the kit's page layouts make every page get them without asking" covers sections, not entries, which each page names (user, 2026-12-18).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `macos/App/DesignSystem/Components/FocusRegion/PVRegionEntry.swift` *(new)*: `struct PVRegionEntry: Hashable { let region: String; let rank: Int; static let ranks = 0..<3 }` (`WorkspaceRegion.swift` adds `static let searchField = PVRegionEntry(region: "toolbar", rank: 2)`); environment keys (default nil) `pvRegionEntryFocus: FocusState<PVRegionEntry?>.Binding?`, `pvRegionEntryRegion: String?`, `pvRegionEntryRank: Int?`; `View.pvRegionEntry(rank: Int = 0)` (sets the rank); `View.pvRegionEntryPoint()` (with all three set: clears the rank for its content and applies `.focused(binding, equals:)`; otherwise the view unchanged, by `if let`) | kit | `PVFieldFocus` | That is one field's handle; this is a region's ranked stops |
| `.pvRegionEntryPoint()` in `pvFieldFocus`, `PVFieldFocusModifier`, `PVIconButton`, `PVTable` (row list), `PVNativeListBehavior` (list); `PVInlineEdit` sets `pvRegionEntryRank` nil on its editor | kit | the `.focused` each already applies | D-5 |
| `PVListPageHeader` Add: `.pvRegionEntry(rank: 0)`; `Add`'s doc comment: "the page's region entry, rank 0" | mark | — | D-8 |
| `WorkspaceRegion: String`; `workspaceRegion(_:)` sets `\.pvRegionEntryRegion` to `rawValue` | change | branch | D-7 |
| `WorkspaceRegion.Attempt: Equatable { let region: WorkspaceRegion; let rank: Int }` *(new)*; `WorkspaceRegion.attempts(from: WorkspaceRegion?, step: Step) -> [Attempt]` *(new)*: `candidates(from:step:)`, each with `PVRegionEntry.ranks` in order | func | `candidates` | D-3; the walk's list, pure so T-4 tests it |
| `WorkspaceRegionCoordinator`: `Request { let move: Move; let generation: Int }`, `move(_ step:)` and `focus(_ entry: PVRegionEntry)` *(new)* | change | branch; `OmnibarFocusCoordinator` | D-12 |
| `WorkspaceRegionNavigator`: `@FocusState private var entry: PVRegionEntry?`, `.environment(\.pvRegionEntryFocus, $entry)`; `advance` walks `attempts` | change | branch | D-2, D-3 |
| `scripts/check-region-entries.py` *(new)*, `lint.sh` `run region-entries` and its header line | lint | `route-reviewers.py --check-folders` | D-9 |
| `add-workspace-place` SKILL.md: the checklist's "Page layout" line gains "; entry stops marked with `pvRegionEntry(rank:)`, the page's files in `ENTRY_FILES`"; the **Keyboard regions and title** paragraph gains: every page of a place marks its first stops with `.pvRegionEntry(rank:)` on a control (rank 0 the stop a researcher starts at, usually the first, then the first that takes the keyboard with keyboard navigation off; a page wearing `PVListPageHeader` with Add starts at rank 1) and adds its files to `ENTRY_FILES` in `scripts/check-region-entries.py` *(new)* | skill | those two lines | One place in the skill for region rules |
| `add-ui-component` SKILL.md checklist line "a new control takes it through `pvFieldFocus`" gains "; a control that applies `.focused` itself also applies `.pvRegionEntryPoint()` there"; `DesignSystem/README.md` § Interaction state gains the same sentence | guides | those lines | The kit half of the user's guard |


**Builds on.** The branch's navigator, coordinator and `FocusClaim.settled`; ⌘K's `@FocusState` write; `--check-folders`.
**Deletes.** `OmnibarFocusCoordinator.swift`, `WindowCoordinators.omnibarFocus` and its `.environment`, `WorkspaceToolbar`'s `@Environment(OmnibarFocusCoordinator.self)` and its `.onChange(of: omnibarFocus.focusGeneration)`; `WorkspaceRegionScopes`, its environment key and `workspaceRegionScopes`; the three `@Namespace`s, `@Environment(\.resetFocus)` and `.focusScope` in `WorkspaceRegion.swift`; the `resetFocus` wording in `macos-client-patterns.md` and in the map's S19-27 scope entry (STEP-6).
**Next adds.** A new page: its marks and its `ENTRY_FILES` files (the skill says so); a kit control with its own focusable applies `.pvRegionEntryPoint()` where it applies `.focused`. S19-22's Graph menu sends `regionFocus` requests. S19-19's graph sections use `pvFocusRegion(_:)` and set no `pvRegionEntryRegion`, so marks inside them still enter the page.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Entry write lands on the sidebar | `navContainer` gains focus | `.onChange(of: navFocused)` sets the cursor, as Tab does (`navFocused` and `entry` both read true: probe) |
| Page mid-load or empty (spinner, empty state) | no mark on screen | Every rank misses; passed over (D-3) |
| Rank-0 button disabled (Add while adding, Copy) | that page | Next rank (D-3) |

### Scale

None — three regions, three ranks.

### Edges

- **Assumptions.** A write to a stop no view carries leaves focus unchanged (probe; stop condition). One value per page (D-8). A walk is at most six attempts of three main-queue turns; a key typed in the search field meanwhile can lose to a later attempt's write, accepted (milliseconds).
- **Neighbors.** Keyboard navigation off: buttons refuse, lists and fields take it (D-11 ranks). An AppKit first responder on the page: D-1.
- **Removed inputs; real data; untrusted size.** None — no data.

### Schema · Go core · FFI

None — Swift and one Python check.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Entry mark | `pvRegionEntry(rank:)`, `pvRegionEntryPoint()` | `PVRegionEntry.swift` *(new)* | Draws nothing; FocusRegion's README row names both |
| Navigator | `WorkspaceRegionNavigator` | `WorkspaceRegion.swift` | `advance(_ rest: ArraySlice<WorkspaceRegion.Attempt>, generation:)` over `attempts(from:step:)`; `write` sets `entry = PVRegionEntry(region: attempt.region.rawValue, rank: attempt.rank)`; a `.entry` request writes its entry once through `FocusClaim` (D-12); `settled(true)` speaks and ends the walk |

### Strings

None new; removed: none.

## 7. Steps

**STEP-1 — The kit entry mark**
Files: `PVRegionEntry.swift` *(new)*, `PVFieldFocus.swift`, `PVIconButton.swift`, `PVTable.swift`, `PVNativeListBehavior.swift`, `PVInlineEdit.swift`, `PVHelpIcon.swift`, `PVShowMoreRow.swift`, `PVRetryCallout.swift`, `PVReturnActivation.swift`, `PVListPageHeader.swift`, `macos/App/DesignSystem/README.md`, `.agents/skills/add-ui-component/SKILL.md`. Skill: `add-ui-component`.
Do: the types and modifiers (Codebase fit); the focus points (D-5); the header's Add mark and doc comment; the README row and Interaction state sentence; the `add-ui-component` line.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVTableSelectionTests -only-testing:ProvenenciaTests/PVListTests -only-testing:ProvenenciaTests/PVFieldFocusTests` passes (builds every caller).

**STEP-2 — The navigator writes entries**
Files: `WorkspaceRegion.swift`, `WorkspaceRegionCoordinator.swift`, `ProvenenciaApp.swift`, `WindowCoordinators.swift`, `WorkspaceToolbar.swift`, `OmnibarFocusCoordinator.swift` (deleted) (`WorkspaceView.swift` keeps its `.workspaceRegionNavigator()`).
Do: `WorkspaceRegion: String`; `Attempt`, `attempts` and T-4; D-12; the `workspaceRegion(_:)` doc comment says "takes the navigator's moves into its marked entry stops"; the region modifier sets `pvRegionEntryRegion`, drops `.focusScope`; the navigator's `entry` and walk (D-2, D-3); Deletes.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceRegionTests -only-testing:ProvenenciaTests/PVFieldFocusTests` passes; `rg 'resetFocus|WorkspaceRegionScopes|focusScope|OmnibarFocusCoordinator|focusOmnibar' macos/App macos/ProvenenciaTests` prints nothing; `-only-testing:ProvenenciaTests/AppLaunchTests -only-testing:ProvenenciaTests/LeaveCommandsTests` pass.

**STEP-3 — Sidebar and toolbar entries**
Files: `WorkspaceSidebar.swift`, `WorkspaceToolbar.swift`.
Do: D-6: `.pvRegionEntry(rank:)` with `.pvRegionEntryPoint()` on `navContainer` and on `HistoryNavControl`'s `Button` (a new `let entryRank: Int`, Back 0, Forward 1); `.pvRegionEntry(rank: 2)` on the omnibar `PVInput`.
Check: builds; manual steps 1 and 5.

**STEP-4 — Page entries**
Files: D-11's files (Entry marks).
Files also: `Features/SourceTypes/SourceTypePageView.swift` (rank 2). Do: each mark at its rank (D-11; the Properties search is `listToolbar`'s `PVInput`); Promote's `isEntry` (D-8).
Check: builds; manual step 7.

**STEP-5 — The check and the skill**
Files: `scripts/check-region-entries.py` *(new)*, `scripts/lint.sh`, `.agents/skills/add-workspace-place/SKILL.md`.
Do: D-9 with `ENTRY_FILES`; the skill lines (Codebase fit).
Check: `scripts/lint.sh` PASS; then, uncommitted, delete `ConclusionListPage.swift`'s mark and add a `case .zz: EmptyView()` arm (do not build): `python3 scripts/check-region-entries.py` fails naming both; revert.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md`, `docs/deployment-plan/spike-19/keyboard-regions.md`, `deployment-plan.md`, `docs/deployment-plan/spike-19/completed.md`, `docs/ideas/multiple-windows-and-sync.md`, this plan.
Do: in `macos-client-patterns.md` **Keyboard regions (S19-25)**, replace "it lands on the region's first stop by `resetFocus(in:)` through `FocusClaim` (whose `settled` reports whether the claim landed), passes over a region that does not take the keyboard" with "it lands on the region's entry stop by writing its `@FocusState` through `FocusClaim` (whose `settled` reports whether the claim landed), rank by rank, and passes over a region whose stops all refuse; every region and page marks its stops with `pvRegionEntry(rank:)`, the kit's focus points apply it (`pvRegionEntryPoint()`), and `scripts/check-region-entries.py` *(new)* fails on a destination with none". In the map's S19-27 scope entry (the **Planned** line), replace "landing is `resetFocus` through `FocusClaim`, which reports" with "landing writes the navigator's `@FocusState` to the region's marked entry stops (`pvRegionEntry(rank:)`) through `FocusClaim`, which reports". In the map's S19-27 **Ships** line, "landing on each region's first stop" becomes "landing on each region's marked entry stop". `keyboard-regions.md` line 28's claim that `.focusScope` with `.prefersDefaultFocus` / `.defaultFocus` decides the stop is replaced with: "`resetFocus(in:)` moves nothing on macOS (S19-27); a region is entered by a `@FocusState` write to its marked entry stops". `keyboard-regions.md` Settled, S19-27 bullet: "entered at its marked entry stop" for "entered at its first stop". Mentions of `OmnibarFocusCoordinator` in the map's working rule, `keyboard-regions.md` and `docs/ideas/multiple-windows-and-sync.md` name `WorkspaceRegionCoordinator` instead. `docs/deployment-plan/spike-19/completed.md`'s S19-27 paragraph: "landing on the region's first stop that takes the keyboard" becomes "landing on the region's marked entry stop", plus "every page marks its entry stops, and a lint check fails on a page with none".
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-27-next-region.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceRegionTests` `candidatesSkipTheCurrentRegionAndWrap` (branch) | unchanged | AC-1.1–1.5 |
| T-2 | Swift | same · `holdingFallsBackToThePageForAnAppKitResponder` (branch) | unchanged | AC-1.9, D-1 |
| T-3 | Swift | `PVFieldFocusTests` `focusClaimReportsHowItSettled` (branch) | unchanged | D-3 |
| T-4 | Swift | `WorkspaceRegionTests` `walkTriesEveryRankOfARegionBeforeTheNext` *(new)* | `attempts(from: .toolbar, step: .next)` == `[Attempt(.page, 0), (.page, 1), (.page, 2), (.navigation, 0), (.navigation, 1), (.navigation, 2)]`; from nil `.previous` starts `(.page, 0)` and has nine | D-3 |
| T-5 | lint | `scripts/check-region-entries.py` *(new)* on the tree | passes; STEP-5's two breaks fail | AC-4.1, AC-4.2 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PVTableTests`, `PVListTests`, `PVSidebarNavTests`, `SourcesOutlineHostedTests`, `FocusKeeperTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf); the orchestrator's one full run on the head merged with main prints gate: PASS
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none new
- [ ] Sweep: `resetFocus`, `WorkspaceRegionScopes`, `workspaceRegionScopes`, `OmnibarFocusCoordinator`, `focusOmnibar`, `PVRegionStop` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `docs/deployment-plan/spike-19/` and `macos/` with no hit outside this plan, its review log and ship log; `scripts/check-guidance-names.py` passes
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory — no brief; `pvRegionEntry` draws nothing
- [ ] Version bump as the header says — already on the branch; re-check against main's version at landing
- [ ] This plan: Status → Landed in #1333 (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: the S19-27 paragraph as STEP-6 says
- [ ] Domain doc updated: macos-client-patterns.md Keyboard regions; keyboard-regions.md Settled; add-workspace-place
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Keyboard navigation on unless a step says off. Use the dogfood project. Record the macOS version.

1. Open a Source and go Back. Open Sources, keyboard on a list row. ⌃`: ring on the Sources row in the sidebar (AC-1.1). ⌃`: Back (AC-1.2). ⌃`: "Add Source" (AC-1.3). ⌃⇧` three times: Back, the sidebar row, "Add Source" (AC-1.4).
2. Quit and reopen; before any key, ⌃` (AC-1.5); reopen again, ⌃⇧`. The View menu lists both items with their keys (AC-1.6).
3. A Person's provenance sheet up; ⌃`: nothing moves (AC-1.7). Close the project; on Choose file, ⌃`: nothing (AC-1.8).
4. Keyboard in a Source's Notes, then on the graph's cards; ⌃⇧` from each: Back (AC-1.9). Close and reopen the project, ring in the sidebar, ⌃`: the search field (AC-1.10).
5. Keyboard navigation off: AC-2.1, AC-2.2, AC-2.3.
6. VoiceOver on: AC-3.1, AC-3.2.
7. From the search field, ⌃` on each page kind in D-11: the ring lands on its rank-0 stop (AC-1.11). On the Sources list, add a Source (Add Source, then save) so a toast shows, go back to the list, keyboard in the search field, then ⌃` within 5 s: "Add Source", not the toast's Dismiss. Scroll Promote and a long Place page to the bottom, then press ⌃` from the search field: the page scrolls and the ring is on screen. Scroll a long Place page halfway, click a field there while the keyboard is in the sidebar, then Tab: the page does not move.
8. ⌘K from a page, from the sidebar and with a Person's provenance sheet up: the search field takes the keyboard as before, nothing is spoken (AC-1.12).
9. Confirm ⌃` and ⌃⇧` are not taken in System Settings › Keyboard › Keyboard Shortcuts.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A focus point added in STEP-1 misses a kit control D-11 marks | Manual step 7; stop condition |
| A mark beside a view's own `.focused` (the omnibar, `navContainer`) changes that view's focus behavior | Manual steps 1, 4; probe says both read true |

**Stop and report if:**

- A write of `entry` to a stop that is on screen and enabled does not move the keyboard there with keyboard navigation on (D-2), or a write to a stop no view carries clears the keyboard from where it was (D-3, AC-2.3).
- A mark in D-11 does not land because its control applies `.focused` somewhere D-5 does not list: name the control and where.
- Back or Forward holds the keyboard with no ring drawn: adding one is chrome (a brief).
- `@FocusedValue(\.workspaceRegion)` stays nil after a landing, so `isDone` never holds (D-1).
- ⌃⇧` does not reach Previous Region, or macOS takes ⌃` or ⌃⇧` by default.
- A page in D-11 shows two views with one `PVRegionEntry` value (D-8).

## 12. Open questions

None.

## 13. PR

Continue [#1333](https://github.com/Jake-Robins-Studios/provenencia/pull/1333) (draft) on `s19-27-next-region`.
