import AppKit
import Foundation

/// One rendered cut: the bitmap Save reuses and the image the preview draws.
struct DepictionCut {
    let cgImage: CGImage
    let image: NSImage
}

/// What a cut depends on: the file, how the viewer holds it, the page and the region.
struct DepictionCutKey: Equatable, Sendable {
    let artifactID: String?
    let kind: ArtifactViewerKind
    let page: Int?
    let region: ArtifactRegionDraft
}

/// What the depiction preview shows, read from stored values only.
enum DepictionPreviewState: Equatable {
    case none
    /// The viewer is still loading the file, so nothing can be cut yet.
    case waiting
    /// The viewer holds nothing that can be cut (missing, unreadable, unsupported).
    case unavailable
    case cutting
    case cut(NSImage)
    /// The cut ran and failed.
    case failed
    case saved(relPath: String)
}

/// Whether the viewer can cut a region now: the one value the caption and the
/// preview read.
enum DepictionCutAvailability: Equatable {
    case ready
    /// The viewer is still loading the file.
    case loading
    /// The viewer holds nothing that can be cut (missing, unreadable, unsupported).
    case unavailable
}

/// What the depiction caption says, first match wins: the order; each host words and tones it.
enum DepictionCaptionState: Equatable {
    case needsPage
    case cannotCut
    case cutFailed
    case hidden
    case empty
    case redrawn
    case box

    var text: LocalizedStringResource {
        switch self {
        case .needsPage: L10n.CitationComposer.depictionCaptionNeedsPage
        case .cannotCut: L10n.CitationComposer.depictionCaptionCannotCut
        case .cutFailed: L10n.CitationComposer.depictionCaptionCutFailed
        case .hidden: L10n.CitationComposer.depictionCaptionHidden
        case .empty: L10n.CitationComposer.depictionCaptionEmpty
        case .redrawn: L10n.CitationComposer.depictionCaptionRedrawn
        case .box: L10n.CitationComposer.depictionCaptionBox
        }
    }

    var isWarning: Bool { self == .cutFailed }
}

/// The region could not be cut from the open file, or its image could not be written.
struct DepictionRenderFailed: Error {}

/// How the PDF page rule treats a depiction region drawn now.
enum DepictionPageCheck: Equatable {
    case ok
    case needsPage
    case wrongPage(Int)
    case stampViewerPage
}

/// What drawing a region asks of its host: the Citation page to stamp first
/// (an unsaved PDF Citation with no page) and the draft with the region set.
/// The host stamps, then writes the draft when present. A refused region keeps
/// the stamp and has no draft.
struct DepictionCommit: Equatable {
    var stampCitationPage: Int?
    var draft: DepictionValueDraft?
}

/// Everything a host tells ``DepictionDrawing`` about the picture being drawn,
/// and the rules that need no viewer. One value per host: the Citation
/// composer builds it from its dialog, a card row from its Citation. Never nil;
/// `draft` is nil when no picture dialog is open, so the page rule can be read
/// before a draft exists.
struct DepictionDrawingInput: Equatable {
    /// The open picture's draft; nil when no picture dialog is open.
    var draft: DepictionValueDraft?
    /// The saved draft an edit started from; non-nil means an edit of a saved picture.
    var savedDraft: DepictionValueDraft?
    /// The Citation's page: the saved one on a saved Citation, else the unsaved one.
    var citationPage: Int?
    /// The Citation's own region, from the same locator as `citationPage`.
    var citationRegion: ArtifactRegionDraft?
    var citationIsSaved: Bool
    var artifactID: String?
    /// Locator capabilities from the Artifact's media type, so they hold while
    /// the viewer is still loading.
    var capabilities: ArtifactLocatorCapabilities
    /// The host forbids drawing now (a transcription is running).
    var isBlocked: Bool

    /// How the PDF page rule treats a region drawn with the viewer on `viewerPage`.
    func pageCheck(viewerPage: Int) -> DepictionPageCheck {
        guard capabilities.supportsPageLocator else { return .ok }
        if let page = citationPage {
            return viewerPage == page ? .ok : .wrongPage(page)
        }
        return citationIsSaved ? .needsPage : .stampViewerPage
    }

    /// A saved PDF Citation with no page cannot take a region.
    var needsPage: Bool {
        if case .needsPage = pageCheck(viewerPage: 0) { return true }
        return false
    }

    /// The rectangle around the Citation's own region, when it has a valid one.
    var citationBoundingRegion: ArtifactRegionDraft? {
        guard let region = citationRegion, region.isValid else { return nil }
        return region.boundingRectangle
    }

    /// True when the open edit has a region unlike the saved one.
    var isRedrawn: Bool {
        draft.map { $0.isRedrawn(from: savedDraft) } ?? false
    }

