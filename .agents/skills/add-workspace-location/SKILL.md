---
name: add-workspace-location
description: >-
  Wires a new Provenencia macOS workspace place into first-class navigation
  history (WorkspaceLocation, WorkspaceNavigation.go(to:), Back/Forward,
  persist/restore). Use when adding or changing a sidebar destination,
  Source-style deep page, master–detail selection, workspace section,
  breadcrumb/omnibar target, or any view that should restore via history —
  WorkspaceNavigation, WorkspaceSection, NavigationHistoryStore,
  selectedSection bypass, closeSource without go(to:), or navigation-history.md.
---

# Add a workspace location (navigation history)

Every **committed place** the researcher can return to must be a
[`WorkspaceLocation`](../../../macos/App/Features/Workspace/WorkspaceLocation.swift)
pushed through
[`WorkspaceNavigation.go(to:)`](../../../macos/App/Features/Workspace/WorkspaceNavigation.swift).
`WorkspaceNavigation` is owned by `WorkspaceView` and injected with
`.environment(navigation)`. Do **not** use SwiftUI `NavigationStack` /
`NavigationPath`. Do **not** leave parallel “where we are” state that bypasses
the stack. Sidebar collapse stays on `WorkspaceModel` (chrome only).

Authoritative behavior: [`docs/deployment-plan/archive/spike-3/navigation-history.md`](../../../docs/deployment-plan/archive/spike-3/navigation-history.md).

## When this applies

| Change | History work required? |
| --- | --- |
| New sidebar section / destination host | **Yes** — section + list root |
| List → detail page (Source-style) | **Yes** — deep id on the location |
| Master–detail row select (fields pattern) | **Yes** — selection is a place |
| Omnibar / breadcrumb / cross-link → a place | **Yes** — call `go(to:)` |
| Search query, focus, dirty drafts | **No** — UI ephemera, omit, except what an entry records of how it was left, its `revisit` (`WorkspaceRevisit`, stamped on the entry being left; a push starts clean, except within one page, `WorkspaceLocation.isSamePage(as:)`, which a new id that is only a selection joins): the y of each of the page's scroll views, by scroll id (`scrollOffsets`, read as `scrollOffset(_:)`, written to the file; every main page's kit scroll container reports it through `pvRemembersScroll`, whose id defaults to `PVScrollMemory.pageID`, so a new page adopts by drawing in `PVPageColumns`, `PVTable`, `PVList` or under `pvNativeListBehavior`; a page with a second scroll view names it, `pvRemembersScroll(id:)`, as the composer's two panels do), the selected row of a list (`listSelection`, through `ListSelectionModifier`; `WorkspaceNavigation.listSelection`), the Sources list's open Source (`openSourceId`, never written; Back sets it through `WorkspaceSession.applyHistoryState`) and a record page's section anchor (the row it opened another place from; Step 5) |
| Modal/sheet that is not a restoreable place | **No** — unless product says Back should return into it |

## Checklist

```
- [ ] WorkspaceLocation carries any new deep id (and == ignores ref/title fluff)
- [ ] New sidebar section added to WorkspaceSection if needed
- [ ] Every commit path calls navigation.go(to:) (sidebar, open, close/list-back, row select, links)
- [ ] No raw selectedSection = / openSource / closeSource / select as the sole place change
- [ ] Destination applies currentLocation on appear + onChange (after query handle ready)
- [ ] Missing deep id → navigation.fallbackToSectionRoot() after list/workspace ready
- [ ] Destination uses @Environment(WorkspaceNavigation.self); not a private parallel nav store
- [ ] WorkspaceNavigationTests cover push + restore (+ prune if new deep id)
```

## Steps

### 1. Extend `WorkspaceLocation` (if new deep kind)

Add an optional stable id field (e.g. `artifactId`, `nodeId`). Keep denormalized
`ref` / `title` for jump-menu chrome only.

Update `==` to include the new id (still **ignore** `ref` / `title`).

A graph, citationComposer or promote location carries `graphId` beside `sourceId` and is built with `WorkspaceLocation.evidenceGraph(…)` or `.promote(…)`; one without `graphId` becomes the Source page in `init`. The Citation composer is a page of the graph's place, so its location is made from the graph's with the one transform `showingComposer(citationID:artifactID:)`, and `showingCards()` goes back; both keep the section, Source, graph, `ref` and `sourceTitle`, and a graph location carries its Source's title as `sourceTitle` alone, never as `title`.

JSON under Application Support is v1 `Codable` — new optional keys are fine;
do not bump casually. See `NavigationHistoryStore` / `NavigationHistoryDocument`.

