# S18-08 — A failed Source page read shows its error and Try again

**Status:** Blocked — on board S18-D3
**Spike / slice:** Spike 18 · Batch 2 — Source page cache writes
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S18-D3](../design/S18-D3-source-page-read-failure.md), board not agreed yet
**Board:** — (not drawn yet). The [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page* (Source Detail), frames `rf-1a`, `rf-1b`, `rf-2`, `rf-3a`, `rf-3b`, `rf-4`. The implementer opens the link; § 6 macOS also describes each frame in words
**Depends on:** S18-06 (landed [#1089](https://github.com/Jake-Robins-Studios/provenencia/pull/1089)), S18-07 (landed [#1077](https://github.com/Jake-Robins-Studios/provenencia/pull/1077)), S18-34 (landed [#1087](https://github.com/Jake-Robins-Studios/provenencia/pull/1087)), S18-D3
**Blocks:** —
**Branch:** `s18-08-source-page-read-failure`
**Version bump:** patch — a failed read no longer bounces the researcher to the list, a bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/workspace-navigation.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [audit M9](../app-audit.md#m9--any-failed-source-page-load-bounces-to-the-sources-list); working rules "(Batch 2) A page leaves only when its entity is gone", "(Batch 2) Only a whole reload clears a failure", spike-wide "The Citation composer is frozen"; the map's scope entry for S18-08 (the fake's blank Source, moved from [`docs/ideas/source-page-followups.md`](../../../ideas/source-page-followups.md)); the reload-behind-the-page state (user, 2026-12-02)
**Planned:** 2026-12-02 against `main` @ `1837042`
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

A Source page whose read fails for any reason but "not found" stays on the page and shows the error with Try again, instead of bouncing to the Sources list with no word of why (audit M9). A reload that fails while the page is on screen shows the same notice above the old rows, which stay. The Source page reads its state through the same type the Conclusion pages use, moved to a shared home, so the next record page gets both states by passing its own not-found code.

**Why now.** S18-06 made the page read its cached handle, and S18-07 made a failed reload behind a value stay owed and visible as `QueryHandle.reading`'s `refreshFailure`. S18-34 made the danger callout speak without an opt-in.

**What stays.** A Source that no longer exists leaves for the list with its toast, from a read or from a write (`SourcePageContext.fail`). The page banner for a failed write, the loading spinner, every section, the header, its menu and the dialogs.

## 2. User stories

**US-1.** As a researcher, when a Source page cannot be read for a reason that may pass, I see why and can try again without losing my place.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | The page's first read fails with `internal.unknown` | The page stays; the header band is empty; one callout titled "This Source could not be read" shows the error's message and Try again (RF-1) |
| AC-1.2 | AC-1.1's page; the store now answers; Try again | The page reads again (a second `getSourceWorkspace` call) and draws Family album; the callout goes (RF-2) |
| AC-1.3 | AC-1.1's page; Try again fails again | The callout stays, `failureRevision` bumps so it speaks again (RF-2) |
| AC-1.4 | The first read fails with `sources.not_found` | The page leaves for the Sources list with the toast "This Source no longer exists." (unchanged) |
| AC-1.5 | AC-1.1's page; a file is dragged onto the pane | The pane takes no drop: no highlight, no Add Artifact sheet |

**US-2.** As a researcher, when a page I am reading fails to reload, I am told the rows may be out of date and can read them again.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Family album is shown; a reload fails with `internal.unknown` | The rows stay; a callout under the identity row in the pinned header says "<error> What is shown is from the last time it was read." with Try again (RF-3) |
| AC-2.2 | AC-2.1's page; the store answers; Try again | The rows stay while it reads; on success the callout goes (RF-4) |
| AC-2.3 | Family album is shown; a reload fails with `sources.not_found` | The page leaves for the list with "This Source no longer exists." |
| AC-2.4 | AC-2.1's page; a note save fails | The write banner shows above the sections; the header callout stays (RF-5) |

**US-3.** As a contributor, the test fake answers a Source it does not hold as the engine does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `FakeStore.getSourceWorkspace` with an id no project holds | Throws `FakeStore.sourceNotFound` (`sources.not_found`), after marking the catalog session held |

## 3. Scope

| In | Covered by |
| --- | --- |
| RF-1, RF-2: the first-read failure and its Try again | STEP-2, STEP-3, AC-1.1 – AC-1.3 |
| RF-3, RF-4, RF-5: the reload failure behind the page | STEP-2, STEP-3, AC-2.1, AC-2.2, AC-2.4 |
| RF-W1: both states at Wide | STEP-3, manual check |
| Leave only on not found, from a read or a reload | STEP-2, STEP-3, AC-1.4, AC-2.3 |
| `ConclusionDetailPresentation` moves to a shared `PageReadPresentation` | STEP-1 |
| No file drop while the page has no value | STEP-2, AC-1.5 |
| The fake answers a missing Source with `sources.not_found` | STEP-4, AC-3.1 |
| `add-workspace-place` names the shared state type | STEP-5 |

| Out | Home |
| --- | --- |
| Missing-Source errors raised outside the page context (`DeleteImpactFlow`, `SourceCopyModel`, `SourceGraphFormModel`) | [`docs/ideas/source-page-followups.md`](../../../ideas/source-page-followups.md) |
| A failure state for one section (Evidence graphs, Artifact graph links) | not planned: each keeps its own |
| A title in the empty header from the Sources list row | not planned (brief non-goal) |
| The Evidence graph and Source type pages on `PageReadPresentation` | not planned: they read other shapes (`EvidenceGraphModel`, `CatalogRowPresence`) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| The leave | `macos/App/Features/Sources/SourcePageView.swift` `SourcePageContent.body`, `.leavesForSectionRoot(when: workspaceHandle.read.isFailed \|\| model.gone != nil, …)` | Any failed first read leaves, with no toast unless it was not found. A reload failure behind a value reads `.loaded` and is silent |
| The unreachable callout | same file, `primary:` branch `else if let loadError = model.loadError, model.workspace == nil` | A plain `PVCallout` that never stays on screen, since the page leaves first |
| Mirrored state | `macos/App/Features/Sources/SourcePageModel.swift` `isLoading`, `loadError`, `sync(from:)` | Copies of the handle's status and error; only `SourcePageView` reads them |
| Gone notice | same file `goneNotice(read: QueryRead<CatalogSourceWorkspace>)` | Reads `read`, so a not-found reload behind a value gives nil |
| Page drop | same file `acceptsArtifactPageDrop` | True with no workspace; unreachable today since a failed page leaves |
| Header | `macos/App/Features/Sources/SourcePageIdentityHeader.swift` `SourcePageIdentityHeader` | Draws nothing until `model.workspace` is set; unchanged here |
| Shared state type | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailPresentation` (lines 1–43) | The loading / gone / failed / content fold over `QueryReading`, with `conclusionNotFound` hard-coded in `isGone`. Used by `ConclusionDetailPage.presentation` and `ConclusionPageSectionHost.loaded(_:)` |
| Retry callout | `macos/App/DesignSystem/Components/Callout/PVRetryCallout.swift`; `macos/App/Features/Workspace/Session/QueryHandle+RetryCallout.swift` `PVRetryCallout.init(title:message:handle:compact:id:onRetry:)` | The handle init the Source type page and the Conclusion pages use; "Try again" from `L10n.Conclusions.readNoticeTryAgain` |
| Stale copy | `macos/App/Platform/L10n.swift` `L10n.Conclusions.readNoticeStaleMessage(_:)` | "%@ What is shown is from the last time it was read." |
| Fake | `macos/App/Platform/FakeStore.swift` `getSourceWorkspace(projectDir:sourceID:)` | Answers an unknown id with a blank `CatalogSource` |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `goneNoticeReadsTheFailedRead`; `PersonDetailTests.swift` `presentationFollowsTheHandle`, `presentationShowsARefreshFailureBesideTheContent`; `WorkspaceSessionTests.swift` lines 1472, 1533; `CatalogSessionStoreTests.swift` `getSourceWorkspaceMarksSessionHeld` (reads `"missing"`) | The first asserts the nil notice for `internal.unknown`; the Conclusion tests name the old type; the last relies on the blank Source |

**Precedent.** `ConclusionDetailPage.body` (S16, `macos/App/Features/Conclusions/ConclusionDetailPage.swift` lines 310–375): switch on the presentation, `PVRetryCallout(…handle:…)` for `.failed`, a refresh-failure callout in the header band (`ConclusionDetailHeaderBand`, lines 437–446), and `.leavesForSectionRoot(when: presentation == .gone, …)`. Copy that shape. `SourceTypePageView.primary` is the nearer layout precedent for a first-read callout on a Sources-area page.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ConclusionDetailPresentation` becomes `PageReadPresentation` in its own file under `Features/Workspace/Session/`, with the not-found code a parameter. Conclusion callers pass `.conclusionNotFound` | One fold for every record page's read (user's standing preference for shared infrastructure) | A Source-only enum — a near-copy of the Conclusion one |
| D-2 | The Source page's content type is `CatalogSourceWorkspace` itself (`content: { $0 }`) | The page reads sections from the model; the presentation only needs the case and the refresh failure | A derived content type — nothing to derive |
| D-3 | `SourcePageModel.presentation(_:isFetching:)` answers `.gone` when `context.gone` is set, else the shared fold with `.sourceNotFound` | One answer for "leave", read by the view and by model tests (the map's Check) | The view combining `model.gone` itself — leaves the rule untestable |
| D-4 | `goneNotice` reads `QueryReading.noticeError`, so a not-found reload behind a value has its notice | AC-2.3 | — |
| D-5 | `isLoading` and `loadError` leave `SourcePageModel`; `sync(from:)` keeps only the board reset | Working rule "The page reads the cached value": no second copy of the handle's state | — |
| D-6 | Try again calls `SourcePageModel.readAgain()` *(new)*, `session.reread` of the page key | As `ConclusionDetailPage.readAgain` and `SourceTypePageModel.rereadTypes`; reread keeps a value behind it (`invalidate` marks stale) | — |
| D-7 | Both callouts use the `PVRetryCallout` handle init; the title is a new Sources key, the stale message reuses `L10n.Conclusions.readNoticeStaleMessage`, Try again comes from the init | The Source type page already reads the Conclusions' Try again through the init; one stale sentence across record pages | A Sources copy of the stale sentence — two keys, one sentence |
| D-8 | RF-1's callout keeps the page band (`pvKeepsPageBand()`); RF-3's sits in the header closure under `SourcePageIdentityHeader` | Brief RF-1, RF-3, RF-W1 | — |
| D-9 | `acceptsArtifactPageDrop` is false while `workspace` is nil | A drop would open Add Artifact for a Source the page could not read (Reach) | — |
| D-10 | The fake throws `FakeStore.sourceNotFound` for an id it does not hold, after `markCatalogSessionHeld` | The engine opens the session before it answers; AC-3.1 | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `PageReadPresentation<Content>` *(new name)* in `macos/App/Features/Workspace/Session/PageReadPresentation.swift` *(new)* | type / file | `ConclusionDetailPresentation` | It is that type, moved and given the code parameter |
| `PageReadPresentation.init(_:isFetching:gone:content:)` | init | `ConclusionDetailPresentation.init(_:isFetching:content:)` | Adds `gone: EngineErrorCode` |
| `SourcePageModel.presentation(_:isFetching:)` *(new)* | func | `goneNotice(read:)` | Answers all four cases, not only the notice |
| `SourcePageModel.goneNotice(reading:)` | func (renamed parameter) | `goneNotice(read:)` | Reads `QueryReading` |
| `SourcePageModel.readAgain()` *(new)* | func | `ConclusionDetailPage.readAgain()` | Page-local, as each page's is |
| `L10n.Sources.pageReadErrorTitle` *(new)* | key | `L10n.Conclusions.pageReadErrorTitle` "This page could not be read" | The brief's copy names the Source |
| `SourcePagePreviews` *(new)* in `macos/App/Features/Sources/SourcePagePreviews.swift` *(new)*, `#if DEBUG` | previews | `SourcesListPreviews` | The list's fixtures build a list, not a page; the page's previews copy its shape (a `FakeStore`, a `page(paneWidth:configure:)` builder) |
| `presentationFollowsTheRead`, `aFailedFirstReadStaysAndTryAgainReads`, `aFailedReloadKeepsTheRows`, `noPageDropBeforeTheRead` *(new)* | tests | `goneNoticeReadsTheFailedRead` | New cases (§ 8) |

**Builds on.** `QueryHandle.reading` and `failureRevision` (S18-07), the `PVRetryCallout` handle init, `leavesForSectionRoot`, `pvKeepsPageBand()`.
**Deletes.** `SourcePageModel.isLoading`, `SourcePageModel.loadError`, the `PVCallout` branch with identifier `sources.page.loadError` (its identifier moves to the retry callout), `goneNotice(read:)`'s `QueryRead` signature, the blank-Source fallback in `FakeStore.getSourceWorkspace`, the name `ConclusionDetailPresentation` and its private `isGone`.
**Next adds.** A record page with a handle read passes its own not-found code to `PageReadPresentation` and gets both failure states.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A Source page with no value and a failed read stays mounted | `SourcePageContent` and its modifiers | Header draws nothing (`workspace == nil`); `SourcePageOverview` is not built; `pvUnsavedWork` entries read sections with no drafts open; dialogs are nil; the drop is refused (D-9). A new `sourceID` builds a new `SourcePageView` and model, as today |
| A failed reload behind shown rows | the header closure | Sections stay editable; a write still applies through `applyWrite` and patches the stale value (S18-07 keeps the failure) |
| Try again from either state | `session.reread` | Behind a value, the rows stay (`invalidate` only marks stale) |

### Scale

None — no write, list or loop changes. Try again issues one `getSourceWorkspace`, as a visit does.

### Edges

- **Assumptions.** `leavesForSectionRoot` fires on `gone` turning true; the page now passes `presentation == .gone`, true only for `sources.not_found` or `context.gone`. T-2 holds each case.
- **Neighbors.** `.failed(sources.not_found)` → `.gone`; `.failed(internal.unknown)` → `.failed`; an uncoded `CoreInvokeError.failed` → `.failed`; `.loaded(_, refreshFailure: not_found)` → `.gone`; `.loaded(_, refreshFailure: internal.unknown)` → `.content` with the message; `.loaded(_, nil)` with `context.gone` set → `.gone` (T-2).
- **Removed inputs.** A Source deleted by this page's own Delete still leaves through `session.apply(_:leavingPage:)`; nothing here reads it.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — no list read from outside data.

### Schema

None — no catalog change.

### Go core

None —

### FFI

None —

### macOS

The fold, moved (sketch):

```swift
enum PageReadPresentation<Content: Equatable>: Equatable {
    case loading
    case gone
    case failed(String)
    case content(Content, refreshing: Bool, refreshFailure: String?)
    init<Value>(_ reading: QueryReading<Value>, isFetching: Bool, gone: EngineErrorCode, content: (Value) -> Content)
}
```

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| First-read callout (RF-1) | `PVRetryCallout(title: L10n.Sources.pageReadErrorTitle, message:, handle: workspaceHandle, id: "sources.page.loadError", onRetry: model.readAgain)` `.pvKeepsPageBand()` | `SourcePageView.swift` `SourcePageContent` primary | Frame `rf-1a`: empty header band; the callout at the top of the page band. `rf-1b`: centered, 1180pt at most |
| Spinner | `ProgressView` | same, primary | `.loading` and `.gone` (the page is leaving) |
| Stale callout (RF-3) | `PVRetryCallout(title: L10n.Sources.pageReadErrorTitle, message: L10n.Conclusions.readNoticeStaleMessage(refreshFailure), handle: workspaceHandle, id: "sources.page.refreshError", onRetry: model.readAgain)` | `SourcePageContent` header closure, a `VStack` of `SourcePageIdentityHeader` then the callout | Frames `rf-3a`, `rf-3b`: under the identity row, the band's width; `rf-4`: with the write banner above the sections |
| Try again spinner (RF-2, RF-4) | the init's `isRetrying: handle.isReading` | — | Frame `rf-2` |
| Sections | `SourcePageOverview` | unchanged | `.content` only |

`SourcePageLoadingShell` is unchanged. The board's spacing between the identity row and the stale callout is the implementer's to copy from `rf-3a`; where the board is silent, use `ConclusionDetailHeaderBand`'s `VStack(spacing: bar)`.

States: loading → spinner; failed → RF-1; content with a refresh failure → RF-3; gone → spinner while leaving. Accessibility: each callout speaks once per new failure through `failureRevision`; Try again keeps focus after a press that fails again (the init's behavior).

### Strings

L10n key *(new)*: `L10n.Sources.pageReadErrorTitle` = "This Source could not be read" (`sources.page.readErrorTitle`; comment: title of the retry notice when a Source page could not be read or re-read). Reused: `L10n.Conclusions.readNoticeStaleMessage`, `L10n.Conclusions.readNoticeTryAgain` (through the init), `L10n.Errors.sourcesNotFound`. Removed: none.

## 7. Steps

**STEP-1 — Move the fold to a shared home**
Files: `macos/App/Features/Workspace/Session/PageReadPresentation.swift` *(new)*, `ConclusionDetailPage.swift`, `ConclusionPageSectionHost.swift`, `macos/ProvenenciaTests/PersonDetailTests.swift`, `WorkspaceSessionTests.swift`. Skill: `add-ui-component` (layers).
Do: move the enum per D-1 and the sketch; the gone test compares `engineCode == gone`. Conclusion callers and tests pass `gone: .conclusionNotFound`. The doc comment names every record page, not Conclusions.
Check: `rg ConclusionDetailPresentation macos` finds nothing; `xcodebuild test` (the `check-pr.sh` Xcode step) passes `PersonDetailTests` and `WorkspaceSessionTests`.

**STEP-2 — The Source page model reads the presentation**
Files: `SourcePageModel.swift`, `macos/ProvenenciaTests/SourcePageModelTests.swift`. Skill: `add-swift-test`.
Do: D-3, D-4, D-5, D-6, D-9. `sync(from:)`'s doc says it resets the board from a new value. Rename `goneNoticeReadsTheFailedRead` to `goneNoticeReadsTheReading` and add T-2 – T-6.
Check: the `SourcePageModelTests` suite passes.

**STEP-3 — The page draws both states and leaves only when gone**
Files: `SourcePageView.swift`, `SourcePagePreviews.swift` *(new)*, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: per § 6 macOS. Four previews over a `FakeStore` holding Family album: "Read failed" and "Read failed, Wide" (`getSourceWorkspaceError` set before the first read), "Reload failed" and "Reload failed, Wide" (the page reads, then the preview's `.task` sets the error and calls `readAgain()`). Pane widths 1102 and 2296, height 900, as `SourcesListPreviews` sets them. `SourcePageContent` computes `model.presentation(workspaceHandle.reading, isFetching: workspaceHandle.isFetching)` once per body; the primary switches on it; `.leavesForSectionRoot(when: presentation == .gone, notice: model.goneNotice(reading: workspaceHandle.reading))`.
Check: the app builds with no Swift warning; the four previews render and match `rf-1a`, `rf-1b`, `rf-3a`, `rf-3b`.

**STEP-4 — The fake answers a missing Source as the engine does**
Files: `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/CatalogSessionStoreTests.swift`. Skill: `add-swift-test`.
Do: D-10. `getSourceWorkspaceMarksSessionHeld` seeds a Source; add T-7.
Check: the whole Swift suite passes; any other test that read an unseeded Source is fixed by seeding it (Stop conditions).

**STEP-5 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` (line 165), `completed.md`, `deployment-plan.md` (map row), this plan (status), `design/S18-D3-source-page-read-failure.md` → `design/archive/` *(new folder)*, `design/README.md`.
Do: in the skill, after the `leavesForSectionRoot` sentence: "A page whose read is a handle folds it with `PageReadPresentation`, passing its own not-found code: it leaves on `.gone` and shows `PVRetryCallout` for `.failed` and for a `refreshFailure` beside its content." Then the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-18/prs/S18-08-source-page-read-failure.md` and `python3 scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PersonDetailTests.swift` `presentationFollowsTheHandle`, `presentationShowsARefreshFailureBesideTheContent` | Unchanged cases, through `PageReadPresentation(…, gone: .conclusionNotFound, …)` | D-1 |
| T-2 | Swift | `SourcePageModelTests.swift` `presentationFollowsTheRead` *(new)* | The six Neighbors in § 6 Edges → their cases | AC-1.1, AC-1.4, AC-2.1, AC-2.3, D-3 |
| T-3 | Swift | `SourcePageModelTests.swift` `goneNoticeReadsTheReading` (renamed) | Today's cases through `QueryReading`, plus `.loaded(ws, refreshFailure: sourceNotFound)` → "This Source no longer exists." | AC-2.3, D-4 |
| T-4 | Swift | `SourcePageModelTests.swift` `aFailedFirstReadStaysAndTryAgainReads` *(new)* | `getSourceWorkspaceError = internal.unknown`, page queried → `.failed`; error cleared, `readAgain()`, `waitForQuery` → `.content`, `getSourceWorkspaceCalls == 2`; with the error kept, `readAgain()` → `.failed` and `failureRevision` up by 1 | AC-1.2, AC-1.3 |
| T-5 | Swift | `SourcePageModelTests.swift` `aFailedReloadKeepsTheRows` *(new)* | Warmed Family album; error set; `readAgain()`, wait → `.content(ws, refreshing: false, refreshFailure: message)`, `model.workspace?.source.title == "Family album"`; with the refresh failure showing, `addSourceNoteError` set and `notes.add()` → `model.pageError != nil` and the presentation still carries the refresh failure; error cleared, `readAgain()` → `refreshFailure == nil` | AC-2.1, AC-2.2, AC-2.4, D-6 |
| T-6 | Swift | `SourcePageModelTests.swift` `noPageDropBeforeTheRead` *(new)* | First read failed → `acceptsArtifactPageDrop == false`; after a good read → true | AC-1.5, D-9 |
| T-7 | Swift | `CatalogSessionStoreTests.swift` `getSourceWorkspaceAnswersAMissingSourceNotFound` *(new)* | `"missing"` → throws a `CoreInvokeError` with `engineCode == .sourceNotFound`; `heldCatalogProjectDir == projectDir` | AC-3.1, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests`, the Conclusion page tests (rename), and any session or registry test that queries an unseeded Source (STEP-4).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No file under macos/App/Features/CitationComposer changed (git diff --stat main)
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `ConclusionDetailPresentation`, `goneNotice(read:`, `model.loadError` and `model.isLoading` (Source page) rg'd across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; `add-workspace-place` per STEP-5
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

The app gives no way to make a read fail on demand, so the failure states are checked in Xcode's previews; the leave is checked in the app.

1. In Xcode, open `SourcePagePreviews.swift`. "Read failed": the header is empty, the callout reads "This Source could not be read" with the error and Try again (`rf-1a`). "Read failed, Wide": the callout is centered, no wider than the page band (`rf-1b`).
2. "Reload failed": Family album's rows show, the stale callout sits under the identity row (`rf-3a`); "Reload failed, Wide" (`rf-3b`). In a live preview, press Try again: the button spins and the callout stays (the store still fails).
3. In the app, with VoiceOver on, open a Source, delete it from the Sources list's menu, then press Back: the page leaves for the list with "This Source no longer exists."
4. In the app, open any Source with two Artifacts: the page draws as before at both widths, and a file dropped on it opens Add Artifact.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test elsewhere relied on the blank Source | STEP-4 seeds it; the Stop below bounds it |
| The stale callout in the pinned header crowds a short window | The board draws it at 900pt height (`rf-3a`) |
| A preview cannot show RF-5 (a write failing beside the stale callout) | T-5's model state and the board's `rf-4`; RF-5 adds no code, the two callouts sit in separate places |

**Stop and report if:**

- `SourcePageView.swift`, `SourcePageModel.swift` or `ConclusionDetailPage.swift` no longer matches § 4.
- The agreed board places RF-1's or RF-3's callout somewhere other than § 6 macOS says, or changes its copy: report the frame and the difference.
- More than five tests outside `SourcePageModelTests` and `CatalogSessionStoreTests` fail because the fake now answers not found.
- `session.reread` clears the shown rows on a page with a value (T-5 fails on the title).

## 12. Open questions

None.

## 13. PR

**Title:** S18-08 — A failed Source page read shows its error and Try again
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-08-source-page-read-failure.md`.
