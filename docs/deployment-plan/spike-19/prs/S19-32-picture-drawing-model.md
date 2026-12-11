# S19-32 — Picture drawing leaves the composer

**Status:** Draft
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

The rules for drawing a picture (a likeness, event picture or place picture) leave the Citation composer for a model that any host can own: the PDF page rule, the caption, the cut of the drawn region, its preview and its cache, and the image sent with a save. The composer hosts that model and looks and works exactly as before. S19-12's picture sheet then hosts the same model from a card row, with no `CitationComposerModel` in the sheet.

**Why now.** Working rule "One Observation entry model, not a copy" says the depiction draft leaves `CitationComposerModel+Depiction` for a model the picture sheet hosts; the map split that move out of S19-12 (user, 2026-12-11) so it lands and is checked as a refactor first.

**What stays.** Every composer view, string, accessibility identifier and behavior. The composer's dialog orchestration of drawing (`ComposerPresented.drawingDepiction`, Draw, Cancel, the dialog stepping aside), its Citation region tools, its "Save page to Citation" callout, and where a drawn region is written (the authoring draft or the edit session). The shared viewer panel and the viewer changes the sheet needs are S19-12's.

## 2. User stories

**US-1.** As a contributor, when I build the picture sheet (S19-12), I host one `DepictionDrawing` and give it my draft and Citation, so that the page rule, caption, cut and save input are the composer's, not a copy.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `DepictionDrawing` given a PDF Citation saved on page 3, the viewer on page 3, a draft with no region | `pageCheck` is `.ok`; `captionState` is `.empty` once the viewer can cut |
| AC-1.2 | Same, the viewer on page 5, `isDrawing` true | `isWrongPage` is true; `commit(region)` returns `.refused` |
| AC-1.3 | A PDF Citation saved with no page | `needsPage` is true; `captionState` is `.needsPage`; `canStartDrawing` is false |
| AC-1.4 | A new (unsaved) PDF Citation with no page, the viewer on page 2, `commit(region)` | returns `.drawn(draft, stampCitationPage: 2)`; the draft's region carries page 2 |
| AC-1.5 | An edit whose draft locator equals its saved locator | `isRedrawn` false; `previewState` is `.saved(relPath:)`; `imageBlocksSave` false |
| AC-1.6 | `DepictionDrawing.regionTools` | `[.rectangle]` |

**US-2.** As a researcher, when I draw, redraw and save a likeness in the composer, everything behaves as before this PR.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Every test in `CitationComposerDepictionTests` | passes, its assertions unchanged (call sites renamed per D-4 only) |
| AC-2.2 | The manual check in §10 | matches `main` |

## 3. Scope

| In | Covered by |
| --- | --- |
| `DepictionDrawing` *(new)* owns the depiction rules, the cut cache and the save input; reads its input through a host closure | STEP-1, STEP-2, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6 |
| The six depiction value types move beside it | STEP-1 |
| `DepictionValueDraft.swift` moves to `Features/Catalog/ObservationEntry/` | STEP-1, STEP-2 check |
| The composer hosts the model; its views and tests read `model.depiction.…` | STEP-3, STEP-4, STEP-5, AC-2.1 |
| Dead `CitationComposerModel.goToPreviousPage` / `goToNextPage` deleted | STEP-3 |
| `add-depiction-value`, `docs/catalog-caches.md` follow the move | STEP-7 |