    /// The title of the button that sets the region to the whole file: a page
    /// on a PDF, a photo otherwise.
    var wholeFileTitle: LocalizedStringResource {
        capabilities.supportsPageLocator
            ? L10n.CitationComposer.depictionUseWholePage
            : L10n.CitationComposer.depictionUseWholePhoto
    }
}

extension DepictionDrawingInput {
    /// The input for a host that holds a Citation: its locator gives the page and the
    /// region, its Artifact the capabilities, which hold while the viewer is still loading.
    init(
        locator: CitationLocatorDraft,
        citationIsSaved: Bool,
        artifact: CatalogArtifact?,
        draft: DepictionValueDraft?,
        savedDraft: DepictionValueDraft?,
        isBlocked: Bool
    ) {
        self.init(
            draft: draft,
            savedDraft: savedDraft,
            citationPage: locator.page,
            citationRegion: locator.region,
            citationIsSaved: citationIsSaved,
            artifactID: artifact?.id,
            capabilities: (artifact?.viewerKind ?? .unsupported).locatorCapabilities,
            isBlocked: isBlocked
        )
    }
}

/// Drawing a picture (a likeness, event picture or place picture): the preview,
/// the cut cache, the caption, and the temporary image sent with a save. The
/// host owns the draft and the Citation; it builds a ``DepictionDrawingInput``,
/// hands it over with ``attach(read:)``, applies the ``DepictionCommit`` that
/// ``commit(_:)`` returns, and saves through ``withSaveInput(for:perform:)``.
@MainActor @Observable
final class DepictionDrawing {
    /// A picture is drawn as a rectangle, so the tools offer it alone.
    static let regionTools: [ArtifactRegionTool] = [.rectangle]

    let viewer: ArtifactViewerModel
    var previewMemo = Memo<DepictionCutKey, DepictionCut?>()

    @ObservationIgnored private var read: (@MainActor () -> DepictionDrawingInput)?

    init(viewer: ArtifactViewerModel) {
        self.viewer = viewer
    }

    /// Sets the host's read; the host calls it last in its `init`. Tracking
    /// comes from the host state the closure reads.
    func attach(read: @escaping @MainActor () -> DepictionDrawingInput) {
        self.read = read
    }

    /// What drawing reads before the host attaches: nothing open, nothing allowed.
    static let unattachedInput = DepictionDrawingInput(
        draft: nil,
        savedDraft: nil,
        citationPage: nil,
        citationRegion: nil,
        citationIsSaved: false,
        artifactID: nil,
        capabilities: .none,
        isBlocked: true
    )

    var input: DepictionDrawingInput { read?() ?? Self.unattachedInput }

    var captionState: DepictionCaptionState {
        let input = input
        let draft = input.draft
        if input.needsPage { return .needsPage }
        if cutAvailability == .unavailable { return .cannotCut }
        if previewState == .failed { return .cutFailed }
        if draft?.regionHidden == true { return .hidden }
        if draft?.hasRegion != true { return .empty }
        if input.savedDraft != nil, input.isRedrawn { return .redrawn }
        return .box
    }

    /// The viewer holds something ``ArtifactRegionCrop`` can cut, on the page a
    /// depiction is drawn on. The one can-cut predicate.
    var canCut: Bool {
        ArtifactRegionCrop.snapshot(viewer, page: input.citationPage ?? viewer.page) != nil
    }

    /// ``canCut``, told apart from a viewer that is still loading.
    var cutAvailability: DepictionCutAvailability {
        if canCut { return .ready }
        return viewer.isLoading ? .loading : .unavailable
    }

    /// The open draft has a region and sends a new image with its save: the one
    /// "this draft needs a new image" rule.
    private var needsCut: Bool {
        guard let draft = input.draft, draft.hasRegion else { return false }
        return unchangedImagePath == nil
    }

    /// The preview cannot yield an image to save yet or at all, so Save waits.
    var imageBlocksSave: Bool {
        guard input.draft != nil else { return false }
        switch previewState {
        case .waiting, .unavailable, .failed: return true
        default: return false
        }
    }

    /// The saved image path of an edit whose region is unchanged (empty when Go
    /// hid an unreadable image); nil otherwise. An unchanged edit sends no new
    /// image, so it never cuts.
    private var unchangedImagePath: String? {
        let input = input
        guard input.savedDraft != nil, !input.isRedrawn,
              let draft = input.draft, draft.hasRegion
        else { return nil }
        return draft.imageRelPath
    }

    /// What a cut of this draft depends on; nil when the draft has no region.
    private func cutKey(for draft: DepictionValueDraft) -> DepictionCutKey? {
        guard draft.hasRegion, let region = draft.locator.region else { return nil }
        return DepictionCutKey(
            artifactID: input.artifactID,
            kind: viewer.kind,
            page: draft.locator.page,
            region: region
        )
    }

