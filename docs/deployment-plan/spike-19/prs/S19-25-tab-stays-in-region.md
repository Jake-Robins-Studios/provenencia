# S19-25 — Tab stays in its region

**Status:** Landed in #1324 (2026-12-17)
**Spike / slice:** Spike 19 · Slice 5 — Keyboard
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: focus sections draw nothing, and the sidebar row the arrows reach shows the kit's standard focus ring, `pvFocusRing`, with no board (user, 2026-12-17))
**Board:** —
**Depends on:** —
**Blocks:** S19-27, S19-19
**Branch:** `s19-25-tab-stays-in-region`
**Version bump:** minor (0.93.1 → 0.94.0 at planning) — Tab and the arrow keys work differently in the window, a change in what the app does ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** working rule "The window has three keyboard regions, moved between with ⌃`"; [keyboard regions](../keyboard-regions.md); [`macos-client-patterns.md` §9](../../../macos-client-patterns.md#9-window-widths-regular-and-wide) (`FocusKeeper`, Wide rule 5); S19-25 and S19-26 scope entries in the map
**Planned:** 2026-12-17 against `main` @ `6625a7d`
**Landed:** `main` was 0.95.1, so the bump is 0.95.1 to 0.96.0 (the header's 0.93.1 to 0.94.0 was stale). Otherwise none: no difference from the plan.
**Review:** [`S19-25-tab-stays-in-region.review.md`](S19-25-tab-stays-in-region.review.md) — Fits with changes; Ready with changes (1 round)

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

With macOS keyboard navigation on, Tab stops wandering across the window. The sidebar, the toolbar and the page are three regions; Tab finishes one before it moves to the next. The sidebar's rows are one Tab stop: ↑ and ↓ move the focus ring between rows and Return or Space opens the row. Inside a page, the kit's page layouts make their header, columns and list areas sections, so on the Person page Tab finishes the header before the section body. VoiceOver names the three regions "Navigation", "Toolbar" and "Page", and every page title is a heading.

**Why now.** Bar 11's first clause, and the window regions S19-27 (Next Region) and S19-19 (the graph's sections) nest inside. Raised 2026-12-05 ([keyboard regions](../keyboard-regions.md#the-problem)): from **Persons** in the sidebar, Tab jumps to the Person page's third row.

**What stays.** With keyboard navigation off, nothing changes: the sidebar takes no Tab stop, as today. Clicks, the selected row's look, collapsed mode, counts and the collapse toggle stay as they are. A row opened from the keyboard opens exactly as a click opens it (user, 2026-12-17).

## 2. User stories

**US-1.** As a researcher using the keyboard, when I Tab into the sidebar, arrows move within it and the next Tab goes on to the toolbar, so that I reach any page in a few keys.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Keyboard navigation on, Persons open; Tab until the sidebar takes the keyboard | The ring is on the Persons row |
| AC-1.2 | Ring on Persons; ↓ | Ring on Events; Persons is still the selected row and the page still shows Persons |
| AC-1.3 | Ring on Events; Return (or Space) | The Events list opens, as a click on Events does |
| AC-1.4 | Ring on Places; ↓ ↓ | Organizations, then Source types: arrows cross from Conclude into Configure |
| AC-1.5 | Ring on Sources (first row); ↑ | Nothing moves; no wrap. Ring on Properties (last row); ↓ → nothing moves. Home, End, ⌥↑ / ⌥↓ and Page Up / Page Down move as in every kit list |
| AC-1.6 | Ring in the sidebar; Tab | The collapse toggle, then the toolbar's first stop; Shift-Tab from the toolbar's first stop goes back into the sidebar |
| AC-1.7 | Sidebar collapsed (icon rail) | AC-1.1 to AC-1.6 hold; the ring is on the icon |
| AC-1.8 | Keyboard navigation off | Tab never lands in the sidebar's rows; the sidebar behaves as today |
| AC-1.9 | Window short enough that the sidebar scrolls; ring moved to a row off screen | The sidebar scrolls the row into view |

**US-2.** As a researcher, when I Tab on a page, Tab finishes each part of the page before the next, so that the order follows what I see.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Person page, Vitals; keyboard on the research label button in the header; Tab | The section switcher, then the Vitals body: never a body row before the switcher |
| AC-2.2 | Person page, Sources section at Wide (record links column pinned beside it); Tab through the main column | Tab finishes the main column before the record links column |
| AC-2.3 | Sources list; Tab from the list header's Add button | The list's toolbar, then the list |
| AC-2.4 | Window resized across 1600 with the keyboard on a Person page section row | The keyboard is on the same row afterwards (Wide rule 5) |

**US-3.** As a VoiceOver user, I hear where I am.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | VoiceOver, move between top-level groups | "Navigation", "Toolbar" and "Page" groups, in that order |
| AC-3.2 | VoiceOver Headings rotor on the Sources list, a Source page, an Evidence graph, a Person page, Source types, Metadata, Properties, Promote | The page's title is listed as a heading |
| AC-3.3 | VoiceOver on a sidebar row | It reads its name, its count, and "selected" on the selected row, as today, and activates on VO-Space |

## 3. Scope

| In | Covered by |
| --- | --- |
| Sidebar, toolbar and page as focus sections; the window's three regions named for VoiceOver | STEP-1, AC-1.6, AC-3.1 |
| Sidebar rows as one Tab stop with the kit's list keys and Return / Space; the kit ring on the row reached; collapsed mode kept | STEP-2, STEP-3, AC-1.1–1.9, AC-3.3 |
| `PVPageColumns`, `PVListPage`, `ConclusionPinnedSideColumn` make their slots focus sections (the Person page through `PVPageColumns`) | STEP-4, AC-2.1–2.4 |
| Page titles carry the header trait where they do not | STEP-5, AC-3.2 |
| The region rule in `macos-client-patterns.md`; the open questions in `keyboard-regions.md` answered | STEP-6 |

| Out | Home |
| --- | --- |
| Next Region / Previous Region (⌃`, ⌃⇧`), the `WorkspaceRegion` enum, the region announcement | S19-27 |
| The graph page's own sections (add-card toolbar, Citations control, ⌃Tab) | S19-19 |
| Type-to-select in the sidebar | not planned |
| One Tab stop for other long lists that are not native tables | not planned (map S19-25 Not this PR) |
| The omnibar as a region of its own | not planned (D-6) |
| `PVTitleText` marking a list row's title as a heading | not planned (D-8) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Window | `macos/App/Features/Workspace/WorkspaceView.swift` `WorkspaceView.body` | `HStack` of `WorkspaceSidebar` and `WorkspaceContent`; no focus section, so Tab order is geometric |
| Sidebar | `macos/App/Features/Workspace/WorkspaceSidebar.swift` `WorkspaceSidebar.body`, `nav(_:)` | One `ScrollView` → `VStack` of `brandHeader`, top groups, `Spacer`, bottom group, `footer`; each group a `PVSidebarNav` with `.accessibilityElement(children: .contain)` and its section's title; no region label |
| Sidebar rows | `macos/App/DesignSystem/Components/SidebarNav/PVSidebarNav.swift` `PVSidebarNav`, private `PVSidebarNavButton`, `PVSidebarNavRowStyle` | Each row is a `Button`, so each is its own Tab stop with keyboard navigation on; the row style draws no focus ring |
| Sidebar sections | `macos/App/Features/Workspace/WorkspaceSidebarSections.swift` `WorkspaceSidebarSections.make` | Three groups in drawn order; source of the arrow order |
| Content | `macos/App/Features/Workspace/WorkspaceContent.swift` `WorkspaceContent.body` | `VStack` of `WorkspaceToolbar` and `WorkspaceDestinationHost` (with the toast overlay); neither a section |
| Toolbar | `macos/App/Features/Workspace/WorkspaceToolbar.swift` `WorkspaceToolbar.body` | `HStack` of `navCluster`, `breadcrumbs`, `omnibarField`; not a section, no region label |
| Page columns | `macos/App/DesignSystem/Components/PageColumns/PVPageColumns.swift` `PVPageColumns.body`, `columns` | Header (pinned or scrolling), primary `VStack`, secondary `VStack`; not sections |
| List page | `macos/App/DesignSystem/Components/ListPageHeader/PVListPage.swift` `PVListPage.body` | Header, optional toolbar, content; not sections |
| List page title | `macos/App/DesignSystem/Components/ListPageHeader/PVListPageHeader.swift` `PVListPageHeader.body` | Title `Text` has no header trait (Sources, the Conclusion lists, Source types, Metadata, Properties) |
| Person header | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailLoaded.body`, `ConclusionDetailHeaderBand` | The band (header, switcher, refresh callout) is `PVPageColumns`' header slot; the switcher is one stop (`PVSegmentedControl` with a focus handle). Not changed: the header slot's section covers it (D-9) |
| Pinned column | `macos/App/Features/Conclusions/ConclusionPinnedSideColumn.swift` `ConclusionPinnedSideColumn.body` | `main` and `side` placed by `PVPageColumnsLayout`; not sections |
| Other page titles | `Features/Sources/SourcePageIdentityHeader.swift` `titleCluster` (the `Text(model.identity.title)`); `Features/EvidenceGraph/EvidenceGraphHeader.swift` `pageTitle`; `Features/Promote/PromoteView.swift` the header's `Text(verbatim: title)` under `L10n.Promote.pageTitle`; `Features/CatalogVocabulary/VocabularyChrome.swift` `VocabularyPanelHeader` title `Text` | No header trait. `PVTitleText` `.display` (Conclusion pages), `SourceTypePageHeader`, `PVSectionHeader`, `PVSubsectionHeader` already add it |
| Width change | `macos/App/Platform/FocusKeeper.swift` `FocusKeeper` | Hands focus back across a width change; its stops are inside sections after this PR |
| List keys | `macos/App/DesignSystem/Components/List/PVList.swift` `PVListKeyboard.action(for:option:index:count:isDisabled:)`, `PVListKeyAction` | The kit's one list-key rule (↑ ↓, ⌥ to an end, Home, End, Page Up / Down, Return / Space), no wrap; `DesignSystem/README.md` forbids another mover |
| Scroll to a row | `macos/App/DesignSystem/Components/ScrollRowIntoView/PVScrollRowIntoView.swift` `pvScrollsRowIntoView(_:)` | Scrolls the enclosing `ScrollView` to the row tagged `.id(row)` |
| Tests | `macos/ProvenenciaTests/WorkspaceSidebarSectionsTests.swift`, `PVListTests.swift`, `FocusKeeperTests.swift` | Sidebar order; the list-key rule |

**Precedent.** `SourceTypeIconGrid` (`macos/App/Features/SourceTypes/SourceTypeIconGrid.swift`) for the one-stop container with ringed, non-focusable cells, except that its arrows move the selection (D-2); `PVTable` (`PVTable.swift` `handleKey`) for a key handler over `PVListKeyboard.action`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The sidebar stays on `PVSidebarNav` as it is; the one stop is a focusable container in `WorkspaceSidebar` around the three groups. | A native `List` redraws the rows, selection bar and rail: a look change and a brief. | Native `List` with `.listStyle(.sidebar)` — changes the look. |
| D-2 | Keys move a cursor, not the selection; Return or Space opens the cursor's row through the click's own action (user, 2026-12-17). The cursor starts on `PVSidebarNav.entryRow` each time the container gains focus and is nil when it loses it. | Map scope; a move per arrow would push history and ask the leave check each press. | Arrow opens at once (Finder) — a history entry per press. |
| D-3 | The container is `.focusable(interactions: .activate)`. | macOS makes `.activate` stops reachable only with keyboard navigation on, which is AC-1.8 with no flag to read. | Reading `NSApp.isFullKeyboardAccessEnabled` — a second source of truth. |
| D-4 | The rows take `.focusable(false)` always; the row under the cursor draws `pvFocusRing` while the container is focused (no board, user, 2026-12-17). | `SourceTypeIconGrid` precedent; the kit's one ring. | System `focusEffect` on the container — rings the whole column. |
| D-5 | The keys go through `PVListKeyboard.action` over `PVSidebarNav.rowIDs` (each item, then its children, in drawn order). Any of ⌘, ⌃ or ⇧ held → `.ignored`. `.move(to:)` sets the cursor, `.activate` opens, both `.handled`; `.ignore` → `.ignored`. | The kit's one list-key rule, so Home, End and ⌥ come with it. | A sidebar-only cursor type — a second mover. |
| D-6 | Three regions, as the working rule says: the toolbar (Back/Forward, breadcrumbs, omnibar) is one section. | ⌘K already reaches the omnibar. | Omnibar its own region. |
| D-7 | Region sections and labels: `WorkspaceSidebar` (whole column, footer included) "Navigation"; `WorkspaceToolbar` "Toolbar"; in `WorkspaceContent`, the destination host with its toast overlay "Page". Each is `.focusSection()` plus `.accessibilityElement(children: .contain)` and its label. | Toasts sit over the page, so their buttons Tab with it. | The section inside `WorkspaceDestinationHost` — leaves toasts out of every region. |
| D-8 | Page titles gain `.accessibilityAddTraits(.isHeader)` at the rows in Current state; `PVTitleText` is not changed. | Those are the titles missing it. | Changing `PVTitleText` row styles — a separate question (Out). |
| D-9 | Kit slots, each `.focusSection()` on one view, never on a multi-root builder: `PVPageColumns` the `PVPageColumnsBandLayout` (both branches) and the primary and secondary `VStack`s; `PVListPage` the header, the toolbar and the content; `ConclusionPinnedSideColumn` `main` and `side`. Sections do not nest; `ConclusionDetailPage` adds none: its band is the header slot. | Map: the layouts make their own slots sections. | Per-page sections — every page would have to ask. |
| D-10 | The focus sections go on the views `PVPageColumnsLayout` places, never between `pvRemembersScroll` and its scroll view, nor on a view whose identity a width change rebuilds. | Wide rule 5 and `FocusKeeper` rely on stop identity across the line. | — |
| D-11 | No committed test of Tab order or of the look; the cursor rule is unit-tested and Tab order is the manual check. | Hosted windows cannot turn keyboard navigation on; `add-swift-test` "No committed look tests". | A hosted Tab-order test — depends on a system setting. |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVSidebarNav.rowIDs(_ groups: [[PVSidebarNavItem]]) -> [String]` *(new, static)* | func | `PVSegmentedControl.focusTarget` | The drawn order belongs beside the drawing |
| `PVSidebarNav.entryRow(rowIDs: [String], selection: String) -> String?` *(new, static)* | func | `PVSegmentedControl.focusTarget` | `selection` when it is a row, else the first row, nil when none |
| `PVSidebarNav.keyboardCursor: String?` *(new init parameter, default nil)* | property | `isSelected` on `PVSidebarNavButton` | A second state: the row the keyboard is on |
| `WorkspaceSidebar.open(_ id: String)` *(new, private)* | func | the closure inline in `nav(_:)` | Named so the click and the key call one action |
| `L10n.Workspace.regionNavigation`, `regionToolbar`, `regionPage` *(new)* | keys | `L10n.Workspace.sidebarSourceTitle` | No region names exist; S19-27 reuses these for its announcement |
| `PVSidebarNavTests` *(new)* | test suite | `PVSegmentedControlTests` | No suite for `PVSidebarNav` exists |

**Builds on.** `PVListKeyboard`; `pvScrollsRowIntoView`; `SourceTypeIconGrid`'s one-stop shape; `pvFocusRing`; `WorkspaceSidebarSections` as the one source of row order; `add-ui-component` (a kit component's state passed in, its meaning left to the caller).
**Deletes.** None — nothing becomes dead. The per-group `.accessibilityElement(children: .contain)` and labels in `nav(_:)` stay.
**Next adds.** S19-27 reads the three region labels for its announcement and claims the sidebar container's `@FocusState` to land in the region; S19-19 adds its sections inside the "Page" section.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Return / Space on a sidebar row | `WorkspaceSidebar.nav(_:)` `onSelect` → `navigation.go(to: .sectionRoot(…))` | The same closure a click calls, so the leave check asks as it does today |
| A cursor id no longer in the order (a section removed while focused) | `PVListKeyboard.action` with index -1 | A move lands on an end row, Return opens the first row; the next focus gain resets to `entryRow` |

### Scale

None — no write, list or loop changes. The order is 8 rows, rebuilt with `sections`.

### Edges

- **Assumptions.** The order is unique ids (`WorkspaceSidebarSectionsTests.destinationsAreTopLevelRowsInOrder` holds today's 8); rows carry `.id(item.id)` for the scroll. `entryRow` with a selection that is not a row returns the first row: T-2.
- **Neighbors.** First and last rows: no wrap (`PVListTests`). Group boundaries: Sources → Persons, Organizations → Source types (T-1). A child row (none shipped; the kit supports them): the parent, then its children (T-1).
- **Removed inputs.** None — no input is decided or deleted.
- **Real data.** None — no table drives the rule.
- **Untrusted size.** None — the rows are the app's.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Region sections | `.focusSection()` | `WorkspaceSidebar`, `WorkspaceToolbar`, `WorkspaceContent` | D-7 |
| Sidebar one stop | `VStack(spacing: 0)` holding the top `ForEach` (with its `sectionRule`s), the `Spacer`, the bottom `ForEach` (with its `sectionRule`), `.frame(maxHeight: .infinity)`, then `.focusable(interactions: .activate)`, `.focusEffectDisabled()`, `.focused($navFocused)`, `.onKeyPress(keys: [.upArrow, .downArrow, .home, .end, .pageUp, .pageDown, .return, .space], phases: .down)` (D-5), `.pvScrollsRowIntoView(cursor)` | `WorkspaceSidebar` | `@FocusState navFocused`, `@State cursor: String?`; `.onChange(of: navFocused)` sets `cursor` to `entryRow(rowIDs:, selection: navigation.selectedSection.rawValue)` when true and nil when false; `rowIDs` is fed the same top-then-bottom groups the body draws; each `PVSidebarNav` gets `keyboardCursor: navFocused ? cursor : nil` |
| Ring on the row | `pvFocusRing(isCursor, cornerRadius: PVRadius.sm)` after `.buttonStyle(...)` | `PVSidebarNavButton` (via `PVSidebarNav`) | Expanded and collapsed; rows `.focusable(false)` and `.id(item.id)` |
| Page slots | `.focusSection()` | `PVPageColumns`, `PVListPage`, `ConclusionPinnedSideColumn` | D-9, D-10 |

The `brandHeader` and `footer` stay outside the container, in the outer `VStack` that keeps `.frame(minHeight:)`. Region modifiers (D-7) go after a view's existing frame, background and overlay modifiers and before its `.accessibilityIdentifier`; on `WorkspaceSidebar`, after `.overlay(alignment: .trailing)`. States: none new. Accessibility: D-7 labels; rows keep their button label, count value and `.isSelected`.

### Strings

L10n keys *(new)*, in `L10n.Workspace`, with `Localizable.xcstrings` entries:
- `workspace.region.navigation` = "Navigation" — VoiceOver name of the sidebar region
- `workspace.region.toolbar` = "Toolbar" — VoiceOver name of the toolbar region
- `workspace.region.page` = "Page" — VoiceOver name of the page region

Removed: none.

## 7. Steps

**STEP-1 — Regions first, and the Tab check**
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`, `macos/App/Features/Workspace/WorkspaceToolbar.swift`, `macos/App/Features/Workspace/WorkspaceContent.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-7 on each, with the Strings keys, placed as §6 macOS says. Keep the existing accessibility identifiers.
Check: builds; with keyboard navigation on, Tab from the Persons row reaches every other sidebar row, then the toolbar, never a Person page row (the reported bug, `keyboard-regions.md`); Accessibility Inspector shows the three named groups (AC-3.1).

**STEP-2 — The sidebar's row order**
Files: `macos/App/DesignSystem/Components/SidebarNav/PVSidebarNav.swift`, `macos/ProvenenciaTests/PVSidebarNavTests.swift` *(new)*. Skill: `add-swift-test`.
Do: add `rowIDs` and `entryRow`; write T-1, T-2.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVSidebarNavTests` passes.

**STEP-3 — The sidebar as one stop**
Files: `PVSidebarNav.swift`, `WorkspaceSidebar.swift`. Skill: `add-ui-component`.
Do: add `keyboardCursor` to `PVSidebarNav` (init default nil) and pass `isCursor` to `PVSidebarNavButton`, the one place every row (parent or child, expanded or collapsed) is built, which adds `.focusable(false)`, `.id(item.id)` and the ring (D-4, §6 macOS). In `WorkspaceSidebar`, add `open(_:)` and have `nav(_:)`'s `onSelect` call it; build the container (§6 macOS) with D-2 and D-5. Update the `PVSidebarNav` doc comment and the `DesignSystem/README.md` SidebarNav row for the cursor.
Check: builds; manual AC-1.1–1.9 with keyboard navigation on and off, expanded and collapsed, at a short window height.

**STEP-4 — The kit's page slots**
Files: `macos/App/DesignSystem/Components/PageColumns/PVPageColumns.swift`, `macos/App/DesignSystem/Components/ListPageHeader/PVListPage.swift`, `macos/App/Features/Conclusions/ConclusionPinnedSideColumn.swift`.
Do: D-9, under D-10, each section after the slot's existing `.background` and `.frame`. Update each type's doc comment ("its slots are focus sections").
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVPageColumnsTests -only-testing:ProvenenciaTests/FocusKeeperTests -only-testing:ProvenenciaTests/ConclusionAnchorRestoreTests -only-testing:ProvenenciaTests/PVScrollMemoryHostedTests` passes; manual AC-2.1–2.4.

**STEP-5 — Page titles as headings**
Files: `PVListPageHeader.swift`, `SourcePageIdentityHeader.swift`, `EvidenceGraphHeader.swift`, `PromoteView.swift`, `VocabularyChrome.swift`.
Do: D-8 at each row of Current state "Other page titles" and "List page title".
Check: builds; manual AC-3.2.

**STEP-6 — Docs**
Files: `docs/macos-client-patterns.md`, `docs/deployment-plan/spike-19/keyboard-regions.md`, `docs/ideas/kit-layering.md`, `deployment-plan.md` (map row), `completed.md`, this plan.
Do: in `macos-client-patterns.md`, beside **Sidebar sections (S9-D1)**, add a short **Keyboard regions** paragraph: the three sections and their names, the sidebar as one stop (`PVListKeyboard` over `PVSidebarNav.rowIDs`, the ring, `.activate`), the kit layouts' slot sections, that a new page gets them by using the kit layouts, and that a page title carries `.isHeader`. In `keyboard-regions.md`, move the three **Open questions** under **Settled for Spike 19**, answered by D-1, D-6 and D-3. In `kit-layering.md`, add one line: page titles are hand-built `Text` at each page (the five STEP-5 sites, `SourceTypePageHeader`), a candidate for a kit page title. Then per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-19/prs/S19-25-tab-stays-in-region.md` reports no errors; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Make the sidebar one Tab stop with arrow keys inside."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `macos/ProvenenciaTests/PVSidebarNavTests.swift` `rowIDsFollowTheDrawnOrder` *(new)* | `rowIDs` over `WorkspaceSidebarSections.make` (a `CatalogCounts` built as `WorkspaceSidebarSectionsTests.counts` builds it) → `sources, persons, events, places, organizations, source-types, metadata, properties`; a parent with two children (any glyph, its id as identifier) → parent, child 1, child 2 | AC-1.4, D-5 |
| T-2 | Swift | same · `entryRowIsTheSelection` *(new)* | `entryRow(rowIDs:, selection: "events")` → `"events"`; unknown selection → first row; empty → nil | AC-1.1, D-2 |

The keys themselves are `PVListKeyboard`'s, covered by `PVListTests`.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PVListTests`, `PVPageColumnsTests`, `SourcePageOverviewLayoutTests`, `PVScrollMemoryHostedTests`, `ConclusionAnchorRestoreTests`, `SourcesOutlineHostedTests` (the list's `FocusClaim` inside a new section).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief: the only new drawing is `pvFocusRing` on a sidebar row)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md Keyboard regions paragraph; keyboard-regions.md open questions
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Turn on System Settings › Keyboard › Keyboard navigation unless a step says off. Use the dogfood project.

1. Open Persons. Tab until the sidebar has the keyboard: the ring is on Persons (AC-1.1). ↓: ring on Events, page still Persons (AC-1.2). Return: Events opens as a click does (AC-1.3). Arrow to Properties and back to Sources through the group gaps; no wrap at either end; Home and End reach the ends (AC-1.4, AC-1.5). Space opens a row. Shorten the window until the sidebar scrolls and arrow to a hidden row (AC-1.9).
2. From the sidebar, Tab: collapse toggle, then Back in the toolbar; Shift-Tab returns (AC-1.6). Collapse the sidebar and repeat 1 (AC-1.7). Check the ring looks like the ring on any kit button, at Regular and Wide.
3. Turn keyboard navigation off; Tab never lands on a sidebar row (AC-1.8).
4. Open a Person (Vitals). Tab from the header's research label button: the switcher, then the Vitals rows (AC-2.1). Switch to Sources at Wide: Tab finishes the main column before the record links column (AC-2.2). On the Sources list, Tab from Add: toolbar, then list (AC-2.3).
5. With the keyboard on a Person section row, drag the window across 1600 and back: the keyboard stays on that row (AC-2.4).
6. VoiceOver: step through the top-level groups, "Navigation", "Toolbar", "Page" (AC-3.1); the Headings rotor lists the title on each page in AC-3.2; a sidebar row reads name, count and "selected" (AC-3.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Wrapping the groups in a container changes the sidebar's spacing or Configure's bottom alignment | The container is the same `VStack` content; compare at Regular and Wide, expanded and collapsed, before and after |
| A focus section around a scroll view's content breaks scroll memory or anchor restore | D-10; the STEP-4 test list |
| A `FocusClaim` on a list page (the list claims the keyboard on appear) lands differently inside a section | `SourcesOutlineHostedTests`; manual step 1's Return |

**Stop and report if:**

- After STEP-1, Tab from the Persons row still lands on a Person page row: `.focusSection()` does not order Tab on this macOS, and the plan's premise fails.
- With keyboard navigation on, the `.focusable(interactions: .activate)` container is not a Tab stop, or the rows are still Tab stops with `.focusable(false)` (D-3, D-4).
- With keyboard navigation off, the container takes a Tab stop (AC-1.8 fails).
- The container cannot be added without changing the sidebar's look at any width.
- Return or Space never reaches the container's `.onKeyPress` (the `.activate` interaction takes it).
- A focus section makes `PVPageColumnsTests`, `PVScrollMemoryHostedTests`, `ConclusionAnchorRestoreTests` or `FocusKeeperTests` fail, or step 5 of the manual check fails.
- Return on a row does not open it through the same `onSelect` closure a click calls.

## 12. Open questions

None.

## 13. PR

**Title:** S19-25 — Tab stays in its region
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-25-tab-stays-in-region.md`.
