# S20-10 — The Properties and Metadata fields pages keep typed work

**Status:** Draft
**Spike / slice:** Spike 20 · Slice 5 — Titles, dates and typed work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refused action shows the editor already open, and a click opens a field the page already draws)
**Board:** —
**Depends on:** —
**Blocks:** S20-20 (it rewrites the Property create's save on the shape this PR leaves)
**Branch:** `s20-10-pages-keep-typed-work`
**Version bump:** patch — behavior fixes and two announcements, no new screen or RPC ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md) (a kit method), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md) (row selection follows the location), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** audit [M6, M7 and L17](../app-audit.md); working rules "(Batch 5) An action inside a page never replaces an open draft, and `PVInlineDraft` holds the refusal" and "The metadata board's UI is not changed"; the map's [S20-10 scope entry](../deployment-plan.md#s20-10--the-properties-and-metadata-fields-pages-keep-typed-work); [unsaved work and row commits](../../../macos-client-patterns.md); the kit README on form dialogs that save (`macos/App/DesignSystem/README.md`, "Form dialog on macOS")
**Planned:** 2026-12-11 against `main` @ `84d5703`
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

Typed work on the Metadata fields page, the Properties page, a Source's notes and the omnibar is no longer lost or ignored without a word. Add field refuses while a field's edit holds typed changes, and shows that edit. Finishing the Property create sheet while a leave is held goes where the leave asked. Keep editing leaves the omnibar's query as typed. A failed Property create is spoken once. A note delete pressed while a note is saving says why it did nothing. A click on a field while a new field is being added opens that field.

**Why now.** Audit items M6, M7 and three parts of L17; the Batch 5 rule puts the refusal on `PVInlineDraft` so the metadata board's redesign and every later page get it from the kit.

**What stays.** A click on another field while one is being edited still asks "Discard changes?", as every move to another place does (user, 2026-12-11). Editing a note while another note's edit is dirty refuses as today. The metadata board (`Features/MetadataBoard`) is not changed. A new Property and its types are still several writes (S20-20).

## 2. User stories

**US-1.** As a researcher editing a metadata field, when I press Add field, my typed changes stay so that I decide what happens to them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Field "Author" selected, label typed as "Authors"; press Add field | The page stays on Author with "Authors" typed; the label field takes focus; VoiceOver says "Save or revert the changes to this field first." |
| AC-1.2 | Field "Author" selected with nothing changed; press Add field | The add form opens, as today |
| AC-1.3 | Author's Save changes running; press Add field | Refused as AC-1.1 |
| AC-1.4 | "Authors" typed on Author; click the field "Parish" in the list | "Discard changes?" is asked, as today. Discard opens Parish; Keep editing stays on Author with "Authors" typed |

**US-2.** As a researcher adding a field, when I click a field in the list, that field opens.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Add field pressed from Author, nothing typed; click Parish | Parish opens for editing; the add form closes |
| AC-2.2 | Add form with "Parish register" typed; click Parish | "Discard changes?" is asked. Discard opens Parish; Keep editing stays on the add form with the text |
| AC-2.3 | Add form open; the fields list reloads (another write lands) | The add form stays open with what is typed |

**US-3.** As a researcher creating a Property, when I press Back and then finish the create sheet, I land where Back goes.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Create sheet with "Occupation" typed; press Create, then Back before the save returns | The sheet closes; the app goes Back; it does not open Occupation |
| AC-3.2 | Same sheet; press Create and wait | The sheet closes and Occupation opens, as today |
| AC-3.3 | Combo box "Add a property" on Person; pick "Religion", press Back before the write returns | The app goes Back and stays there |
| AC-3.4 | Create refused (a label whose key exists) | The sheet stays open with its callout; VoiceOver speaks the error once; the inspector behind it shows no copy of the error |
| AC-3.5 | The create saved but its reply was lost | The sheet closes and no Property opens, as today |

