# S17-14 — Working label editor

**Status:** Landed in [#1122](https://github.com/Jake-Robins-Studios/provenencia/pull/1122) (2026-12-03)
**Landed:** `researchLabelDialog(_:pageIdentifier:)` takes the page identifier for the dialog prefix, as D-9 implies. The `ThrowingStore` test double in `OnboardingModelTests.swift` gained `setResearchLabel` to keep conforming to `GenealogyStore`. The version went 0.65.5 → 0.66.0. T-2 uses `canonicalentities.Create` handles, not promoted ones. When the label dialog closes, the header claims focus on the label slot's control (the pencil after an add, Add after a clear or a cancel) through `FocusClaim.claim`, on `onChange` of the dialog being open, as the Source page does. Everything else is as planned.
**Spike / slice:** Spike 17 · Slice 6 — Working labels
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D9](../design/archive/S17-D9-working-label-editor.md), agreed 2026-12-03
**Board:** [Person](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ) (`wl-1a`–`wl-7`), [Event](https://claude.ai/artifact/5ciAxv86fYtrUvuCHPuuJ5), [Place](https://claude.ai/artifact/WTfDyrGRH2PEtXyhY2KJtt); agreed 2026-12-03. The implementer runs locally and opens them
**Depends on:** S17-16 (landed [#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)), S17-D9 (agreed)
**Blocks:** S17-15
**Branch:** `s17-14-working-label-editor`
**Version bump:** minor — a new researcher-facing dialog and a new FFI method ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [`../working-labels.md`](../working-labels.md), [`conclusion-layer-data-model.md`](../../../conclusion-layer-data-model.md) (§6, `label`), [`catalog-caches.md`](../../../catalog-caches.md), working rule "A working label is one audited write for every kind"
**Planned:** 2026-12-03 against `main` @ `001091d`
**Review:** [`S17-14-working-label-editor.review.md`](S17-14-working-label-editor.review.md) — Fits / Ready, 2 rounds; reshaped to the agreed board 2026-12-03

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

A researcher gives any Conclusion a research label from its page header: "Mother of James" on a nameless Person, "the Smith homestead" on a Place with no toponym. The label titles the handle in italic wherever no recorded name does (page, lists, omnibar, graph footers), and clearing it brings the ref back. The header's right column holds the label on every page, whatever titles it, and the kit's FormDialog adds and edits it (user and board S17-D9, 2026-12-03). The ref shows in that column on every page, a ref-titled one included (user, 2026-12-03).

**Why now.** `canonical_entities.label` is read everywhere but nothing writes it ([`working-labels.md`](../working-labels.md) § What's missing). Bar outcome 6 needs it, and S17-15 reuses this write.

**What stays.** The title rule (`core/conclusiontitle`, S17-16); how lists, search and graph cards draw a label; the header's thumbnail, badge, title and member count; Promote.

## 2. User stories

**US-1.** As a researcher, when a Person, Event or Place has no recorded name, I give it a research label from its page header so that I can find and recognise it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Person `PER-K7M2Q`, no name, no label (title is the ref). Press "Add research label", type ` Mother of James `, press Return | The dialog closes; the header title reads *Mother of James* in italic; the right column reads the caption, the label with its pencil, then `PER-K7M2Q`; the Persons list row reads *Mother of James*; the omnibar query `Mother` finds it |
| AC-1.2 | AC-1.1's Person. Press the pencil, delete all text, Save | The title reads `PER-K7M2Q`; the right column shows "Add research label", then `PER-K7M2Q` (WL-6, WL-8) |
| AC-1.3 | Person *John Smith* (name recorded), no label. Add `Johnny of Mill Lane` | The title stays John Smith; the slot reads the label with its pencil (WL-2) |
| AC-1.4 | Place `PLA-H2N6D`, no toponym; Event *Birth of John Smith* (participant title); add a label on each | The Place is titled by the label; the Event keeps its participant title. Both slots show the label; same dialog, same write. The subtitle names places and events |
| AC-1.5 | Open the Edit dialog on *Mother of James*, Save without a change (or with only added spaces) | No write is sent; the dialog closes |
| AC-1.6 | The write fails | The dialog stays open with the danger Callout "The research label could not be saved. Try again.", the typed text kept |
| AC-1.7 | Type `Mother` in the dialog, press Escape | The kit's dirty-sheet question asks first; Keep editing returns to the dialog |
| AC-1.8 | A Person titled by its ref, with or without a label | The ref shows in the right column (WL-8) |

**US-2.** As the engine, one audited write sets or clears any handle's label.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `SetLabel(tx, user, person, " Mother of James ")` | Stores `Mother of James`; one `canonical_entity` Updated change, `label` before `null` → after `Mother of James`; the revision's action is `set_research_label`; the effects name the handle in `handles` and `handle_scopes` |
| AC-2.2 | Same label again; or `""` / `"  "` on a handle with no label | No change; no revision |
| AC-2.3 | `""` on a labeled handle | Stores NULL; Updated change → after `null` |
| AC-2.4 | Unknown id, merged handle, id not 16 bytes, nil tx, empty user | `canonicalentities.invalid` (`ErrInvalid`) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `canonicalentities.SetLabel`, audited, effects reach graph cache and search | STEP-1, STEP-2, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| FFI `SetResearchLabel` and the store method | STEP-2, STEP-3 |
| Label slot in the header's right column (WL-1 – WL-3, WL-6, WL-W1) | STEP-5, AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| The dialog, its save, error and dirty question (WL-4, WL-5, WL-7) | STEP-4, STEP-5, AC-1.5, AC-1.6, AC-1.7 |
| Ref always in the right column (WL-8) | STEP-5, AC-1.2, AC-1.8 |
| Copy (L10n) | STEP-5 |
| Domain doc and spike doc lines | STEP-6 |

| Out | Home |
| --- | --- |
| Label field on Promote rows; `SetLabel` in the Promote batch | S17-15 |
| Merge's label choice | not planned (with handle merge, [`working-labels.md`](../working-labels.md) § Decided) |
| Organization page | S17-08 (gets the header for free; its subtitle string lands with it) |
| A length cap or line-break rule for labels | not planned |
| Editing a label from lists or the graph | not planned |
| The board's own `wl-7` question copy | not planned — the kit's dirty-sheet question (D-10) |
| Removing the Swift label trims (`ConclusionSummaryDisplay.unsummarized`, `ReconciledValueRowModel.Opens.event`, and the other readers that trim) | not planned — one sweep across every reader, not two of them here |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Handle table access | `core/database/canonicalentities/canonicalentities.go` `InsertTx`, `SetPreferredLikeness` | `InsertTx` trims a label through `conclusiontitle.Label`; no update of `label` exists |
| Label normalizer | `core/conclusiontitle/conclusiontitle.go` `Label`, `Choose` | The one trim; blank reads as none |
| Effects | `core/database/effects/registry.go` `"canonical_entities"` entry | `Handles: self()`, `HandleScope: self()`, `Lists` only on `merged_into_id`. A label update already recomputes the handle, reprojects its search document (`autoreconciler.RecomputeReported` → `searchindex.ReprojectChanged` `written`) and reloads its graph node (`graphcache.Graph.OnCommit`). Nothing to change |
| Search | `core/database/searchindex/handles.go` `sqlHandleHeads`, title by `conclusiontitle.Choose` | Reads `label` |
| FFI precedent | `api/ffi/handlers/conclusion_detail.go` `SetPreferredLikeness`; `api/ffi/dispatch.go` `MethodSetPreferredLikeness`; `api/proto/engine.proto` `SetPreferredLikenessRequest` | The shape to copy. Highest `Method` value is `METHOD_GET_USED_BY = 130` |
| Detail read | `engine.ConclusionDetail.entity` (`CanonicalEntity.label`) → Swift `CatalogConclusionDetail.entity.label` (`CatalogCanonicalEntity`) | The saved label reaches the page already |
| Header | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailPage` (owns `@State lead: ConclusionLeadModel`), `ConclusionDetailLoaded`, `ConclusionDetailHeaderBand` (holds `handle: QueryHandle<CatalogConclusionDetail>`), `ConclusionDetailHeader` | Title is `PVTitleText(content.title, style: .display)`; the right `VStack` draws the ref only `if content.showsRef`, then `content.members` |
| Title source and ref | `ConclusionDetailBody.title: PVTitleSource`, `showsRef` (a requirement); `PersonDetailContent`, `EventDetailContent`, `PlaceDetailContent` each `var showsRef: Bool { if case .ref = title { false } else { true } }`; tests read it: `EventDetailTests` `titleIsTheSummaryChosenTitle` (line 123) and `refTitleHidesTheTrailingRef` (135), `PlaceDetailTests` `refTitleHidesTheTrailingRef` (143), `PersonDetailTests` lines 457–461 | `.label` when the label titles the page; the ref hides when it is the title |
| Store | `macos/App/Platform/GenealogyStore.swift` `setPreferredLikeness`; `GoStore.swift`; `FakeStore.swift` (records the call, `setPreferredLikenessError`); `CoreInvoke.swift` `CoreMethod.setPreferredLikeness` | The four places a store method lives |
| Dialog precedent | `macos/App/Features/Sources/SourceDateDialog.swift` (`sourceDateDialog(_:)` → `pvFormDialog(item:copy:width:isRunning:isDirty:confirmDisabled:…:onConfirm:form:)`), `SourceDateFormModel.swift` (`isSaving`, `saveError`, `isDirty`, `save() async -> Bool`) | A page sets an optional form model; the dialog shows while it is non-nil; the sheet asks its own "Discard changes?" when dirty and installs `pvUnsavedWork` itself (`PVSheet.swift`) |
| Write model precedent | `macos/App/Features/Conclusions/ConclusionLeadModel.swift` `write` | Store call → `session.apply(effects)` → `session.readyValue(.conclusionDetail…)` |
| App refresh | `CatalogWriteEffects.touchedHandles`; list keys `mergedRows(…, follows: .touchedHandles)`; pages `followsInputs` | A write naming the handle refreshes its page, its list rows (re-sorted by `listKey`), and pages whose inputs name it |
| Kind copy | `L10n.Conclusions.goneNotice(section: WorkspaceSection)`; the page reads `navigation.currentLocation.section` | The precedent for copy chosen by kind |
| Tests | `core/database/canonicalentities/canonicalentities_test.go` `TestCanonicalEntities`; `api/ffi/handlers/conclusion_detail_test.go` `TestSetPreferredLikeness`; `macos/ProvenenciaTests/PersonDetailTests.swift` `leadModel(_:)` | Patterns to copy |

**Precedent.** `SetPreferredLikeness` end to end (Go function, handler with `writes.RunChanges`, proto, four store files, a model that applies effects and waits for the detail). The Source date dialog for the form model and the dialog modifier. Copy both; do not copy the lead model's success toast (WL-5: no toast).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `SetLabel` is shaped like `SetPreferredLikeness` except the read: one row through `GetTx`, not the graph node. `rowchange.Updated` with the `label` field only, nil on no change. It refuses a missing or merged handle | Working rule (Working labels) one write; precedent | A generic `Update(fields)` — one field has one caller |
| D-2 | `SetLabel` normalizes with `conclusiontitle.Label` and stores blank as NULL. This PR's Swift never trims a label: it reads `entity.label` as sent and sends the field as typed | `conclusiontitle.Label` is the one normalizer (S17-16 D-2) | Trimming in Swift — two normalizers |
| D-3 | `SetLabel` accepts any unmerged handle of any type, primary or association | The column and the title rule are per handle, not per kind | A primary-kind check — nothing gains |
| D-4 | No effects registry change beyond its comment | Current state, Effects row | A `Search` entry — duplicates `ReprojectChanged` |
| D-5 | FFI `SetResearchLabel` = 131, audit action `set_research_label`; response carries `WriteEffects` only | Precedent; the app reads the label back through the detail | Returning the entity — the detail already carries it |
| D-6 | The header's right column always draws, in order: the research label slot, the ref, the member count. The slot is the caption "Research label", then, when the saved label is non-empty, the label in italic with a pencil `PVIconButton`, else a ghost small `PVButton` "Add research label". `showsRef` goes: the protocol requirement, the three copies and the test lines Deletes names | Board S17-D9 (one rule on every kind); user (ref always, 2026-12-03) | A slot enum — two states read straight from one string; keeping `showsRef` as `true` — a requirement with one answer |
| D-7 | The saved label reaches the header from the handle the band already holds: `ConclusionDetailHeaderBand` passes `researchLabel: handle.value?.entity.label ?? ""` to `ConclusionDetailHeader`. `ConclusionDetailBody` does not change | The band draws only with loaded content; no new read | A `label` on `ConclusionDetailBody` — three content types and `make`s change for one field the detail already carries |
| D-8 | `ResearchLabelFormModel` (`@Observable @MainActor`, shaped like `SourceDateFormModel`): `init(session:userID:entityId:saved:section:)`; `text` starts at `saved`; `isEditing` is `!saved.isEmpty`; `isDirty` is `PVInlineDraft<String>.textDiffers(text, saved)`; `isSaving`; `saveError`. `save() async -> Bool`: not dirty → true with no call; else clear `saveError`, `store.setResearchLabel` with `text` as typed, `session.apply(effects)`, await `readyValue` for the detail, true. On failure: `saveError = L10n.string(researchLabelSaveError)`, false | AC-1.5, AC-1.6; Source date and lead precedents | A toast — WL-5; `L10n.Errors.message(for:)` — the board fixes one sentence |
| D-9 | `ConclusionDetailPage` gains `let userID` (stored from its init), `@Environment(WorkspaceNavigation.self)` for `currentLocation.section`, and `@State labelForm: ResearchLabelFormModel?`. It passes `editLabel: (String) -> Void` (the saved label in; builds the model with the current section) through `ConclusionDetailLoaded` and the band to the header; the pencil and Add call it. The page applies `.researchLabelDialog($labelForm)`, a modifier in `ResearchLabelDialog.swift` that calls `pvFormDialog(item:)` with width 480, `isRunning: isSaving`, `isDirty: isDirty`, `confirmDisabled: false` (an empty field saves, as a clear, AC-1.2), `onConfirm: { await $0.save() }`, and a form of a danger `PVCallout` when `saveError` is set, then `PVField` + `PVInput`, focused on appear | Source date dialog precedent; board WL-4 | An inline editor — the board moved it to a dialog |
| D-10 | WL-7 is the sheet's own dirty question (`isDirty` on `pvFormDialog`): the kit's "Discard changes?" copy, and its `pvUnsavedWork` entry for leaving the page. The board's `wl-7` copy is not built | Board: "no new dialog"; one question for every dirty sheet | A custom Confirm with the board's copy — a second question for one sheet |
| D-11 | Copy is the agreed board's; key names are fixed in Strings | Brief § 4 | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `canonicalentities.SetLabel(tx *database.Tx, userID, entityID []byte, label string) ([]rowchange.Change, error)` *(new)* | func | `SetPreferredLikeness` | Different column; same shape |
| `sqlSetLabel` *(new)* `UPDATE canonical_entities SET label = ? WHERE id = ?` | const | `sqlSetPreferred` | — |
| `SetResearchLabelRequest { project_dir, user_id, entity_id, label }`, `SetResearchLabelResponse { WriteEffects effects }`, `METHOD_SET_RESEARCH_LABEL = 131` *(new)* | FFI | `SetPreferredLikeness*` | Separate RPC per write, as today |
| `handlers.SetResearchLabel` *(new)* in `api/ffi/handlers/conclusion_detail.go` | func | `SetPreferredLikeness` in the same file | — |
| `GenealogyStore.setResearchLabel(projectDir:userID:entityID:label:) -> CatalogWriteEffects` *(new)*, in `GoStore`, `FakeStore` (`setResearchLabelError`), `CoreMethod.setResearchLabel` | store | `setPreferredLikeness` | — |
| `ResearchLabelFormModel` *(new)* `macos/App/Features/Conclusions/ResearchLabelFormModel.swift` | class | `SourceDateFormModel` | A date draft, not a text; one model per form, as today |
| `researchLabelDialog(_:)` modifier and its form *(new)* `macos/App/Features/Conclusions/ResearchLabelDialog.swift` | view | `SourceDateDialog.swift` | Feature dialog, not a kit piece |
| Header slot view *(new, private)* in `ConclusionDetailPage.swift` | view | — | Part of the shared header |

**Builds on.** `writes.RunChanges`, the `canonical_entities` effects entry, `conclusiontitle.Label`, `pvFormDialog(item:)` (its dirty question and unsaved entry), `PVInlineDraft.textDiffers`, `touchedHandles` refresh.
**Deletes.** `showsRef` (the `ConclusionDetailBody` requirement, the copies in `PersonDetailContent`, `EventDetailContent` and `PlaceDetailContent`, its test reads: `EventDetailTests.titleIsTheSummaryChosenTitle` drops its `showsRef` line; the two `refTitleHidesTheTrailingRef` tests (`EventDetailTests`, `PlaceDetailTests`) are deleted, their title and member checks kept in a test renamed `refTitleIsTheRef`; `PersonDetailTests` lines 457–461 drop the `showsRef` terms and keep the title and member checks).
**Next adds.** S17-15 calls `SetLabel` in the Promote batch for an existing handle. S17-08's Organization page gets the slot through `ConclusionDetailPage` and adds its subtitle case.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A handle whose title flips between label and ref | `ConclusionDetailHeader`, lists, search | The title reads `content.title`; the ref is always drawn; list rows re-sort by `listKey` on merge |
| Page swapped to another entity while the dialog is up | `ConclusionDetailPage` `@State labelForm` | The page is keyed by entity id, so the model goes with it; the sheet's unsaved entry asks first |
| Handle deleted (Unpromote) while the dialog is up | `ConclusionDetailLoaded` `.gone` | The page leaves for its list; `SetLabel` on the gone id returns `ErrInvalid` (AC-1.6) |

### Scale

At the map's Scale (2,000 organizations, Persons in the thousands): one write updates one row and recomputes one handle; `ReprojectChanged` reprojects its own search document only, since a label change does not move its displayed values. The app refreshes one list row, the open page, and pages whose inputs name the handle. No list or loop grows with catalog size.

### Edges

- **Assumptions.** Readers already treat a blank label as none (`conclusiontitle.Choose`), so NULL and `""` agree. `textDiffers` trims only to decide dirty and no-op saves; the stored value is the engine's. Both trim Unicode white space — T-3 holds the case.
- **Neighbors.** A named Person with a label keeps its name title (AC-1.3); an Event titled by participants keeps them ahead of its label (AC-1.4); a Place with a toponym likewise. A label equal to the ref is stored and titles in italic.
- **Removed inputs.** Clearing a label returns the title to the ref, or for an Event to its type and place (`eventtitle.Choose`). Nothing else reads the label.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — one string from the app's own field, stored as typed (Out: length cap).

### Schema

None — `canonical_entities.label` exists.

### Go core

| Package | Change |
| --- | --- |
| `core/database/canonicalentities` | `SetLabel` *(new)*: `tx == nil` or `len(entityID) != 16` → `ErrInvalid`; `database.RequireUserID`; `GetTx(tx.Tx, entityID)`, `sql.ErrNoRows` or `MergedIntoID != nil` → `ErrInvalid`; `next := conclusiontitle.Label(label)`; equal to `e.Label` → `nil, nil`; else exec `sqlSetLabel` with `database.NullString(next)`, return `rowchange.Updated("canonical_entity", id, {"label": NullString(prev)}, {"label": NullString(next)})` |

Errors: `canonicalentities.invalid` → AC-2.4.

### FFI

`api/proto/engine.proto`: `METHOD_SET_RESEARCH_LABEL = 131;` and the two messages beside `SetPreferredLikenessRequest`, with a comment: "Sets or clears a handle's research label (S17-14). Blank clears. An unchanged label writes nothing." Handler `SetResearchLabel` copies `SetPreferredLikeness`: `parseUserID`, `parseID(entity_id)`, `withProjectCatalog`, `writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, …)`, `Effects: writeEffectsProto(wrote)`. Route in `dispatch.go`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Slot | caption text; the label as italic `Text(verbatim:)` at the frames' size, then a `PVIconButton` pencil; or a `PVButton` ghost small | `ConclusionDetailHeader` right column, above the ref | D-6 |
| Ref | the existing mono caption, no condition | same column | D-6, WL-8 |
| Dialog | `pvFormDialog(item:)` + `PVField` + `PVInput`; error `PVCallout(tone: .danger)` | `ResearchLabelDialog.swift` | D-9 |
| Form state and save | `ResearchLabelFormModel` | `ResearchLabelFormModel.swift` | D-8 |
| Unsaved | the sheet's own dirty question | kit | D-10 |

Positions, spacing and type follow the frames: Person `wl-1a`–`wl-7`, Event and Place `wl-1`–`wl-5`. States: saving (Save spins, form disabled), error (Callout at the top of the form), Regular and Wide identical (WL-W1). Accessibility: identifiers `"\(pageIdentifier).label"` (the slot), `.label.edit` (pencil), `.label.add`, and the dialog prefix `"\(pageIdentifier).labelDialog"` (its field `.field`, its error `.error`); the pencil's label is `researchLabelEdit`; the slot reads as one element "Research label, {label}" (`researchLabelA11y(label)`). Return saves and Escape cancels as every FormDialog does.

### Strings

L10n keys *(new)* in `L10n.Conclusions`, values from the agreed board: `researchLabelCaption` = "Research label"; `researchLabelAdd` = "Add research label" (the button and the dialog title); `researchLabelEditTitle` = "Edit research label" (dialog title); `researchLabelEdit` = "Edit research label" (pencil accessibility label); `researchLabelSubtitle(section: WorkspaceSection)`, one key per case as `goneNotice(section:)` switches: `persons` (and the default) = "A custom label to help identify persons whose researched name is unknown or non-existent.", `events` = "A custom label to help identify events whose researched name is unknown or non-existent.", `places` = "A custom label to help identify places whose researched name is unknown or non-existent." (the board's one sentence with its kind noun); `researchLabelField` = "Research label"; `researchLabelPlaceholder` = `e.g., Mother of John Smith, The Smith Homestead, Smith Family Immigration from England`; `researchLabelSave` = "Save"; `researchLabelCancel` = "Cancel"; `researchLabelSaveError` = "The research label could not be saved. Try again."; `researchLabelA11y(_ label:)` = "Research label, %@". Each kind's keys are its own, as `sourceDateSave` and `Sources.cancelAction` are. Removed: none.

## 7. Steps

**STEP-1 — `SetLabel`**
Files: `core/database/canonicalentities/canonicalentities.go`, `canonicalentities_test.go`. Skill: `add-audit-scope`.
Do: add `sqlSetLabel` and `SetLabel` per Go core; T-1. Reword the `"canonical_entities"` comment in `core/database/effects/registry.go` to "an update of any other field does not".
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/canonicalentities/...` passes.

**STEP-2 — FFI**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/dispatch.go`, `api/ffi/handlers/conclusion_detail.go`, `conclusion_detail_test.go`. Skills: `add-ffi-handler`, `use-catalog-session`.
Do: proto, `./scripts/generate-proto.sh`, route, handler; T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes, `TestEveryAuditedWriteReturnsEffects` included.

**STEP-3 — Store**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CoreInvoke.swift`.
Do: `setResearchLabel` in all four, copying `setPreferredLikeness`; FakeStore records `"setResearchLabel entity=… label=…"`, throws `setResearchLabelError` when set, writes the label as sent into `seededConclusionDetails[entityID]?.entity.label` when that entry exists (no trim: the engine owns it), and returns `nextWriteEffects`.
Check: the app target builds.

**STEP-4 — Form model**
Files: `macos/App/Features/Conclusions/ResearchLabelFormModel.swift` *(new)*, `macos/ProvenenciaTests/ResearchLabelFormModelTests.swift` *(new)*. Skill: `add-swift-test`.
Do: the model per D-8; T-3.
Check: `xcodebuild test` runs the new suite green.

**STEP-5 — Header, dialog and ref**
Files: `ConclusionDetailPage.swift`, `ResearchLabelDialog.swift` *(new)*, `PersonDetailContent.swift`, `EventDetailContent.swift`, `PlaceDetailContent.swift`, `macos/ProvenenciaTests/EventDetailTests.swift`, `PlaceDetailTests.swift`, `PersonDetailTests.swift`, `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the slot and the always-drawn ref per D-6 and D-7; `labelForm`, `editLabel` and the dialog per D-9; the keys; the Deletes.
Check: build; `ConclusionContentTests`, `EventDetailTests`, `PlaceDetailTests` and `PersonDetailTests` pass; the manual check's steps look like the frames at Regular and Wide.

**STEP-6 — Docs**
Files: `docs/conclusion-layer-data-model.md` (§6 `label` line), `../working-labels.md` (§ What's missing), `completed.md`, `deployment-plan.md` (map row), this plan, `design/` (S17-D9 → `design/archive/`, `design/README.md`).
Do: per the Definition of done. The data-model line adds: "The researcher sets and clears it from the Conclusion page header's dialog (`canonicalentities.SetLabel`)." `working-labels.md` § What's missing says the page editor shipped in S17-14 and Promote's prompt is S17-15.
Check: `python3 scripts/check-plan-docs.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/canonicalentities/canonicalentities_test.go` `TestSetLabel` *(new, table)* | set ` Mother of James ` → stored trimmed, one Updated change before null after value; same again → no change; `"  "` on unlabeled → no change; `""` on labeled → NULL; unknown id, merged handle, 15-byte id, nil tx, nil user → `ErrInvalid`; an association handle → set | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-1, D-2, D-3 |
| T-2 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestSetResearchLabel` *(new)* | promoted nameless Person: set → effects `handles` and `handle_scopes` hold it; detail `entity.label` = `Mother of James`, summary `title_source` = label; a promoted Place with no toponym and an Event with no participants and no name, each labeled → `title_source` label; `SearchCatalog` `Mother` returns the hit; repeat → revision 0; clear → `title_source` ref; unknown id → `canonicalentities.invalid`; bad proto → error | AC-1.1, AC-1.2, AC-1.4, AC-2.1, AC-2.2, D-4, D-5 |
| T-3 | Swift | `macos/ProvenenciaTests/ResearchLabelFormModelTests.swift` *(new)* `save*`; fixture: like `PersonDetailTests.leadModel(_:)`, a `FakeStore` and a `WorkspaceSession`; `seededConclusionDetails["per-1"]` set to a `CatalogConclusionDetail` with no summary, and the detail key warmed with `session.query(.conclusionDetail(…))` so `readyValue` resolves | saved "", type ` Mother `, save → true, FakeStore records the label as typed; saved "Mother", text "Mother  " or "Mother\u{00A0}" → `isDirty` false, save → true, no call; saved "Mother", text "" → `isDirty` true, save sends `""`; `setResearchLabelError` set → false, `saveError` is the board's sentence, text kept; then the error cleared and save again → true, `saveError` nil | AC-1.2, AC-1.5, AC-1.6, D-8 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestEveryAuditedWriteReturnsEffects`, `ConclusionContentTests`, `EventDetailTests`, `PlaceDetailTests`, `PersonDetailTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: conclusion-layer-data-model.md §6 label line; working-labels.md § What's missing
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Promote a Person whose record gives no name. Its page is titled by its ref, and the ref also shows at the right (AC-1.8). Press "Add research label", type `Mother of James`, press Return. The title reads *Mother of James* in italic; the right column reads the caption, the label with its pencil, the ref. Open Persons: the row is italic. Type `Mother` in the omnibar: the hit opens the page (AC-1.1).
2. On the same page, press the pencil, clear the field, Save. The title is the ref again and "Add research label" is back (AC-1.2).
3. Open a named Person, add `Johnny of Mill Lane`. The name stays the title; the slot shows the label (AC-1.3).
4. Open a Place with no toponym and an Event titled by its participants; add a label on each and read each dialog's subtitle. Resize the window across 1600pt: nothing moves (AC-1.4).
5. Open the dialog, type, press Escape. The dirty question asks first (AC-1.7).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A label change does not refresh a page that shows the handle's title | Pages follow `inputs.handles`; T-2 checks the effects carry the handle |
| The header grows per-kind branches | D-6: one slot for every kind; only the subtitle varies, by section |

**Stop and report if:**

- The `canonical_entities` effects entry no longer recomputes `self()` handles, or `T-2`'s search hit fails without an effects change (D-4 wrong).
- The frames need a new kit component, a toast, or a per-kind slot.
- A frame and an AC disagree.
- `pvFormDialog(item:)` cannot take an empty field to Save (D-9's `confirmDisabled: false`) or its dirty question cannot be driven by `isDirty`.

## 12. Open questions

None.

## 13. PR

**Title:** S17-14 — Working label editor
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-14-working-label-editor.md`.
