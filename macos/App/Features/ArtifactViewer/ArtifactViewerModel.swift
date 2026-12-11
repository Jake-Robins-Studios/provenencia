import AppKit
import Foundation
import Observation
import PDFKit

/// Isolated Artifact document session (S7-06). Load via ``ProjectFiles`` only.
@Observable
@MainActor
final class ArtifactViewerModel {
    static let minZoom: CGFloat = 0.5
    static let maxZoom: CGFloat = 4.0
    static let zoomStep: CGFloat = 0.25

    /// How the viewer asks Go whether a link found in a PDF is a web address.
    @ObservationIgnored private let store: any GenealogyStore

    init(store: any GenealogyStore) {
        self.store = store
    }

    private(set) var kind: ArtifactViewerKind = .unsupported
    private(set) var content: ArtifactViewerContent?
    private(set) var emptyReason: ArtifactViewerEmptyReason = .idle
    private(set) var isLoading = false

    /// 1-based page index when ``supportsPages``.
    private(set) var page: Int = 1
    private(set) var pageCount: Int = 1
    private(set) var zoom: CGFloat = 1

    /// The one page a host pinned with ``hold(page:)``; nil when the reader may move.
    private(set) var heldPage: Int?

    /// What the viewer loaded from, set once the object file checks out. Nil before a
    /// load, after an unload and when the file is missing.
    private(set) var source: ArtifactViewerSource?

    /// The image for the spatial viewport, at the size the file declares in points.
    /// PDF Artifacts keep ``pdfDocument`` and do not flatten a page into this (S8-03).
    var displayImage: NSImage? {
        guard case .image(let decoded) = content else { return nil }
        return decoded.image
    }

    /// The decoded pixels behind ``displayImage``, at most ``BoundedImageDecode/maxDecodePixels``.
    /// Crop and OCR read these.
    var displayRaster: CGImage? {
        guard case .image(let decoded) = content else { return nil }
        return decoded.raster
    }

    /// The full size the file declares, as the image is shown.
    var imagePixelSize: (width: Int, height: Int)? {
        guard case .image(let decoded) = content else { return nil }
        return decoded.pixelSize
    }

    /// Live PDFKit document when ``kind`` is ``ArtifactViewerKind/pdf``.
    var pdfDocument: PDFDocument? {
        guard case .pdf(let document) = content else { return nil }
        return document
    }

    var supportsPages: Bool { kind.supportsPages }
    var supportsSpatialZoom: Bool { kind.supportsSpatialZoom }
    var locatorCapabilities: ArtifactLocatorCapabilities { kind.locatorCapabilities }

    var zoomPercentLabel: String {
        let pct = Int((zoom * 100).rounded())
        return "\(pct)%"
    }

    /// Composer Find session (S8-04). Image Artifacts have no Find surface.
    var isFindPresented = false
    var findQuery = "" {
        didSet {
            guard isFindPresented, oldValue != findQuery else { return }
            runFind(resetToFirst: true)
        }
    }
    private(set) var findHasTextLayer = true
    private(set) var findSelections: [PDFSelection] = []
    private(set) var activeFindIndex: Int?
    private(set) var findNote: ArtifactFindNote = .idle
    /// Bumps when the active hit is (re)applied so `PDFView` re-scrolls.
    private(set) var findActivationID = 0

    var activeFindSelection: PDFSelection? {
        guard isFindPresented, let activeFindIndex,
              findSelections.indices.contains(activeFindIndex)
        else { return nil }
        return findSelections[activeFindIndex]
    }

    var findMatchCount: Int { findSelections.count }