**US-4.** As a researcher with typed work on a page, when I pick an omnibar hit and answer Keep editing, my query stays.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A field's edit dirty; type "Hansen" in the omnibar, pick a hit, answer Keep editing | The omnibar reads "Hansen"; its list is closed; the field's edit is shown |
| AC-4.2 | Nothing unsaved; pick a hit | The hit opens; the query clears, as today |
| AC-4.3 | As AC-4.1, answer Discard | The hit opens; the omnibar still reads "Hansen" with its list closed |

**US-5.** As a researcher on a Source page, a note action refused during a save says so.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | A new note "Baptism entry" saving; confirm Delete on another note | Nothing is deleted; the new-note box is shown; VoiceOver says "Wait until the new note is saved." |
| AC-5.2 | A note's edit with typed changes; press Edit on another note | Refused as today: the open edit is shown; VoiceOver says "Save or cancel the open note edit first." |
| AC-5.3 | New-note box holds typed text, not saving; confirm Delete on another note | The note is deleted; the typed text stays |

## 3. Scope

| In | Covered by |
| --- | --- |
| `PVInlineDraft.refuses(_:)` and `refusalCount`; kit README | STEP-1, D-1, D-2 |
| Notes: Edit and Delete refuse through the kit; the section's counter goes | STEP-2, AC-5.1–5.3 |
| Add field refuses a dirty or saving edit, with an announcement | STEP-3, AC-1.1–1.3 |
| A location change while adding opens the clicked field | STEP-3, AC-2.1–2.3, D-5 |
| Property create sheet saves through `pvFormDialog(isPresented:…onSave:)` and `goAfterSaveFromHere()`; combo add captures it | STEP-4, AC-3.1–3.3, AC-3.5 |
| A create error lives in the sheet only | STEP-4, AC-3.4 |
| Omnibar keeps the query when the move is held | STEP-5, AC-4.1–4.3 |
| Map, working rule and Goal bar 12 say a row click asks | STEP-6 |

| Out | Home |
| --- | --- |
| The metadata board's own rows (H4) | [metadata board redesign idea](../../../ideas/metadata-board-redesign.md) |
| Sign out and Close project discarding drafts before their question (L8) | [unsaved work follow-ups idea](../../../ideas/unsaved-work-followups.md) |
| A credibility save with no grades (L17) | [Source page follow-ups idea](../../../ideas/source-page-followups.md) |
| The Move dialog's target memo (L17) | S20-11 |
| A new Property and its types in one write | S20-20 |
| The Properties identity editor's draft in view state | not planned ([`macos-client-patterns.md`](../../../macos-client-patterns.md) says so) |
| Clearing the query after a Discard (AC-4.3) | not planned (D-7) |
| A Subject card's open row on the Evidence graph | not planned (Spike 19's rule: a click off closes it) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Draft | `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` `PVInlineDraft` | Has `show()` and `showRequest`; no refusal, so each page writes its own |
| Notes | `macos/App/Features/Sources/SourceNotesSection.swift` `beginEdit(id:)` | Hand-writes the refusal (`isDirty \|\| isSaving` → `show()`, `refusedEditCount += 1`) |
| Notes | same, `refusedEditCount` | Section counter; read by `SourcePageNotesView.swift` `.pvAnnounce(…, trigger: model.notes.refusedEditCount)` and `SourcePageModelTests.noteAddKeepsAnOpenNoteEdit` |
| Notes | same, `delete(id:)` | `guard !isSaving else { return }`: a confirmed delete during a save does nothing and says nothing |
| Metadata | `macos/App/Features/Metadata/MetadataModel.swift` `openAdd()` | Calls `draft.close()` whatever the draft holds: a dirty edit is lost |
| Metadata | same, `syncSelection(from:)` | `if isAdding { return .ignored }`: a clicked field never opens while adding; after Discard the page shows a blank add form |
| Metadata | `MetadataListPane.swift` `selection` | A row click is `navigation.go(to:)`, so the leave check asks "Discard changes?"; stays as it is |
| Metadata | `MetadataView.swift` `MetadataContent` | Hosts `.pvUnsavedWork(.asked(model.unsavedEntry))`; announces nothing for the draft |
| Properties | `macos/App/Features/Properties/PropertiesView.swift` `PropertiesCreateHost` | `pvFormDialog(isPresented:…onConfirm:)` runs `submitCreate` in a `Task`, then `navigation.go(to:)`: a held leave is replaced (M6) |
| Properties | same, `.onChange(of: model.addPropertySelection)` | `navigation.go(to:)` after `addPropertyFromCombo()`: goes even after the researcher left |
| Properties | same, inspector `if let formError = model.formError, !model.isEditingIdentity` and `PropertiesCreateForm` `if let formError = model.formError` | One error drawn twice while the sheet is up; each `PVCallout` announces |
| Properties | `PropertiesModel.swift` `submitCreate(_:)` | Returns `WorkspaceLocation?`; calls `closeCreate()` itself on success and on `CatalogSavedWithoutRow`; writes `formError` |
| Omnibar | `macos/App/Features/Workspace/OmnibarResultsModel.swift` `activate(_:navigation:)` | `navigation.go(to:)` then `clearAfterNavigate()` always: Keep editing finds the query gone |
| Tests | `PVInlineDraftTests`, `SourcePageModelTests.noteAddKeepsAnOpenNoteEdit`, `MetadataModelTests.syncSelectionIgnoredWhileAdding`, `PropertiesModelTests` (`createPropertyUsesResearcherValueTypesOnly`, `createRefusesAfterAFailedLoad`, `createAppliesEachWriteAsItLands`, `createDefaultsToOneValueAndCanSubmitSeveral`, `singleOnlyCreateHoldsOneValue`), `OmnibarResultsModelTests.activateCommitsNavigationAndClearsResults` | Pin today's behavior; the ones this PR changes are in §8 |