| Out | Home |
| --- | --- |
| The picture sheet, a card host of `DepictionDrawing` | S19-12 |
| The shared viewer panel, optional Set page and page controls, the `ArtifactViewerSource` helper, holding the viewer on one page | S19-12 |
| Moving `CitationLocatorDraft` out of the composer folder | not planned (it is the Citation's locator draft; S19-05's named exception) |
| Removing the composer's drawing | S19-16 |
| Moving `viewerRegion`, `viewerRegionTools`, `viewerArmedRegionTool`, `isDrawingRegion` | not planned (they mix the Citation's region tools with the picture's; composer-only) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Depiction rules | `macos/App/Features/CitationComposer/CitationComposerModel+Depiction.swift` `extension CitationComposerModel` (473 lines) | Every rule reads composer state: `currentDepictionValues` (`authoring` / `editSession` through `dialogBase()`), `fields.baseline.locator`, `context.citationID`, `selectedArtifact`, `isTranscribing`, `presented` |
| Depiction value types | same file: `DepictionCut`, `DepictionCutKey`, `DepictionPreviewState`, `DepictionCutAvailability`, `DepictionCaptionState`, `DepictionRenderFailed` | Live in the composer folder |
| Cut cache and armed tool | `CitationComposerModel.swift` `depictionPreviewMemo` (line 234), `armedRegionTool` (233) | The memo belongs to the composer |
| Draft | `macos/App/Features/CitationComposer/DepictionValueDraft.swift` `DepictionValueDraft` | Used by `ObservationEntry` types (`ObservationValueInput.Fields`, `ObservationRowValues`) from the composer folder |
| Composer readers | `CitationComposerAuthoringBox.swift` `CitationDepictionValueArea`, tab rule (`depictionDrawBlocked`), `propertyOptions` (`depictionCapabilities`); `CitationComposerViewerPane.swift` (`depictionWrongPage`, `depictionPage`); `CitationComposerModel+Authoring.swift` (`depictionImageBlocksSave`, `isDepictionRedrawn`, `withDepictionInput`, `depictionCapabilities`) | Read the moved members off the composer |
| Page keys | `CitationComposerModel.swift` `goToPreviousPage`, `goToNextPage` | No caller (`rg "goToPreviousPage\|goToNextPage"` finds only `ArtifactViewerModel`'s and these) |
| Docs | `.agents/skills/add-depiction-value/SKILL.md` line 14 (`CitationComposerModel.viewerRegionTools`); `docs/catalog-caches.md` line 71 (`CitationComposerModel.depictionPreviewMemo`) | Name the composer |
| Tests | `macos/ProvenenciaTests/CitationComposerDepictionTests.swift` (46 tests), `ObservationDepictionMappingTests.swift` | Drive every rule through `CitationComposerModel` |

**Precedent.** S19-05 ([#1210](https://github.com/Jake-Robins-Studios/provenencia/pull/1210)) moved the composer's authoring rules to `ObservationEntryModel` with no visible change; copy its shape (rules out, composer hosts, tests kept green). `CitationTranscriptionModel` is the composer's existing collaborator built over `artifactViewer`; copy how the composer creates it in `init`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `DepictionDrawing` is a `@MainActor @Observable final class` holding the viewer and the cut cache; it reads everything else from one `DepictionDrawingInput` value through a host closure set by `attach(read:)` | Parameterless properties keep the views' reads as they are; no back-reference type, so a card host needs no composer | A host protocol — one more type for two hosts; passing input to every call — every view read changes shape |
| D-2 | The model writes nothing to the host. `commit(_:)` returns `DepictionCommit`; the host writes the draft and stamps the Citation's page | Where a draft lives (authoring, edit session, card row) is the host's | Write closure — two ways to change the draft |
| D-3 | The composer keeps: `isDrawingDepiction`, `currentDepictionValues`, `viewerRegion`, `viewerRegionTools`, `viewerArmedRegionTool`, `isDrawingRegion`, `depictionCapabilities`, `prepareDepictionRegion`, `useDepictionRegion`, `startDepictionDrawing`, `cancelDepictionDrawing`, `commitViewerRegion` (routing to the model), `writeDepictionDraft`, `canSaveDepictionCitationPage`, `saveDepictionCitationPage`, `armedRegionTool` | Dialog state, the Citation's own tools and Citation writes are composer jobs | Moving the armed tool — it is shared with the Citation's region tools |
| D-4 | The composer exposes `let depiction: DepictionDrawing`; readers call `model.depiction.<member>` with the member names in Codebase fit. No forwarding properties on the composer | One name per rule; forwarders are dead weight at S19-16 | Forwarders — a second copy of every name |
| D-5 | `viewerRegionTools` reads `DepictionDrawing.regionTools` (`[.rectangle]`) while a picture dialog is open | The rectangle rule is a picture rule the sheet needs | Keeping the literal in the composer |
| D-6 | `DepictionDrawing.swift` and `DepictionValueDraft.swift` live in `Features/Catalog/ObservationEntry/` | The entry model's home (working rule "One Observation entry model") | `Features/ArtifactViewer/` — the viewer knows nothing of Observations |
| D-7 | `input.isDrawing` and `input.isBlocked` come from the host: the composer passes `isDrawingDepiction` and `isTranscribing` | The model holds no dialog state | A drawing flag on the model — a second truth beside `presented` |
| D-8 | The input carries `savedDraft: DepictionValueDraft?` (the edit's baseline); `isRedrawn` is `savedDraft != nil && draft.locator != savedDraft.locator` | Replaces `isDepictionRedrawn`'s `editSession` read and `dialogBase() == .edit` with one value a card edit also has | Passing an `isEdit` flag — still needs the baseline |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/Catalog/ObservationEntry/DepictionDrawing.swift` *(new)* `DepictionDrawing` | type | `CitationComposerModel+Depiction` | It is that code, off the composer |
| `DepictionDrawingInput` *(new)* | struct | the composer's private reads | One value per host read |
| `DepictionCommit` *(new)*: `.drawn(DepictionValueDraft, stampCitationPage: Int?)`, `.refused` | enum | `commitViewerRegion`'s Bool and side effects | The host applies the result (D-2) |
| `DepictionPageCheck` | enum | private `CitationComposerModel.DepictionPageCheck` | Moves and becomes internal for tests |
| `DepictionDrawingTests.swift` *(new)* | tests | `CitationComposerDepictionTests` | Tests the model with no composer |

```swift
struct DepictionDrawingInput: Equatable {   // (new)
    var draft: DepictionValueDraft
    var savedDraft: DepictionValueDraft?      // D-8
    var citationLocator: CitationLocatorDraft // saved on an existing Citation, else unsaved (today's depictionCitationLocator)
    var citationIsSaved: Bool                 // today's isExistingCitation
    var artifactID: String?
    var capabilities: ArtifactLocatorCapabilities
    var isDrawing: Bool                       // D-7
    var isBlocked: Bool                       // D-7
}

@MainActor @Observable final class DepictionDrawing {   // (new)
    static let regionTools: [ArtifactRegionTool] = [.rectangle]
    let viewer: ArtifactViewerModel
    var previewMemo = Memo<DepictionCutKey, DepictionCut?>()
    init(viewer: ArtifactViewerModel)
    func attach(read: @escaping @MainActor () -> DepictionDrawingInput?)
    var input: DepictionDrawingInput? { get }   // nil: no picture draft open
    func commit(_ region: ArtifactRegionDraft) -> DepictionCommit
    func image(for draft: DepictionValueDraft) async -> CGImage?
    func renderPreview() async
    func withSaveInput<T>(for draft: DepictionValueDraft,
                          perform: (CatalogDepictionValueInput) async throws -> T) async throws -> T
}
```

Members that move, old composer name → `DepictionDrawing` name: `depictionPage` → `page`; `depictionCitationRegion` → `citationRegion`; `depictionWholeFileTitle` → `wholeFileTitle`; `depictionPageCheck` → `pageCheck`; `depictionNeedsPage` → `needsPage`; `depictionWrongPage` → `isWrongPage`; `isDepictionRedrawn` → `isRedrawn`; `depictionCaptionState` → `captionState`; `depictionCanCut` → `canCut`; `depictionCutAvailability` → `cutAvailability`; `depictionNeedsCut` → `needsCut` (private); `depictionImageBlocksSave` → `imageBlocksSave`; `unchangedDepictionImagePath` → `unchangedImagePath` (private); `depictionCutKey(for:)` → `cutKey(for:)` (private); `depictionPreviewKey` → `previewKey`; `depictionPendingCutKey` → `pendingCutKey`; `depictionPreviewState` → `previewState`; `depictionImage(for:)` → `image(for:)`; `renderDepictionPreview()` → `renderPreview()`; `depictionDrawBlocked` → `drawBlocked`; `canStartDepictionDrawing` → `canStartDrawing`; `withDepictionInput(for:perform:)` → `withSaveInput(for:perform:)` (takes the draft, not `ObservationRowValues`); `depictionPreviewMemo` → `previewMemo`. Bodies move as they are, with composer reads replaced by `input` fields. `drawBlocked` is `input.isBlocked || needsPage || !canCut`.

`commit(_:)` is today's `commitViewerRegion` depiction branch without its writes: refuse when `input` is nil or `isBlocked`; `pageCheck` `.needsPage` / `.wrongPage` → `.refused`; `.stampViewerPage` → `stampCitationPage = viewer.page`; `draft.locator.setRegion(_:capabilities:viewerPage:)` false → `.refused`; clear a failed memo entry as today; return `.drawn`. The composer's `commitViewerRegion` applies `.drawn`: `setPage(stamp)` first when present, then `writeDepictionDraft`, `armedRegionTool = nil`, and `restore(over)` while drawing.

The composer builds its input in a private `depictionDrawingInput: DepictionDrawingInput?` (nil when `currentDepictionValues` is nil): `savedDraft` is `session.propertyBaseline.valueFields.depictionDraft` while the base is `.edit`, else nil.

**Builds on.** S19-05's entry-model move; `Memo`; `ArtifactRegionCrop`; the composer's collaborator pattern (`CitationTranscriptionModel`).
**Deletes.** `CitationComposerModel+Depiction.swift`'s moved members and types (the file keeps only D-3's members); `CitationComposerModel.depictionPreviewMemo`; `CitationComposerModel.goToPreviousPage`, `goToNextPage` (no caller).
**Next adds.** S19-12: the sheet creates a `DepictionDrawing` over its own `ArtifactViewerModel` and attaches a read built from the card row's draft and the selected Citation; `citationIsSaved` is always true there, so `.stampViewerPage` never arises and `needsPage` is the refusal the map names.

### Reach

None — no new path into existing code; the composer reaches the same rules through a new owner.

### Scale

None — no write, list or loop changes; the cache stays one entry.

### Edges

- **Assumptions.** The preview stores a cut only while its key is the current `previewKey` (`image(for:)`); with the read through a closure, the key is still computed from the host's current state at store time. T-5 holds it (stale cut not stored) through `CitationComposerDepictionTests.staleCutIsNotStored`.
- **Neighbors.** `.stampViewerPage` (new Citation) vs `.needsPage` (saved Citation, no page): AC-1.3, AC-1.4.
- **Removed inputs.** `input` nil (no picture dialog): every rule reads as today's "no current draft" — `imageBlocksSave` false, `previewState` `.none`, `commit` `.refused`. T-1.
- **Real data / Untrusted size.** None — no table-driven rule; no new read of untrusted data.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None — no RPC changes.

### macOS

None — no view changes how it draws; views read `model.depiction.…` (D-4).

### Strings

None — `DepictionCaptionState.text` and `wholeFileTitle` keep their `L10n.CitationComposer` keys.

## 7. Steps

**STEP-1 — Move the draft and the value types**
Files: `DepictionValueDraft.swift` → `macos/App/Features/Catalog/ObservationEntry/`; `DepictionDrawing.swift` *(new)* there, holding the six value types and `DepictionPageCheck` moved from `CitationComposerModel+Depiction.swift`. Synchronized folders: no `project.pbxproj` edit.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerDepictionTests` passes.

**STEP-2 — The model**
Files: `DepictionDrawing.swift`. Do: add `DepictionDrawingInput`, `DepictionCommit`, `DepictionDrawing` per Design; move each member named there with its doc comment.
Check: builds; `rg "CitationComposer" macos/App/Features/Catalog/ObservationEntry/DepictionDrawing.swift macos/App/Features/Catalog/ObservationEntry/DepictionValueDraft.swift` prints only `L10n.CitationComposer` keys.

**STEP-3 — The composer hosts it**
Files: `CitationComposerModel.swift`, `CitationComposerModel+Depiction.swift`, `CitationComposerModel+Authoring.swift`. Do: `let depiction: DepictionDrawing` created in `init` beside `transcriptions`, attached after init with `[weak self]`; `depictionDrawingInput`; `commitViewerRegion` applies `DepictionCommit`; `viewerRegionTools` reads `DepictionDrawing.regionTools`; the save paths call `depiction.withSaveInput(for: values.valueFields.depictionDraft)` and `depiction.isRedrawn`; delete the moved members, `depictionPreviewMemo`, `goToPreviousPage`, `goToNextPage`.
Check: builds.

**STEP-4 — Views read the model**
Files: `CitationComposerAuthoringBox.swift`, `CitationComposerViewerPane.swift`. Do: rename reads per D-4.
Check: builds with no warning.

**STEP-5 — Tests follow**
Files: `CitationComposerDepictionTests.swift`, and any other test `rg` finds reading a moved name. Do: rename call sites only.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerDepictionTests -only-testing:ProvenenciaTests/ObservationDepictionMappingTests` passes.

**STEP-6 — Model tests**
Files: `macos/ProvenenciaTests/DepictionDrawingTests.swift` *(new)*. Skill: `add-swift-test`. Do: §8's T-1 to T-4 over `DepictionDrawing(viewer: ArtifactViewerModel(store: FakeStore()))` with a fixed input closure.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/DepictionDrawingTests` passes; `scripts/lint.sh` prints `lint: PASS`.

**STEP-7 — Docs**
Files: `.agents/skills/add-depiction-value/SKILL.md` (line 14 names `DepictionDrawing.regionTools`), `docs/catalog-caches.md` (line 71: `DepictionDrawing.previewMemo`, owner "its host (the composer)"), `completed.md`, `deployment-plan.md` (map row), this plan.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` and `scripts/check-guidance-names.py` pass.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Move picture drawing out of the Citation composer.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `DepictionDrawingTests.swift` `noInputReadsAsNoDraft` *(new)* | read returns nil → `imageBlocksSave` false, `previewState` `.none`, `commit` `.refused` | D-1, Edges |
| T-2 | Swift | `DepictionDrawingTests.swift` `pageRule` *(new)* | PDF capabilities: saved page 3 / viewer 3 → `.ok`; viewer 5 + `isDrawing` → `isWrongPage`, `commit` `.refused`; saved, no page → `needsPage`, `captionState` `.needsPage`, `canStartDrawing` false; unsaved, no page, viewer 2 → `.drawn(_, stampCitationPage: 2)` | AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| T-3 | Swift | `DepictionDrawingTests.swift` `unchangedEditShowsTheSavedImage` *(new)* | `savedDraft` equal to `draft`, `imageRelPath` "objects/a.png" → `isRedrawn` false, `previewState` `.saved(relPath: "objects/a.png")`, `imageBlocksSave` false | AC-1.5, D-8 |
| T-4 | Swift | `DepictionDrawingTests.swift` `rectangleAlone` *(new)* | `DepictionDrawing.regionTools` → `[.rectangle]` | AC-1.6, D-5 |
| T-5 | Swift | `CitationComposerDepictionTests.swift` (all) | unchanged assertions | AC-2.1 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerDepictionTests` (`previewIsCutAfterTheRegionCommits`, `staleCutIsNotStored`, `failedCutRetriesOnAnEqualRegion`, `newPDFCitationTakesTheDrawnPage`, `calloutSavesTheCitationsPage`).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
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
| The stamp order changes a new PDF Citation's page | D-2 orders `setPage` before the draft write; T-2 and `newPDFCitationTakesTheDrawnPage` |

**Stop and report if:**

- A `CitationComposerDepictionTests` assertion has to change to pass, beyond a D-4 rename.
- A moved member needs composer state that `DepictionDrawingInput` does not carry.
- `DepictionDrawing.swift` needs a `CitationComposer…` type other than `CitationLocatorDraft` and `L10n.CitationComposer` keys.
- `goToPreviousPage` or `goToNextPage` on `CitationComposerModel` has a caller at your base.

## 12. Open questions

None.

## 13. PR

**Title:** S19-32 — Picture drawing leaves the composer
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-32-picture-drawing-model.md`.