    var findCountSuffix: String? {
        guard isFindPresented, findHasTextLayer else { return nil }
        let query = findQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return nil }
        if findSelections.isEmpty { return "0" }
        guard let activeFindIndex else { return "0" }
        return L10n.ArtifactViewer.findMatchOf(
            current: activeFindIndex + 1,
            total: findSelections.count
        )
    }

    var findIsInvalid: Bool {
        guard isFindPresented, findHasTextLayer else { return false }
        let query = findQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !query.isEmpty && findSelections.isEmpty
    }

    var findStatusNote: String { findNote.localizedString }

    /// I-beam `PDFView.currentSelection` (S8-05). Distinct from Find highlights.
    private(set) var userSelectionText = ""
    private(set) var userSelectionPage: Int?

    var hasUserSelection: Bool {
        !userSelectionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var userSelectionLineCount: Int {
        Self.lineCount(in: userSelectionText)
    }

    /// The newest load; a newer one, or `unload()`, drops an older one's result.
    @ObservationIgnored private let loadCall = LatestCall()
    /// The newest text-layer check; a newer load, or `unload()`, drops an older one's answer.
    @ObservationIgnored private let textLayerCall = LatestCall()

    func unload() {
        loadCall.cancel()
        clearLoaded()
        isLoading = false
    }

    /// Test hook: install an in-memory image without going through ``load``. The
    /// raster is `raster` or else the image's own pixels; with neither, nothing installs.
    func installImageForTesting(_ image: NSImage, raster: CGImage? = nil) {
        guard let raster = raster ?? ArtifactRegionCrop.cgImage(from: image) else { return }
        kind = .image
        source = nil
        content = .image(BoundedImageDecode.Decoded(
            raster: raster, image: image, pixelSize: (raster.width, raster.height)
        ))
        emptyReason = .idle
        isLoading = false
        page = 1
        pageCount = 1
        zoom = 1
        resetFindSession()
        clearUserSelection()
    }

    /// Test hook: install an I-beam selection without a live `PDFView`.
    func installUserSelectionForTesting(text: String, page: Int?) {
        setUserSelection(string: text, page: page)
    }

    /// Sole entry point for hosts (composer, future Source sheet, …).
    func load(_ source: ArtifactViewerSource) async {
        loadCall.cancel()
        clearLoaded()
        isLoading = true

        let kind = ArtifactViewerKind.classify(mediaType: source.mediaType)
        self.kind = kind

        guard kind.isRenderableInS706 else {
            emptyReason = (kind == .audio || kind == .video)
                ? .mediaNotYetAvailable
                : .unsupportedKind
            isLoading = false
            return
        }

        guard let url = ProjectFiles.objectURL(
            projectDir: source.projectDir,
            relPath: source.relPath
        ) else {
            emptyReason = .missingFile
            isLoading = false
            return
        }
        self.source = source

        await loadCall.run({
            try await Task.detached(priority: .userInitiated) { () -> Result<ArtifactViewerContent, Error> in
                switch kind {
                case .image:
                    switch BoundedImageDecode.decode(url: url, limits: ImageDecodeLimits(typeIdentifiers: source.typeIdentifiers)) {
                    case .success(let decoded): return .success(.image(decoded))
                    case .failure(.tooLarge): return .failure(ArtifactViewerLoadError.tooLarge)
                    case .failure(.unreadable): return .failure(ArtifactViewerLoadError.decodeFailed)
                    }
                case .pdf:
                    guard let document = PDFDocument(url: url) else {
                        return .failure(ArtifactViewerLoadError.decodeFailed)
                    }
                    return .success(.pdf(document))
                case .audio, .video, .unsupported:
                    return .failure(ArtifactViewerLoadError.decodeFailed)
                }
            }.value.get()
        }, apply: { [weak self] loaded in
            self?.applyLoaded(loaded)
        })
    }

    private func applyLoaded(_ loaded: Result<ArtifactViewerContent, Error>) {
        switch loaded {
        case .success(let content):
            self.content = content
            emptyReason = .idle
            zoom = 1
            switch content {
            case .image:
                page = 1
                pageCount = 1
                findHasTextLayer = true
            case .pdf(let document):
                pageCount = max(document.pageCount, 1)
                page = 1
                // Assume text until the check off the main actor says otherwise.
                findHasTextLayer = true
                if let source = self.source {
                    textLayerCall.start({
                        let work = Task.detached(priority: .utility) {
                            ArtifactViewerModel.documentHasTextLayer(source: source)
                        }
                        return await withTaskCancellationHandler(
                            operation: { await work.value },
                            onCancel: { work.cancel() }
                        )
                    }, apply: { [weak self] result in
                        self?.applyTextLayer(result)
                    })
                }
            }
        case .failure(let error):
            content = nil
            self.source = nil
            emptyReason = (error as? ArtifactViewerLoadError) == .tooLarge ? .imageTooLarge : .loadFailed
        }
        isLoading = false
    }

    /// Only `true` to `false` changes anything: a scan with Find open drops its hits and shows the note.
    private func applyTextLayer(_ result: Result<Bool, Error>) {
        guard case .success(false) = result else { return }
        findHasTextLayer = false
        if isFindPresented {
            runFind(resetToFirst: true)
        }
    }

    /// Returns once the newest text-layer check has answered or been dropped (tests).
    func settleTextLayer() async {
        await textLayerCall.settle()
    }

    /// The web address to open for a link clicked inside the PDF, as Go built it; nil when
    /// Go refuses it or the call fails. Holds no state, so a click after `unload()` still asks.
    func linkToOpen(_ url: URL) async -> URL? {
        URL(engineHref: (try? await store.openHref(address: url.absoluteString)) ?? "")
    }

    func goToPreviousPage() {
        guard supportsPages, page > 1 else { return }
        setPage(page - 1)
    }

    func goToNextPage() {
        guard supportsPages, page < pageCount else { return }
        setPage(page + 1)
    }

    /// Clamps and applies a 1-based page; no-op when pages unsupported, and while a page
    /// is held to any other page.
    func setPage(_ newPage: Int) {
        guard supportsPages else { return }
        let clamped = Self.clampPage(newPage, pageCount: pageCount)
        guard clamped != page else { return }
        if let heldPage, clamped != heldPage { return }
        page = clamped
    }

    /// Goes to the 1-based page, then keeps the viewer there: scroll, swipe, Find and the
    /// page controls cannot move it until a load or ``unload()``. No-op when pages unsupported.
    func hold(page newPage: Int) {
        guard supportsPages else { return }
        heldPage = nil
        setPage(newPage)
        heldPage = page
    }

    func zoomIn() {
        guard supportsSpatialZoom else { return }
        setZoom(zoom + Self.zoomStep)
    }

    func zoomOut() {
        guard supportsSpatialZoom else { return }
        setZoom(zoom - Self.zoomStep)
    }

    func setZoom(_ value: CGFloat) {
        guard supportsSpatialZoom else { return }
        zoom = Self.clampZoom(value)
    }

    static func clampZoom(_ value: CGFloat) -> CGFloat {
        min(max(value, minZoom), maxZoom)
    }

    static func clampPage(_ page: Int, pageCount: Int) -> Int {
        let count = max(pageCount, 1)
        return min(max(page, 1), count)
    }

    func openFind() {
        guard kind == .pdf else { return }
        isFindPresented = true
        runFind(resetToFirst: true)
    }

    func closeFind() {
        isFindPresented = false
        clearFindHits()
    }

    func toggleFind() {
        if isFindPresented {
            closeFind()
        } else {
            openFind()
        }
    }

    func findNext() {
        guard kind == .pdf else { return }
        if findSelections.isEmpty {
            runFind(resetToFirst: true)
            return
        }
        moveFind(delta: 1)
    }

    func findPrevious() {
        guard kind == .pdf else { return }
        if findSelections.isEmpty {
            runFind(resetToFirst: true)
            return
        }
        moveFind(delta: -1)
    }

    /// A copy of the viewer's PDF for a task off the main actor: the object is checked again
    /// (the file may have changed since the viewer opened it) and nothing from the viewer's
    /// own document crosses. Nil when the file is gone or no longer a PDF.
    nonisolated static func taskOwnedPDF(_ source: ArtifactViewerSource) -> PDFDocument? {
        guard let url = ProjectFiles.objectURL(projectDir: source.projectDir, relPath: source.relPath) else {
            return nil
        }
        return PDFDocument(url: url)
    }

    /// Whether any page of the PDF holds text. Reads every page until one does, so it runs
    /// off the main actor and stops when its task is cancelled.
    nonisolated static func documentHasTextLayer(source: ArtifactViewerSource) -> Bool {
        dispatchPrecondition(condition: .notOnQueue(.main))
        guard let document = taskOwnedPDF(source) else { return false }
        for index in 0..<document.pageCount {
            if Task.isCancelled { return false }
            guard let page = document.page(at: index),
                  let string = page.string
            else { continue }
            if !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return true
            }
        }
        return false
    }

    private func clearLoaded() {
        textLayerCall.cancel()
        heldPage = nil
        kind = .unsupported
        content = nil
        source = nil
        emptyReason = .idle
        page = 1
        pageCount = 1
        zoom = 1
        resetFindSession()
        clearUserSelection()
    }

    func setUserSelection(string: String?, page: Int?) {
        let raw = string ?? ""
        if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            clearUserSelection()
            return
        }
        userSelectionText = raw
        userSelectionPage = page
    }

    func clearUserSelection() {
        userSelectionText = ""
        userSelectionPage = nil
    }

    static func lineCount(in text: String) -> Int {
        let lines = text.split(whereSeparator: \.isNewline).filter {
            !$0.trimmingCharacters(in: .whitespaces).isEmpty
        }
        if lines.isEmpty {
            return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 1
        }
        return lines.count
    }

    private func resetFindSession() {
        isFindPresented = false
        findQuery = ""
        findSelections = []
        activeFindIndex = nil
        findNote = .idle
        findActivationID = 0
        findHasTextLayer = true
    }

    private func runFind(resetToFirst: Bool) {
        guard kind == .pdf, let document = pdfDocument else {
            clearFindHits()
            return
        }
        if !findHasTextLayer {
            clearFindHits()
            findNote = .noTextLayer
            return
        }

        let query = findQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            clearFindHits()
            return
        }

        let hits = document.findString(query, withOptions: .caseInsensitive)
        findSelections = hits
        guard !hits.isEmpty else {
            activeFindIndex = nil
            findNote = .noMatches(pageCount: pageCount)
            return
        }

        if resetToFirst || activeFindIndex == nil {
            activateHit(0, wrapped: .none)
            return
        }
        let clamped = min(activeFindIndex ?? 0, hits.count - 1)
        activateHit(clamped, wrapped: .none)
    }

    private func moveFind(delta: Int) {
        guard !findSelections.isEmpty else { return }
        let count = findSelections.count
        let current = activeFindIndex ?? 0
        var index = (current + delta) % count
        if index < 0 { index += count }
        let wrapped: ArtifactFindWrap
        if delta > 0, current + delta >= count {
            wrapped = .first
        } else if delta < 0, current + delta < 0 {
            wrapped = .last
        } else {
            wrapped = .none
        }
        activateHit(index, wrapped: wrapped)
    }

    private func activateHit(_ index: Int, wrapped: ArtifactFindWrap) {
        guard findSelections.indices.contains(index), let document = pdfDocument else { return }
        activeFindIndex = index
        findActivationID += 1
        let previousPage = page
        let selection = findSelections[index]
        if let pageNumber = Self.pageNumber(for: selection, in: document) {
            setPage(pageNumber)
        }
        switch wrapped {
        case .first:
            findNote = .wrappedFirst(page: page)
        case .last:
            findNote = .wrappedLast(page: page)
        case .none:
            let nextIndex = (index + 1) % findSelections.count
            let nextPage = findSelections.indices.contains(nextIndex)
                ? Self.pageNumber(for: findSelections[nextIndex], in: document)
                : nil
            let nextMatchPage = (nextPage != page) ? nextPage : nil
            findNote = .match(
                page: page,
                jumped: page != previousPage,
                nextMatchPage: nextMatchPage
            )
        }
    }

    private func clearFindHits() {
        findSelections = []
        activeFindIndex = nil
        findActivationID += 1
        if findHasTextLayer {
            findNote = .idle
        }
    }

    static func pageNumber(for page: PDFPage, in document: PDFDocument) -> Int? {
        let index = document.index(for: page)
        guard index != NSNotFound else { return nil }
        return index + 1
    }

    private static func pageNumber(for selection: PDFSelection, in document: PDFDocument) -> Int? {
        guard let pdfPage = selection.pages.first else { return nil }
        return pageNumber(for: pdfPage, in: document)
    }

}