**Precedent.** `SourceTypeAddDialog.swift` is the sheet to copy: `onSave` reads `navigation.goAfterSaveFromHere()` and returns `create().onSave { goAfter(…) }` over a `CatalogSheetSave` (`macos/App/Features/Workspace/Session/CatalogSheetSave.swift`); `SourceTypeAddModel.create()` keeps its error as `createError`, apart from the page's. `SourceNotesSection.beginEdit` is the refusal the kit takes. `WorkspaceNavigationTests.goAfterSaveOnlyFromThePage` holds a leave with `ReplyBox`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One kit method, `refuses(_ interruption:) -> Bool`, with two cases: `.replace` refuses while dirty or saving, `.writeBeside` only while saving. A refusal calls `show()`, adds 1 to `refusalCount` and returns true | Working rule (Batch 5): one method on `PVInlineDraft`. A note delete beside a dirty new-note box must still go (AC-5.3) | Refusing a delete whenever the box is dirty — blocks deletes for no loss |
| D-2 | The kit holds no copy. Each page's view announces on its draft's `refusalCount` with `.pvAnnounce(_:trigger:)`, as the notes view does today | The words name the page's own buttons (Revert, Cancel) | A kit string — one sentence cannot name every page's buttons |
| D-3 | A row click on the Metadata fields page keeps asking "Discard changes?" through the leave check (user, 2026-12-11) | A row click is a move in history; the window asks for every move | Refusing a row click — the map's first reading; it leaves no way to discard by clicking |
| D-4 | `openAdd()` refuses with `.replace` before anything else | Add field is an action inside the page, not a move | Asking "Discard changes?" — the rule says refuse |
| D-5 | While adding, `syncSelection(from:)` ignores only a location whose `fieldId` equals the add's `resumeID`; any other location applies, which ends the add (user, 2026-12-11) | A list reload re-sends the place the add opened on; a click or Back sends another, after the leave check asked | Ignoring every location while adding — today's bug |
| D-6 | `submitCreate(_:)` returns `CatalogSheetSave<WorkspaceLocation>` and no longer calls `closeCreate()`; the sheet closes through its binding, which calls `closeCreate()`. Its validation and write errors go to `createError` *(new)*, which only the sheet draws; `formError` stays the inspector's | As `SourceTypeAddModel`; a sheet the model closes mid-save can drop the held step | Hiding the inspector callout while `createOpen` — two owners of one error stay |
| D-7 | `activate` goes, then clears only when `navigation.currentLocation == hit.location`; otherwise it calls `closePanel()`, which keeps the query. After a later Discard the query stays as typed | The navigation has no hook on a held leave's step; a typed query left visible loses nothing | Restoring the query on Keep editing — the restore re-runs the search and reopens the list over the shown editor |
| D-8 | The combo add reads `let goAfter = navigation.goAfterSaveFromHere()` before its `Task` and calls `goAfter(location)` | Kit README: a save's own navigation goes through it | — |

