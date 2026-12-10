# S20-06 — A PDF's links are checked and its text is read off the main thread

**Status:** Landed in #1235 (2026-12-10)
**Spike / slice:** Spike 20 · Slice 4 — PDF viewer
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a link opens or does nothing, and Find shows the notes it shows today)
**Board:** —
**Depends on:** S20-02Q (landed [#1197](https://github.com/Jake-Robins-Studios/provenencia/pull/1197))
**Blocks:** —
**Branch:** `s20-06-pdf-links-text-layer`
**Version bump:** minor — a new RPC old clients can ignore ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc` (a new fake method scripts through `script.enter` and seeds what Go answers), `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/macos-client.mdc` (Go owns the rule; a catalog object is read only through `ProjectFiles.objectURL`)
**Context:** audit [H5 and M10](../app-audit.md); working rules "(Batch 1) Only the scheme and the host of an address are folded", "(Batch 4) A PDF link opens only as a web address the engine built", "(Batch 4) The viewer reads page text off the main actor", "The Citation composer gets no new work"; the map's [S20-06 scope entry](../deployment-plan.md#s20-06--a-pdfs-links-are-checked-and-its-text-is-read-off-the-main-thread); the security lens's sink line ([security lens](../../../../.agents/skills/review-pr/lenses/security.md), "A URL opened by Swift's own sniffing"); the [Artifact fixtures idea](../../../ideas/swift-test-fixtures.md#artifact-file-fixtures)
**Planned:** 2026-12-10 against `main` @ `89ca2dc`
**Landed:** The text-layer and link behaviors share one commit; the manual-check PDFs were not generated. The code matches the plan otherwise.
**Review:** [`S20-06-pdf-links-text-layer.review.md`](S20-06-pdf-links-text-layer.review.md) — Fits with changes / Ready with changes, 2 rounds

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

A PDF Artifact is a file from outside. Today a click on a link inside it goes to the system as written, so a `file:` link or an app's own scheme runs with the researcher's full rights (audit H5). After this PR a web address opens in the form the engine builds, as a metadata value's link does; any other link does nothing; a jump within the PDF still works. Opening a scanned book also stops reading every page's text on the main thread (audit M10): the first page shows at once, and Find learns later whether the PDF has text.

**Why now.** Audit Batch 4; S20-02Q made `urlshape.OpenHref` keep a path's case.

**What stays.** How the viewer draws, pages, zooms and selects; Find's own search on the main actor; how a metadata link opens.

## 2. User stories

**US-1.** As a researcher, when I click a link inside a PDF Artifact, only a web address opens, so a file I was sent cannot open files or apps on my Mac.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A link to `https://Example.COM/Record` is clicked | The browser opens `https://example.com/Record` |
| AC-1.2 | A link to `https://drive.google.com/file/d/1AbCdEf/view` is clicked | The browser opens that address with `1AbCdEf` as written |
| AC-1.3 | A link to `file:///Applications/Calculator.app`, `javascript:alert(1)`, `mailto:a@example.org` or `x-apple-helpviewer:` is clicked | Nothing opens, no prompt shows |
| AC-1.4 | A link to another PDF file on disk (a remote go-to) is clicked | Nothing opens |
| AC-1.5 | A link to page 2 of the same PDF is clicked | The viewer shows page 2 and the page field reads 2 |
| AC-1.6 | The engine call fails | Nothing opens |

**US-2.** As a researcher, when I open a scanned book of 2,000 pages, its first page shows at once and the window stays responsive, so a large scan does not stall the composer.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A PDF with no text is opened | Page 1 shows; the text check reads no page on the main thread |
| AC-2.2 | The check has answered "no text" and Find is opened, a query typed | Find's note is `L10n.ArtifactViewer.findNoteNoTextLayer` ("This PDF has no text layer — it’s a scanned image, so there is nothing to find") and the page stays |
| AC-2.3 | Find is open while the check is still running on a PDF with no text | When the answer arrives, Find's note becomes `findNoteNoTextLayer` and its hits clear |
| AC-2.4 | A PDF with text on page 1 is opened | Find searches as today; the check stops at page 1 |
| AC-2.5 | A scan is opened, then another Artifact before the scan's check answers | The scan's answer is dropped; the second Artifact's answer stands |

## 3. Scope

| In | Covered by |
| --- | --- |
| `urlshape.Href`: the href to open, or none; `sourcemetadata` and a new `GetOpenHref` RPC (no catalog) both call it | STEP-1, AC-1.1–1.3 |
| `GenealogyStore.openHref(address:)` in `GoStore` and `FakeStore`; `URL(engineHref:)` is the one conversion of an engine href, and both metadata `openURL`s use it | STEP-2 |
| `ArtifactPDFHostView` is its `PDFView`'s delegate: every link click goes to the model; a remote go-to is dropped; a page jump stays with PDFKit | STEP-3, AC-1.3–1.5 |
| `ArtifactViewerModel.linkToOpen(_:)` asks the engine; `ArtifactViewer` opens the answer through SwiftUI's `openURL` | STEP-4, AC-1.1–1.3, AC-1.6 |
| `ArtifactViewerModel.taskOwnedPDF(_:)` opens a background copy of the viewer's PDF, for the crop and the text check | STEP-5 |
| The text-layer question runs once per load, off the main actor, on that copy, and stops when cancelled; Find reads the stored answer | STEP-5, AC-2.1–2.5 |
| The link rule in `macos-client.mdc` and `application-stack.md` covers a link found in a document | STEP-6 |
| The viewer tests use `ArtifactFileFixtures`; their private PNG and PDF writers go; one text PDF writer | STEP-3, STEP-5 |

| Out | Home |
| --- | --- |
| Find's own search (`findString`) off the main actor | not planned (dropped in Spike 18) |
| A cap on the pages the text check reads | not planned: the check is off the main actor and stops at the first page with text (working rule) |
| A prompt or a notice for a dropped link | not planned (working rule: dropped without a prompt) |
| PDF Artifact thumbnails | [depictions idea](../../../ideas/depictions-and-likenesses.md) |
| `CitationComposerModelTests`' private `seedArtifact` | [Swift test fixtures idea](../../../ideas/swift-test-fixtures.md#artifact-file-fixtures) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| PDF host | `macos/App/Features/ArtifactViewer/ArtifactPDFViewport.swift` `ArtifactPDFHostView` | `let pdfView = PDFView()` with no delegate, so PDFKit opens every link itself (`NSWorkspace`). The overlay's `hitTest` passes clicks through when no region tool is armed (`ArtifactRegionOverlay.swift`) |
| Representable | same file, `ArtifactPDFViewport` / `Coordinator` / `apply(to:context:resetPage:)` | Forwards host callbacks; no link callback |
| Viewer view | `macos/App/Features/ArtifactViewer/ArtifactViewer.swift` `ArtifactViewer.canvas` | Builds `ArtifactPDFViewport` with closures into the model |
| Viewer model | `macos/App/Features/ArtifactViewer/ArtifactViewerModel.swift` `ArtifactViewerModel` | `@MainActor`, no store. `init()` only |
| Text layer | same, `static func documentHasTextLayer(_:)` | Reads `page.string` on the main actor, from `applyLoaded` and from `refreshTextLayerFlag()` (`openFind`, `runFind`), so each Find keystroke re-reads a scan |
| Load | same, `load(_:)` / `applyLoaded(_:)` / `clearLoaded()` / `unload()` | Opens in `Task.detached` under `loadCall` (`LatestCall`); `applyLoaded` is on the main actor |
| Host of the model | `macos/App/Features/CitationComposer/CitationComposerModel.swift` `let artifactViewer = ArtifactViewerModel()` | The only app construction; `store` is set in `init` |
| Rule | `core/urlshape/urlshape.go` `OpenHref` | http and https with a dotted host or an IP; scheme-less gets `https://`; scheme and host lower-cased, the rest as typed; else `ErrInvalid`. `sourcemetadata.openHref` turns the error into `""` itself |
| Href to URL | `GenealogyStore.swift` `CatalogMetadataEntry.openURL`, `CatalogInheritedMetadataValue.openURL` | Two copies of `openHref.isEmpty ? nil : URL(string: openHref)` |
| Background PDF copy | `macos/App/Features/ArtifactViewer/ArtifactRegionCrop.swift` `pageBox(source:pageIndex:region:)` | `nonisolated`; re-checks the object through `ProjectFiles.objectURL`, then `PDFDocument(url:)`. The only such opener today |
| Link rule | `.cursor/rules/macos-client.mdc` ("Open a metadata link only through…"), `docs/application-stack.md` ("A saved metadata link opens only through…") | Name only a metadata link |
| Skill | `.agents/skills/add-ffi-handler/SKILL.md` "Identity-only RPCs (install identity, active project file) do not need a catalog session." | Does not cover a pure rule over its input |
| Stateless RPC | `api/ffi/handlers/ping.go` `Ping`; `api/ffi/dispatch.go` `route`; `macos/App/Platform/CoreInvoke.swift` `CoreMethod`, `provenenciaCall` (runs in `Task.detached`) | The shape to copy: no `withProjectCatalog` |
| Fake | `macos/App/Platform/FakeStore.swift` `installIdentity(identityDir:)` | `try await script.enter(CoreMethod.getInstallIdentity, identityDir)` then reads seeded state |
| Tests | `macos/ProvenenciaTests/ArtifactViewerModelTests.swift` | 20 `ArtifactViewerModel()` calls; private `makeTempProject`, `writeFile`, `minimalPNGData`, `minimalPDFData`, `textPDFData(pages:)`. `findOnScannedPDFShowsNoTextLayer` reads `findHasTextLayer` right after `load` |
| Tests | `macos/ProvenenciaTests/ArtifactRegionCropTests.swift` | 8 `ArtifactViewerModel()` calls |
| Tests | `macos/ProvenenciaTests/ArtifactPDFViewportPageTests.swift` `pageChangedNotificationUpdatesCallback` | The hosted-window shape for a host test: `@Suite(.hostedWindows) @MainActor`, `hostInBorderlessWindow(nsView:size:)`, `waitUntil` |
| Fixtures | `macos/ProvenenciaTests/ArtifactFileFixtures.swift` | `uniqueProjectDir`, `write`, `writePNG`, `writeBlankPDF`, `blankPDFDocument`, `pdfHost(document:onPageChange:)`, `writeTextPDF(projectDir:relPath:text:)` (one CoreText page; one caller, `CitationComposerDepictionTests.drawingHoldsPasteTranscription`) |

**Precedent.** `GetInstallIdentity` for a call with no catalog session, end to end (proto, `dispatch.go`, handler, `CoreMethod`, `GoStore`, `FakeStore` through `script.enter`). `SourceMoveModel.settleReads()` for a test hook over a `LatestCall`. `GraphCanvasRotorSearch` (`GraphCanvasItemLayer.swift`) for an AppKit delegate conformance under strict concurrency (`@preconcurrency`). The `onPageChange` pair (host property, coordinator forward in `apply`) for the link callback.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `urlshape.Href(s) string` *(new)* returns `OpenHref`'s href or `""`. `sourcemetadata.openHref` and a new stateless RPC `GetOpenHref` call it; the handler holds no rule | Working rule (Batch 4); a link is known only at click time | A Swift copy of `urlshape` — a second rule at a security sink |
| D-2 | `ArtifactPDFHostView` is `pdfView.delegate` and reports a link click through `onOpenLink: ((URL) -> Void)?`; PDFKit opens a link itself only when the delegate does not implement `pdfViewWillClick(onLink:with:)` | The host owns the `PDFView` and its callbacks; `pdfHost` tests it | The `Coordinator` — `pdfHost` has none |
| D-3 | `pdfViewOpenPDF(_:forRemoteGoToAction:)` is implemented and does nothing | A remote go-to names a file on disk | PDFKit's default — not under the app's control |
| D-4 | A page jump (`PDFActionGoTo`) is not intercepted | PDFKit performs it without the link delegate method | — |
| D-5 | `ArtifactViewerModel.init(store: any GenealogyStore)`; the composer passes its `store` | The model is the viewer's testable seam; the store is how Swift reaches Go | An optional store — links silently off |
| D-6 | `linkToOpen(_:)` is `URL(engineHref: (try? await store.openHref(address: url.absoluteString)) ?? "")`. A dropped link has no log and no toast | Working rule: dropped without a prompt; one conversion (`URL(engineHref:)`) | A third `isEmpty ? nil : URL(string:)` |
| D-7 | `ArtifactViewer` opens the answer with `@Environment(\.openURL)`, as `MetadataValueText` does | One sink for every web link the app opens | `NSWorkspace.shared.open` in the model |
| D-8 | Each click is its own `Task`; no `LatestCall` | Every click is an intent; two clicks open two pages | — |
| D-9 | `nonisolated static func taskOwnedPDF(_ source: ArtifactViewerSource) -> PDFDocument?` *(new)* on `ArtifactViewerModel`: `ProjectFiles.objectURL`, then `PDFDocument(url:)`. `ArtifactRegionCrop.pageBox` and the text check open through it; `load` keeps its own, since it tells a missing file from an unreadable one | One opener for a task-owned copy, one object check; `ArtifactViewerKind.swift` stays a pure value file | A URL-keyed opener — a second path without the re-check |
| D-10 | `nonisolated static func documentHasTextLayer(source:) -> Bool` opens through D-9 (nil → false: the file changed since the viewer opened it), keeps today's loop, starts it with `dispatchPrecondition(condition: .notOnQueue(.main))`, and returns false when `Task.isCancelled`. The caller runs it as `load` runs its open: `let work = Task.detached(priority: .utility) { … }`, awaited inside `withTaskCancellationHandler(operation: { await work.value }, onCancel: { work.cancel() })` | `Task.detached` is the app's one way off the main actor; cancelling the call stops the loop; the precondition fails a test if the read ever runs on main | A `nonisolated async` function — the first in the app, and a build setting would move it back onto main with every test green |
| D-11 | `applyLoaded`'s `.pdf` case sets `findHasTextLayer = true` and calls `textLayerCall.start` *(new `LatestCall`)* with `self.source` (nil: start nothing); `load` does not wait; `clearLoaded()` cancels it, so a new load of any kind, or `unload()`, drops it | The composer's `reloadArtifactViewer` sets the page after `load` returns | `load` awaiting it — the page jump waits on 2,000 pages |
| D-12 | `applyTextLayer(_:)`: `.success(false)` sets `findHasTextLayer = false` and, when Find is open, runs `runFind(resetToFirst: true)`; `.success(true)` and `.failure` change nothing. `openFind` and `runFind` read the flag and no longer ask | Only `true` → `false` changes anything | A three-state flag — no view draws it |
| D-13 | `settleTextLayer()` awaits `textLayerCall.settle()` for tests | As `SourceMoveModel.settleReads()` | — |
| D-14 | The viewer tests use `uniqueProjectDir`, `write`, `writePNG` and `writeBlankPDF` (paths become `String`; a test that writes gains `throws`); `textPDFData(pages:)` moves as `writeTextPDF(projectDir:relPath:pages:) throws` (nil data throws `ArtifactFileFixtureError.failed`) and replaces the CoreText `text:` writer, whose one caller passes `pages: ["a line"]` | Reuse beats move; one text writer | Moving `minimalPNGData` — `writePNG`'s near-copy, with a Retina fault |

**Rules this plan bends.** None. The one-line construction change in `CitationComposerModel.swift` is the viewer's own work (working rule "The Citation composer gets no new work", its exception).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `urlshape.Href` *(new)* | func | `sourcemetadata.openHref`'s error-to-empty | Moved into the rule's package |
| `METHOD_GET_OPEN_HREF = 133`, `GetOpenHrefRequest`, `GetOpenHrefResponse` *(new)* | FFI | `MetadataWorkspaceEntry.open_href` | A field rides a read; a click has no read |
| `handlers.GetOpenHref` in `api/ffi/handlers/open_href.go` *(new)* | func | `handlers.Ping` | Same shape, different body |
| `MethodGetOpenHref` in `dispatch.go`, `CoreMethod.getOpenHref` *(new)* | constant | the rows beside them | One per method |
| `GenealogyStore.openHref(address:)` *(new)* | protocol method | `installIdentity(identityDir:)` | — |
| `FakeStore.openHrefByAddress: [String: String]` *(new)* | seed | `deleteImpactByID` | Seeds Go's answer; no rule |
| `URL.init?(engineHref:)` *(new)* | init | `CatalogMetadataEntry.openURL` | Replaces both metadata copies |
| `ArtifactViewerModel.taskOwnedPDF(_:)` *(new)* | func | `ArtifactRegionCrop.pageBox`'s opener | Lifted out and shared |
| `ArtifactPDFHostView.onOpenLink`, its `PDFViewDelegate` extension *(new)* | property, conformance | `onPageChange` | — |
| `ArtifactPDFViewport.onOpenLink`, `Coordinator.onOpenLink` *(new)* | property | `onPageChange` | — |
| `ArtifactViewerModel.linkToOpen(_ url: URL) async -> URL?`, `textLayerCall`, `applyTextLayer(_:)`, `settleTextLayer()`, `init(store:)` *(new)*; `applyLoaded`'s signature is unchanged | func, property | `loadCall`, `SourceMoveModel.settleReads` | — |
| `ArtifactFileFixtures.linkedPDFDocument(urls:)` *(new)* | test helper | `blankPDFDocument(pageCount:)` | Adds link annotations to two blank pages |
| `ArtifactFileFixtures.writeTextPDF(projectDir:relPath:pages:)` *(moved)* | test helper | `textPDFData(pages:)` | Replaces both text writers |

**Builds on.** `urlshape.OpenHref` (S20-02Q), `add-ffi-handler`'s stateless shape, `LatestCall`, `FakeStore.script`, SwiftUI `openURL`, `ArtifactRegionCrop`'s task-owned copy.
**Deletes.** `refreshTextLayerFlag()`; the `PDFDocument` overload of `documentHasTextLayer`; `pageBox`'s own `objectURL` + `PDFDocument(url:)`; the two `isEmpty ? nil : URL(string:)` bodies; `sourcemetadata.openHref`'s own error check; `ArtifactViewerModelTests`' `makeTempProject`, `writeFile`, `minimalPNGData`, `minimalPDFData`, `textPDFData`; `ArtifactFileFixtures.writeTextPDF(projectDir:relPath:text:)` (CoreText).
**Next adds.** A link found in other text (OCR, a note) uses `openHref(address:)` and `URL(engineHref:)`; a later background read of the viewer's PDF uses `taskOwnedPDF(_:)`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A link click reaches app code | `ArtifactViewerModel.linkToOpen` | Holds no state; a click after `unload()` still asks and opens a web address the researcher clicked |
| Find open while the answer is pending | `runFind` | Searches as today; the answer re-runs it (D-12, AC-2.3) |
| An answer after a newer load or `unload()` | `textLayerCall` apply | Dropped by `LatestCall` (AC-2.5) |

### Scale

At the map's Scale (a PDF of 2,000 pages): the main actor reads no page text. The check reads up to 2,000 pages once per load off the main actor; Find typing no longer re-reads them. A scan left before its check ends stops at the next page (D-10). A link click is one FFI call over one string.

### Edges

- **Assumptions.** `runFind` assumes `findHasTextLayer` is current; it is the stored answer or `true` while pending (T-9). `LatestCall` drops an answer from an older load (T-10).
- **Neighbors.** `http://` stays `http://`; `www.example.org` opens as `https://www.example.org`; a relative `notes.html` has a dotted host and opens as `https://notes.html` (a web address, accepted); `https://localhost/x` and `https://intranet/x` are dropped (T-1).
- **Removed inputs.** None — no input is decided or deleted.
- **Real data.** None — no table drives the rule.
- **Untrusted size.** A link's address comes from the file: one string per click, parsed linearly by `url.Parse`; no list. The page loop is bounded by the page count, off the main actor.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/urlshape` | `func Href(s string) string` *(new)* — `OpenHref(s)`'s href, or `""` when it errors |
| `core/database/sourcemetadata` | `openHref` returns `urlshape.Href(r.ValueText)` after its nil and data-type guard |

### FFI

`api/proto/engine.proto`:

```proto
METHOD_GET_OPEN_HREF = 133;

message GetOpenHrefRequest {
  string address = 1; // a link from a document the app did not write
}
message GetOpenHrefResponse {
  string href = 1; // urlshape.OpenHref's browser-ready form; empty when the address is not a web address
}
```

Handler `api/ffi/handlers/open_href.go` *(new)* `GetOpenHref(in []byte) ([]byte, error)`: unmarshal error is `fmt.Errorf("get_open_href: unmarshal: %w", err)` as `Ping` does; the reply is `Href: urlshape.Href(req.GetAddress())`. `dispatch.go`: `MethodGetOpenHref = int32(engine.Method_METHOD_GET_OPEN_HREF)` and its `case`. Regenerate with `./scripts/generate-proto.sh` (writes `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`).

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Store call | `GenealogyStore.openHref(address: String) async throws -> String` | `Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift` | GoStore copies `installIdentity`; FakeStore: `try await script.enter(CoreMethod.getOpenHref, address)`, then `openHrefByAddress[address] ?? ""`, and `CoreMethod.getOpenHref` joins `wired` |
| Href conversion | `extension URL { init?(engineHref: String) }`: nil when empty, else `URL(string:)` | `Platform/GenealogyStore.swift`, beside the two `openURL`s | Both `openURL` bodies become `URL(engineHref: openHref)` |
| Background copy | `ArtifactViewerModel.taskOwnedPDF(_:)` (D-9) | `ArtifactViewerModel.swift` | `pageBox` calls it and keeps its comment |
| Delegate | `extension ArtifactPDFHostView: @preconcurrency PDFViewDelegate` | `ArtifactPDFViewport.swift` | `func pdfViewWillClick(onLink sender: PDFView, with url: URL)` calls `onOpenLink?(url)` only; `func pdfViewOpenPDF(_ sender: PDFView, forRemoteGoToAction action: PDFActionRemoteGoTo)` is empty; `init` sets `pdfView.delegate = self`. `ArtifactPDFViewport.onOpenLink: ((URL) -> Void)? = nil` and `Coordinator.onOpenLink` are optional, forwarded in `apply` as `onUserSelectionChange` is; `Coordinator.init` is unchanged |
| View | `ArtifactViewer` `@Environment(\.openURL)` | `ArtifactViewer.swift` | `onOpenLink: { url in Task { if let href = await model.linkToOpen(url) { openURL(href) } } }` |

Accessibility: nothing changes.

### Strings

None — no copy is added, changed or removed.

## 7. Steps

**STEP-1 — The engine's href for a link**
Files: `core/urlshape/urlshape.go`, `core/urlshape/urlshape_test.go`, `core/database/sourcemetadata/sourcemetadata.go`, `api/proto/engine.proto`, `api/proto/engine/engine.pb.go`, `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/dispatch.go`, `api/ffi/handlers/open_href.go` *(new)*, `api/ffi/handlers/open_href_test.go` *(new)*. Skill: `add-ffi-handler`.
Do: the Go core and FFI sections; T-0, T-1.
Check: `./scripts/generate-proto.sh` leaves a clean diff on rerun; `scripts/test.sh go ./core/urlshape ./core/database/sourcemetadata ./api/ffi/...` passes.

**STEP-2 — The store call**
Files: `macos/App/Platform/CoreInvoke.swift`, `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`. Skill: `add-swift-test`.
Do: `CoreMethod.getOpenHref`, the protocol method, both stores and `URL(engineHref:)` (macOS table).
Check: `scripts/test.sh go ./api/ffi/` passes (`swift_vocabulary_test.go` reads `GenealogyStore.swift`); `scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactViewerModelTests -only-testing:ProvenenciaTests/MetadataModelTests` passes.

**STEP-3 — Fixtures and the delegate**
Files: `macos/ProvenenciaTests/ArtifactFileFixtures.swift`, `ArtifactViewerModelTests.swift`, `CitationComposerDepictionTests.swift`, `macos/App/Features/ArtifactViewer/ArtifactPDFViewport.swift`, `macos/ProvenenciaTests/ArtifactPDFLinkTests.swift` *(new)*.
Do: D-14 (every `ArtifactViewerModelTests` test reads its files through `ArtifactFileFixtures`); add `linkedPDFDocument(urls: [URL]) -> PDFDocument`: two 200×200 pt blank pages; page 1 holds, in order, one `.link` `PDFAnnotation` per URL with a `PDFActionURL`, each 20 pt tall stacked from the top, then one with a `PDFActionGoTo` to page 2's origin. Then D-2, D-3, D-4: the delegate extension and `onOpenLink` on host, viewport and coordinator. `ArtifactPDFLinkTests` *(new)* is `@Suite(.hostedWindows) @MainActor`, as `ArtifactPDFViewportPageTests` is. T-4, T-5, T-6.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactPDFLinkTests -only-testing:ProvenenciaTests/ArtifactViewerModelTests -only-testing:ProvenenciaTests/CitationComposerDepictionTests` passes.

**STEP-4 — The model asks, the view opens**
Files: `ArtifactViewerModel.swift`, `ArtifactViewer.swift`, `CitationComposerModel.swift`, `ArtifactViewerModelTests.swift`, `ArtifactRegionCropTests.swift`.
Do: D-5 (`ArtifactViewerModel(store: FakeStore())` in the 28 test calls; the composer's declaration becomes `let artifactViewer: ArtifactViewerModel`, assigned `ArtifactViewerModel(store: store)` right after `self.store = store`, before anything in `init` reads it), D-6, D-7, D-8. T-2, T-3.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactViewerModelTests -only-testing:ProvenenciaTests/ArtifactRegionCropTests -only-testing:ProvenenciaTests/CitationComposerModelTests` passes.

**STEP-5 — The text layer off the main actor**
Files: `ArtifactRegionCrop.swift`, `ArtifactViewerModel.swift`, `ArtifactViewerModelTests.swift`.
Do: D-9 (`pageBox` moves onto `taskOwnedPDF(_:)`), D-10–D-13; delete `refreshTextLayerFlag()` and its calls. Tests that read `findHasTextLayer` after a load call `await model.settleTextLayer()` first. T-7 to T-10.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/ArtifactViewerModelTests -only-testing:ProvenenciaTests/ArtifactRegionCropTests` passes; `rg -n 'refreshTextLayerFlag|documentHasTextLayer\(document|minimalPNGData|minimalPDFData|textPDFData' macos` prints nothing.

**STEP-6 — Docs**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj`, `completed.md`, `deployment-plan.md` (map row), this plan (status), `docs/ideas/swift-test-fixtures.md` (the "Artifact file fixtures" section keeps only `seedArtifact`), `.agents/skills/add-ffi-handler/SKILL.md`, `.cursor/rules/macos-client.mdc`, `docs/application-stack.md`.
Do: 0.78.0 (or the next minor at `main`) in `VERSION`, `core/version.go` and every `MARKETING_VERSION` line of the project file (four today). In `add-ffi-handler`, the line "Identity-only RPCs (install identity, active project file) do not need a catalog session." also names a pure rule over its input (`GetVersion`, `GetOpenHref`). In `macos-client.mdc` and `application-stack.md`, the metadata link sentence becomes: "A link opens in Swift only through an href Go built (`urlshape.OpenHref`): a metadata value's `openHref`, or `GenealogyStore.openHref(address:)` for a link found in a document, each read through `URL(engineHref:)`; never build a URL from a stored or found string." The rest per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-06-pdf-links-text-layer.md` reports no errors; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-0 | Go | `core/urlshape/urlshape_test.go` `TestHref` *(new)*, table-driven | `HTTPS://Example.COM/Record` → `https://example.com/Record`; `www.example.org` → `https://www.example.org`; `file:///etc/hosts` → `""`; `""` → `""` | D-1 |
| T-1 | Go | `api/ffi/handlers/open_href_test.go` `TestGetOpenHref` *(new)*, `runRPC`, every row `exact: true`, each named for its input | `https://Example.COM/Record` → `https://example.com/Record`; `https://drive.google.com/file/d/1AbCdEf/view` → same; `http://example.org` → same; `www.example.org` → `https://www.example.org`; `file:///Applications/Calculator.app`, `javascript:alert(1)`, `mailto:a@example.org`, `x-apple-helpviewer:`, `https://localhost/x`, `""` → `href: ""`; `raw: []byte{0xff, 0xff, 0xff, 0xff}` → error | AC-1.1–1.3, D-1 |
| T-2 | Swift | `ArtifactViewerModelTests` `linkToOpenReturnsTheEngineHref` *(new)* | `openHrefByAddress["https://Example.COM/Record"] = "https://example.com/Record"` → that URL; `script.calls` holds `getOpenHref` once with the address | AC-1.1, D-6 |
| T-3 | Swift | `ArtifactViewerModelTests` `linkToOpenDropsWhatTheEngineRefuses` *(new)* | unseeded `file:///etc/hosts` → nil; `script.fail(CoreMethod.getOpenHref, …)` → nil | AC-1.3, AC-1.6 |
| T-4 | Swift | `ArtifactPDFLinkTests` `everyLinkClickGoesToTheModel` *(new)* | `pdfHost(document: linkedPDFDocument(urls: [https, file]))`: `pdfView.delegate === host`; for the page-1 annotations whose `action` is a `PDFActionURL`, in order, `pdfViewWillClick(onLink:with:)` with its `url` → `onOpenLink` gets both, in order | AC-1.3, D-2 |
| T-5 | Swift | `ArtifactPDFLinkTests` `aRemoteGoToOpensNothing` *(new)* | `pdfViewOpenPDF(_:forRemoteGoToAction:)` with `PDFActionRemoteGoTo(pageIndex: 0, at: .zero, fileURL: URL(fileURLWithPath: "/tmp/other.pdf"))` → `onOpenLink` not called | AC-1.4, D-3 |
| T-6 | Swift | `ArtifactPDFLinkTests` `aPageJumpStillMoves` *(new)* | host in `hostInBorderlessWindow(nsView:size:)`; `host.pdfView.perform(_:)` with the page-1 annotation whose `action` is a `PDFActionGoTo` → `await waitUntil { reported.last == 2 }`; `onOpenLink` not called | AC-1.5, D-4 |
| T-7 | Swift | `ArtifactViewerModelTests` `textLayerIsAskedOffTheMainActor` *(new)* | `ArtifactViewerModel.documentHasTextLayer(source:)`, called inside `Task.detached` (off main, so D-10's precondition holds), over a `writeTextPDF(pages: ["", "Alice"])` file → true; over `writeBlankPDF(pageCount: 3)` → false; over a source whose file is gone → false; inside a cancelled `Task` over the text PDF → false | AC-2.1, AC-2.4, D-9, D-10 |
| T-8 | Swift | `ArtifactViewerModelTests` `findOnScannedPDFShowsNoTextLayer` *(changed)* | load a blank 2-page PDF; `settleTextLayer()`; `findHasTextLayer == false`; Find note `.noTextLayer` after a query; page 1 | AC-2.2 |
| T-9 | Swift | `ArtifactViewerModelTests` `findOpenBeforeTheAnswerShowsNoTextLayer` *(new)* | load a blank PDF; `openFind()`; `findQuery = "Alice"`; `settleTextLayer()` → `findNote == .noTextLayer`, `findMatchCount == 0` | AC-2.3, D-12 |
| T-10 | Swift | `ArtifactViewerModelTests` `aNewerLoadDropsTheOlderAnswer` *(new)* | load a blank PDF, then a text PDF; `settleTextLayer()` → `findHasTextLayer == true`; `unload()` → `true` | AC-2.5, D-11 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `ArtifactViewerModelTests`, `ArtifactRegionCropTests`, `MetadataModelTests`, `sourcemetadata`'s tests, `CitationComposerDepictionTests`, `CitationComposerModelTests`, `CitationAutoTranscribeTests` (they load PDFs through the composer).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`refreshTextLayerFlag`, `minimalPNGData`, `minimalPDFData`, `textPDFData`, `writeTextPDF(projectDir:relPath:text:)`, "Open a metadata link only", "A saved metadata link opens only"); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief; no chrome change)
- [ ] Version bump: the next minor (VERSION, core/version.go, MARKETING_VERSION together), in STEP-6
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (not gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: application-stack.md, macos-client.mdc, add-ffi-handler and ideas/swift-test-fixtures.md as STEP-6 says
- [ ] PR description: what shipped, AC evidence, deviations, manual check, and the before-fix confirmation (Manual check 1)
```

## 10. Manual check

The implementer makes `links.pdf` (page 1: links to `https://drive.google.com/file/d/1AbCdEf/view`, `file:///Applications/Calculator.app` and page 2) from `linkedPDFDocument(urls:)`, and `scan-2000.pdf` from `blankPDFDocument(pageCount: 2000)`, with a temporary `@Test` that writes both to `~/Desktop` through `dataRepresentation()`, runs it once, deletes it before commit, and names the files in the PR body. A real scanned book from the researcher's own files serves as well for step 4.

1. On a `main` build, attach `links.pdf` to a Source and open it in the Citation composer. Click the `file:` link: Calculator opens. This confirms H5 before the fix.
2. On the branch build, the same PDF: the `file:` link does nothing and shows nothing (AC-1.3). The Drive link opens in the browser with `1AbCdEf` as written (AC-1.2). The page-2 link moves the viewer to page 2 (AC-1.5).
3. With the Rectangle region tool armed, click over a link: a region starts; nothing opens.
4. Attach `scan-2000.pdf` and open it: page 1 shows at once, and the Citation fields take typing while the check runs (AC-2.1). Open Find and type a word: the note reads that the PDF has no text layer (AC-2.2, AC-2.3).
5. Open a born-digital PDF with text and Find a word on page 3: Find jumps to it as before (AC-2.4).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| PDFKit opens a link by a path the delegate does not see | Manual check 2 and 3; the stop condition below |

**Stop and report if:**

- `ArtifactPDFHostView`, `documentHasTextLayer` or `CitationComposerModel.artifactViewer` no longer does what §4 says.
- On a Mac, a `file:` link in `links.pdf` still opens with the delegate set (Manual check 2), or a page jump stops working: PDFKit routes it past `pdfViewWillClick(onLink:with:)`.
- `host.pdfView.perform(_:)` with a `PDFActionGoTo` does not move the page in a test host (T-6 cannot hold as written).
- The Main Thread Checker, D-10's precondition or a Swift concurrency error fires in `documentHasTextLayer(source:)`.

## 12. Open questions

None.

## 13. PR

**Title:** S20-06 — A PDF's links are checked and its text is read off the main thread
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check, with Manual check 1's before-fix result; `Plan: docs/deployment-plan/spike-20/prs/S20-06-pdf-links-text-layer.md`.