/// Status line under the PDF Find field (S8-04).
enum ArtifactFindNote: Equatable {
    case idle
    case noTextLayer
    case noMatches(pageCount: Int)
    case match(page: Int, jumped: Bool, nextMatchPage: Int?)
    case wrappedFirst(page: Int)
    case wrappedLast(page: Int)

    var localizedString: String {
        switch self {
        case .idle:
            return ""
        case .noTextLayer:
            return L10n.string(L10n.ArtifactViewer.findNoteNoTextLayer)
        case .noMatches(let pageCount):
            return L10n.ArtifactViewer.findNoteNoMatches(pageCount: pageCount)
        case .match(let page, let jumped, let nextMatchPage):
            var parts: [String] = []
            if jumped {
                parts.append(L10n.ArtifactViewer.findNoteJumped(page: page))
            }
            if let nextMatchPage {
                parts.append(L10n.ArtifactViewer.findNoteNextPage(page: nextMatchPage))
            }
            return parts.joined(separator: " ")
        case .wrappedFirst(let page):
            return L10n.ArtifactViewer.findNoteWrappedFirst(page: page)
        case .wrappedLast(let page):
            return L10n.ArtifactViewer.findNoteWrappedLast(page: page)
        }
    }
}

private enum ArtifactFindWrap {
    case none, first, last
}

private enum ArtifactViewerLoadError: Error {
    case decodeFailed
    case tooLarge
}
