# S20-39 — A shared list's failed read is reported once

**Status:** Landed in #1351 (2026-12-19)
**Landed:** The graph's Connect gate sits in `EvidenceGraphModel.isEnabled(_:)` and `handleConnectPick` (main had replaced `toggleConnect()` and `connectTool` with `toggle(_:)` and a palette that asks `isEnabled`). `WorkspaceSession.hasLoadedOrFailed(_:)` carries D-3's read gate for `evidenceGraphIsRead`. STEP-3 adds three previews, not two. The graph's Empty state carries the page gutter as padding. `PropertiesModel.openCreate()` also refuses while the Properties list has not loaded (`canOpenCreate`), beside the disabled button and ⌘N. The toast, the Empty state and their messages have singular and plural forms, as the count of lists. `PVToastList.add` takes a `key:` in place of `replacing:`, so the three repeating toasts hold no id. With the connect rules failed the canvas shows a warning notice, "Connect is unavailable" (the toast's sentence about pages that say so is kept). The graph header leaves its subject count out while a list the cards need has not loaded. Version 0.99.6.
**Spike / slice:** Spike 20 · Batch 19 — A shared list's failed read is reported once
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (waived, user, 2026-12-18: the PR draws a toast through the workspace's toast list and each page's existing Empty state with new words)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-39-shared-lists-read-once`
**Version bump:** patch — a fix to how the app reports a failed read, no new feature ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md) (the session cache), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** —
**Context:** working rules (Batch 19) "The shared lists are the vocabulary lists", "The workspace reads the shared lists as the project opens", "A failed shared read is reported once, for the workspace, in a toast", "A page reports only its own reads"; [`catalog-caches.md`](../../../catalog-caches.md) (the Name format row); S19-16's [ship log](../../spike-19/prs/S19-16-observations-leave-composer.ship.md) (USR-1)
**Planned:** 2026-12-18 against `main` @ `194b2c9`
**Review:** [`S20-39-shared-lists-read-once.review.md`](S20-39-shared-lists-read-once.review.md)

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

When a vocabulary list every page relies on fails to load, the researcher hears it once, as the project opens, in one toast that names the list. Each page built from that list shows its Empty state, saying a list it needs has not loaded, in place of the content it cannot draw, and the actions that need the list are unavailable. Today the Evidence graph puts a failed Properties read in its read-error callout (S19-16) and toasts "Connect is unavailable" for the connect rules, Promote shows an empty page with no word, and the vocabulary pages each show their own red callout.

**Why now.** The user's note from S19-16's manual check (USR-1), mapped as Batch 19.

**What stays.** What each list holds; each page's own reads and their notices (the graph's rows and cells, Promote's proposal); the name-format read at open and its silent fallback.

## 2. User stories

**US-1.** As a researcher, when a vocabulary list fails to load as the project opens, I am told once, whatever page is open.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The Properties read fails; the project opens | One danger toast: title "A list did not load", message "Provenencia could not read the Properties list. Pages that need it say so until it loads." |
| AC-1.2 | The Properties and connect-rules reads both fail at open | One toast, its message "…could not read the Properties list and the connect rules…" |
| AC-1.3 | A page reads the failed Properties list again and it fails again | No new toast |
| AC-1.4 | The Properties list loaded once; a later reload behind that value fails | No toast; pages keep working from the value they have |
| AC-1.5 | The project opens | The five reads start beside the name-format read; `loadOpeningReads` waits for none of them |

**US-2.** As a researcher, a page built from a list that has not loaded says so where its content would be, and nothing more.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Properties not loaded; an Evidence graph opens | Under the graph's header, the Empty state (title "A list this page needs has not loaded", message "Provenencia could not read the Properties list. Open this page again to read it again.") in place of the canvas and its palette; no read-error callout |
| AC-2.2 | Connect rules not loaded; an Evidence graph opens | The cards and palette draw; Connect is disabled; the graph raises no toast of its own |
| AC-2.3 | Properties or connect rules not loaded; Promote opens | The Empty state in place of the rows; no `loadError` callout; Done is disabled |
| AC-2.4 | Properties not loaded; the Properties page | The Empty state in place of the type strip, list and inspector; New Property (button and ⌘N) is unavailable |
| AC-2.5 | Source types not loaded; the Source types page, or one Source type's page | The Empty state in place of the list, or of the type's details; no Try again |
| AC-2.6 | Metadata fields not loaded; the Metadata fields page | The Empty state in place of the list |
| AC-2.7 | A list's reload runs after a failure | The page shows its loading state, not the Empty state |
| AC-2.8 | The store is mended; the researcher opens another page and comes back | The page reads the list again and draws its content; its actions are available |

## 3. Scope

| In | Covered by |
| --- | --- |
| The shared set as one registry of five lists | STEP-1, D-1 |
| `loadOpeningReads` starts the five reads without waiting | STEP-2, AC-1.5 |
| One question "has this list not loaded" and one toast | STEP-2, AC-1.1 to AC-1.4, AC-2.7 |
| One Empty state view for a page built from a list that has not loaded | STEP-3, D-6 |
| The Evidence graph: callout and toast stop naming the lists; Empty state; Connect unavailable | STEP-4, AC-2.1, AC-2.2 |
| Promote: Empty state; Done unavailable; reads the lists before it builds | STEP-5, AC-2.3, AC-2.8 |
| Properties, Source types, Source type and Metadata fields pages | STEP-6, AC-2.4 to AC-2.6 |
| Copy, `add-workspace-place`, `macos-client-patterns.md` | STEP-3, STEP-7 |

| Out | Home |
| --- | --- |
| A Read again button anywhere; a toast that stays | not planned (user, 2026-12-18) |
| The silent pickers on the Source page (type, credibility, Add metadata), the Sources list's Add Source, the composer's Add metadata, the Source type page's field pick | not planned in Batch 19 (user, 2026-12-18) |
| `typeSuggestions` and `propertyTerms` | not planned: read per record, their pages report them (working rule, user, 2026-12-18) |
| One keyed slot on `PVToastList` for "one card per repeating event" (`CatalogCounts.failureToastID`, `WorkspaceView.historyIssueToastID`, and this PR's id) | a `quick-pr` after this PR, if the user agrees (asked in the plan's PR) |
| Add type and Add field on the Source types and Metadata fields pages | not planned: creating a type or a field does not read the list |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Opening reads | `macos/App/Features/Workspace/Session/WorkspaceSession.swift` `loadOpeningReads()` | Reads the name format, then recounts; no vocabulary list |
| Load outcome | same file, `ensureQuery(_:loader:)` | Where every load lands (`applySuccess` / `applyFailure(clearValue: !hadStaleValue)`); a later `query` of a failed key loads it again; returns at once when `isClosed` |
| Failed-with-nothing | `macos/App/Features/Workspace/Session/QueryHandle.swift` `read` (`QueryRead.isFailed`) | `.failed` only while the handle holds an error and no value and is not reloading |
| Warm any key | `CatalogQueryDescriptor.warm` via `key.kind.descriptor.warm(self, key)` (as `apply(location:)` does) | Untyped warm |
| Toasts | `WorkspaceSession.toasts`; `PVToastList.add(tone:title:message:replacing:)` | Five-second cards |
| Name joining | `L10n.list(_:)` in `macos/App/Platform/L10n.swift` | The one list join |
| Graph read gate | `macos/App/Features/Workspace/Session/WorkspaceSession+EvidenceGraphs.swift` `evidenceGraphIsRead(graphID:)` | `hasAnswered` holds a failure through a retry, so a retried Properties read draws an empty canvas |
| Graph content inputs | `macos/App/Features/Workspace/Session/CatalogQueryKey.swift` `EvidenceGraphSnapshotKeys` (`properties`, `rules`) | Declares what the content is built from |
| Graph read error | `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift` `fieldsHandle`, `graphReadError`, `isRereadingGraph`, `graphReadFailureRevision`, `readGraphAgain()` and their doc comments | Fold the Properties read into the graph's own read error |
| Graph rules toast | `EvidenceGraphModel.connectRulesError`, `errorMessage(_:)`, `prepare()`; `EvidenceGraphModel+Tools.swift` `toggleConnect()` | Toast at prepare and on each Connect press |
| Graph tools | `EvidenceGraphPalette.swift` `connectTool` (`enabled: model.canCite`); `EvidenceGraphModel+Connect.swift` `handleConnectPick` | Connect enabled with no rules |
| Graph body | `EvidenceGraphView.swift` `body` and `canvasPane` (scroll view, palette and notices in one ZStack) | With no Properties every card drops (`EvidenceGraphSnapshot.build` skips an untyped Subject): an empty canvas |
| Promote | `macos/App/Features/Promote/PromoteModel.swift` `load()`, `canFinish`; `PromoteView.swift` `body`, `.task` | With no Properties no rows and no word |
| Properties page | `macos/App/Features/Properties/PropertiesView.swift` `body`, `header`, the ⌘N button, the create sheet's `properties.create.loadError` callout; `PropertiesModel.loadError`, `acceptsValueType(_:)`, `createLoadError` | Red callout in place of the page; the create sheet shows the read's error again |
| Source types page | `SourceTypesView.swift` `body`; `SourceTypesModel.loadError` | Red callout `sourceTypes.loadError` |
| Source type page | `SourceTypePageView.swift` `primary`; `SourceTypePageModel.rereadTypes()`; `L10n.SourceTypes.pageLoadErrorTitle` | `PVRetryCallout.readNotice` with Try again |
| Metadata fields page | `MetadataView.swift` `body`; `MetadataModel.loadError` | Red callout `metadata.loadError` |
| Empty state | `macos/App/DesignSystem/Components/EmptyState/PVEmptyState.swift` | The kit's "nothing here" piece |
| Guidance | `.agents/skills/add-workspace-place/SKILL.md` (Stale-while-revalidate row; "A page whose read is a handle folds it"); `docs/macos-client-patterns.md` (the session cache rules) | Teach `readNotice` for every failed read |
| Tests | `EvidenceGraphModelTests` `aFailedPropertiesReadShowsTheCalloutAndReadsAgain`, `aGraphLeftWhileLoadingAddsNoConnectRulesToast`, `connectRulesFailureDisablesConnect`; `PropertiesModelTests.createRefusesAfterAFailedLoad`; `WorkspaceSessionTests` `closedSessionStartsNoLoadOrRecount`, `closeWaitsForTheOpeningReads` | Pin the behavior this PR changes; the last two must stay green with the new reads |
| Fake failures | `FakeScript.fail(_:with:)`, `hold(_:)`; `FakeStore.listConnectRulesError`, `listSourceTypes(projectDir:)`; `WorkspaceSession.settleWrites()` | `getPropertiesWorkspace` and `listMetadataFields` are script-wired; `listSourceTypes` is not |

**Precedent.** `macos/App/Features/Catalog/CatalogCounts.swift` holds `failureToastID` and passes it as `replacing`: copy that. `SourceTypePageView.primary` already decides from `case .failed = typesHandle.reading`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The shared set is one enum, `WorkspaceSharedList` (Codebase fit). A new list is a case; `init?(_:)` is derived from `key(project:)`. | Working rule (Batch 19) "joins the shared set in the same place". | A flag on `CatalogQueryDescriptor`, which owns loading, not copy. |
| D-2 | `loadOpeningReads` warms each case's key through `key.kind.descriptor.warm(self, key)` first, then runs its tracked name-format task as today; it awaits no list. | AC-1.5; one untyped warm for five value types. | A typed `query` per case. |
| D-3 | "Not loaded" is not stored: `unloadedSharedLists(among:)` asks each list's erased handle `isFailed` (a new `AnyQueryHandle` member over `read.isFailed`), as `hasAnswered(_:)` does. `evidenceGraphIsRead` asks the same fold for its shared keys: read when `hasValue || isFailed`, so a retry after a failure waits (loading), not an empty canvas. | The handle is the one source of truth; a retry reads as loading (AC-2.7). | A stored set kept by `ensureQuery`, which `setQueryValue` would bypass. |
| D-4 | `ensureQuery` raises the toast for a shared key whose load fails with no value, unless the handle already held that failure when the load began (error and no value). The toast replaces the session's held id and names every case that is not loaded, in case order; once that card has left, a new list's failure adds a new card (`PVToastList`'s rule). | AC-1.1 to AC-1.4; as `CatalogCounts` does. | A toast per failed load, which repeats on each page visit. |
| D-5 | The lists a graph is built from are declared once on `EvidenceGraphSnapshotKeys`: `cardLists` `[.properties]` and `contentLists` `[.properties, .connectRules]`. | The graph and Promote read the same content. | A hand-kept list in each model. |
| D-6 | `SharedListNotLoadedState` draws `PVEmptyState(icon: .library, …)`, not compact, with the names it is given, no button. The list pages place it with `.pvListPageMessage()`, where their callout stood; the graph and Promote with `.frame(maxWidth: .infinity, maxHeight: .infinity)`. | One look and one copy (user, 2026-12-18). | A local Empty state per page. |
| D-7 | The graph: `cardLists` not loaded → the Empty state replaces `canvasPane` (palette included), so Place, Add row and Edit have no surface; `contentLists` not loaded → `canConnect` is false, gating `connectTool` (its own disabled look; the group's `canCite` opacity is unchanged), `toggleConnect` and `handleConnectPick`. | Rule "an action that needs a shared list that has not loaded is unavailable". | Disabling the palette over an Empty canvas: tools with nothing to act on. |
| D-8 | Promote's `load()` calls `session.evidenceGraphContent(graphID:)` (which warms and awaits the lists) before the proposal; if `unloadedLists` is not empty it returns, sets no `loadError`, and `canFinish` is false. | A page reports only its own reads. | Loading the flow with no types: every row drops. |
| D-9 | Properties: New Property (header and ⌘N) is unavailable while `.properties` is not loaded; `createLoadError` and its callout go; `acceptsValueType` reads the same question. | Rule "a page reports only its own reads"; one answer per page. | Keeping the create sheet's callout: a second report. |
| D-10 | The Source type page's details need `.sourceTypes`; its retry notice goes for the Empty state. | The type is a row of that list. | Keeping Try again. |
| D-11 | Each page model in Scope gets `unloadedLists: [WorkspaceSharedList]` over D-3 for its lists; views read the model. | The content views hold the model, not the session. | Passing `session` into views. |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceSharedList` *(new)*, `macos/App/Features/Workspace/Session/WorkspaceSharedList.swift`: `enum: CaseIterable` `properties`, `connectRules`, `sourceTypes`, `metadataFields`, `credibilityGrades`; `func key(project:) -> CatalogQueryKey` (calls `.propertiesWorkspace`, `.connectRules`, `.sourceTypesList`, `.metadataFieldsList`, `.credibilityGradesList`); `init?(_ key: CatalogQueryKey)` (`allCases.first { $0.key(project: key.project) == key }`); `var name: LocalizedStringResource` | type | `CatalogQueryKey.Kind.Fixed` | Fixed lists every read; this names the five shared ones |
| `WorkspaceSession.unloadedSharedLists(among: [WorkspaceSharedList]) -> [WorkspaceSharedList]` *(new)* | func | `hasAnswered(_:)` | Per key; pages ask per list |
| `AnyQueryHandle.isFailed` *(new)*: `read.isFailed` | protocol member | `AnyQueryHandle.hasAnswered` | The erased view answers one more question |
| `WorkspaceSession.sharedFailureToastID` *(new, private)* | state | `CatalogCounts.failureToastID` | Same shape, in the session that owns `toasts` |
| `EvidenceGraphSnapshotKeys.cardLists`, `contentLists` *(new, static)* | constant | `EvidenceGraphSnapshotKeys.inputs` | Beside the keys they name |
| `SharedListNotLoadedState` *(new)*, `macos/App/Features/Workspace/SharedListNotLoadedState.swift`: `init(lists: [WorkspaceSharedList])` | view over `PVEmptyState` | `PVEmptyState` | A composition with fixed copy, not a kit primitive (`design-system-layers.md`: a recipe names no `Features/` type) |
| `unloadedLists` *(new)* on `EvidenceGraphModel` (`cardLists`), `PromoteModel` (`contentLists`), `PropertiesModel`, `SourceTypesModel`, `SourceTypePageModel`, `MetadataModel` | var | — | One line each over `unloadedSharedLists(among:)` |
| `EvidenceGraphModel.canConnect` *(new)* | var | `canCite` | `canCite` and `contentLists` loaded |
| Two `WorkspaceView` previews *(new)* | preview | `#Preview("Expanded, Sources")`; `SourcePageNoticePreviews.swift` | The only way to see the failure in the app |