**Rules this plan bends.** The working rule "(Batch 5) An action inside a page never replaces an open draft, and `PVInlineDraft` holds the refusal" and the S20-10 scope entry name a row click as refused → a row click is a move, and the user kept its question (2026-12-11) → STEP-6 adds that to the rule, the scope entry and Goal bar 12.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PVInlineDraft.Interruption` *(new)*, `refuses(_:)` *(new)*, `refusalCount` *(new)* | type / func | `SourceNotesSection.beginEdit`, `refusedEditCount` | Moves them into the kit (D-1) |
| `PropertiesModel.createError` *(new)* | property | `SourceTypeAddModel.createError` | Same shape; extended, not shared, since each sheet model owns its error |
| `L10n.Metadata.addFieldRefused` *(new)*, `L10n.Sources.noteAddSaving` *(new)* | key | `L10n.Sources.noteEditRefused` | One per page's buttons (D-2) |
| `addSourceNoteHold` *(new)* in `FakeStore` | test helper | `updateSourceHold` | Same `FakeHold` pattern for another call |
| `ReplyBox` moved to `macos/ProvenenciaTests/ReplyBox.swift` *(new)* | test helper | `WorkspaceNavigationTests.swift`'s private `ReplyBox` | Omnibar test needs it; moved, not copied |

Searched for a refusal elsewhere (`showRequest`, `refused`, `isDirty || .*isSaving` in `macos/App`): only `SourceNotesSection` writes one by hand.

**Builds on.** `PVInlineDraft.show()`/`pvShowsOnRequest`; `goAfterSaveFromHere()` and `CatalogSheetSave.onSave`; the leave check's `.asksItself` sheet entry, which waits on a running save before the held leave goes on.
**Deletes.** `SourceNotesSection.refusedEditCount`; the hand-written refusal in `beginEdit`; `delete(id:)`'s silent `guard !isSaving`; the `closeCreate()` calls inside `submitCreate`; the inspector's draw of a create error.
**Next adds.** The metadata board's redesign calls `refuses(.replace)` on its row drafts ([idea](../../../ideas/metadata-board-redesign.md)). S20-20 changes only the write inside `submitCreate`; the return type and sheet wiring stay.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A location with another `fieldId` while adding | `MetadataModel.applySelection(_:)` | Sets `mode` for the new id; a missing id returns `.missingDeepId` and the view falls back to the root, as for any deep id |
| The create sheet closed by `afterSave` | `createOpenBinding` set → `closeCreate()` | Clears `draft`, `formError` and `createError`; `syncSelection` stops ignoring once `createOpen` is false |

### Scale

None — no write, list or loop changes; each refusal is a constant-time check.

### Edges

- **Assumptions.** `resumeID` equals `currentLocation.fieldId` when Add field is pressed: `openAdd()` takes it from `.viewing`/`.editing`, which follow the location, and `.empty` pairs with the section root (T-3 holds both).
- **Neighbors.** Add field on a clean open draft switches (AC-1.2); a note delete beside a dirty, idle box goes (AC-5.3); a click on the field the add opened from stays on the add form (same location, nothing moves).
- **Removed inputs.** A field deleted while its edit is dirty reads closed (`saved` nil), so `refuses(.replace)` returns false and Add field opens (T-1).
- None for real data or untrusted size — nothing is read from data.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

```swift
// PVInlineDraft
enum Interruption: Equatable {
    /// Opens another editor in this one's place: refused while dirty or saving.
    case replace
    /// Writes beside this editor in the same section: refused while saving.
    case writeBeside
}
/// Raised by each refusal; the page's view announces on it.
private(set) var refusalCount = 0
func refuses(_ interruption: Interruption) -> Bool
```

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Add field refusal | `pvAnnounce(_:trigger:)` | `MetadataView.swift` `MetadataContent` | Trigger `model.draft.refusalCount`; the label field already shows on `showRequest` |
| New-note refusal | `pvAnnounce(_:trigger:)` | `SourcePageNotesView.swift` | Trigger `model.notes.composer.refusalCount`; the edit's line moves to `model.notes.edit.refusalCount` |
| Create sheet | `pvFormDialog(isPresented:…onSave:)` | `PropertiesView.swift` `PropertiesCreateHost` | `onSave: { let goAfter = navigation.goAfterSaveFromHere(); return await model.submitCreate(draft).onSave { goAfter($0) } }` |
| Create error | `PVCallout` | `PropertiesCreateForm` | Reads `model.createError` |

### Strings

L10n keys *(new)*:
- `L10n.Metadata.addFieldRefused` = "Save or revert the changes to this field first." (`metadata.form.addFieldRefused`; comment: announced when Add field is refused because the open field has unsaved changes or is saving)
- `L10n.Sources.noteAddSaving` = "Wait until the new note is saved." (`sources.page.noteAddSaving`; comment: announced when a note delete is refused while the new note saves)

Changed comment: `sources.page.noteEditRefused` also covers a note delete refused while a note edit saves.

## 7. Steps

**STEP-1 — The kit refuses**
Files: `PVInlineDraft.swift`, `macos/App/DesignSystem/README.md` (InlineEdit row), `macos/ProvenenciaTests/PVInlineDraftTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: add the members in §6 macOS. Add to the README's InlineEdit row: "`refuses(_:)` is the one refusal of an action over an open draft: `.replace` while dirty or saving, `.writeBeside` while saving; it shows the editor and raises `refusalCount`, which the page announces."
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVInlineDraftTests` passes with T-1.

**STEP-2 — Notes use it**
Files: `SourceNotesSection.swift`, `SourcePageNotesView.swift`, `L10n.swift`, `Localizable.xcstrings`, `macos/App/Platform/FakeStore.swift` (`addSourceNoteHold` awaited at the top of `addSourceNote`, as `updateSource` awaits its hold), `SourcePageModelTests.swift`. Skill: `add-localized-string`.
Do: `beginEdit` returns early when `editingNoteID == id`, then when `edit.refuses(.replace)`. `delete(id:)` replaces its guard with `if edit.refuses(.writeBeside) || composer.refuses(.writeBeside) { return }`. Delete `refusedEditCount`. The notes view announces `noteEditRefused` on `edit.refusalCount` and `noteAddSaving` on `composer.refusalCount`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests` passes with T-2.

