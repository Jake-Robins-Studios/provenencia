# S18-02 — An inline edit keeps its draft through a reload

**Status:** Draft
**Spike / slice:** Spike 18 · Batch 1 — Unsaved work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every editor draws as today; the leave confirm is S18-01's with new labels, which the map's Design track marks copy only)
**Board:** —
**Depends on:** S18-01 (landed [#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075))
**Blocks:** S18-05, S18-06
**Branch:** `s18-02-inline-drafts`
**Version bump:** patch — a fix to the Source page's editors and new leave copy ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [unsaved-work.md §1 and §3](../unsaved-work.md#3-inline-drafts), [audit H5](../app-audit.md#h5--saving-one-field-on-the-source-page-closes-other-open-edits), [`design-system-layers.md`](../../../design-system-layers.md), working rules (Batch 1): "An inline draft outlives a reload", "An entry is asked by the check, or asks itself", "Saving is reported where the state already is", "The composer and the metadata board are bridged, not changed"
**Planned:** 2026-12-01 against `main` @ `12898e0`
**Review:** — (not reviewed yet)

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

On a Source page, an open edit stays open, with its text, until its own Save or Cancel. Saving the title no longer closes the description editor, and adding a note no longer closes a note being edited. Each editor on the page (title, type, description, a note's edit, the new-note box, the credibility assessment) and the live metadata board puts an entry on S18-01's list of unsaved work, so leaving the page with unsaved text asks first and Keep editing brings the editor back into view with focus.

**Why now.** Audit H5, reproduced by the user: `SourcePageModel.apply` resets editors whenever the cached page changes, and three drafts live in view `@State`, where nothing outside the view can see them. S18-01 gave the window a list those drafts can join.

**What stays.** Every editor draws and saves as today. The metadata board keeps its own drafts and its own reset. Quit, the window's close and Sign out still do not ask (S18-03); a save in flight still lets a leave through (S18-04).

## 2. User stories

**US-1.** As a researcher, when I save one field on a Source page while another is open, the other keeps its text, so that I do not lose what I typed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Description editor open with "Held by Mary, 1920s"; title edited to "Renamed" and saved; the page reloads | Title shows "Renamed"; the description editor is open with "Held by Mary, 1920s" |
| AC-1.2 | Note A open with "Changed"; a new note "Second" added; the page reloads | Two notes; A's editor is open with "Changed"; the new-note box is empty |
| AC-1.3 | Credibility set to High trust with argument "Film", not saved; a note added; the page reloads | The chips show High trust and the argument "Film"; Save is enabled |
| AC-1.4 | Credibility untouched; the saved assessment changes to Low trust and the page reloads | The chips show Low trust (a closed draft follows the saved value) |
| AC-1.5 | Note A open; A is deleted from the catalog and the page reloads | A's row is gone; nothing reports A's draft as unsaved |
| AC-1.6 | Note A open with "Changed"; Edit clicked on note B | A stays open with "Changed" and is scrolled to and focused; B does not open. With A unchanged, B opens as today |
| AC-1.7 | The new-note box holds "Second"; Add note fails | The page banner shows the error; the box still holds "Second" |

**US-2.** As a researcher, when I leave a Source page with unsaved text, I am asked first, so that a sidebar click does not throw my work away.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Description changed to "New text"; the new-note box holds "half"; a sidebar click | One confirm: "Discard changes?" · "This discards the edit to the description and the new note." |
| AC-2.2 | AC-2.1, then Discard | The navigation happens; both drafts are closed |
| AC-2.3 | AC-2.1, then Keep editing | The page stays; the description editor is open with "New text", scrolled into view and focused |
| AC-2.4 | The metadata board's add row has a field picked; a sidebar click | The confirm names "the changes to the metadata"; Keep editing scrolls the board into view with its row as it was |
| AC-2.5 | An editor opened and not changed (title open, same text); a sidebar click | No confirm; the navigation happens |

## 3. Scope

| In | Covered by |
| --- | --- |
| The shared inline draft beside `PVInlineEdit`, with its entry and its show request | STEP-1, T-1 |
| `pvUnsavedWork` takes a list of entries | STEP-1, T-2 |
| Title, type and description drafts move into the identity section; their view `@State` goes | STEP-3, AC-1.1 |
| A note's edit and the new-note box move into the notes section; their view `@State` goes | STEP-4, AC-1.2, AC-1.5 |
| The credibility draft moves into its section; its view `@State` goes | STEP-5, AC-1.3, AC-1.4 |
| The resets in `SourcePageModel.apply` go, but the board's | STEP-6, AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| The page adds one entry per draft and one for the live metadata board | STEP-6, AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5 |
| Labels for the confirm | STEP-2, AC-2.1 |

| Out | Home |
| --- | --- |
| The page's cache patches; `setWorkspace`; `.mutatedSourceWorkspace` | S18-06 |
| The Metadata fields page's draft | S18-05 |
| Sheets on the Source page (date, Artifact, Copy, Move, graph form, Add file) | S18-05 |
| Quit, the window's close, Sign out | S18-03 |
| Holding a leave while a save runs | S18-04 |
| Any file under `macos/App/Features/MetadataBoard` | not planned (working rule "The composer and the metadata board are bridged, not changed") |
| Properties' rename | not planned (dropped in the map) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Page reset | `macos/App/Features/Sources/SourcePageModel.swift` `apply(_:)`, `appliedWorkspace` | Calls `identity.resetIfChanged`, `credibility.resetDrafts()` and `notes.reset()` on any change: the H5 bug. `metadata.resetIfChanged` stays |
| Identity | `SourceIdentitySection.swift` `editingTitle`, `titleDraft`, `titleError`, `editingType`, `typeDraftID`, `typeError`, `editingDescription`, `descriptionDraft`, `descriptionError`, `isSaving`, `resetIfChanged`, `reset`, `save(title:description:sourceTypeID:)` | Nine loose fields and one shared `isSaving`; `save` writes all three fields from the saved values plus one draft, so two identity saves must not run at once |
| Title view | `SourcePageIdentityHeader.swift` `@State titleDraft`, `MetaField`, `metaRow` | Draft in view state, copied into the model on Save |
| Description view | `SourcePageDescriptionView.swift` `@State descriptionDraft`, `beginEdit()` | Same |
| Notes | `SourceNotesSection.swift` `draft`, `isSaving`, `editingNoteID`, `bodyDraft`, `bodyError`, `reset()` | New-note text and the edit in loose fields; `isSaving` shared by add and edit |
| Notes view | `SourcePageNotesView.swift` `@State composerDraft`; `SourcePageNoteRow` `@State draft`, `onChange(of: isEditing)` | Both drafts in view state |
| Credibility | `SourceCredibilitySection.swift` `draftKey`, `argumentDraft`, `isDirty`, `isDirty(argument:)`, `resetDrafts()`, `cancel()`, `save()` | Always-open draft re-seeded by every reload |
| Credibility view | `SourcePageCredibilityView.swift` `@State argumentLocal`, `.onAppear`, `.onChange(of: argumentDraft)` | Third copy of the argument |
| Board | `macos/App/Features/MetadataBoard/MetadataBoardModel.swift` `hasUnsavedChanges`, `savingFieldID`, `isSavingAddRow` | Read only by forms today; no entry |
| Kit list | `macos/App/DesignSystem/Components/Confirm/PVUnsavedWork.swift` `PVUnsavedAsked`, `PVUnsavedState.of(saving:dirty:)`, `PVUnsavedWorkInstall`, `View.pvUnsavedWork(_:)` | One entry per modifier call |
| Kit control | `macos/App/DesignSystem/Components/InlineEdit/PVInlineEdit.swift` `PVInlineEdit` | Takes `isEditing`; holds no draft |
| Show helpers | `PVScrollRowIntoView.swift` `pvScrollsRowIntoView(_:whenRequested:)`; `macos/App/Platform/FocusClaim.swift` `FocusClaim.claim(_ handle: PVFieldFocus)`; `PVFieldFocus.swift` `init(_:equals:in:)` | Exist; unused by entries (Promote's and the Source type page's `show` do nothing) |
| Page root | `SourcePageView.swift` `SourcePageView.body`, `SourcePageOverview`; `SourcePageMetadataView.swift` | Mounted for the page's life; no entry |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` (identity, credibility and notes tests from `saveTitleUpdatesCommittedTitle` to `emptyNoteBodyDraftSetsValidationError`); `PVUnsavedWorkTests.swift`; `WorkspaceLeaveCheckTests.swift` | Use the loose fields this PR removes |

**Precedent.** S18-01 ([#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)): `SourceTypePageModel.unsavedEntry` builds a `PVUnsavedAsked` with weak captures and `.of(saving:dirty:)`; `SourceTypePageView` installs it with `.pvUnsavedWork(.asked(model.unsavedEntry))`; its tests add the entry to a `WorkspaceLeaveCheck` by hand. Copy that shape. `SourcePageModel.init` setting `context.hasOpenOwnerForm` with an `[unowned self]` closure after the sections exist is the pattern for a closure that needs `self` (D-3).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One kit type, `PVInlineDraft<Value: Equatable>`, holds an open draft or none, reads the saved value live, and reports saving and dirty; API in §6 macOS. It knows values and closures only. | Rule "An inline draft outlives a reload"; S18-05 reuses it for `MetadataModel.Draft`. | One type per editor — seven copies |
| D-2 | A closed draft shows the saved value; nothing re-seeds a draft. A saved value that changes under an open draft leaves it. A draft whose `saved` returns nil reads as closed and not dirty. | Removes every reset; a deleted note needs no call. | Reconciling in `apply` — a reset by another name |
| D-3 | `saved` is a property the owner sets once in its `init`: from `context` in the identity and credibility sections; with `[unowned self]` after the stored properties for the note edit. | The note's saved body depends on `editingNoteID`. | A draft object per Begin — two shapes for one concept |
| D-4 | Identity's `isSaving` is any of its three drafts saving; each identity save is refused while it is true, and the editors stay disabled while it is true, as today. Notes' `isSaving` is the edit's or the new note's. | `save` sends all three fields; two at once would undo one. | A disabled-state change — draws differently |
| D-5 | The new-note box is a draft that is always open: saved is "", dirty while its trimmed text is not empty, closed on a successful add. Credibility is the same shape over `SourceCredibilityDraft`: opened by the first chip or keystroke, closed by Save, Cancel or the no-write path. | Both are view drafts the map moves; a half-typed note is lost work. | Leaving the new-note box out — loses typed text on leave |
| D-6 | `SourcePageModel.unsavedEntries` builds the page's seven asked entries in page order (title, type, description, credibility, metadata, note edit, new note); `SourcePageView` installs them once at its root with the list form of `pvUnsavedWork`. | The root lives for the page; a section can unmount at Wide (it does not today) without dropping its entry. | Seven modifier calls in five views |
| D-7 | Each draft entry: state from the draft, discard closes it, show bumps its `showRequest`. The board's: state `.of(saving: savingFieldID != nil \|\| isSavingAddRow, dirty: hasUnsavedChanges)`, discard does nothing, show bumps `SourcePageModel.metadataShowRequest`. | Rule "The composer and the metadata board are bridged, not changed": every leave unmounts the board. | — |
| D-8 | Show is `pvShowsOnRequest(_:focus:)`: the view tags itself, scrolls into view through `pvScrollsRowIntoView(_:whenRequested:)` and claims focus through `FocusClaim.claim(_:)` when the request changes. Text editors pass a `PVFieldFocus`; the board passes none. | Working rule names both; one modifier for every editor and S18-05. | Focus by `activateOnAppear` — does not re-fire on a mounted editor |
| D-9 | Labels read mid-sentence after "This discards", lower case, keys under `sources.unsaved.*` (§6 Strings). | S18-01 D-12; `sourceTypes.unsaved.changes` is the precedent. | "the title" — reads as if the title is deleted |
| D-10 | `pvUnsavedWork(_ kinds: [PVUnsavedEntry.Kind])` adds every kind on appear in order and removes its own ids on disappear; the one-kind form calls it with one. | Seven entries from one place; one install path (S18-01 D-3). | Chaining seven modifiers through `AnyView` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVInlineDraft<Value>` *(new)* `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` | type | `PVInlineEdit` (control, no state); `MetadataBoardModel.drafts` (board-only dictionary) | The rule puts the draft beside the control; the board's buffers are frozen |
| `View.pvShowsOnRequest(_ request: Int, focus: PVFieldFocus? = nil)` *(new)*, same file | modifier | `pvScrollsRowIntoView(_:whenRequested:)`, `PVScrollsShowMoreReveals` | Composes them with an id and `FocusClaim`; no existing modifier claims focus too |
| `View.pvUnsavedWork(_ kinds: [PVUnsavedEntry.Kind])` *(new overload)* | modifier | `View.pvUnsavedWork(_:)` | Extends it: `PVUnsavedWorkInstall` changes from one `kind` and `entryID` to `[Kind]` and `[ID]`; the one-kind form calls the list form |
| `SourceCredibilityDraft` *(new)* `{ key: String; argument: String }` in `SourceCredibilitySection.swift` | type | `draftKey` + `argumentDraft` | Replaces them |
| `SourceIdentitySection.titleDraft`, `typeDraft`, `descriptionDraft: PVInlineDraft<String>` (`let`) | properties | the loose fields of the same names | Same names, new type |
| `SourceNotesSection.edit`, `composer: PVInlineDraft<String>` (`let`) | properties | `bodyDraft`, `draft` | Replace them |
| `SourceCredibilitySection.draft: PVInlineDraft<SourceCredibilityDraft>` (`let`) | property | `draftKey`, `argumentDraft` | Replaces them |
| `SourcePageModel.unsavedEntries: [PVUnsavedAsked]`, `private(set) var metadataShowRequest = 0` *(new)* | properties | `SourceTypePageModel.unsavedEntry` | Seven entries, one page |
| `SourcePageNoteComposer` *(new, private)* in `SourcePageNotesView.swift` | view | the composer `HStack` in `SourcePageNotesView.body` | Moved, so a keystroke re-evaluates the box, not the note list |
| `L10n.Sources.unsavedTitle`, `unsavedType`, `unsavedDescription`, `unsavedNote`, `unsavedNewNote`, `unsavedCredibility`, `unsavedMetadata` *(new)* | keys | `L10n.SourceTypes.unsavedChanges` | Same pattern |
| `FakeStore.updateSourceHold: FakeHold` *(new)* `macos/App/Platform/FakeStore.swift`; `updateSource` awaits it first | test hook | `updateSourceTypeHold` | Same hook, the identity write |
| `PVInlineDraftTests.swift` *(new)* | tests | `PVUnsavedWorkTests` | New type |

**Builds on.** S18-01's `PVUnsavedAsked`, `PVUnsavedState.of`, `pvUnsavedWork` and `WorkspaceLeaveCheck`; `pvScrollsRowIntoView`; `FocusClaim`; `PVFieldFocus`.
**Deletes.** `SourceIdentitySection`: `editingTitle`, `titleError`, `editingType`, `typeDraftID`, `typeError`, `editingDescription`, `descriptionError`, `resetIfChanged(from:to:)`, `reset()`, the stored `isSaving` (now computed), the line `typeDraftID = updated.sourceTypeID` in `save`. `SourceNotesSection`: `draft`, `bodyDraft`, `bodyError`, `reset()`, the stored `isSaving`. `SourceCredibilitySection`: `draftKey`, `argumentDraft`, `isDirty`, `isDirty(argument:)`, `resetDrafts()`. `SourcePageModel`: `appliedWorkspace` and the three resets in `apply`. Views: `SourcePageIdentityHeader` `@State titleDraft`; `SourcePageDescriptionView` `@State descriptionDraft` and `beginEdit()`; `SourcePageNotesView` `@State composerDraft`; `SourcePageNoteRow` `@State draft`, its `onChange(of: isEditing)`, `onClearError`, and `onSave`'s `String` argument; `SourcePageCredibilityView` `@State argumentLocal`, `.onAppear`, `.onChange(of:)`. The `appliedWorkspace` mention in `unsaved-work.md` §4.
**Next adds.** S18-05: `MetadataModel.draft` becomes `PVInlineDraft<MetadataModel.Draft>` and its page installs the entry; S18-04: these entries already report `.saving`; S18-06: the page's cache patches no longer have editor resets to work around.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| An editor stays open while the page reloads under it | `SourcePageDescriptionView`, `SourcePageNoteRow`, `SourcePageCredibilityView`, the header | The editor binds the draft, not the saved value (AC-1.1, AC-1.2, AC-1.3; T-3 to T-5) |
| Edit on another note while one is dirty | `SourceNotesSection.beginEdit(id:)` | Refused, the open one shown (AC-1.6, T-4) |
| A draft whose note is deleted | `SourcePageNotesView` `ForEach` | The row is gone; `edit.isOpen` false, entry nil (AC-1.5, T-4) |
| Keep editing on a Source page | `pvShowsOnRequest` on each editor and the board | The editor is mounted whenever its entry is dirty; the title is in the pinned header, where the scroll finds no id and does nothing, and focus still lands (manual check 3) |
| The page leaves (Source deleted: `leavesForSectionRoot`) | the installed entries | `fallbackToSectionRoot` does not ask; the root's disappear removes all seven |

### Scale

At the map's Scale (a Source page with 500 Artifacts): a keystroke writes one `PVInlineDraft.value`, which only the editor's own view reads, as the view `@State` did; the note list does not re-evaluate (`SourcePageNoteComposer`). A leave reads seven closures. No catalog read or write changes.

### Edges

- **Assumptions.** One identity write sends all three fields, so identity saves never overlap (D-4, T-3 `identitySavesDoNotOverlap`). Note ids are never reused, so a stale `editingNoteID` cannot match a new note (D-2). `PVUnsavedWorkInstall` adds once per appear (S18-01 T-2), so a list install adds seven, once.
- **Neighbors.** An editor open and unchanged: not dirty, no confirm (AC-2.5, T-1). Whitespace-only change to a text draft: not dirty, as Save today treats it (T-1). Type editor open with the picker blank: not dirty (custom `differs`, T-3). The board's own reset after a type change still runs (`typeChangeClearsTheAddRowsTakenField` stays green).
- **Removed inputs.** A deleted note's draft reads closed and leaves the list (AC-1.5). Discard closes every dirty draft; a saving one is not asked (S18-01 D-6).
- **Real data.** None — no table or seed.
- **Untrusted size.** None — seven entries from one view.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

```swift
// PVInlineDraft.swift (new)
@MainActor @Observable
final class PVInlineDraft<Value: Equatable> {
    private(set) var value: Value?            // the open draft; nil while closed
    private(set) var isSaving = false
    var error: String?
    private(set) var showRequest = 0
    /// The saved value, read live; nil when there is none (its row is gone). Set once by the owner.
    @ObservationIgnored var saved: @MainActor () -> Value? = { nil }
    @ObservationIgnored private let differs: @MainActor (Value, Value) -> Bool
    init(differs: @escaping @MainActor (Value, Value) -> Bool = { $0 != $1 })
    var isOpen: Bool                           // value != nil && saved() != nil
    var isDirty: Bool                          // open and differs(value, saved)
    /// What the editor shows: the draft while open, else the saved value. Setting opens it and clears `error`.
    var current: Value? { get set }
    func binding(else fallback: Value) -> Binding<Value>   // over `current`
    func begin(with start: Value? = nil)       // opens on `start`, else on saved(); clears error
    func cancel()                              // nothing while saving; else close()
    func close()                               // value = nil, error = nil
    enum Outcome { case saved, kept(error: String?) }
    /// Runs `write` on the open draft (nothing when closed or saving), isSaving around it;
    /// `.saved` closes it; `.kept(error:)` keeps it open with `error` set (nil shows none).
    func save(_ write: @MainActor (Value) async -> Outcome) async
    func unsavedEntry(label: @escaping @MainActor () -> String) -> PVUnsavedAsked   // weak self
}
extension PVInlineDraft where Value == String {
    static func text() -> PVInlineDraft<String>   // differs on trimmed text
}
extension View {
    func pvShowsOnRequest(_ request: Int, focus: PVFieldFocus? = nil) -> some View
    // @State id = UUID(); .id(id).pvScrollsRowIntoView(id, whenRequested: request)
    // .onChange(of: request) { if let focus { FocusClaim.claim(focus) } }
}
```

| Draft | Owner, `saved` | `differs` | Save, Cancel |
| --- | --- | --- | --- |
| `titleDraft` | identity, `context.workspace?.source.title` | trimmed | `saveTitle()`: empty → `.kept(error: pageTitleRequired)`, no write; else writes. `cancelEditTitle()` |
| `typeDraft` | identity, `context.workspace?.source.sourceTypeID` | `!a.isEmpty && a != b` | `beginEditType()` is `begin(with: "")`; `saveType()` writes the draft, or the saved type when the draft is blank, as today. Header: `if model.identity.typeDraft.isOpen` replaces `editingType` (line 272); `.onChange(of: typeDraft.isOpen)` hands focus to `.edit` as `editingType` did (line 176); the combo binds `typeDraft.binding(else: "")` (line 276); its `onChange(of: typeDraft.value)` saves when the value is non-nil, non-empty and not the saved type; the error line reads `typeDraft.error` |
| `descriptionDraft` | identity, `context.workspace?.source.description` | trimmed | `saveDescription()`, `cancelEditDescription()` |
| `edit` | notes, `items.first { $0.id == editingNoteID }?.body` | trimmed | `beginEdit(id:)` sets `editingNoteID`, then `begin()`; `saveEdit()` validates empty, unchanged closes without a write; `delete(id:)` of the edited note closes it |
| `composer` | notes, `""` | trimmed | `add()` trims; empty → `.kept(error: nil)`, no write; success closes it |
| `draft` | credibility, `SourceCredibilityDraft(key: savedKey, argument: savedArgument)` | key, or trimmed argument | New section accessors `selectedKey: String` (get) and `argument: String` (get/set), both over `draft.current`; `selectDraft(key:)` is `draft.current?.key = key`, and the `argument` setter is `draft.current?.argument = newValue` (closed, `current` is the saved value, so the first chip or keystroke opens the draft). `save()`: the no-write path → `.saved`; `cancel()`; `displayedGrade` and `isDashedUnset(draftKey:)` read `selectedKey`; the view binds `$model.credibility.argument` and reads `draft.isDirty` |

**Failure.** A failed write keeps the draft open. `saveTitle()`, `saveType()`, `saveDescription()` and `saveEdit()` return `.kept(error: context.fail(error))`, the field error as today. `add()` and credibility `save()` call `context.showFailure(error)`, the page banner as today, and return `.kept(error: nil)`. When `fail` returns nil (the Source is gone and the page leaves), the draft stays open with no error.

**Note edit.** A row edits when `editingNoteID == note.id && edit.isOpen`; `editingNoteID` is set only by `beginEdit(id:)` and never cleared (a closed draft makes it inert). `beginEdit(id:)` on another note while `edit.isDirty` opens nothing and calls `edit.show()`: a draft ends only by its own Save or Cancel (working rule "An inline draft outlives a reload"). While `edit` is open and not dirty, it switches as today.

Each section keeps its public method names (`saveTitle()`, `cancelEditTitle()`, `beginEditDescription()`, `beginEdit(id:)`, `add()`, `selectDraft(key:)`, `save()`, `cancel()` and the rest); their bodies call the draft. Views bind `draft.binding(else: "")` (or the credibility value's fields) and read `draft.isOpen`, `draft.error`, `draft.isDirty` where they read the loose fields. `SourcePageNoteRow` takes the `edit` draft and `isEditing`; it binds `edit.binding(else: note.body)`.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Entries | `.pvUnsavedWork(model.unsavedEntries.map { .asked($0) })` | `SourcePageView.body`, on the `Group` | D-6 |
| Show | `.pvShowsOnRequest(draft.showRequest, focus:)` | the title `PVTextArea` (header `MetaField` gains `.title`); type `PVComboBox` (existing `.combo`); description, note edit, new note and argument `PVTextArea`s (each view adds `private enum Field: Hashable { case editor }` and `@FocusState private var focus: Field?`, passed as `PVFieldFocus($focus, equals: .editor)`) | D-8 |
| Board show | `.pvShowsOnRequest(model.metadataShowRequest)` | `SourcePageMetadataView` body | No focus |

States: nothing changed → no entry dirty, no confirm. Accessibility: no change; focus returns to the editor on Keep editing.

### Strings

| Key | Value |
| --- | --- |
| `sources.unsaved.title` | the edit to the title |
| `sources.unsaved.type` | the edit to the type |
| `sources.unsaved.description` | the edit to the description |
| `sources.unsaved.note` | the edit to a note |
| `sources.unsaved.newNote` | the new note |
| `sources.unsaved.credibility` | the changes to the credibility assessment |
| `sources.unsaved.metadata` | the changes to the metadata |

Removed: none. Old scope copy: none.

## 7. Steps

**STEP-1 — The inline draft and the list install**
Files: `PVInlineDraft.swift` *(new)*, `PVUnsavedWork.swift`, `PVInlineDraftTests.swift` *(new)*, `PVUnsavedWorkTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: §6 macOS sketch; D-10 for the list overload. Add the `InlineEdit` row's mention of `PVInlineDraft` and `pvShowsOnRequest` to `macos/App/DesignSystem/README.md`.
Check: T-1, T-2 pass.

**STEP-2 — Labels**
Files: `macos/App/Platform/L10n.swift` (`enum Sources`), `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: the seven keys in §6 Strings.
Check: the project builds.

**STEP-3 — Identity drafts**
Files: `SourceIdentitySection.swift`, `SourcePageIdentityHeader.swift`, `SourcePageDescriptionView.swift`, `macos/App/Platform/FakeStore.swift`, `SourcePageModelTests.swift`.
Do: `updateSourceHold`, as `updateSourceTypeHold` is wired; the three drafts (§6 table, D-3, D-4, Failure); the views bind them and add `pvShowsOnRequest`; Deletes for these files; the `identity.resetIfChanged` line in `SourcePageModel.apply` goes. Update the identity tests to the drafts.
Check: identity tests and T-3 pass.

**STEP-4 — Note drafts**
Files: `SourceNotesSection.swift`, `SourcePageNotesView.swift`, `SourcePageModel.swift`, `SourcePageModelTests.swift`.
Do: `edit` and `composer` (§6 table, D-5, Note edit); `SourcePageNoteComposer`; `SourcePageNoteRow` reads the draft; Deletes for these files; the `notes.reset()` lines in `apply` go.
Check: notes tests and T-4 pass.

**STEP-5 — Credibility draft**
Files: `SourceCredibilitySection.swift`, `SourcePageCredibilityView.swift`, `SourcePageModel.swift`, `SourcePageModelTests.swift`.
Do: `SourceCredibilityDraft`, `draft` and the accessors (§6 table); Deletes for these files; the credibility reset in `apply` goes, then `previous` and `appliedWorkspace` are unused and go.
Check: credibility tests and T-5 pass.

**STEP-6 — The page joins the list**
Files: `SourcePageModel.swift`, `SourcePageView.swift`, `SourcePageMetadataView.swift`, `SourcePageModelTests.swift`.
Do: `unsavedEntries` (D-6, D-7) with the §6 Strings labels; `metadataShowRequest`; the root install; the board's show.
Check: T-6, T-7 pass; `rg -n "resetIfChanged|resetDrafts|appliedWorkspace" macos/App/Features/Sources` → only `metadata.resetIfChanged`.

**STEP-7 — Docs**
Files: `docs/macos-client-patterns.md` ("Unsaved work and row commits": an inline draft is a `PVInlineDraft` in its section model, never view state; a reload does not end it; it adds an asked entry; Keep editing shows it through `pvShowsOnRequest`), `docs/deployment-plan/spike-18/unsaved-work.md` §4 and `deployment-plan.md`'s Batch 2 working rule and S18-06 scope entry (drop `appliedWorkspace` from what S18-06 removes), `completed.md`, `deployment-plan.md` (map row), this plan (status); the patch bump in `VERSION`, `core/version.go` and the three `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: per the Definition of done.
Check: links resolve; `scripts/check-pr.sh` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Keep an open description edit through a title save."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVInlineDraftTests.swift` `closedShowsSavedAndIsClean`, `beginEditAndCancel`, `savedChangeLeavesTheDraft`, `goneSavedReadsClosed`, `saveClosesOnNilAndKeepsOnMessage`, `cancelWhileSavingDoesNothing`, `trimmedTextIsNotDirty`, `entryReportsAndDiscards` *(new)* | saved "a": closed → `current` "a", not dirty, entry state nil. `begin()`, `current` = "b" → dirty, `error` cleared. saved becomes "c" → `current` "b". saved nil → `isOpen` false, not dirty. `save { _ in nil }` → closed, `isSaving` true inside the write; `save { _ in "bad" }` → open, `error` "bad". Cancel while saving → open. "a " vs "a" → not dirty. Entry: `.dirty`, `.saving` inside a save, nil closed; `discard()` closes; `show()` → `showRequest` + 1 | D-1, D-2, AC-2.5 |
| T-2 | Swift | `PVUnsavedWorkTests.swift` `listModifierAddsInOrderAndRemovesItsOwn` *(new, `.hostedWindows`)* | a hosted view with `pvUnsavedWork([a, b, c])` → entries in that order; another view's entry beside it; hide the first → only the other stays | D-10 |
| T-3 | Swift | `SourcePageModelTests.swift` `titleSaveKeepsAnOpenDescriptionEdit`, `identitySavesDoNotOverlap`, `openTypePickerIsNotDirty` *(new)* | Audit H5's test with `descriptionDraft.isOpen` and `current == "Held by Mary, 1920s"` after `followWorkspace`. `store.updateSourceHold.isOn = true`, description open and changed, a `Task` runs `saveTitle()`, `store.updateSourceHold.untilSuspended(1)`: `titleDraft.isSaving`, `identity.isSaving`, the title entry `.saving`; `await saveDescription()` returns with `updateSourceHold.count == 1` and the description still open; `release()` → title saved, description still open. `beginEditType()` → `typeDraft.isDirty` false | AC-1.1, D-4 |
| T-4 | Swift | same, `noteAddKeepsAnOpenNoteEdit`, `deletedNoteReadsClosed` *(new)* | note A open with "Changed", `composer.current = "Second"`, `add()`, `followWorkspace` → `edit.current == "Changed"`, `composer.isDirty` false. A open, A removed from `store.notesBySource`, `let _: QueryHandle<CatalogSourceWorkspace> = session.reread(.sourceWorkspace(project: session.projectKey, sourceId: sourceID))`, `followWorkspace` → `edit.isOpen` false, the note entry's state nil. A open with "Changed", `beginEdit(id: B)` → `editingNoteID` A, `edit.current` "Changed", `edit.showRequest` + 1; A unchanged, `beginEdit(id: B)` → B open | AC-1.2, AC-1.5, AC-1.6 |
| T-5 | Swift | same, `credibilityDraftSurvivesAReload`, `closedCredibilityFollowsSaved` *(new)* | `selectDraft("high_trust")`, argument "Film", a note added, follow → `draft.current` = (high_trust, "Film"), dirty. Untouched; `store.credibilityBySource` set to low_trust, reread as in T-4, `followWorkspace` → `displayedGrade?.key == "low_trust"` | AC-1.3, AC-1.4 |
| T-6 | Swift | same, `unsavedEntriesNameEachDirtyDraft` *(new)* | nothing open → every state nil. Description "New text", composer "half", `metadata.setTyped(true, fieldID:)` → labels of the dirty ones, in order: "the edit to the description", "the changes to the metadata", "the new note" | D-6, D-7, D-9 |
| T-7 | Swift | same, `leaveAsksDiscardsAndShows` *(new)* | the page's entries added to a `WorkspaceLeaveCheck(work:)`; `hold` → true, `ask.labels` = ["the edit to the description", "the new note"]; `discard()` → step runs once, both drafts closed. Again; `keepEditing(showing: true)` → step not run, `descriptionDraft.showRequest` + 1, drafts kept. Board alone dirty, `keepEditing(showing: true)` → `metadataShowRequest` + 1 | AC-2.1, AC-2.2, AC-2.3, AC-2.4 |

Existing tests updated to the drafts, same expectations: `saveTitleUpdatesCommittedTitle`, `renameAppliesItsEffects`, `saveTypeUpdatesCommittedType`, `cancelEditTypeRestoresSavedType`, `saveDescriptionUpdatesCommittedDescription`, `cancelEditDescriptionDiscardsDraft`, `updateSourceFailureSurfacesOnTitleError`, `emptyTitleDraftSetsValidationError`, `selectCredibilityDraftDoesNotPersistUntilSave`, `standardWithEmptyArgumentDoesNotWriteRow`, `cancelCredibilityRestoresDraftFromSaved`, `saveCredibilityKeepsLineBreaks`, `notesCRUD`, `cancelNoteEditRestoresCommittedBody`, `emptyNoteBodyDraftSetsValidationError`, and `addNoteFailureSurfacesPageError`, which also asserts `composer.current == ` the typed text (AC-1.7).

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests` (metadata board tests through `apply`), `WorkspaceLeaveCheckTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored; git diff --stat shows no file under macos/App/Features/MetadataBoard or macos/App/Features/CitationComposer
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — not gated; PVInlineDraft draws nothing, and the working rule "An inline draft outlives a reload" names it
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: macos-client-patterns.md, unsaved-work.md §4, DesignSystem/README.md (STEP-1, STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a Source with a description and two notes. Click Edit description, type a sentence. Click the title's pencil, rename it, press Return. The title changes; the description editor is still open with the sentence (bar 1).
2. Click Edit on the first note, change its text. Type "Second" in the new-note box and press Add note. The new note shows; the first note's editor is still open with its change.
3. With the description editor holding unsaved text, scroll to the notes and click Metadata in the sidebar. The confirm names "the edit to the description". Keep editing: the page scrolls to the description and the cursor is in it. Click the sidebar again, Discard: the Metadata page opens.
4. Back on the Source, click Add metadata, pick a field, then click Sources in the sidebar: the confirm names "the changes to the metadata"; Keep editing scrolls to the board with the row as it was.
5. Click Edit on the title and change nothing; click the sidebar: no confirm.
6. Do 1 and 3 at Regular and at Wide.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A keystroke re-evaluates more of the page than the view `@State` did | Drafts are their own observable objects read only by their editor (Scale); manual check 1 on a Source with 500 Artifacts, typing stays smooth |
| `@ObservationIgnored var saved` set after `init` reads the old `{ nil }` in a test that skips the owner's init | Only owners create drafts; T-1 sets `saved` itself |

**Stop and report if:**

- `SourcePageModel.apply` or `SourceIdentitySection.save` no longer does what §4 says.
- A metadata board test fails because `apply` lost its resets (the board must keep `resetIfChanged`; a failure means it depended on another reset).
- `pvShowsOnRequest` cannot scroll the page: the `.id` it adds is not found by `pvScrollsRowIntoView` inside `PVPageColumns`'s `ScrollView` (manual check 3).
- A change under `Features/MetadataBoard` or `Features/CitationComposer` looks needed.
- `PVFieldFocus` on a `PVTextArea` changes its Tab or Escape behavior.

## 12. Open questions

None.

## 13. PR

**Title:** S18-02 — An inline edit keeps its draft through a reload
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-02-inline-drafts.md`.