**Builds on.** `ensureQuery`, `QueryRead.isFailed`, `PVToastList.add(replacing:)`, `PVEmptyState`, `L10n.list`.
**Deletes.** In `EvidenceGraphModel`: `connectRulesError`, `errorMessage(_:)` and both toasts; the `fieldsHandle` term in `graphReadError`, `isRereadingGraph`, `graphReadFailureRevision` and `readGraphAgain()` (those members stay for the rows and cells; the property stays for `fieldsSnapshot`); the doc comments of `fieldsHandle`, `graphReadError` and `readGraphAgain()` that name the Properties list. `L10n.EvidenceGraph.connectRulesUnavailableTitle` and its catalog entry; the `comment:` of `L10n.EvidenceGraph.readErrorTitle` (`L10n.swift`) loses "or the Properties list". `PropertiesModel.createLoadError` and its callout; `PropertiesModel.loadError` (replaced by `unloadedLists`). `SourceTypesModel.loadError`, `MetadataModel.loadError`. `SourceTypePageModel.rereadTypes()`, `L10n.SourceTypes.pageLoadErrorTitle` and its entry. Tests `aGraphLeftWhileLoadingAddsNoConnectRulesToast` and `aFailedPropertiesReadShowsTheCalloutAndReadsAgain` (replaced by T-5).
**Next adds.** A sixth shared list is one case and its name; a page that gains a gate adds `unloadedLists` and `SharedListNotLoadedState`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A shared key is warm before any page asks | every reader of the five keys | `query` returns the warm handle; a failed key loads again on the page's `query`, as today |
| A list not loaded while a page is shown | the six pages in Scope | Each shows `SharedListNotLoadedState`; observed handles redraw it away when the list loads |
| A closed session | `loadOpeningReads` | `ensureQuery` returns at once when `isClosed` (`closedSessionStartsNoLoadOrRecount` stays green) |

