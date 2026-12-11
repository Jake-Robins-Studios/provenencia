# S19-32 — Picture drawing leaves the composer

**Status:** Landed in #1257 (2026-12-11)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refactor; the composer's picture field, drawing band and viewer draw what they draw today)
**Board:** —
**Depends on:** —
**Blocks:** S19-12
**Branch:** `s19-32-picture-drawing-model`
**Version bump:** patch — a behavior-preserving rework of a shipped feature, as S19-05 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature "One Observation entry model"](../evidence-entry-on-cards.md#one-observation-entry-model), [feature §3 "Pictures open a tight sheet"](../evidence-entry-on-cards.md#the-rows-key-flow); working rules: "One Observation entry model, not a copy", "Refactor before building"; [`docs/catalog-caches.md`](../../../catalog-caches.md) (Depiction preview row)
**Planned:** 2026-12-11 against `main` @ `f62518d`
**Landed:** differences from the plan. `CitationComposerModel.depictionDrawingInput` is internal, not private, because `init` in `CitationComposerModel.swift` attaches it; `+Depiction` also names `savedDepictionDraft` (private). The version is 0.82.2, the next patch over `main` (0.82.1). The plan-history lines of `deployment-plan.md` that name the old members are left as history; the S19-16 row names `DepictionDrawing.previewMemo`.
**Review:** [`S19-32-picture-drawing-model.review.md`](S19-32-picture-drawing-model.review.md) — 2 rounds: Fits with changes / Ready with changes; every finding Fixed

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

The rules for drawing a picture (a likeness, event picture or place picture) leave the Citation composer: the PDF page rule goes on a value any host can build without a viewer, and the caption, the cut of the drawn region, its preview, its cache and the image sent with a save go to a model that owns them. The composer hosts that model and looks and works exactly as before. S19-12's picture sheet then hosts the same model from a card row, with no `CitationComposerModel` in the sheet.

**Why now.** Working rule "One Observation entry model, not a copy" says the depiction draft leaves `CitationComposerModel+Depiction` for a model the picture sheet hosts; the map split that move out of S19-12 (user, 2026-12-11) so it lands and is checked as a refactor first.

**What stays.** Every composer view, string, accessibility identifier and behavior, and the composer's dialog orchestration of drawing (D-5).

## 2. User stories

**US-1.** As a contributor, when I build the picture sheet and its row refusal (S19-12), I build one `DepictionDrawingInput` and host one `DepictionDrawing`, so that the page rule, caption, cut and save input are the composer's, not a copy.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | An input for a PDF Citation saved on page 3, `pageCheck(viewerPage: 3)` | `.ok` |
| AC-1.2 | Same, `pageCheck(viewerPage: 5)` | `.wrongPage(3)` |
| AC-1.3 | An input for a PDF Citation saved with no page, no draft | `needsPage` true; on the model, `drawBlocked` true and `captionState` `.needsPage` |
| AC-1.4 | An input for an unsaved PDF Citation with no page, a draft, the viewer on page 1, `commit(region)` | `DepictionCommit(stampCitationPage: 1, draft:)` whose region carries page 1 |
| AC-1.5 | An input whose `draft.locator` equals `savedDraft.locator`, `imageRelPath` "objects/a.png" | `isRedrawn` false; the model's `previewState` `.saved(relPath: "objects/a.png")`, `imageBlocksSave` false |
| AC-1.6 | `DepictionDrawing.regionTools` | `[.rectangle]` |
| AC-1.7 | An input with no draft | the model's `imageBlocksSave` false, `previewState` `.none`, `canStartDrawing` false; `commit` returns `DepictionCommit(stampCitationPage: nil, draft: nil)` |

**US-2.** As a researcher, when I draw, redraw and save a likeness in the composer, everything behaves as before this PR.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Every test in `CitationComposerDepictionTests` | passes, its assertions unchanged (call sites renamed per D-6 only) |
| AC-2.2 | The manual check in §10 | matches `main` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `DepictionDrawingInput` *(new)* holds the viewer-free rules; `DepictionDrawing` *(new)* owns the viewer rules, the cut cache and the save input, reading its input through a host closure | STEP-1, STEP-2, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7 |
| The six depiction value types and `DepictionPageCheck` move beside them | STEP-1 |
| `DepictionValueDraft.swift` moves to `Features/Catalog/ObservationEntry/` | STEP-1, STEP-2 check |
| The composer hosts the model; its views and tests read `model.depiction.…` | STEP-3, STEP-4, STEP-5, AC-2.1 |
| Dead `CitationComposerModel.goToPreviousPage` / `goToNextPage` deleted | STEP-3 |
| `add-depiction-value` names the host contract; `docs/catalog-caches.md` follows the move | STEP-7 |

| Out | Home |
| --- | --- |
| The picture sheet, a card host of `DepictionDrawing` | S19-12 |
| The shared viewer panel, optional Set page and page controls, the `ArtifactViewerSource` helper, holding the viewer on one page | S19-12 |
| Moving `CitationLocatorDraft` out of the composer folder | not planned (it is the Citation's locator draft; S19-05's named exception) |
| Removing the composer's drawing | S19-16 |
| Moving `viewerRegion`, `viewerRegionTools`, `viewerArmedRegionTool`, `isDrawingRegion`, `depictionWrongPage` | not planned (dialog state and the Citation's own tools; composer-only; S19-16 removes them) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Depiction rules | `macos/App/Features/CitationComposer/CitationComposerModel+Depiction.swift` `extension CitationComposerModel` (473 lines) | Every rule reads composer state: `currentDepictionValues` (`authoring` / `editSession` through `dialogBase()`), `fields.baseline.locator`, `context.citationID`, `selectedArtifact`, `isTranscribing`, `presented` |
| Depiction value types | same file: `DepictionCut`, `DepictionCutKey`, `DepictionPreviewState`, `DepictionCutAvailability`, `DepictionCaptionState`, `DepictionRenderFailed` | Live in the composer folder |
| Cut cache and armed tool | `CitationComposerModel.swift` `depictionPreviewMemo` (line 234), `armedRegionTool` (233) | The memo belongs to the composer |
| Draft | `macos/App/Features/CitationComposer/DepictionValueDraft.swift` `DepictionValueDraft` | Used by `ObservationEntry` types (`ObservationValueInput.Fields`, `ObservationRowValues`) from the composer folder |
| Composer readers | `CitationComposerAuthoringBox.swift` `CitationDepictionValueArea` and the Tab rule (line 465, `depictionDrawBlocked`, read before the Property is committed to the draft); `CitationComposerViewerPane.swift` (`depictionPage`); `CitationComposerModel+Authoring.swift` (`depictionImageBlocksSave` lines 34 and 48, `isDepictionRedrawn` 389, `withDepictionInput` 390 and 486) | Read the moved members off the composer. `depictionCapabilities` (Authoring line 182, `propertyOptions`) and `depictionWrongPage` stay |
| Page keys | `CitationComposerModel.swift` `goToPreviousPage`, `goToNextPage` | No caller (`rg "goToPreviousPage\|goToNextPage"` finds only `ArtifactViewerModel`'s and these) |
| Docs | `.agents/skills/add-depiction-value/SKILL.md` line 14 (`CitationComposerModel.viewerRegionTools`); `docs/catalog-caches.md` line 71 (`CitationComposerModel.depictionPreviewMemo`) | Name the composer |
| Tests | `macos/ProvenenciaTests/CitationComposerDepictionTests.swift` (48 tests, about 67 reads of moved names), `ObservationDepictionMappingTests.swift` | Drive every rule through `CitationComposerModel` |

**Precedent.** S19-05 ([#1210](https://github.com/Jake-Robins-Studios/provenencia/pull/1210)) moved the composer's authoring rules to `ObservationEntryModel` with no visible change; copy its shape (rules out, composer hosts, tests kept green). `CitationTranscriptionModel` is the composer's existing collaborator built over `artifactViewer`; copy how the composer creates it in `init`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Viewer-free rules are members of the value `DepictionDrawingInput`; rules that read the viewer or the memo are members of `DepictionDrawing` and call the value's | S19-12's row refuses a no-page Citation before any viewer exists; S19-05 D-2 puts pure rules on values | All rules on the class — the row would build a viewer or copy the rule |
| D-2 | `DepictionDrawing` is a `@MainActor @Observable final class` holding the viewer and the cut cache; it reads one `DepictionDrawingInput` through a closure set by `attach(read:)`, called last in the host's `init` | Parameterless properties keep the views' reads as they are; no back-reference type | A host protocol — one more type for two hosts |
| D-3 | The input is never nil; `draft` is nil when no picture dialog is open | The Tab rule and the "Save page" callout read `drawBlocked`, `needsPage` and `canCut` before a draft exists (`depictionDrawBlocked`'s doc comment) | A nil input — loses those reads |
| D-4 | The model writes nothing to the host. `commit(_:)` returns `DepictionCommit { stampCitationPage: Int?; draft: DepictionValueDraft? }`; the host stamps first, then writes the draft when present | Keeps today's order, where the stamp stays even when `setRegion` then fails | An enum whose refusal drops the stamp |
| D-5 | Every member of `CitationComposerModel+Depiction` not in §6's rename list stays on the composer, among them `currentDepictionDraft` and the private input builders `isExistingCitation` and `depictionCitationLocator`; so do ``armedRegionTool` and `depictionCapabilities` | Dialog state, the Citation's own tools and Citation writes are composer jobs | Moving the armed tool — shared with the Citation's region tools |
| D-6 | The composer exposes `let depiction: DepictionDrawing`; readers call `model.depiction.<member>` or `model.depiction.input.<member>` with the names in Codebase fit. No forwarding properties | One name per rule; forwarders are dead weight at S19-16 | Forwarders |
| D-7 | `viewerRegionTools` reads `DepictionDrawing.regionTools` (`[.rectangle]`) while a picture dialog is open | The rectangle rule is a picture rule the sheet needs | The literal in the composer |
| D-8 | Both files live in `Features/Catalog/ObservationEntry/` | The entry model's home (working rule "One Observation entry model") | `Features/ArtifactViewer/` — the viewer knows nothing of Observations |
| D-9 | The input carries the Citation's page and region as `citationPage` and `citationRegion`, not a `CitationLocatorDraft`; `isBlocked` comes from the host (`isTranscribing`) | A card host has a Citation, not a composer locator draft | The whole locator draft |
| D-10 | `savedDraft` non-nil means "an edit of a saved picture": the composer sets it to `editSession`'s `propertyBaseline.valueFields.depictionDraft` only when `dialogBase() == .edit` and `currentDepictionValues` is non-nil. The redrawn rule is one pure function, `DepictionValueDraft.isRedrawn(from saved: DepictionValueDraft?) -> Bool` (false for nil, else the locators differ); `DepictionDrawingInput.isRedrawn` is `draft.map { $0.isRedrawn(from: savedDraft) } ?? false`, and the edit save calls it on its own values. Every moved `dialogBase() == .edit` guard (`unchangedImagePath`, `captionState`'s `.redrawn`) becomes `input.savedDraft != nil` | One value a card edit also has; a non-picture edit has no draft, so it is never redrawn | An `isEdit` flag |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/Catalog/ObservationEntry/DepictionDrawing.swift` *(new)* `DepictionDrawing` | type | `CitationComposerModel+Depiction` | It is that code, off the composer |
| `DepictionDrawingInput` *(new)* | struct | the composer's private reads (`depictionCitationLocator`, `isExistingCitation`) | One value per host; holds the pure rules (D-1) |
| `DepictionCommit` *(new)* | struct | `commitViewerRegion`'s Bool and side effects | The host applies it (D-4) |
| `DepictionValueDraft.isRedrawn(from:)` *(new)* | func | `CitationComposerModel.isDepictionRedrawn` | The one redrawn rule, for the input and the save (D-10) |
| `DepictionPageCheck` | enum | private `CitationComposerModel.DepictionPageCheck` | Moves; internal so the composer and tests read it |
| `DepictionDrawingTests.swift` *(new)* | tests | `CitationComposerDepictionTests` | Tests the value and model with no composer |

```swift
struct DepictionDrawingInput: Equatable {   // (new)
    var draft: DepictionValueDraft?            // D-3
    var savedDraft: DepictionValueDraft?       // D-10
    var citationPage: Int?                     // D-9: today's depictionCitationLocator.page
    var citationRegion: ArtifactRegionDraft?   // D-9: today's depictionCitationLocator.region
    var citationIsSaved: Bool                  // today's isExistingCitation
    var artifactID: String?                    // today's selectedArtifact?.id
    var capabilities: ArtifactLocatorCapabilities  // today's depictionCapabilities
    var isBlocked: Bool                        // D-9
    func pageCheck(viewerPage: Int) -> DepictionPageCheck
    var needsPage: Bool { get }
    var citationBoundingRegion: ArtifactRegionDraft? { get }
    var isRedrawn: Bool { get }
    var wholeFileTitle: LocalizedStringResource { get }
}

@MainActor @Observable final class DepictionDrawing {   // (new)
    static let regionTools: [ArtifactRegionTool] = [.rectangle]
    let viewer: ArtifactViewerModel
    var previewMemo = Memo<DepictionCutKey, DepictionCut?>()
    init(viewer: ArtifactViewerModel)
    func attach(read: @escaping @MainActor () -> DepictionDrawingInput)
    var input: DepictionDrawingInput { get }
    func commit(_ region: ArtifactRegionDraft) -> DepictionCommit
    func image(for draft: DepictionValueDraft) async -> CGImage?
    func renderPreview() async
    func withSaveInput<T>(for draft: DepictionValueDraft,
                          perform: (CatalogDepictionValueInput) async throws -> T) async throws -> T
}
```

Before `attach`, `input` is an input with no draft, no Citation page or region, `citationIsSaved` false, empty capabilities and `isBlocked` true.

Members that move, old composer name → new name. On `DepictionDrawingInput`: `depictionPage` → `citationPage` (a stored field); `depictionCitationRegion` → `citationBoundingRegion`; `depictionWholeFileTitle` → `wholeFileTitle`; `depictionPageCheck` → `pageCheck(viewerPage:)`; `depictionNeedsPage` → `needsPage`; `isDepictionRedrawn` → `isRedrawn`. On `DepictionDrawing`: `depictionCaptionState` → `captionState`; `depictionCanCut` → `canCut`; `depictionCutAvailability` → `cutAvailability`; `depictionNeedsCut` → `needsCut` (private); `depictionImageBlocksSave` → `imageBlocksSave`; `unchangedDepictionImagePath` → `unchangedImagePath` (private); `depictionCutKey(for:)` → `cutKey(for:)` (private); `depictionPreviewKey` → `previewKey`; `depictionPendingCutKey` → `pendingCutKey`; `depictionPreviewState` → `previewState`; `depictionImage(for:)` → `image(for:)`; `renderDepictionPreview()` → `renderPreview()`; `depictionDrawBlocked` → `drawBlocked`; `canStartDepictionDrawing` → `canStartDrawing`; `withDepictionInput(for:perform:)` → `withSaveInput(for:perform:)` (takes the draft, not `ObservationRowValues`); `depictionPreviewMemo` → `previewMemo`. Bodies move as they are: `currentDepictionDraft` becomes `input.draft`, the page check reads `viewer.page`, `canCut` reads `input.citationPage ?? viewer.page`, `drawBlocked` is `input.isBlocked || input.needsPage || !canCut`, `canStartDrawing` is `input.draft != nil && !drawBlocked`, and `captionState`'s `.redrawn` and `unchangedImagePath` replace `dialogBase() == .edit` with `input.savedDraft != nil` (D-10). The stored read closure is `@ObservationIgnored`, as `CitationMetadataSheetModel`'s closures are, so tracking comes from the host state the closure reads; `previewMemo` stays observed. `cutKey(for:)` takes `artifactID` from `input`, as today from `selectedArtifact`.

The composer's `depictionWrongPage` stays: `isDrawingDepiction && depiction.input.pageCheck(viewerPage: artifactViewer.page)` is `.wrongPage`. `canSaveDepictionCitationPage` reads `depiction.input.needsPage` and `depiction.canCut`.

`commit(_:)` is today's `commitViewerRegion` depiction branch without its writes: no draft or `isBlocked` → empty commit; `.needsPage` / `.wrongPage` → empty commit; `.stampViewerPage` → `stampCitationPage = viewer.page`; `draft.locator.setRegion(_:capabilities:viewerPage:)` false → the commit keeps the stamp and no draft; else clear a failed memo entry as today and return the draft. The composer's `commitViewerRegion` applies it: `setPage(stamp)` when present; with a draft, `writeDepictionDraft`, `armedRegionTool = nil`, `restore(over)` while drawing, and returns true; else false. With no picture dialog open it calls `setRegion` as today.

**Builds on.** S19-05's entry-model move and its D-2 (pure rules on values); `Memo`; `ArtifactRegionCrop`; the composer's collaborator pattern (`CitationTranscriptionModel`).
**Deletes.** From `CitationComposerModel+Depiction.swift`: the six value types, `DepictionPageCheck` and every member in the rename list (the file keeps D-5's members); `CitationComposerModel.depictionPreviewMemo`; `CitationComposerModel.goToPreviousPage`, `goToNextPage` (no caller).
**Next adds.** S19-12: the card row builds a `DepictionDrawingInput` from the selected Citation and refuses on `needsPage` with no viewer; the sheet creates a `DepictionDrawing` over its own `ArtifactViewerModel` with `citationIsSaved` true, so `.stampViewerPage` never arises.

### Reach

None — no new path into existing code; the composer reaches the same rules through a new owner.

### Scale

None — no write, list or loop changes; the cache stays one entry.

### Edges

- **Assumptions.** A cut is stored only while its key is the current `previewKey`, now computed through the closure; `staleCutIsNotStored` holds it.
- **Neighbors.** `.stampViewerPage` (unsaved Citation) vs `.needsPage` (saved Citation, no page): AC-1.3, AC-1.4. A draft vs none with a no-page Citation: `drawBlocked` true either way (AC-1.3).
- **Removed inputs.** No draft: AC-1.7. The save path passes its draft explicitly, so a dialog closing during a save does not change what is cut (as today, `withDepictionInput(for: values)`).
- **Real data / Untrusted size.** None — no table-driven rule; no new read of untrusted data.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — no RPC changes.

### macOS

None — no view changes how it draws; views read `model.depiction.…` (D-6).

### Strings

None — `DepictionCaptionState.text` and `wholeFileTitle` keep their `L10n.CitationComposer` keys.

## 7. Steps

**STEP-1 — Move the draft and the value types**
Files: `macos/App/Features/CitationComposer/DepictionValueDraft.swift` → `macos/App/Features/Catalog/ObservationEntry/DepictionValueDraft.swift`; `macos/App/Features/Catalog/ObservationEntry/DepictionDrawing.swift` *(new)*, holding the six value types and `DepictionPageCheck` moved from `CitationComposerModel+Depiction.swift`. Synchronized folders: no `project.pbxproj` edit.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerDepictionTests` passes (nothing is rewired yet).

**STEP-2 — The model**
Files: `DepictionDrawing.swift`. Do: add `DepictionDrawingInput`, `DepictionCommit`, `DepictionDrawing` per Design; move each member in the rename list with its doc comment.
Check: builds; `rg "CitationComposer" macos/App/Features/Catalog/ObservationEntry/DepictionDrawing.swift macos/App/Features/Catalog/ObservationEntry/DepictionValueDraft.swift` prints only `L10n.CitationComposer` keys.

**STEP-3 — The composer hosts it**
Files: `CitationComposerModel.swift`, `CitationComposerModel+Depiction.swift`, `CitationComposerModel+Authoring.swift`. Do: `let depiction: DepictionDrawing` created in `init` beside `transcriptions`; `depiction.attach { [weak self] in self?.depictionDrawingInput ?? … }` as the last line of `init`, the fallback being Design's unattached input; a private `depictionDrawingInput: DepictionDrawingInput` built from `currentDepictionDraft`, D-10's `savedDraft`, `depictionCitationLocator.page` and `.region`, `isExistingCitation`, `selectedArtifact?.id`, `depictionCapabilities`, `isTranscribing`; `depictionWrongPage` and `canSaveDepictionCitationPage` per Design; `commitViewerRegion` applies `DepictionCommit`; `viewerRegionTools` reads `DepictionDrawing.regionTools`; the save paths call `depiction.withSaveInput(for: values.valueFields.depictionDraft)`, and the edit save's line-389 test is `values.valueFields.depictionDraft.isRedrawn(from: session.propertyBaseline.valueFields.depictionDraft)` (a non-picture edit's two empty drafts are equal, so false, as today); delete the moved members, `depictionPreviewMemo`, `goToPreviousPage`, `goToNextPage`.
Check: the app target builds (the test target builds after STEP-5).

**STEP-4 — Views read the model**
Files: `CitationComposerAuthoringBox.swift`, `CitationComposerViewerPane.swift`. Do: rename reads per D-6.
Check: builds with no warning.

**STEP-5 — Tests follow**
Files: `CitationComposerDepictionTests.swift`, and any other test `rg` finds reading a moved name. Do: rename call sites only.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerDepictionTests -only-testing:ProvenenciaTests/ObservationDepictionMappingTests` passes.

**STEP-6 — Model tests**
Files: `macos/ProvenenciaTests/DepictionDrawingTests.swift` *(new)*. Skill: `add-swift-test`. Do: §8's T-1 to T-4. Value tests build `DepictionDrawingInput` directly; model tests use `DepictionDrawing(viewer: ArtifactViewerModel(store: FakeStore()))` (an unloaded viewer: page 1, cannot cut) and `attach` a closure returning a fixed input. Drafts are `DepictionValueDraft(locator:valueDepictionID:imageRelPath:)` with a region set through `CitationLocatorDraft.setRegion`, as `CitationComposerDepictionTests.rect` builds regions.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/DepictionDrawingTests` passes; `scripts/lint.sh` prints `lint: PASS`.

**STEP-7 — Docs**
Files: `.agents/skills/add-depiction-value/SKILL.md` (line 14: the client draws through `DepictionDrawing` in `Features/Catalog/ObservationEntry/`, rectangle alone (`DepictionDrawing.regionTools`); a host builds a `DepictionDrawingInput`, attaches its read, applies `DepictionCommit` to its own draft and saves through `withSaveInput`), `docs/catalog-caches.md` (line 71: `DepictionDrawing.previewMemo`, owner "its host (the composer)"), `docs/deployment-plan/spike-19/completed.md`, `docs/deployment-plan/spike-19/deployment-plan.md` (S19-32 map row), this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Move picture drawing out of the Citation composer.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `DepictionDrawingTests.swift` `noDraft` *(new)* | input with no draft → `imageBlocksSave` false, `previewState` `.none`, `canStartDrawing` false, `commit` empty | AC-1.7 |
| T-2 | Swift | `DepictionDrawingTests.swift` `pageRule` *(new)* | value (PDF is `ArtifactViewerKind.pdf.locatorCapabilities`, image `ArtifactViewerKind.image.locatorCapabilities`): PDF, saved page 3 → `pageCheck(viewerPage: 3)` `.ok`, `(viewerPage: 5)` `.wrongPage(3)`; saved, no page → `needsPage` true and `pageCheck` `.needsPage`; unsaved, no page → `.stampViewerPage`; image capabilities → `.ok` | AC-1.1, AC-1.2, AC-1.3 |
| T-3 | Swift | `DepictionDrawingTests.swift` `blockedAndStamped` *(new)* | model: saved PDF Citation, no page, no draft → `drawBlocked` true, `captionState` `.needsPage`; unsaved PDF Citation, no page, a draft, `commit(region)` → stamp 1, draft region on page 1 | AC-1.3, AC-1.4, D-4 |
| T-4 | Swift | `DepictionDrawingTests.swift` `unchangedEditShowsTheSavedImage` *(new)* | a draft with a valid region, `savedDraft` equal to it, `imageRelPath` "objects/a.png" → `isRedrawn` false, `previewState` `.saved(relPath: "objects/a.png")`, `imageBlocksSave` false; the same draft with `savedDraft` nil (authoring) → `isRedrawn` false, `previewState` `.unavailable` (it needs a cut; the unloaded viewer cannot cut); `savedDraft` set and `draft` nil → `isRedrawn` false; `DepictionValueDraft.empty().isRedrawn(from: .empty())` false, `isRedrawn(from: nil)` false; `DepictionDrawing.regionTools` `[.rectangle]` | AC-1.5, AC-1.6, D-10 |
| T-5 | Swift | `CitationComposerDepictionTests.swift` (all 48) | unchanged assertions | AC-2.1 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerDepictionTests` (`previewIsCutAfterTheRegionCommits`, `staleCutIsNotStored`, `failedCutRetriesOnAnEqualRegion`, `newPDFCitationTakesTheDrawnPage`, `calloutSavesTheCitationsPage`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each old name in §6's rename list, `CitationComposerModel.depictionPreviewMemo` and `CitationComposerModel.viewerRegionTools`, `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/catalog-caches.md Depiction preview row
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Each step matches `main` (AC-2.2).

1. Open a Source with a PDF Artifact and a Citation saved on page 2. In the composer, add a Likeness for a Person: Draw, draw a rectangle on page 2; the preview shows the cut; Save. The Person's gallery shows it.
2. Edit that likeness: the saved image shows; Redraw, draw again; the caption says redrawn; Save.
3. Start Draw, turn the viewer to page 3: the wrong-page warning shows and the rectangle does not commit; Cancel returns to the dialog.
4. A PDF Citation saved with no page: the picture field shows the needs-page callout; "Save page 2 to Citation" saves it and Draw enables.
5. An image Artifact: Use whole photo sets the region and Save writes it.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Observation no longer tracks a read through the closure, so the preview `.task(id:)` stops restarting | `pendingCutKey` reads `input` inside the model's computed property; T-5's `previewIsCutAfterTheRegionCommits` fails if tracking breaks |
| The stamp order changes a new PDF Citation's page | D-4 stamps before the draft write; T-3 and `newPDFCitationTakesTheDrawnPage` |

**Stop and report if:**

- A `CitationComposerDepictionTests` assertion has to change to pass, beyond a D-6 rename.
- A moved member needs composer state that `DepictionDrawingInput` does not carry.
- `DepictionDrawing.swift` needs a composer-folder type other than `L10n.CitationComposer` keys and `CitationLocatorDraft` through `DepictionValueDraft.locator`.
- `goToPreviousPage` or `goToNextPage` on `CitationComposerModel` has a caller at your base.

## 12. Open questions

None.

## 13. PR

**Title:** S19-32 — Picture drawing leaves the composer
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-32-picture-drawing-model.md`.