### 2. Sidebar section (if new destination)

Add `WorkspaceSection` case (raw value kebab-case), sidebar item, and
`WorkspaceContent` host. A Conclude section's sidebar row comes from its
kind's descriptor `section` (`WorkspaceSection.primaryKind` reads it back), so add no hand-written sidebar item; its
label and glyph come from the kind's descriptor, and so do its list's title and mark
(its row's `primaryKind`, read by `ConclusionListKind`). Other sections add an L10n label and icon
([`add-localized-string`](../add-localized-string/SKILL.md)).

Sidebar select **always** pushes a **section list root**:

```swift
navigation.go(to: .sectionRoot(.yourSection))
```

Never assign `navigation.selectedSection` directly.

### 3. Record navigation → `go(to:)`

| User action | Call |
| --- | --- |
| Open deep page / activate list row | `go(to: WorkspaceLocation(section:…, yourId:…, ref:…, title:…))` |
| Back to list / clear selection | `go(to: .sectionRoot(.yourSection))` |
| Master–detail select | Binding `set` → `go(to:)` with deep id (model `select` runs from **apply**) |

Feature models may still implement `open` / `select` / `close` for **applying**
UI state. Those must not be the only path that changes place when the user
commits navigation.

### 4. Apply location → UI

In the destination view (pattern: `MetadataView`):

1. Take `@Environment(WorkspaceNavigation.self) private var navigation`.
2. On `onAppear` + `onChange(of: navigation.currentLocation)` (+ `onChange` on query
   handle status/value when list loads async):
   - Guard `location.section == .yourSection`.
   - A graph location's Subject opens through the session, not the view: the commit hook `connect(to:)` wires calls `session.applyGraphLocation(_:kind:)`, which writes `graphOpenRequests` (a Subject, and a count that rises at every commit but an in-place rewrite); the graph's root reads `graphOpenRequest(for:)` with `.onChange(of:initial:)`. A link to a Subject on a graph already open therefore reaches it.
   - Deep id present + found → apply selection/open (a master–detail model's `syncSelection(from:)`; a page mounts per id and reads its row's presence).
   - Deep id present + missing after handle ready → `navigation.fallbackToSectionRoot()`.
   - Deep id nil → clear to list root (no second `go(to:)`).
   - A page whose read reports its entity gone applies `.leavesForSectionRoot(when:notice:)`, with `notice:` for the toast that says why (a Conclusion page, the Evidence graph, the Source page).
   - A write that deletes the shown entity applies its effects with `session.apply(_:_:leavingPage:)`, which leaves the page before the reload, so nothing reads the deleted id. The rule is for a page that the deleted entity is the whole of (the Person page, the Source page); a master–detail page (Metadata, Properties) stays on its list, which a plain `apply` refreshes.

Catalog reads come from `WorkspaceSession` query handles (Spike 4) — see
[`add-workspace-place`](../add-workspace-place/SKILL.md). Do **not** add `.task {
load(from:) }` as the primary hydration path.

### 5. Page sections (a sub-place of a record page)

A record page can offer sections (the Person page: Vitals, Family, Timeline, Gallery, Sources). A page section is a sub-place stored on `WorkspaceLocation.pageSection` (the first the kind offers is stored as nil; the raw values of `ConclusionPageSection` are frozen because they are written to history files), changed with `withPageSection(_:)` through `navigation.go(to:)`, so Back returns to the previous section. Two properties, two jobs:

- `openPageSection` is the section the page shows: the stored one, else the first the kind offers. The place registry, the page and the fill all read it; never write `pageSection ?? …` or `offered[0]`.
- The stored `pageSection` is history identity and the crumb, where the first section adds none (`WorkspaceLocationLabels`).

A new place's crumbs are added once, in `WorkspaceLocationLabels.crumbs(for:names:)`; the toolbar's breadcrumb and the Back / Forward menu's rows both read them.

A section also remembers the row it opened another place from, so Back puts the keyboard there; the scroll is the page's y (`revisit.scrollOffset()`, one per scroll id), restored by the page's scroll view. `WorkspaceLocation.revisit.sectionAnchor` (a `ConclusionSectionAnchor`: a frozen `Part`, an id, and the row that holds it when the stop is inside a row) is not identity, decodes as nil from older files and unknown parts, and a push starts clean, so a section switch (`withPageSection(_:)`) opens the new section at its top. It is written as the row opens: a section's rows call `navigation.go(to:from:)`, which notes it into the held revisit (stamped on the entry being left by `stampLeaving`) and pushes, so Back, the sidebar or the omnibar never write one. A section with a content type resolves through that content's `anchorStop(for:)`, from ids its build keeps (the stop that takes the keyboard; the fold's Show more when a fold hides the row; nil when the row is gone); a section without one (the gallery, related handles (Place relationships, Person affiliations and households), record links) resolves through a lookup over what it draws. One `conclusionAnchorRestore` call per section gives the keyboard once per mount (it never scrolls), and waits for a settled read (`conclusionReadSettled`) so it never resolves against a value being replaced. Folds are never revealed by a restore. An opener passes the anchor as built, `ConclusionSectionAnchor(part:id:)` straight into `go(to:from:)`; a nil anchor (an id that cannot be kept) still navigates and stamps nothing. A new Conclusion section adds a `Part`, an `anchorStop(for:)` and that call.

A kind that adopts sections lists its cases in its descriptor's `pageSections` (read by `ConclusionPageSection.offered(by:)`) and in `reads(project:entityId:)`, and supplies its own fill; the `.conclusionDetail` spec already warms the open section's reads for every kind. See [`add-workspace-place`](../add-workspace-place/SKILL.md) for the read list.

### 6. Tests

Extend [`WorkspaceNavigationTests`](../../../macos/ProvenenciaTests/WorkspaceNavigationTests.swift)
([`add-swift-test`](../add-swift-test/SKILL.md)):

- Push the new location; Back/Forward restore the deep id.
- Missing-entity prune → section root (if applicable).

Inject a temp navigation file URL via `attachProject(uuid:fileURL:)`.

## Do not

- Bypass history with hierarchical “up” controls that only clear local state
- Push on every search keystroke or focus change
- Key history by project path (use `project.uuid` + `InstallPaths.navigationFile`)
- Put history JSON inside `.provenencia` or UserDefaults
- Fuse navigation back into `WorkspaceModel` (chrome-only: sidebar collapse)
- Disable ⌘[ / ⌘] menu items based on `canGoBack` / `canGoForward` in
  `ProvenenciaApp.commands` — Scene commands often freeze the first `.disabled`
  state; `goBack` / `goForward` already no-op at the ends. Disable a Scene item
  only from an `@Observable` or focused-value read (Sign Out, Close Project, the
  Graph menu); Back / Forward stay enabled

## Related

- Persist/API: `NavigationHistoryStore`, `WorkspaceNavigation.attachProject`
- Keyboard: `NavigationCoordinator` + `ProvenenciaApp` (`⌘[` / `⌘]`)
- Unsaved work: the window's list (`PVUnsavedWork`) and leave check (`WorkspaceNavigation.leaveCheck`) — `go(to:)` / back / forward / index ask the check, and so do Quit, the window's close, Sign out and Close project (`leave(step:onKeepEditing:)`, refused only while another leave is held and a sheet is up; with nothing held every `pvSheet` answers the leave itself as an entry; macOS refuses Quit and greys the window's close button while a sheet is attached, so those never reach it with a sheet up); `fallbackToSectionRoot()` and `attachProject` do not. A page with something to lose adds an entry with `.pvUnsavedWork(.asked(model.unsavedEntry))` (the Source type page does; Promote adds its two, decisions and research labels, from `model.unsavedEntries` with the list form), and the check raises one "Discard changes?" over every dirty entry. An entry reports `.saving` while its save or other work runs and `saveFailed` when it ended failed: a save in flight holds a leave until it settles (work the entry can stop stops within `WorkspaceLeaveCheck.waitLimit`, and stopping it calls `navigation.stayAfterStoppedWork()`), a failed one cancels the leave and shows the entry. A save's own navigation (Promote's Done) goes through `navigation.goAfterSave(from:to:)` beside `go(to:)`: it does nothing while a leave is held or once the researcher is off the page. From a form dialog, return it as the step from `pvFormDialog(…onSave:)`, taking the helper `navigation.goAfterSaveFromHere()` when Save is pressed (it reads the page then; call the closure it returns with the target): it runs once the sheet has gone. The Citation composer is one of these entries (`model.unsavedEntry`), and a switch that rewrites the history entry in place asks through `navigation.moveInPlace { … }` (`PendingNavigation.inPlace`); `replaceCurrent`, `fallbackToSectionRoot` and the follows do not ask.
- Catalog session for destination loads: [`use-catalog-session`](../use-catalog-session/SKILL.md)
- Place registry + query cache: [`add-workspace-place`](../add-workspace-place/SKILL.md)