### Scale

At the map's Scale (16,000 persons, 3,000 Sources): the five reads are vocabulary, hundreds of rows, not sized by persons or Sources. They were read by the first page that needed them; now once each at open. `loadOpeningReads` awaits none (T-1). No write changes.

### Edges

- **Assumptions.** `ensureQuery` is where a load's failure lands; a partial re-read that fails falls back to a reload, which lands there. A patch (`setQueryValue`) sets a value and so clears "not loaded" by D-3.
- **Neighbors.** A failure behind a value (AC-1.4, T-4); a reload after a failure (AC-2.7, T-2); a hold still loading (T-1).
- **Removed inputs.** None: no list's content changes.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no new read.

### Schema

None — no catalog change.

### Go core

None — no engine change.

### FFI

None — no FFI change.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The workspace toast | `PVToastList` via `session.toasts` | `WorkspaceSession` | Danger tone; `WorkspaceContent` draws it |
| A page's "not loaded" | `SharedListNotLoadedState` | `Features/Workspace/` | Identifier `sharedList.notLoaded` |
| Graph | `EvidenceGraphView.body` | — | `unloadedLists` non-empty → the Empty state under the header, before the `evidenceGraphIsRead` branch |
| Palette | `EvidenceGraphPalette.connectTool` | — | `enabled: model.canConnect` |
| Promote | `PromoteView.body` | — | The Empty state in place of the sections and Map the rest; `notices` stay |
| Properties | `PropertiesView.body`, `header` (`add.isDisabled`), the ⌘N button (`.disabled`) | — | — |
| Source types, Metadata fields, Source type page | each view's failure branch | — | Branch on the model's `unloadedLists` |

