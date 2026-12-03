# Unsaved work and inline edits

Design for Batch 1 (S18-01 to S18-05) and Batch 2 (S18-06 to S18-09) of [Spike 18](deployment-plan.md). The audit items behind it are H5, H6, H7 and H15 in [`app-audit.md`](app-audit.md). PR order and status are in the map.

## Problem

Three audit findings are one gap seen from three sides.

- **A save on the Source page closes other open edits** (H5). A title save changes the cached page; the page model sees the value differ and closes the title, type and description editors together. The description's text lived in view state and is lost.
- **Quit, close-window and Sign out never ask** (H6). Only navigation asks about unsaved work, and it asks one page.
- **A save in flight is invisible** (H7). Promote lets navigation through while Done is saving; the save then navigates from wherever the researcher went, or fails where nobody sees it.

What exists today:

| Piece | Where | Limit |
| --- | --- | --- |
| `WorkspaceLeaveGuard` | `macos/App/Features/Workspace/WorkspaceNavigation.swift` | One weak slot (`leaveGuard`) and one held move (`heldNavigation`). Asked by `go(to:)`, Back, Forward and the history menu only. Three adopters, each with its own hold, pending state, discard and confirm copy: `CitationComposerModel`, `PromoteModel`, `SourceTypePageModel` |
| `PVDiscardGate` | `macos/App/DesignSystem/Components/Confirm/PVDiscardGate.swift` | The kit's one held-step type for "ask, then do": the owner keeps its own question on screen, the gate hands the step out once on Discard. Used by a sheet and by the composer; navigation holds its move another way |
| A sheet's `isDirty` | `pvSheet(isDirty:)`, `PVSheetClose` | The sheet asks its own Discard changes question before Escape, a click outside, or content closes it. Before S18-05 nothing outside the sheet knew; now every `pvSheet` is an entry that asks itself (`PVSheetCloseState`) |
| Inline editors | Source page title, type, description, notes, credibility, the live metadata board; the Metadata fields page | Drafts in a mix of view `@State` and section models. No guard. Reset by a reload |
| A save in flight | each model's `isSaving`, a sheet's `isRunning` | Known only to its own page |

A title edit does not reload the Source page: `.updatedSource(source)` already patches the Source row into the cached page through `CatalogQueryPatch.updatedSourceShell()`. Notes, credibility and Artifacts do reload it: they post `.mutatedSourceWorkspace`, which invalidates the whole page key. The lost description is not caused by a reload. It is caused by `SourcePageModel.apply` resetting editors whenever the cached value changes, whoever changed it.

## Shape

Four parts of one mechanism.

### 1. One list of unsaved work for the window

One list holds an entry for each draft and each save in flight while it lasts.

**Where it lives.** The entry type and the list are kit types, beside `PVDiscardGate` in `Components/Confirm/`, in the shape of `PVToastList`: a plain observable list that the kit and the features both write to, reached through an environment value. A kit control (`pvSheet`) can then add an entry without importing a higher layer. The app has one window, so there is one list; its leave check is one of the app-wide objects in `WindowCoordinators` (with `LeaveCommands`, `NavigationCoordinator` and `OmnibarFocusCoordinator`), which the app delegate owns and the Scene reads, so Quit (the delegate) and the menu commands reach the same one.

**Two kinds of entry.**

- **An entry the check asks.** It gives words the confirm can use ("the description", "a note", "3 Promote decisions"), its state (**dirty**: a draft that differs from what is saved; **saving**: a write in flight), how to **discard** it, and how to **show** it for Keep editing and for a failed save. Showing reuses `pvScrollsRowIntoView(_:whenRequested:)` and `FocusClaim`.
- **An entry that asks itself.** It already has a discard question of its own. The check hands it the step to continue with; it shows its question and later runs or drops the step. Every sheet does this through `PVSheetCloseState` (a clean one closes and the leave goes on, a dirty one asks its own question, a running save holds the leave), and the Citation composer through `WorkspaceLeaveGuard`.