**STEP-3 — Metadata fields page**
Files: `MetadataModel.swift`, `MetadataView.swift`, `L10n.swift`, `Localizable.xcstrings`, `MetadataModelTests.swift`.
Do: `openAdd()` starts with `guard !draft.refuses(.replace) else { return }` (D-4). In `syncSelection(from:)` replace `if isAdding { return .ignored }` with: when `mode` is `.adding(let resumeID)`, return `.ignored` if `location.fieldId == resumeID`, else set `mode = .empty` and go on, so `applySelection` or `clearHistorySelection` (whose `guard !isAdding` would otherwise keep the form) applies the location (D-5). `MetadataContent` announces `addFieldRefused` on `model.draft.refusalCount`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/MetadataModelTests` passes with T-3, T-4.

**STEP-4 — Property create and combo add**
Files: `PropertiesModel.swift`, `PropertiesView.swift`, `PropertiesModelTests.swift`.
Do: D-6: `submitCreate` returns `.failed` where it returned nil, `.savedWithoutRow` on `CatalogSavedWithoutRow`, `.saved(location)` on success; it sets `selectedPropertyID` and the toast as today and calls no `closeCreate()`. `createError` is cleared by `openCreate()`, `closeCreate()` and the start of each `submitCreate`. Move the sheet onto `onSave` (§6 macOS); the inspector's `formError` callout is unchanged and no longer sees create errors. D-8 for the combo.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PropertiesModelTests` passes with T-5 and the updated tests.