Accessibility: the Empty state reads its title and message; the toast speaks as every danger toast does; a disabled button is announced disabled.

### Strings

L10n *(new)* in `L10n.Workspace`:

| Swift name | Key | English |
| --- | --- | --- |
| `sharedListsFailedTitle` | `workspace.sharedLists.failedTitle` | A list did not load |
| `sharedListsFailedMessage(_ names: String)` | `workspace.sharedLists.failedMessage` | Provenencia could not read %@. Pages that need it say so until it loads. |
| `sharedListNotLoadedTitle` | `workspace.sharedLists.notLoadedTitle` | A list this page needs has not loaded |
| `sharedListNotLoadedMessage(_ names: String)` | `workspace.sharedLists.notLoadedMessage` | Provenencia could not read %@. Open this page again to read it again. |
| `sharedListName(_ list: WorkspaceSharedList)` | `workspace.sharedLists.name.<case>` | the Properties list · the connect rules · the Source types list · the metadata fields list · the credibility grades list |

Names are joined with `L10n.list(_:)`. Removed: `evidenceGraph.connect.rulesUnavailableTitle`, `sourceTypes.page.loadErrorTitle`, the Properties create sheet's load-error use of `L10n.Errors.message`.

## 7. Steps

**STEP-1 — The shared set**
Files: `WorkspaceSharedList.swift` *(new)*, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: D-1 and the names.
Check: `scripts/test.sh swift-build` succeeds.

