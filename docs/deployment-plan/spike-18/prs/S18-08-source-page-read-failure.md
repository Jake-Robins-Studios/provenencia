# S18-08 — A failed Source page read shows its error and Try again

**Status:** Landed in [#1096](https://github.com/Jake-Robins-Studios/provenencia/pull/1096) (2026-12-02)
**Spike / slice:** Spike 18 · Batch 2 — Source page cache writes
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S18-D3](../design/archive/S18-D3-source-page-read-failure.md), board agreed 2026-12-02
**Board:** agreed 2026-12-02 (user). [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page* (Source Detail), section *Read failed*: frames `rf-1a`, `rf-1b`, `rf-2`, `rf-3a`, `rf-3b`, `rf-4`. The board puts RF-3's notice at the top of the page, not in the pinned header (D-9). The implementer opens the link; § 6 macOS also describes each frame in words
**Depends on:** S18-06 (landed [#1089](https://github.com/Jake-Robins-Studios/provenencia/pull/1089)), S18-07 (landed [#1077](https://github.com/Jake-Robins-Studios/provenencia/pull/1077)), S18-34 (landed [#1087](https://github.com/Jake-Robins-Studios/provenencia/pull/1087)), S18-D3
**Blocks:** —
**Branch:** `s18-08-source-page-read-failure`
**Version bump:** patch — a failed read no longer bounces the researcher to the list, a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/workspace-navigation.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [audit M9](../app-audit.md#m9--any-failed-source-page-load-bounces-to-the-sources-list); working rules "(Batch 2) A page leaves only when its entity is gone", "(Batch 2) Only a whole reload clears a failure", spike-wide "The Citation composer is frozen"; the map's scope entry for S18-08 (the fake's blank Source, moved from [`docs/ideas/source-page-followups.md`](../../../ideas/source-page-followups.md)); the reload-behind-the-page state (user, 2026-12-02)
**Planned:** 2026-12-02 against `main` @ `1837042`
**Landed:** `ConclusionPageSectionHost` gained a `staleNotice` helper beside `retryNotice`, so the stale sentence is composed only by the builder (the plan had `retryNotice` serve both). `SourcePageModel` also exposes `workspaceKey` (a read-through of the context's) for the view, since the context is private to the model.
**Review:** [`S18-08-source-page-read-failure.review.md`](S18-08-source-page-read-failure.review.md) — Fits with changes — Ready with changes; 2 rounds; no blocker open; board agreed after review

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

A Source page whose read fails for any reason but "not found" stays on the page and shows the error with Try again, instead of bouncing to the Sources list with no word of why (audit M9). A reload that fails while the page is on screen shows the same notice above the old rows, which stay.

**Why now.** S18-06 made the page read its cached handle, and S18-07 made a failed reload behind a value stay owed and visible as `QueryHandle.reading`'s `refreshFailure`. S18-34 made the danger callout speak without an opt-in.

**What stays.** A gone Source leaves with its toast, from a read or a write. The write banner, the spinner, the sections, header and dialogs. Every existing notice keeps its copy and identifier.

## 2. User stories

**US-1.** As a researcher, when a Source page cannot be read for a reason that may pass, I see why and can try again without losing my place.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The page's first read fails with `internal.unknown` | The page stays; the header band is empty; one callout titled "This Source could not be read" shows the error's message and Try again (RF-1) |
| AC-1.2 | AC-1.1's page; the store now answers; Try again | The page reads again (a second `getSourceWorkspace` call) and draws Family album; the callout goes (RF-2) |
| AC-1.3 | AC-1.1's page; Try again fails again | The callout stays; `failureRevision` bumps, so it speaks again (RF-2) |
| AC-1.4 | The first read fails with `sources.not_found` | The page leaves for the Sources list with the toast "This Source no longer exists." (unchanged) |
| AC-1.5 | AC-1.1's page; a file is dragged onto the pane | The pane takes no drop: no highlight, no Add Artifact sheet |

**US-2.** As a researcher, when a page I am reading fails to reload, I am told the rows may be out of date and can read them again.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Family album is shown; a reload fails with `internal.unknown` | The rows stay; a callout at the top of the page, above the sections, says "<error> What is shown is from the last time it was read." with Try again (RF-3) |
| AC-2.2 | AC-2.1's page; the store answers; Try again | The rows stay while it reads; on success the callout goes (RF-4) |
| AC-2.3 | Family album is shown; a reload fails with `sources.not_found` | The page leaves for the list with "This Source no longer exists." |
| AC-2.4 | AC-2.1's page; a note save fails | The write banner shows above the sections; the header callout stays (RF-5) |

**US-3.** As a contributor, the test fake answers a Source it does not hold as the engine does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `FakeStore.getSourceWorkspace` with an id `sourcesByProject[projectDir]` does not hold | Throws `FakeStore.sourceNotFound` (`sources.not_found`), after marking the catalog session held |

## 3. Scope

| In | Covered by |
| --- | --- |
| RF-1, RF-2: the first-read failure and its Try again | STEP-3, STEP-4, AC-1.1 – AC-1.3 |
| RF-3, RF-4, RF-5: the reload failure behind the page | STEP-3, STEP-4, AC-2.1, AC-2.2, AC-2.4 |
| RF-W1: both states at Wide | STEP-5, manual check |
| Leave only on not found, from a read or a reload | STEP-3, STEP-4, AC-1.4, AC-2.3 |
| `ConclusionDetailPresentation` becomes the shared `ReadPresentation` | STEP-1 |
| One builder for a handle read's notice and its stale message; the shared read copy leaves `L10n.Conclusions` | STEP-2 |
| No file drop while the page has no value | STEP-3, AC-1.5 |
| The fake answers a missing Source with `sources.not_found` | STEP-6, AC-3.1 |
| `add-workspace-place` names the shared fold and builder | STEP-7 |

| Out | Home |
| --- | --- |
| Missing-Source errors raised outside the page context (`DeleteImpactFlow`, `SourceCopyModel`, `SourceGraphFormModel`) | [`docs/ideas/source-page-followups.md`](../../../ideas/source-page-followups.md) |
| A failure state for one section (Evidence graphs, Artifact graph links) | not planned: each keeps its own |
| A title in the empty header from the Sources list row | not planned (brief non-goal) |
| The Evidence graph and Source type pages on `ReadPresentation` | not planned: they read other shapes (`EvidenceGraphModel`, `CatalogRowPresence`) |
| `PVRetryCallout` callers that do not retry a handle (Promote, Evidence graph, Source type formats) | not planned: they pass their own retry state |
| Moving `PersonSourcesPreviewData.failAfterFirstAnswer` out of the Conclusions previews | not planned: one more caller does not make it due |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| The leave | `macos/App/Features/Sources/SourcePageView.swift` `SourcePageContent.body`, `.leavesForSectionRoot(when: workspaceHandle.read.isFailed \|\| model.gone != nil, …)` | Any failed first read leaves, with no toast unless it was not found. A reload failure behind a value reads `.loaded` and is silent |
| The unreachable callout | same file, `primary:` branch `else if let loadError = model.loadError` | A plain `PVCallout`; the page leaves first |
| Mirrored state | `macos/App/Features/Sources/SourcePageModel.swift` `isLoading`, `loadError`, `sync(from:)` | Copies of the handle's state, read only by `SourcePageView` |
| Gone notice | same file `goneNotice(read:)` | Checks `.sourceNotFound` by hand on `read`, a second derivation of the leave rule; a not-found reload behind a value gives nil |
| Page key | same file `warmFromSession()`; `SourcePageView.workspaceKey`; `SourcePageContext.workspace` | The key is built inline in each of the three |
| Page drop | same file `acceptsArtifactPageDrop` | True with no workspace; unreachable today since a failed page leaves |
| Shared fold | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailPresentation` (lines 1–43) | The loading / gone / failed / content fold over `QueryReading`, with `conclusionNotFound` hard-coded in `isGone`. Used by `ConclusionDetailPage.presentation` and `ConclusionPageSectionHost.loaded(_:)` |
| Notice builder | `macos/App/Features/Workspace/Session/QueryHandle+RetryCallout.swift` `PVRetryCallout.init(title:message:handle:compact:id:onRetry:)` | Each caller repeats `id:` then `.accessibilityIdentifier(id)`: `ConclusionDetailPage.swift` lines 319 and 438, `ConclusionPageSectionHost.swift` `retryNotice(_:id:handle:)` (line 128), `SourceTypePageView.swift` line 122, `SourceTypeSuggestedFields.swift` line 76. Two of them compose `readNoticeStaleMessage` by hand |
| Shared copy | `macos/App/Platform/L10n.swift` `L10n.Conclusions.readNoticeTryAgain`, `readNoticeStaleMessage(_:)` (lines 10589–10602) | Record-page copy in a feature nest; `SourceTypeFormatsSection.swift` line 111 reaches into it |
| Fake | `macos/App/Platform/FakeStore.swift` `getSourceWorkspace(projectDir:sourceID:)` (line 721) | Answers an unknown id with a blank `CatalogSource` |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `goneNoticeReadsTheFailedRead`; `PersonDetailTests.swift` `presentationFollowsTheHandle`, `presentationShowsARefreshFailureBesideTheContent`; `WorkspaceSessionTests.swift` lines 1472, 1533; `CatalogSessionStoreTests.swift` `getSourceWorkspaceMarksSessionHeld` (reads `"missing"`) | The first asserts the nil notice for `internal.unknown`; the Conclusion tests name the old type; the last relies on the blank Source |

**Precedent.** `ConclusionDetailPage.body` (`ConclusionDetailPage.swift` lines 310–375): switch on the presentation, a retry notice for `.failed`, a stale notice in the header band (`ConclusionDetailHeaderBand`, lines 437–446), and `.leavesForSectionRoot(when: presentation == .gone, notice: presentation == .gone ? … : nil)`. Copy that shape. The previews copy `macos/App/Features/Conclusions/PersonDetailNoticePreviews.swift` `PersonDetailNoticePreview`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ConclusionDetailPresentation` becomes `ReadPresentation`, its own file in `Features/Workspace/Session/`, with the not-found code a parameter; Conclusion callers pass `.conclusionNotFound` | One fold for every page's and section's handle read (user's standing preference for shared infrastructure) | A Source-only enum — a near-copy |
| D-2 | The Source page's content type is `CatalogSourceWorkspace` itself (`content: { $0 }`) | The sections read from the model; the fold supplies the case and the refresh failure | — |
| D-3 | `SourcePageModel.presentation(_:isFetching:)` is the page's one leave rule: `.gone` when `context.gone` is set, else the shared fold with `.sourceNotFound`. `goneNotice(_:)` derives only from its result | One rule, read by the view and by model tests; the leave and its toast cannot disagree | A notice that checks the code again — two derivations |
| D-4 | `.gone` shows the spinner in the primary while the page leaves, also when a write set `context.gone` over shown rows | As the Conclusion page draws `.gone`; the leave runs in the same pass | Keeping the rows — a second content branch for one frame |
| D-5 | `isLoading` and `loadError` leave `SourcePageModel`; `sync(from:)` keeps only the board reset | Working rule "The page reads the cached value" | — |
| D-6 | `SourcePageContext.workspaceKey` *(new)* is the page key's one home, read by `SourcePageContext.workspace`, `SourcePageModel.warmFromSession`, the view and `SourcePageModel.readAgain()`, which rereads it and discards the handle | As `ConclusionDetailPage.readAgain`; `reread` keeps a value behind it (`invalidate` only marks stale) | — |
| D-7 | A handle read's notice is built by `PVRetryCallout.readNotice(…)`, which puts `id` on the notice; the stale variant composes the stale sentence. The handle init becomes `fileprivate`; every caller in § 4 moves | One owner for the identifier convention and the stale sentence (third copy) | A Source page copy of the header band's call |
| D-8 | `readNoticeTryAgain` and `readNoticeStaleMessage` move from `L10n.Conclusions` to `L10n.Workspace`, with keys `workspace.readNotice.tryAgain` and `workspace.readNotice.staleMessage` | Shared copy beside its shared builder; a key names its nest (`add-localized-string`); the catalog holds only `en`, so nothing is lost | Old keys under the new nest — the first key that contradicts its nest |
| D-9 | RF-1's notice keeps the page band (`pvKeepsPageBand()`). RF-3's sits in the primary, above `SourcePageOverview`, in a `VStack(alignment: .leading, spacing: PVSpacing.space9)`; its width is `.infinity` at Wide and `PVSpacing.widthContentMax`, leading, at Regular (the overview's group) | Board `rf-3a`, `rf-3b`, `rf-4`: below the header line, above the write banner, across both Wide columns; the overview's own error slot is main-column-wide at Wide | Pinned in the header — the board moved it |
| D-10 | `acceptsArtifactPageDrop` is false while `workspace` is nil | A drop would open Add Artifact for a Source the page could not read (Reach) | — |
| D-11 | The fake throws `FakeStore.sourceNotFound` for an id it does not hold, after `markCatalogSessionHeld` | The engine opens the session before it answers | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ReadPresentation<Content>` in `macos/App/Features/Workspace/Session/ReadPresentation.swift` *(new)* | type / file | `ConclusionDetailPresentation` | It is that type, moved, with `gone: EngineErrorCode` added to its init |
| `PVRetryCallout.readNotice(title:message:handle:compact:id:onRetry:)`, `PVRetryCallout.readNotice(title:refreshFailure:handle:compact:id:onRetry:)` *(new)* | static builders | `PVRetryCallout.init(title:message:handle:compact:id:onRetry:)` (same file) | They wrap that init and add the identifier and the stale sentence |
| `SourcePageModel.presentation(_:isFetching:)`, `readAgain()`, `SourcePageContext.workspaceKey` *(new)* | funcs, property | `goneNotice(read:)`; `ConclusionDetailPage.readAgain()`; the key built inline three times | Page-local, as each page's is; the key gets one home |
| `SourcePageModel.goneNotice(_ presentation:)` | func (new parameter) | `goneNotice(read:)` | Reads the fold's result, not the error |
| `L10n.Sources.pageReadErrorTitle` *(new)* | key | `L10n.Conclusions.pageReadErrorTitle` "This page could not be read" | The brief's copy names the Source |
| `SourcePageNoticePreview` in `macos/App/Features/Sources/SourcePageNoticePreviews.swift` *(new)*, `#if DEBUG` | previews | `PersonDetailNoticePreview` | Another page; reuses `PersonSourcesPreviewData.failAfterFirstAnswer` and `previewFailure` |

**Deletes.** `SourcePageView.workspaceKey` and the two inline key builds; `SourcePageModel.isLoading`, `loadError`, `goneNotice(read:)`; the `PVCallout` branch at `sources.page.loadError` (the identifier moves to the notice); the blank-Source fallback in `FakeStore.getSourceWorkspace`; the name `ConclusionDetailPresentation` and its private `isGone`; `ConclusionPageSectionHost.retryNotice`'s own composition (it calls the builder); each caller's `.accessibilityIdentifier(id)` after a handle notice; `L10n.Conclusions.readNoticeTryAgain` and `readNoticeStaleMessage`.
**Next adds.** A page or section with a handle read passes its not-found code to `ReadPresentation` and draws `PVRetryCallout.readNotice` for both failure states.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A Source page with no value and a failed read stays mounted | `SourcePageContent` and its modifiers | Header draws nothing (`workspace == nil`); `SourcePageOverview` is not built; `pvUnsavedWork` entries read sections with no drafts open; dialogs are nil; the drop is refused (D-10). A new `sourceID` builds a new `SourcePageView` and model, as today |
| A failed reload behind shown rows | the primary, above `SourcePageOverview` | Sections stay editable; a write patches the stale value and S18-07 keeps the failure |

### Scale

None — no write, list or loop changes. Try again issues one `getSourceWorkspace`, as a visit does.

### Edges

- **Assumptions.** `leavesForSectionRoot` fires when `gone` turns true; the page passes `presentation == .gone`, true only for `sources.not_found` or `context.gone`. T-2 holds each case.
- **Neighbors.** T-2's six rows, each an input → its case: `.failed(sourceNotFound)` → `.gone`; `.failed(internal.unknown)` → `.failed(message)`; `.failed(CoreInvokeError.failed(status: 1))` → `.failed(message)`; `.loaded(ws, refreshFailure: sourceNotFound)` → `.gone`; `.loaded(ws, refreshFailure: internal.unknown)` → `.content(ws, refreshing: false, refreshFailure: message)`; `.loaded(ws, refreshFailure: nil)` after `context.gone` is set → `.gone`.
- **Removed inputs.** None — the page's own Delete still leaves through `session.apply(_:leavingPage:)`.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no list read from outside data.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — Swift only.

### macOS

The fold and the builders (sketch):

```swift
enum ReadPresentation<Content: Equatable>: Equatable {
    case loading, gone
    case failed(String)
    case content(Content, refreshing: Bool, refreshFailure: String?)
    init<Value>(_ reading: QueryReading<Value>, isFetching: Bool, gone: EngineErrorCode, content: (Value) -> Content)
}
extension PVRetryCallout {
    static func readNotice<Value>(title: some PVCopy, message: String, handle: QueryHandle<Value>,
        compact: Bool = false, id: String, onRetry: @escaping () -> Void) -> some View
    static func readNotice<Value>(title: some PVCopy, refreshFailure: String, handle: QueryHandle<Value>,
        compact: Bool = false, id: String, onRetry: @escaping () -> Void) -> some View
}
```

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| First-read notice (RF-1) | `PVRetryCallout.readNotice(title: L10n.Sources.pageReadErrorTitle, message:, handle: workspaceHandle, id: "sources.page.loadError", onRetry: model.readAgain)` `.pvKeepsPageBand()` | `SourcePageView.swift` `SourcePageContent` primary | Frame `rf-1a`: empty header band; the notice at the top of the page band. `rf-1b`: centered, 1180pt at most |
| Stale notice (RF-3) | `PVRetryCallout.readNotice(title: L10n.Sources.pageReadErrorTitle, refreshFailure:, handle: workspaceHandle, id: "sources.page.refreshError", onRetry: model.readAgain)` | `SourcePageContent` primary, above `SourcePageOverview` (D-9) | `rf-3a`: at the top of the page, the group's width; `rf-3b`: across the main and side columns; `rf-4`: the write banner below it, in the overview's error slot |

`SourcePageLoadingShell` is unchanged. Speech and focus are the init's (`failureRevision`).

### Strings

L10n key *(new)*: `L10n.Sources.pageReadErrorTitle` = "This Source could not be read" (`sources.page.readErrorTitle`; comment: title of the retry notice when a Source page could not be read or re-read). Moved and re-keyed, same text: `L10n.Workspace.readNoticeTryAgain` (`workspace.readNotice.tryAgain`), `L10n.Workspace.readNoticeStaleMessage(_:)` (`workspace.readNotice.staleMessage`); the two `conclusions.readNotice.*` entries leave `Localizable.xcstrings`; their comments say "a page's or section's read-failure notice". Removed: none.

## 7. Steps

**STEP-1 — Move the fold to a shared home**
Files: `macos/App/Features/Workspace/Session/ReadPresentation.swift` *(new)*, `ConclusionDetailPage.swift`, `ConclusionPageSectionHost.swift`, `macos/ProvenenciaTests/PersonDetailTests.swift`, `WorkspaceSessionTests.swift`. Skill: `add-workspace-place`.
Do: D-1 and the sketch; the gone test compares `engineCode == gone`. Conclusion callers and tests pass `gone: .conclusionNotFound`. The doc comment names pages and sections.
Check: `rg ConclusionDetailPresentation macos` finds nothing; `xcodebuild test` (the `check-pr.sh` Xcode step) passes `PersonDetailTests` and `WorkspaceSessionTests`.

**STEP-2 — One builder for a handle read's notice**
Files: `QueryHandle+RetryCallout.swift`, `ConclusionDetailPage.swift`, `ConclusionPageSectionHost.swift`, `SourceTypePageView.swift`, `SourceTypeSuggestedFields.swift`, `SourceTypeFormatsSection.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/PersonDetailTests.swift` (`readNoticeStaleMessageWrapsTheError` calls `L10n.Workspace`). Skills: `add-ui-component`, `add-localized-string`.
Do: D-7, D-8. The init's doc comment says callers use the builders, which put `id` on the notice. Each caller in § 4's "Notice builder" row calls a builder with the same title, message, id and retry, and drops its own `.accessibilityIdentifier`. `SourceTypeFormatsSection` changes only its `L10n` reference.
Check: `rg "Conclusions\.readNotice" macos` finds nothing; `rg "readNoticeStaleMessage|readNoticeTryAgain" macos/App` lists only `L10n.swift`, `QueryHandle+RetryCallout.swift` and `SourceTypeFormatsSection.swift`; the Swift suite passes (no UI test reads these identifiers differently).

**STEP-3 — The Source page model reads the fold**
Files: `SourcePageModel.swift`, `SourcePageContext.swift`, `SourcePageView.swift` (only `workspaceKey`), `macos/ProvenenciaTests/SourcePageModelTests.swift`. Skill: `add-swift-test`.
Do: D-3, D-5, D-6, D-10. `goneNotice(_:)` returns `context.gone ?? L10n.string(L10n.Errors.sourcesNotFound)` for `.gone`, else nil. `sync(from:)`'s doc says it resets the board from a new value; the view's three hooks that call it (`onChange` of `status`, `onChange` of `value`, `onAppear`) stay. Rename `goneNoticeReadsTheFailedRead` to `goneNoticeFollowsThePresentation`; add T-2, T-4 – T-6.
Check: `SourcePageModelTests` passes.

**STEP-4 — The page draws both states and leaves only when gone**
Files: `SourcePageView.swift`, `L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: § 6 macOS. `SourcePageContent` computes `let presentation = model.presentation(workspaceHandle.reading, isFetching: workspaceHandle.isFetching)` once per body; the primary switches on it; `.leavesForSectionRoot(when: presentation == .gone, notice: model.goneNotice(presentation))`.
Check: the app builds with no Swift warning.

**STEP-5 — Previews of both states**
Files: `macos/App/Features/Sources/SourcePageNoticePreviews.swift` *(new)*. Skill: `add-ui-component`.
Do: copy `PersonDetailNoticePreview`'s shape. A `FakeStore` over project dir "/tmp/preview.provenencia" holds `sourcesByProject[dir] = [CatalogSource(id: "preview-source", ref: "SRC-7K2QM", sourceTypeID: "type-album", title: "Family album", description: "Prints kept by the Weber family, 1880–1912.")]`, `sourceTypesByProject[dir] = [CatalogSourceType(id: "type-album", key: "photo_album", origin: "user", label: "Photograph album", description: "")]`, `artifactsBySource["preview-source"]` two file-less `CatalogArtifact`s labelled "Front cover" and "Page 4" (as `SourcesListPreviews.store()` builds its Artifacts), and `notesBySource["preview-source"]` one `CatalogSourceNote` (body "Bought at an estate sale in 1998.", author "Preview", `createdAt` "2026-11-19T10:00:00Z"); nothing else is seeded; `Failure` is `.page` (sets `getSourceWorkspaceError = PersonSourcesPreviewData.previewFailure` before the first read) or `.pageStale` (`.task` calls `PersonSourcesPreviewData.failAfterFirstAnswer(.sourceWorkspace(project:sourceId:), as: CatalogSourceWorkspace.self, session:)` setting the same error). The body is `SourcePageView(sourceID:session:userID: "preview-user", store:)` with the session, a `WorkspaceNavigation()` and `pvWidthClass` in the environment, `.frame(width:, height: 900)`. Four previews: "Page failed", "Page failed, Wide", "Page stale", "Page stale, Wide" at 1102 and 2296.
Check: the four previews render and match `rf-1a`, `rf-1b`, `rf-3a`, `rf-3b`.

**STEP-6 — The fake answers a missing Source as the engine does**
Files: `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/CatalogSessionStoreTests.swift`. Skill: `add-swift-test`.
Do: D-11. `getSourceWorkspaceMarksSessionHeld` seeds a Source; add T-7.
Check: the whole Swift suite passes; a test that read an unseeded Source is fixed by seeding it (Stop conditions). `rg -l "SourcePageView\(|sourceWorkspace\(" macos/App --glob '*Preview*'` lists the `#if DEBUG` fixtures to check by eye: each seeds the Source it opens.

**STEP-7 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` (two places), `macos/App/DesignSystem/README.md`, `docs/deployment-plan/spike-18/completed.md`, `docs/deployment-plan/spike-18/deployment-plan.md` (map row), this plan (status), `docs/deployment-plan/spike-18/design/archive/S18-D3-source-page-read-failure.md` → `docs/deployment-plan/spike-18/design/archive/` *(new)*, `docs/deployment-plan/spike-18/design/README.md` (the row moves under **Archived**, linked to its new path).
Do: in the skill, a new paragraph right after the paragraph that begins "A page whose read reports its entity gone applies `.leavesForSectionRoot(when:notice:)`": "A page whose read is a handle folds it with `ReadPresentation`, passing its own not-found code: it leaves on `.gone` and shows `PVRetryCallout.readNotice` for `.failed` and for a `refreshFailure` beside its content." In the skill's paragraph that names `PVRetryCallout(title:message:handle:id:onRetry:)` and in the kit README's line that does, name `PVRetryCallout.readNotice(…message:…)` and `readNotice(…refreshFailure:…)` instead. Set this plan's status and Landed note, the map row's status, and a `completed.md` paragraph. Move the brief with `git mv`, add `../` to its relative links, and update the three links to it (`design/README.md`, the map row in `deployment-plan.md`, this plan's **Brief** line); `check-plan-docs.py` reports any missed.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-08-source-page-read-failure.md` and `python3 scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PersonDetailTests.swift` `presentationFollowsTheHandle`, `presentationShowsARefreshFailureBesideTheContent` | Unchanged cases, through `ReadPresentation(…, gone: .conclusionNotFound, …)` | D-1 |
| T-2 | Swift | `SourcePageModelTests.swift` `presentationFollowsTheRead` *(new)* | § 6 Edges' six Neighbors, built from `model.workspace` after `warmFromSession()`. `context.gone` is set as `goneNoticeReadsTheFailedRead` does: `store.setSourcePublicError = FakeStore.sourceNotFound`, `await model.identity.setPrivate(true)` | AC-1.1, AC-1.4, AC-2.1, AC-2.3, D-3 |
| T-3 | Swift | `SourcePageModelTests.swift` `goneNoticeFollowsThePresentation` (renamed) | `.gone` → "This Source no longer exists."; after a write set `context.gone` → "“Family album” was deleted."; `.failed`, `.loading`, `.content` → nil | D-3 |
| T-4 | Swift | `SourcePageModelTests.swift` `aFailedFirstReadStaysAndTryAgainReads` *(new)* | `getSourceWorkspaceError = CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: [])` (the error every case here uses), the handle queried with `.sourceWorkspace(project: session.projectKey, sourceId: sourceID)` built inline as `followWorkspace` does, `waitForQuery` → `.failed`; error cleared, `readAgain()`, wait → `.content`, `getSourceWorkspaceCalls == 2`; with the error kept, `readAgain()` → `.failed` and `failureRevision` up by 1 | AC-1.2, AC-1.3 |
| T-5 | Swift | `SourcePageModelTests.swift` `aFailedReloadKeepsTheRows` *(new)* | Warmed Family album; error set; `readAgain()`, wait → `.content(ws, refreshing: false, refreshFailure: message)`, `model.workspace?.source.title == "Family album"`; then `addSourceNoteError` set, `notes.composer.current = "Will fail"` and `notes.add()` → `model.pageError != nil`, refresh failure still there; errors cleared, `readAgain()` → `refreshFailure == nil` | AC-2.1, AC-2.2, AC-2.4, D-6 |
| T-6 | Swift | `SourcePageModelTests.swift` `noPageDropBeforeTheRead` *(new)* | First read failed → `acceptsArtifactPageDrop == false`; after a good read → true | AC-1.5, D-10 |
| T-7 | Swift | `CatalogSessionStoreTests.swift` `getSourceWorkspaceAnswersAMissingSourceNotFound` *(new)* | `"missing"` → throws a `CoreInvokeError` with `engineCode == .sourceNotFound`; `heldCatalogProjectDir == projectDir` | AC-3.1, D-11 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests`, the Conclusion and Source type page tests (STEP-1, STEP-2), and any test that queries an unseeded Source (STEP-6).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No file under macos/App/Features/CitationComposer changed (git diff --stat main)
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `ConclusionDetailPresentation`, `goneNotice(read:`, `L10n.Conclusions.readNotice`, `PVRetryCallout(title:message:handle:`, `conclusions.readNotice`, and the Source page's `model.loadError` and `model.isLoading` rg'd across `.agents/`, `.cursor/rules/`, `docs/*.md`, `macos` (the kit README included) and `L10n.swift` with no hit left (plan and map files under docs/deployment-plan/ are exempt); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; `add-workspace-place` per STEP-7
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

The failure states are checked in Xcode's previews; the app cannot make a read fail on demand.

1. In Xcode, open `SourcePageNoticePreviews.swift`. "Page failed": the header is empty, the notice reads "This Source could not be read" with the error and Try again (`rf-1a`). "Page failed, Wide": centered, no wider than the page band (`rf-1b`).
2. "Page stale": Family album's rows show, the stale notice sits at the top of the page, above the sections (`rf-3a`); at Wide it spans both columns; "Page stale, Wide" (`rf-3b`). In a live preview, press Try again: the button spins and the notice stays (the store still fails).
3. Open a Person page whose preview shows a failed read (`PersonDetailNoticePreviews.swift`, "Page failed" and "Timeline, page stale"): the notices look and read as before STEP-2.
4. In the app, open a Source, delete it from the Sources list's menu, then press Back: the page leaves for the list with "This Source no longer exists."
5. In the app, open any Source with two Artifacts: the page draws as before at both widths, and a file dropped on it opens Add Artifact.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test elsewhere relied on the blank Source | STEP-6 seeds it; the Stop below bounds it |

**Stop and report if:**

- `SourcePageView.swift`, `SourcePageModel.swift`, `ConclusionDetailPage.swift` or `QueryHandle+RetryCallout.swift` no longer matches § 4.
- The agreed board places RF-1's or RF-3's notice somewhere other than § 6 macOS says, or changes its copy: report the frame and the difference.
- More than five tests outside `SourcePageModelTests` and `CatalogSessionStoreTests` fail because the fake now answers not found.
- A `PVRetryCallout` handle-init caller exists that § 4 does not list.

## 12. Open questions

None.

## 13. PR

**Title:** S18-08 — A failed Source page read shows its error and Try again
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-08-source-page-read-failure.md`.