    /// The key of the cut the preview needs now; nil when it needs none.
    var previewKey: DepictionCutKey? {
        guard needsCut, canCut, let draft = input.draft else { return nil }
        return cutKey(for: draft)
    }

    /// The key of a cut that is waiting to run; nil when none is. A failed cut
    /// is nil until ``commit(_:)`` clears its memo, which makes this the key
    /// again, so the view's `.task(id:)` restarts with no help from it.
    var pendingCutKey: DepictionCutKey? {
        previewState == .cutting ? previewKey : nil
    }

    /// What the preview shows, derived from stored values so `body` never cuts.
    var previewState: DepictionPreviewState {
        if let path = unchangedImagePath {
            return path.isEmpty ? .none : .saved(relPath: path)
        }
        guard needsCut else { return .none }
        switch cutAvailability {
        case .loading: return .waiting
        case .unavailable: return .unavailable
        case .ready: break
        }
        guard let key = previewKey else { return .none }
        // A stored nil is a cut that failed for this key.
        guard let stored = previewMemo.value(for: key) else { return .cutting }
        if let cut = stored { return .cut(cut.image) }
        return .failed
    }

    /// What Draw may start: a draft is open and nothing blocks it. The one rule
    /// for setting a depiction region: Draw, the two region buttons and the
    /// composer's `prepareDepictionRegion()` read it, and the Tab order reads
    /// ``drawBlocked``.
    var canStartDrawing: Bool {
        input.draft != nil && !drawBlocked
    }

    /// What keeps Draw from starting whatever the draft: the host's block (a
    /// transcription in flight), a PDF Citation saved with no page, or a file
    /// the viewer cannot cut. The Tab order reads this alone because the
    /// Property may not be committed to the draft yet.
    var drawBlocked: Bool { input.isBlocked || input.needsPage || !canCut }

    /// The cut of a draft's region from the open file, shared by the preview and
    /// Save. The result is stored only while the draft is still the one on screen.
    func image(for draft: DepictionValueDraft) async -> CGImage? {
        guard let key = cutKey(for: draft), let region = draft.locator.region else { return nil }
        if let stored = previewMemo.value(for: key) { return stored?.cgImage }
        let rendered = await ArtifactRegionCrop.render(viewer, page: draft.locator.page, region: region)
        if previewKey == key {
            previewMemo.store(
                rendered.map { DepictionCut(cgImage: $0, image: NSImage(cgImage: $0, size: .zero)) },
                for: key
            )
        }
        return rendered
    }

    /// Cuts the preview for the current draft when it needs one.
    func renderPreview() async {
        guard previewKey != nil, let draft = input.draft else { return }
        _ = await image(for: draft)
    }

    /// The region commit for the open draft, through the page rule. Writes
    /// nothing: the host stamps the Citation page first, then writes the draft.
    func commit(_ region: ArtifactRegionDraft) -> DepictionCommit {
        let input = input
        guard var draft = input.draft, !input.isBlocked else {
            return DepictionCommit(stampCitationPage: nil, draft: nil)
        }
        var stamp: Int?
        switch input.pageCheck(viewerPage: viewer.page) {
        case .ok:
            break
        case .needsPage, .wrongPage:
            return DepictionCommit(stampCitationPage: nil, draft: nil)
        case .stampViewerPage:
            stamp = viewer.page
        }
        guard draft.locator.setRegion(
            region,
            capabilities: input.capabilities,
            viewerPage: viewer.page
        ) else { return DepictionCommit(stampCitationPage: stamp, draft: nil) }
        if let entry = previewMemo.entry, entry.value == nil { previewMemo = Memo() }
        return DepictionCommit(stampCitationPage: stamp, draft: draft)
    }

    /// Cuts the drawn region to a temporary PNG, runs `perform` with it, and
    /// removes the file whether `perform` succeeds or throws. The cut comes
    /// first so a failed render creates nothing.
    func withSaveInput<T>(
        for draft: DepictionValueDraft,
        perform: (CatalogDepictionValueInput) async throws -> T
    ) async throws -> T {
        guard let rendered = await image(for: draft)
        else { throw DepictionRenderFailed() }
        let url: URL
        do {
            url = try await Task.detached { try ArtifactRegionCrop.writeTemporaryPNG(rendered) }.value
        } catch {
            throw DepictionRenderFailed()
        }
        defer { try? FileManager.default.removeItem(at: url) }
        return try await perform(
            CatalogDepictionValueInput(
                regionJSON: draft.locator.encodeJSON(),
                imagePath: url.path
            )
        )
    }
}