**STEP-2 — Opening reads and the toast**
Files: `WorkspaceSession.swift`, `WorkspaceSessionTests.swift`. Skill: `add-workspace-place`, `add-swift-test`.
Do: D-2 to D-4, `AnyQueryHandle.isFailed`; the toast strings. Wire `listSourceTypes` into `FakeStore.script` (`script.enter(CoreMethod.listSourceTypes, …)` and the `wired` list), as `listMetadataFields` is.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes: T-1 to T-4, `closedSessionStartsNoLoadOrRecount`, `closeWaitsForTheOpeningReads`.

**STEP-3 — The Empty state and the previews**
Files: `SharedListNotLoadedState.swift` *(new)*, `macos/App/Features/Workspace/WorkspaceView.swift`. Skill: `add-ui-component`.
Do: D-6, with a `#Preview` for one list and for two. Three `WorkspaceView` previews beside "Expanded, Sources", over `previewModel()`'s store: "Properties list fails" (`script.fail(CoreMethod.getPropertiesWorkspace, …)`), "Connect rules fail" (`listConnectRulesError`) and "Source types and metadata fields fail" (`script.fail` of `listSourceTypes` and `listMetadataFields`). If that store has no Evidence graph, they add one Source with one graph holding one Person card, built as `SourcePageNoticePreviews.swift` builds its store.
Check: `scripts/test.sh swift-build` succeeds.