**Who adds entries.**

| Holder | Kind | How |
| --- | --- | --- |
| Promote, the Source type page | The check asks | In place of their hand-written guards. The Source type page's entry reads its `isSaving` |
| Inline drafts (part 3) | The check asks | Every inline editor; dirty and saving |
| The Source page's live metadata board | The check asks | From the page's side: read from `MetadataBoardModel.hasUnsavedChanges`. Leaving unmounts the page's model, which is its discard. No board file changes |
| Every sheet | Asks itself | `pvSheet` adds and removes the entry while the sheet is up; a running sheet, and one that is closing, reports saving. Every step after a sheet closes runs once the sheet has gone |
| The Citation composer | Asks itself | Through `WorkspaceLeaveGuardInstall` and its existing conformance. No composer file changes |

Entries that ask themselves are asked innermost first: a presented sheet before the place beneath it. The place's guard is then read again, live. A sheet's Discard runs its binding's setter, which drops the draft the place also counted (the composer's edit dialog is counted in `hasUnsavedDocumentWork`), so the place asks only about what is left. No draft is asked about twice, and a dialog the place does not count (the composer's custom term and new Subject dialogs) is still asked about.

### 2. One leave check

Every way of leaving asks the same check: `go(to:)`, Back, Forward, the history menu, Close project, Sign out, the window's close and Quit. `fallbackToSectionRoot` and `attachProject` still do not ask: the page's entity is gone.

**One held leave.** The check holds the leave as one step in a `PVDiscardGate`: perform the navigation, reply to `terminateLater`, sign out, or close the project. The gate gains an optional second half that runs on Keep editing, since a held Quit must be answered either way; its existing callers pass none. `WorkspaceNavigation.heldNavigation` goes. `WorkspaceNavigation.hold` asks the check, and `resumeHeldNavigation()` and `cancelHeldNavigation()` stay only as the composer's way in, forwarding to the check. The check lives in `Features/Workspace` and is the only part that knows `PendingNavigation`, which gains at most one case, for a leave that is not a navigation.

The check answers in this order:

1. **A save is in flight.** Hold the leave until it settles. On success, look again. On failure, cancel the leave; the failure is shown and spoken where the save was made, and that entry is shown.
2. **An entry asks itself.** Hand it the step. Each asks in turn, a presented sheet before the place beneath it; Keep editing on any of them cancels the leave.
3. **Something the check asks is dirty.** One confirm, the kit's `pvConfirm` in the danger tone as `workspaceLeaveConfirm` draws today. Its sentence names what is unsaved, joined through `L10n.list`. Discard changes discards those entries and continues. Keep editing cancels the leave and shows the first entry.
4. **Nothing.** Run the step.

Quit answers `applicationShouldTerminate` with `.terminateLater` and replies when the check settles: Discard replies true, Keep editing false. The window's close asks as Quit does (`WindowCloseQuits` answers `windowShouldClose` false and quits). Sign out and Close project ask through `LeaveCommand.run()`. Each leave that is not a navigation asks through `leave(step:onKeepEditing:)`, which is refused with a beep only while another leave is held and a sheet is up (with nothing held, a sheet answers the leave itself: it closes when clean and asks its own question when dirty), and a held leave that another leave replaces, or that the workspace leaving drops, ends as Keep editing, so a held Quit is always answered. With a sheet up, macOS itself refuses Quit while a sheet is attached (⌘Q beeps, the menu item does nothing) and greys the window's close button, so neither reaches the check with a sheet up (user, 2026-12-02, S18-05 USR-1/USR-2); Sign out and navigation reach the sheet. Sign out asks about unsaved work first, then shows its own confirm about the identity (S18-14).

A save's own navigation goes through the check too. Promote's Done navigates to the graph on success only when the researcher is still on Promote; when they asked to go elsewhere while it saved, the held leave continues there.

### 3. Inline drafts

One shared type, beside `PVInlineEdit` in `Components/InlineEdit/`, holds an inline editor's draft from Begin until its own Save or Cancel. While the draft differs from the saved value, or its save is in flight, it has an entry in the list. `PVInlineEdit` is the control; it takes `isEditing` and holds no draft. The inline draft is the state beside it.

- **A reload never ends an inline draft.** `SourceIdentitySection.resetIfChanged`, and the note and credibility resets in `SourcePageModel.apply`, go.
- **A saved value that changes under an open draft leaves the draft.** With one window that can only be the researcher's own action elsewhere on the page. Their Save writes the draft.
- **A draft whose row is deleted elsewhere closes**, and its entry leaves the list.
- **Drafts move out of view `@State`** (`SourcePageDescriptionView`, `SourcePageNotesView`) into the inline draft, so the list can see them and they survive a view remount.

The metadata board keeps its own drafts and its own reset, which follows the board's own rows; its UI is redesigned later. It joins the list from the page's side (part 1).

### 4. A page's own save changes its rows in the cache

Each Source page write already returns the row it wrote (`addSourceNote` returns the note and its effects). The mutation carries the row, and the `.sourceWorkspace` descriptor declares a patch for it beside the two it has:

| Write | Today | After |
| --- | --- | --- |
| Title, type, description, date, Private, cover | `.updatedSource` → `.updatedSourceShell()` patch | The same |
| A metadata board row | `.wroteMetadataBoard` → `.metadataBoard()` patch | The page write's patch |
| A note added, edited or deleted | Hand patch of the page's copy, then `.mutatedSourceWorkspace` reloads the page | A declared note patch; no reload |
| The credibility assessment | The same | A declared credibility patch; no reload |
| An Artifact added, edited or deleted | Hand patch, then `setWorkspace` writes the copy back into the cache | A declared Artifact patch; the effects' `source_holdings` read still reloads what it names |

`SourcePageContext.workspace` becomes a read of the `sourceWorkspace` handle. `setWorkspace` and `.mutatedSourceWorkspace` go once nothing uses them. This is rule 5 of the cache contract in [`macos-client-patterns.md`](../../macos-client-patterns.md): views observe handles, and models keep form and interaction state only.

Two fixes ride with it, because more patches make them matter more:

- **Only a whole reload clears a failure** (M6). A patch on a key whose reload failed bumps the revision and leaves the failure; the owed reload still runs.
- **A page leaves only when its entity is gone** (M9). Any other failed read shows its error with Try again.

## The Citation composer

The composer is redesigned in a later spike and no file under `macos/App/Features/CitationComposer` changes here. It joins as an entry that asks itself. Its guard already fits: `shouldHoldNavigation(_:)` ignores which move is pending, and its Discard calls `navigation?.resumeHeldNavigation()`, which now forwards to the check. `.workspaceLeaveGuard(model)` in the composer's view keeps compiling, because `WorkspaceLeaveGuardInstall` lives in `WorkspaceNavigation.swift` and is what adds the entry. The composer's dialogs are sheets and join as every sheet does. Its saves in flight are not tracked; that waits for the redesign.

## Considered and refused

- **A guard per page.** Each page adds up its sections' dirty flags and adopts `WorkspaceLeaveGuard`; Quit asks the current page's guard. The three hand-written guards become about seven, sheets stay outside, and each page still hand-writes the in-flight case.
- **Save on blur, no drafts.** It removes unsaved inline state, but there is no Cancel, it does not suit a multi-line description or note, and Promote and the Source type page still need the check.
- **A second confirm over a dirty sheet.** The sheet's own question is the one the researcher already knows; the check hands it the step instead of drawing another.

## Left for later

- The composer's saves in flight, and the two composer write bugs the audit found (H1, H2): the composer redesign.
- More than one window ([`ideas/multiple-windows-and-sync.md`](../../ideas/multiple-windows-and-sync.md)): the list joins the app-wide coordinators that idea's item 4 names, and would move with them.