**STEP-5 — Omnibar**
Files: `OmnibarResultsModel.swift`, `OmnibarResultsModelTests.swift`, `ReplyBox.swift` *(new)*, `WorkspaceNavigationTests.swift`.
Do: D-7. Move `ReplyBox` out of `WorkspaceNavigationTests.swift` as an internal type, unchanged.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/OmnibarResultsModelTests -only-testing:ProvenenciaTests/WorkspaceNavigationTests` passes with T-6.

**STEP-6 — Docs**
Files: `deployment-plan.md` (Goal bar 12, the Batch 5 rule, the S20-10 scope entry and map row), `docs/macos-client-patterns.md` (unsaved work paragraph), `completed.md`, this plan.
Do: in bar 12, the sentence "With a field's name being edited on the Metadata fields page, Add field and a click on another row leave the edit open and say so." becomes "With a field's name being edited on the Metadata fields page, Add field leaves the edit open and says so, and a click on another field asks Discard changes?, as every move does." The Batch 5 rule gains: "A move to another place (a list row, Back) is not such an action: the leave check asks (user, 2026-12-11)." The scope entry drops "and a click on another row call it", and says a click while adding opens the field. In `macos-client-patterns.md`, after the sentence that ends "Keep editing shows it through `pvShowsOnRequest(draft.showRequest, focus:)` on the editor.", add: "An action inside the page that would replace or write beside an open draft asks `draft.refuses(_:)` first; a refusal shows the editor and the page announces on `refusalCount`." Then the DoD lines.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-10-pages-keep-typed-work.md` reports no errors; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PVInlineDraftTests` `refusesWhatWouldCostTheDraft` *(new)* | Closed → both false, count 0. Open clean → `.replace` false. Typed → `.replace` true, `.writeBeside` false, `showRequest` +1, count 1. Saving (held write) → both true. Row gone (`saved` nil) → `.replace` false | D-1, AC-5.3 |
| T-2 | Swift | `SourcePageModelTests` `noteAddKeepsAnOpenNoteEdit` (counter reads `edit.refusalCount`) and `aNoteDeleteDuringAnAddIsRefused` *(new)* | `addSourceNoteHold` on, add "Baptism entry", confirm delete of note A → A remains, `composer.refusalCount` 1, composer `showRequest` +1; release → note added; delete A again → gone. Box typed, idle; delete A → gone, box text kept | AC-5.1–5.3 |
| T-3 | Swift | `MetadataModelTests` `addFieldKeepsAnEditsTypedChanges` *(new)* | Select "1", label typed → `openAdd()` → mode `.editing(id: "1")`, label as typed, `draft.refusalCount` 1, `showRequest` +1. Revert, `openAdd()` → `.adding(resumeID: "1")`. Saving held → refused | AC-1.1, AC-1.2, AC-1.3 |
| T-4 | Swift | `MetadataModelTests` `syncSelectionIgnoredWhileAdding` → renamed `whileAddingOnlyItsOwnPlaceKeepsTheForm` | Select "1", `openAdd()`; sync fieldId "1" → `.ignored`, adding. Sync fieldId "2" → `.applied`, `.editing(id: "2")`. `openAdd()` from "2", sync root → `.applied`, `.empty`. From root: `openAdd()`, sync root → `.ignored` | AC-2.1, AC-2.3, D-5 |
| T-5 | Swift | `PropertiesModelTests` `aCreateLeavesTheSheetToItsSaveAndKeepsItsError` *(new)* | Success → `.saved(location)`, `createOpen` still true; then `closeCreate()` → false. Duplicate key → `.failed`, `createError` set, `formError` nil. `CatalogSavedWithoutRow` → `.savedWithoutRow` | AC-3.2, AC-3.4, AC-3.5, D-6 |
| T-6 | Swift | `OmnibarResultsModelTests` `aHeldMoveKeepsTheQuery` *(new)* | `ReplyBox().holding` added to `navigation.leaveCheck.work`; query "Hansen", activate → location unchanged, query "Hansen", `isPresented` false; `reply.keepEditing()` → query "Hansen". Without the entry → `activateCommitsNavigationAndClearsResults` unchanged | AC-4.1–4.3 |

Updated, not new: the five `PropertiesModelTests` in §4 read `.row` (`CatalogSheetSaveRow.swift`) or `.isFailed`; `createAppliesEachWriteAsItLands` reads `createError`.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `SourcePageModelTests`, `PropertiesModelTests`, `WorkspaceNavigationTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name (`refusedEditCount`, `syncSelectionIgnoredWhileAdding`) `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no brief: nothing new is drawn
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated: docs/macos-client-patterns.md (STEP-6)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

With VoiceOver on, at Regular and Wide:

1. AC-1.1, AC-1.2, AC-1.4. Metadata fields: select Author, type "Authors" in Label, press Add field → Author stays with "Authors", Label focused, VoiceOver speaks the refusal. Click Parish → "Discard changes?"; Keep editing keeps "Authors"; Discard opens Parish.
2. AC-2.1, AC-2.2. Add field, type "Parish register", click Parish → question; Discard opens Parish. Add field again, nothing typed, click Author → Author opens.
3. AC-3.1, AC-3.2, AC-3.4. Properties: New property, type "Occupation", press Create and at once Back (⌘[) → Back wins; the Property exists in the list. Again without Back → Occupation opens. Create "Occupation" again → one spoken error, no callout in the inspector.
4. AC-3.3. Person type: pick a property in "Add a property", press Back at once → the app stays where Back went.
5. AC-4.1, AC-4.2, AC-4.3. Metadata field dirty; omnibar "Hansen", pick a hit, Keep editing → "Hansen" stays, list closed. Again, Discard → the hit opens.
6. AC-5.2. Source page: on a slow save the delete refusal is hard to hit by hand; T-2 covers it. Edit a note, type, press Edit on another note → refused and spoken, as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The sheet's step is dropped if the model closes the sheet during the save | D-6: only the sheet closes it; manual check 3 |
| A reload while adding from a field whose location differs from `resumeID` ends the add | T-4 pins that `openAdd()` takes `resumeID` from the mode that follows the location |
| S19-08's card row holds a `PVInlineDraft` | Additive members only; the card row does not call `refuses(_:)` (the map's S20-10 and S19-08 note) |

**Stop and report if:**

- A row click on the Metadata fields page does not ask "Discard changes?" with a dirty edit at the planning base (D-3 rests on it).
- `pvFormDialog(isPresented:…onSave:)` does not set `isPresented` false after a returned step, so `closeCreate()` never runs.
- `SourceTypeAddDialog`'s flow does not let a leave held during its save win (the same kit path as AC-3.1).
- Any page other than those in §4 calls `refusedEditCount` or relies on `openAdd()` closing a dirty draft.

## 12. Open questions

None.

## 13. PR

**Title:** S20-10 — The Properties and Metadata fields pages keep typed work
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-10-pages-keep-typed-work.md`.