**STEP-4 — The Evidence graph**
Files: `CatalogQueryKey.swift` (D-5), `WorkspaceSession+EvidenceGraphs.swift` (D-3's read gate), `EvidenceGraphModel.swift`, `EvidenceGraphModel+Tools.swift`, `EvidenceGraphModel+Connect.swift`, `EvidenceGraphView.swift`, `EvidenceGraphPalette.swift`, `L10n.swift`, `Localizable.xcstrings`, `EvidenceGraphModelTests.swift`.
Do: D-5, D-7; the graph's Deletes.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphModelTests` passes, T-5 and T-6 among them.

**STEP-5 — Promote**
Files: `PromoteModel.swift`, `PromoteView.swift`, `PromoteModelTests.swift`.
Do: D-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PromoteModelTests` passes, T-7 among them.

**STEP-6 — The vocabulary pages**
Files: `PropertiesView.swift`, `PropertiesModel.swift`, `PropertiesModelTests.swift`, `SourceTypesModelTests.swift`, `MetadataModelTests.swift`, `SourceTypesView.swift`, `SourceTypesModel.swift`, `SourceTypePageView.swift`, `SourceTypePageModel.swift`, `MetadataView.swift`, `MetadataModel.swift`, `L10n.swift`, `Localizable.xcstrings`.
Do: D-9 to D-11; their Deletes.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PropertiesModelTests -only-testing:ProvenenciaTests/SourceTypesModelTests -only-testing:ProvenenciaTests/MetadataModelTests` passes (T-8 to T-10); `scripts/lint.sh` passes.

**STEP-7 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` and `docs/macos-client-patterns.md` (a shared vocabulary key is a case of `WorkspaceSharedList`; its failure is the workspace's toast; a page gates with `unloadedSharedLists(among:)` and draws `SharedListNotLoadedState`, never its own notice), `docs/catalog-caches.md` (the Name format row names the shared lists read at open), `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-39-shared-lists-read-once.md` reports no errors; `scripts/lint.sh` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `WorkspaceSessionTests` `openingReadsStartTheSharedListsAndWaitForNone` *(new)* | `script.hold(getPropertiesWorkspace)`; `loadOpeningReads()` returns while held; each case's key has a handle; `unloadedSharedLists(among: WorkspaceSharedList.allCases)` is empty | AC-1.5, D-2 |
| T-2 | Swift | `WorkspaceSessionTests` `aFailedSharedListIsToastedOnce` *(new)* | fail `getPropertiesWorkspace`; open → one danger toast with AC-1.1's text, `unloadedSharedLists(among: [.properties]) == [.properties]`; `query` again with the read held → `[]` while held (AC-2.7); release, fails → still one toast; unfail, `query` → `[]`, no new toast | AC-1.1, AC-1.3, AC-2.7, AC-2.8, D-3, D-4 |
| T-3 | Swift | `WorkspaceSessionTests` `twoFailedListsShareOneToast` *(new)* | fail Properties and set `listConnectRulesError`; `loadOpeningReads`, then `settleWrites()` (both fail in the same open) → one toast naming both, in case order | AC-1.2 |
| T-4 | Swift | `WorkspaceSessionTests` `aFailedReloadBehindAValueIsNotReported` *(new)* | Properties loads; fail, `reread` → no toast, `[]` | AC-1.4 |
| T-5 | Swift | `EvidenceGraphModelTests` `aFailedPropertiesReadLeavesTheGraphsReadError` *(replaces `aFailedPropertiesReadShowsTheCalloutAndReadsAgain`)* | fail Properties; `prepare()` → `graphReadError == nil`, `unloadedLists == [.properties]`, `!canConnect`; `session.toasts.entries` holds only the shared toast | AC-2.1, D-7 |
| T-6 | Swift | `EvidenceGraphModelTests` `connectRulesFailureDisablesConnect` *(rewritten)* | `listConnectRulesError`; `prepare()` → `unloadedLists == []`, `!canConnect`, `toggleConnect` leaves `tool == nil`; toasts hold only the shared toast | AC-2.2 |
| T-7 | Swift | `PromoteModelTests` `aFailedPropertiesReadWaitsWithNoLoadError` *(new)* | fail Properties; `load()` → `loadError == nil`, `unloadedLists == [.properties]`, `!canFinish`, no `proposePromoteGraphAlignment` call | AC-2.3, D-8 |
| T-8 | Swift | `PropertiesModelTests` `createRefusesAfterAFailedLoad` *(rewritten)* | fail Properties; `unloadedLists == [.properties]`, `!acceptsValueType("text")`, `!canSubmitCreate`, nothing created | AC-2.4, D-9 |
| T-9 | Swift | `SourceTypesModelTests` `aFailedTypesReadIsUnloaded` *(new)* | `script.fail(listSourceTypes)`; warm, `settleWrites()` → `SourceTypesModel.unloadedLists == [.sourceTypes]`; a `SourceTypePageModel` on a type id → `unloadedLists == [.sourceTypes]` | AC-2.5, D-10, D-11 |
| T-10 | Swift | `MetadataModelTests` `aFailedFieldsReadIsUnloaded` *(new)* | `script.fail(listMetadataFields)`; warm, `settleWrites()` → `unloadedLists == [.metadataFields]` | AC-2.6, D-11 |
| T-11 | Swift | `EvidenceGraphModelTests` `aRetriedPropertiesReadWaits` *(new)* | fail Properties, `prepare()`; unfail with the read held, `query` → `!evidenceGraphIsRead`, `unloadedLists == []`; release → read, cards drawn | AC-2.7, D-3 |

What the pages draw (AC-2.1 to AC-2.6) is a manual check in the previews.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests` read-error tests (rows and cells only now) and `WorkspaceSessionTests` (the opening reads).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches §6 macOS; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; spike-20/completed.md: one short paragraph of what shipped
- [ ] Guidance and domain docs updated (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check; says the brief was waived (user, 2026-12-18)
```

## 10. Manual check

In Xcode's canvas, the two previews STEP-3 adds to `WorkspaceView.swift` (a project can not be made to fail these reads for real: a renamed table fails the catalog's schema check before any page opens).

1. (AC-1.1) "Properties list fails": the workspace opens on the Sources list with one red toast naming the Properties list; it leaves after five seconds.
2. (AC-2.1) Open the preview Source's Evidence graph: the header, then the Empty state; no callout, no other toast.
3. (AC-2.3) Open Promote from that graph: the Empty state; Done greyed.
4. (AC-2.4) Open Properties: the Empty state; New Property greyed; ⌘N does nothing.
5. (AC-2.5, AC-2.6) "Source types and metadata fields fail": Source types, a Source type's page and Metadata fields each show the Empty state naming their list; one toast names both lists.
6. (AC-2.2) "Connect rules fail": the graph draws its card; Connect greyed; one toast at open.
7. (AC-2.8) Covered by T-2 (a read that succeeds clears the state); no preview step.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test that counts store calls at open sees five more | Adjust its count in that step; do not drop the reads |

**Stop and report if:**

- A shared key's failure lands somewhere other than `ensureQuery`.
- Promote's rows need a list other than `contentLists`.
- A page in Scope has no slot where the Empty state can stand without a layout change.
- `previewModel()` cannot open a graph or Promote in the canvas.

## 12. Open questions

None.

## 13. PR

**Title:** S20-39 — A shared list's failed read is reported once
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the brief waiver (user, 2026-12-18); `Plan: docs/deployment-plan/spike-20/prs/S20-39-shared-lists-read-once.md`.
