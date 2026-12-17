import AppKit
import SwiftUI

/// Where a gallery stands while one picture is shown: the tile, its position and its neighbours (S13-15
/// D-2). A pure value over the tiles: the position is read from the shown id, never stored, and
/// stepping does not wrap.
struct ConclusionPictureStep: Equatable {
    let tiles: [ConclusionDetailPicture]
    /// Position of the shown tile in `tiles`.
    let index: Int

    /// The step showing `id`; nil when no tile has it.
    init?(tiles: [ConclusionDetailPicture], showing id: String) {
        guard let index = tiles.firstIndex(where: { $0.id == id }) else { return nil }
        self.tiles = tiles
        self.index = index
    }

    var tile: ConclusionDetailPicture { tiles[index] }
    var count: Int { tiles.count }
    var previousID: String? { index > 0 ? tiles[index - 1].id : nil }
    var nextID: String? { index + 1 < tiles.count ? tiles[index + 1].id : nil }
    /// The files whose decodes the viewer holds, by file and page: for the shown tile and its two
    /// neighbours (S13-15 F-15), the whole photo or page when it has one and the crop (page 0) when it
    /// has one. Tiles cut from one photo, or one page of a PDF, share it, so they hold one decode
    /// (S20-31 D-8, S20-32 D-6).
    var heldFiles: Set<ConclusionPictureImage.HeldFile> {
        let held = [index - 1, index, index + 1].filter { tiles.indices.contains($0) }.map { tiles[$0] }
        return Set(held.flatMap { tile in
            [tile.whole?.heldFile, ConclusionPictureImage.HeldFile(relPath: tile.imageRelPath, page: 0)]
        }.compactMap { $0 }.filter { !$0.relPath.isEmpty })
    }
}

/// Which picture the viewer shows: the picture's id, resolved against the live tiles on every draw, so the
/// viewer follows its gallery across a page refresh (S13-15 D-3). The `Identifiable.id` is constant, so
/// stepping never presents the sheet again.
struct ConclusionPictureViewerItem: Identifiable, Equatable {
    let id = "viewer"
    var shownID: String

    /// This item against a changed gallery: the same picture while it is still there, else the one now
    /// at its old position (the new last when it was last), else nil when the gallery is empty.
    func resolved(from old: [ConclusionDetailPicture], in new: [ConclusionDetailPicture]) -> Self? {
        guard !new.isEmpty else { return nil }
        if new.contains(where: { $0.id == shownID }) { return self }
        let position = old.firstIndex { $0.id == shownID } ?? 0
        var moved = self
        moved.shownID = new[min(position, new.count - 1)].id
        return moved
    }
}

/// What the viewer's image area shows (S13-15 D-6). The sizes are the file's pixel sizes as shown (turned for
/// EXIF), so the frame follows the panel's width and the pane's height. Each state past `waiting` carries
/// the id of the tile it was loaded for, so a stale one never draws under another tile's counter.
enum ConclusionPictureImage {
    /// A load is starting or running: an empty band, with a spinner once the load is slow.
    case waiting
    /// The full image: the whole photo or page with the likeness's normalized box, or the crop with none.
    case decoded(String, NSImage, CGSize, outline: CGRect?)
    /// No file, or one the decode refused: the kind's mark.
    case refused(String)

    /// This state for the tile `id`; `waiting` while it belongs to another tile.
    func shown(for id: String) -> Self {
        switch self {
        case .waiting: self
        case .decoded(let owner, _, _, _), .refused(let owner):
            owner == id ? self : .waiting
        }
    }

    /// A file the viewer holds a decode of: its path, and the page drawn from it (0 for a photo or a crop).
    struct HeldFile: Hashable {
        var relPath: String
        var page: Int
    }

    /// One decode the viewer holds, by file and page: a decoded photo or page with its pixel size as
    /// shown, or the refusal of that file, so a refused photo is not retried while held (S20-31 D-8).
    enum Held {
        case image(NSImage, CGSize)
        case refused
    }

    /// What the viewer does next for a tile.
    enum Next {
        case show(NSImage, CGSize, outline: CGRect?)
        case decodeWhole(ConclusionWholePicture)
        case decodeCrop(String)
        case refused
    }

    /// What a tile shows given the decodes held: its whole photo or page outlined when it has one that
    /// decoded, else its crop; the view to decode when the one it wants is not held. A refused whole view
    /// falls back to the crop; an empty crop path counts as refused.
    static func next(for tile: ConclusionDetailPicture, held: [HeldFile: Held]) -> Next {
        func crop() -> Next {
            let path = tile.imageRelPath
            guard !path.isEmpty else { return .refused }
            switch held[HeldFile(relPath: path, page: 0)] {
            case .image(let image, let pixels): return .show(image, pixels, outline: nil)
            case .refused: return .refused
            case nil: return .decodeCrop(path)
            }
        }
        guard let whole = tile.whole else { return crop() }
        switch held[whole.heldFile] {
        case .image(let image, let pixels): return .show(image, pixels, outline: whole.outline)
        case .refused: return crop()
        case nil: return .decodeWhole(whole)
        }
    }

    /// One page of a PDF drawn whole (1-based `page`), as the decode of a photo is: the page at its pixel
    /// size, or a refusal when the file is not a PDF or has no such page. Runs on any thread (S20-32 D-7).
    nonisolated static func pageDecode(
        _ source: ArtifactViewerSource, page: Int
    ) -> Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal> {
        guard page >= 1, let image = ArtifactRegionCrop.wholePage(source: source, pageIndex: page - 1) else {
            return .failure(.unreadable)
        }
        return .success(BoundedImageDecode.Decoded(
            raster: image,
            image: NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height)),
            pixelSize: (image.width, image.height)
        ))
    }

    /// Height of the image band on the board, at Regular and at Wide.
    private static func boardHeight(_ widthClass: PVWidthClass) -> CGFloat {
        widthClass == .wide ? 950 : 440
    }

    /// The least the image band is drawn.
    static let minBandHeight: CGFloat = 320
    /// What the panel's other rows (title, record, footer) are allowed of the pane's height.
    static let chromeAllowance: CGFloat = 320

    /// The image band's height: the board's, less what a short pane lacks after the chrome's allowance.
    static func bandHeight(widthClass: PVWidthClass, paneHeight: CGFloat) -> CGFloat {
        min(boardHeight(widthClass), max(minBandHeight, paneHeight - chromeAllowance))
    }

    /// The image's frame: half its pixels in points (a small crop is not blown up), fitted inside the
    /// band's middle column and the band's height less its 20pt of padding above and below, with the aspect kept.
    static func frame(pixelWidth: CGFloat, pixelHeight: CGFloat, widthClass: PVWidthClass, bandHeight: CGFloat) -> CGSize {
        guard pixelWidth > 0, pixelHeight > 0 else { return .zero }
        let panelWidth = PVProvenanceColumns(widthClass: widthClass).panelWidth
        let availableWidth = panelWidth - 2 * PVPanelMetrics.bodyInset - 2 * stepColumn
        let availableHeight = bandHeight - 2 * PVSpacing.space7
        let wanted = CGSize(width: pixelWidth / 2, height: pixelHeight / 2)
        let scale = min(1, availableWidth / wanted.width, availableHeight / wanted.height)
        return CGSize(width: wanted.width * scale, height: wanted.height * scale)
    }

    /// Whether the pointer at `pointer` (in an area of size `area`) is over the photo or page `photo` points
    /// big, centred in that area; false with no pointer (S20-31 D-11: the photo or page counts, the band beside it does not).
    static func isPointer(_ pointer: CGPoint?, over photo: CGSize, centredIn area: CGSize) -> Bool {
        guard let pointer else { return false }
        let rect = CGRect(
            x: (area.width - photo.width) / 2, y: (area.height - photo.height) / 2,
            width: photo.width, height: photo.height
        )
        return rect.contains(pointer)
    }

    /// Width of the previous and next columns on either side of the image.
    static let stepColumn: CGFloat = 56
}

/// A keyboard stop in the viewer: the image band, or one of the two step buttons.
private enum ViewerStop: Hashable {
    case image
    case previous
    case next
}

/// The likeness viewer: one picture large, stepping through the gallery, with its provenance record, Use as
/// the lead, and a way to close (S13-15). Kind-blind: it takes the gallery's words and the kind's copy, and
/// names no navigation type. Present it through `pvSheet`; it closes itself through `\.pvSheetClose`.
struct ConclusionPictureViewer: View {
    let projectDir: String
    let pageIdentifier: String
    let gallery: ConclusionDetailGallery
    let viewer: ConclusionDetailGallery.ViewerCopy
    @Bindable var lead: ConclusionLeadModel
    let step: ConclusionPictureStep
    let widthClass: PVWidthClass
    let paneHeight: CGFloat
    let show: (String) -> Void
    let open: (PVProvenanceSheetContent.Record, PVProvenanceLink) -> Void

    @Environment(\.pvSheetClose) private var sheetClose
    @Environment(\.pvSheetToasts) private var sheetToasts
    @State private var image: ConclusionPictureImage = .waiting
    /// Set once a load has taken 250 ms, so a quick decode shows no spinner and stepping does not flash.
    @State private var showsSpinner = false
    /// The decodes of the shown tile and its neighbours, by file and page; every other one is dropped on a step.
    @State private var held: [ConclusionPictureImage.HeldFile: ConclusionPictureImage.Held] = [:]
    @State private var decodeTask: Task<Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal>, Never>?
    /// Where the pointer rests in the image area, nil when it is outside; the outline shows while it is
    /// over the fitted photo or page (not the band beside it), so it survives a step under a resting pointer.
    @State private var pointer: CGPoint?
    @State private var imageAreaSize: CGSize = .zero
    @FocusState private var focus: ViewerStop?

    private var columns: PVProvenanceColumns {
        PVProvenanceColumns(showsReadAs: false, widthClass: widthClass)
    }

    private var bandHeight: CGFloat {
        ConclusionPictureImage.bandHeight(widthClass: widthClass, paneHeight: paneHeight)
    }

    private var identifier: String { "\(pageIdentifier).viewer" }

    var body: some View {
        PVPanel(
            title: Text(verbatim: viewer.title).accessibilityHeading(.h1),
            width: columns.panelWidth
        ) {
            VStack(alignment: .leading, spacing: PVSpacing.space6) {
                band
                record
            }
        } footer: {
            footer
        } titleAccessory: {
            titleAccessory
        }
        .onKeyPress(.leftArrow) { move(to: step.previousID) }
        .onKeyPress(.rightArrow) { move(to: step.nextID) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
        .onAppear {
            lead.viewerOpened(toasts: sheetToasts)
            FocusClaim.claim($focus, .image)
        }
        .onDisappear { lead.viewerClosed() }
        .onChange(of: step) { reclaimFocusIfStranded() }
        .task(id: step.tile.id) { await load() }
        .task(id: step.tile.id) {
            showsSpinner = false
            do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            showsSpinner = true
        }
    }

    // MARK: Title row

    private var titleAccessory: some View {
        HStack(spacing: PVSpacing.space4) {
            Spacer(minLength: 0)
            if step.count > 1 {
                Text(verbatim: L10n.DesignSystem.selectOptionPosition(current: step.index + 1, count: step.count))
                    .font(PVFont.mono(size: PVTypeScale.bodySmall))
                    .foregroundStyle(PVColor.textSecondary)
                    .accessibilityHidden(true)
                    .accessibilityIdentifier("\(identifier).counter")
            }
            PVIconButton(.dismiss, label: viewer.close, size: .md) { sheetClose() }
                .accessibilityIdentifier("\(identifier).close")
        }
    }

    // MARK: Image band

    private var band: some View {
        HStack(spacing: 0) {
            stepColumn {
                PVIconButton(.chevronBack, label: viewer.previous, size: .lg) {
                    if let id = step.previousID { show(id) }
                }
                .focused($focus, equals: .previous)
                .disabled(step.previousID == nil)
                .accessibilityIdentifier("\(identifier).previous")
            }
            imageArea
            stepColumn {
                PVIconButton(.chevronForward, label: viewer.next, size: .lg) {
                    if let id = step.nextID { show(id) }
                }
                .focused($focus, equals: .next)
                .disabled(step.nextID == nil)
                .accessibilityIdentifier("\(identifier).next")
            }
        }
        .frame(height: bandHeight)
        .frame(maxWidth: .infinity)
        .background(PVColor.surfaceSunken)
        .clipShape(RoundedRectangle(cornerRadius: PVRadius.sm))
        .overlay {
            RoundedRectangle(cornerRadius: PVRadius.sm).stroke(PVColor.borderSubtle, lineWidth: 1)
        }
    }

    /// One of the two columns beside the image; a gallery of one leaves them empty so the image keeps its cap.
    private func stepColumn<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ZStack {
            if step.count > 1 { content() }
        }
        .frame(width: ConclusionPictureImage.stepColumn)
        .frame(maxHeight: .infinity)
    }

    /// The photo or page draws its focus ring, and the outline with it, only where macOS shows focus on every
    /// control (System Settings, Keyboard navigation); the photo or page takes focus on every open (S20-31 D-10).
    private var focusVisible: Bool {
        focus == .image && NSApp.isFullKeyboardAccessEnabled
    }

    private var imageArea: some View {
        ZStack { imageContent }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.vertical, PVSpacing.space7)
            .contentShape(Rectangle())
            .onGeometryChange(for: CGSize.self) { $0.size } action: { imageAreaSize = $0 }
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): pointer = point
                case .ended: pointer = nil
                }
            }
            .focusable()
            .focusEffectDisabled()
            .focused($focus, equals: .image)
            .pvFocusRing(focusVisible, cornerRadius: PVRadius.sm)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: step.tile.viewerLabel))
            .accessibilityValue(spokenValue)
            .accessibilityAddTraits(.isImage)
            .pvAnnounce(step.tile.viewerLabel)
            .accessibilityIdentifier("\(identifier).image")
    }

    /// "Image unavailable" when refused, "Whole page the likeness was cut from" or "Whole photo the
    /// likeness was cut from" when the whole view shows, empty for the crop and while waiting (S20-31
    /// D-12, S20-32 D-8).
    private var spokenValue: Text {
        switch image.shown(for: step.tile.id) {
        case .refused: Text(L10n.Conclusions.likenessViewerImageUnavailable)
        case .decoded(_, _, _, .some): Text(step.tile.whole?.spokenValue ?? L10n.Conclusions.likenessViewerWholePhoto)
        case .decoded, .waiting: Text(verbatim: "")
        }
    }

    @ViewBuilder
    private var imageContent: some View {
        switch image.shown(for: step.tile.id) {
        case .waiting:
            if showsSpinner { ProgressView().controlSize(.small) }
        case .decoded(_, let decoded, let pixels, let outline):
            let frame = fitted(pixels)
            Image(nsImage: decoded)
                .resizable()
                .scaledToFit()
                .frame(width: frame.width, height: frame.height)
                .overlay(alignment: .topLeading) {
                    if let outline, focusVisible || ConclusionPictureImage.isPointer(pointer, over: frame, centredIn: imageAreaSize) {
                        Rectangle()
                            .path(in: ArtifactRegionGeometry.documentRect(
                                normalized: outline, imageRect: CGRect(origin: .zero, size: frame)
                            ))
                            .stroke(PVColor.accent, lineWidth: 2)
                            .allowsHitTesting(false)
                    }
                }
        case .refused:
            CachedThumbnail(
                projectDir: projectDir,
                relPath: "",
                size: 160,
                fallbackMark: gallery.fallbackMark,
                fallbackColors: gallery.fallbackColors
            )
        }
    }

    private func fitted(_ pixels: CGSize) -> CGSize {
        ConclusionPictureImage.frame(
            pixelWidth: pixels.width, pixelHeight: pixels.height, widthClass: widthClass, bandHeight: bandHeight
        )
    }

    // MARK: Record and footer

    private var record: some View {
        VStack(spacing: 0) {
            PVDivider(color: PVColor.borderDefault)
            PVProvenanceRecordRow(
                record: PVProvenanceSheetContent.Record(outcome: step.tile.outcome, in: nil),
                columns: columns,
                idPrefix: "\(identifier).record",
                open: { record, link in sheetClose { open(record, link) } }
            )
            PVDivider(color: PVColor.borderSubtle)
        }
    }

    @ViewBuilder
    private var footer: some View {
        HStack {
            Spacer(minLength: 0)
            if let choose = gallery.choose, step.tile.isLead {
                PVBadge(choose.badge, tone: .accent, icon: .photo)
                    .accessibilityIdentifier("\(identifier).leadBadge")
            } else if let choose = gallery.choose {
                PVButton(choose.useAs, variant: .primary, loading: lead.savingID == step.tile.id) {
                    Task {
                        _ = await lead.choose(step.tile, copy: choose)
                        FocusClaim.claim($focus, .image)
                    }
                }
                .disabled(lead.isSaving)
                .accessibilityLabel(step.tile.useAsLabel)
                .accessibilityIdentifier("\(identifier).useAsLead")
            }
        }
        // The badge is shorter than the button; holding the button's height keeps the sheet still when a
        // step passes the lead picture.
        .frame(minHeight: PVControlSize.md.height)
    }

    // MARK: Behavior

    private func move(to id: String?) -> KeyPress.Result {
        if let id { show(id) }
        return .handled
    }

    /// After a step, or a change of the gallery's size, the keyboard stays in the viewer: a focused step
    /// button that is now disabled or gone, or no focus at all, hands it to the image.
    private func reclaimFocusIfStranded() {
        let stranded = (focus == .previous && step.previousID == nil) || (focus == .next && step.nextID == nil)
        if focus == nil || stranded { FocusClaim.claim($focus, .image) }
    }

    /// Loads the shown picture, then its neighbours' ahead of a step. A held picture shows at once; any
    /// other waits 120 ms, so a step more than 120 ms later cancels the wait before any file opens, and
    /// shows nothing (never a held crop) while its whole photo or page decodes. One decode is in flight
    /// (`decodeTask`), and a step cancels a prefetch not yet started (S13-15 D-5, F-3, F-15; S20-31 D-8).
    private func load() async {
        let step = step
        let tile = step.tile
        held = held.filter { step.heldFiles.contains($0.key) }
        var next = ConclusionPictureImage.next(for: tile, held: held)
        if case .show = next {
        } else {
            image = .waiting
            do { try await Task.sleep(for: .milliseconds(120)) } catch { return }
            guard let resolved = await resolve(tile) else { return }
            next = resolved
        }
        switch next {
        case .show(let shown, let pixels, let outline): image = .decoded(tile.id, shown, pixels, outline: outline)
        default: image = .refused(tile.id)
        }
        await prefetch(step)
    }

    private func prefetch(_ step: ConclusionPictureStep) async {
        for id in [step.nextID, step.previousID].compactMap({ $0 }) {
            guard let tile = step.tiles.first(where: { $0.id == id }) else { continue }
            if await resolve(tile) == nil { return }
        }
    }

    /// What the tile shows, decoding and holding each file `next(for:held:)` names until it can show or
    /// refuses; nil when this task was cancelled first.
    private func resolve(_ tile: ConclusionDetailPicture) async -> ConclusionPictureImage.Next? {
        let projectDir = projectDir
        while true {
            switch ConclusionPictureImage.next(for: tile, held: held) {
            case .decodeWhole(let whole):
                let source = whole.file.viewerSource(projectDir: projectDir)
                let page = whole.page
                let work: @Sendable () -> Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal>
                if page == 0 {
                    work = Self.rasterDecode(
                        projectDir: projectDir, relPath: source.relPath,
                        limits: .artifact(typeIdentifiers: source.typeIdentifiers)
                    )
                } else {
                    work = { ConclusionPictureImage.pageDecode(source, page: page) }
                }
                guard let done = await decode(work) else { return nil }
                held[whole.heldFile] = done
            case .decodeCrop(let path):
                let work = Self.rasterDecode(projectDir: projectDir, relPath: path, limits: ThumbnailDecodePolicy.limits)
                guard let done = await decode(work) else { return nil }
                held[ConclusionPictureImage.HeldFile(relPath: path, page: 0)] = done
            case let settled:
                return settled
            }
        }
    }

    /// The bounded decode of the object at `relPath`; refused when the object cannot be opened.
    private static func rasterDecode(
        projectDir: String, relPath: String, limits: ImageDecodeLimits
    ) -> @Sendable () -> Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal> {
        {
            guard let url = ProjectFiles.objectURL(projectDir: projectDir, relPath: relPath) else { return .failure(.unreadable) }
            return BoundedImageDecode.decode(url: url, limits: limits)
        }
    }

    /// One decode (a photo's or a page's `work`), after the one in flight ends: the image with its pixel
    /// size as shown, or its refusal; nil when this task was cancelled before the file opened or while
    /// it decoded.
    private func decode(
        _ work: @escaping @Sendable () -> Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal>
    ) async -> ConclusionPictureImage.Held? {
        _ = await decodeTask?.value
        guard !Task.isCancelled else { return nil }
        let task = Task.detached(priority: .userInitiated, operation: work)
        decodeTask = task
        let result = await task.value
        guard !Task.isCancelled else { return nil }
        switch result {
        case .success(let done):
            return .image(done.image, CGSize(width: done.pixelSize.width, height: done.pixelSize.height))
        case .failure:
            return .refused
        }
    }
}

#if DEBUG
#Preview("Viewer, no image") {
    let outcome = CatalogReconcilerOutcome(
        observationID: "o1", observationRef: "OBS-1", reason: .kept, valueRank: 1, deniedByObservationID: "",
        recorded: .none, subjectID: "s1", subjectRef: "CPR-1", citationID: "c1", sourceID: "src1",
        sourceTitle: "Hamburger Adressbuch 1861", credibilityKey: "", transcriptionUncertain: false,
        artifactLabel: "Volume 3", citationLabel: "Entry 214", artifactPage: 23, pageLabel: "23"
    )
    let tiles = (1...3).map { number in
        var tile = ConclusionDetailPicture(
            imageRelPath: "", outcome: outcome, isLead: number == 1,
            accessibilityLabel: "Likeness", useAsLabel: "Use as portrait", chosenToastBody: "",
            viewerLabel: L10n.Conclusions.likenessViewerLabel(index: number, count: 3, line: CitationLineDisplay.parts(outcome).line)
        )
        tile.outcome.observationID = "o\(number)"
        return tile
    }
    let gallery = ConclusionDetailGallery(
        title: L10n.Conclusions.likenessesSection,
        countLabel: L10n.Conclusions.likenessesCount(tiles.count),
        openTip: L10n.Conclusions.likenessViewHint,
        fallbackMark: .subjectPerson,
        tiles: tiles,
        choose: .personPortrait,
        viewer: .likeness(title: L10n.Conclusions.likenessViewerTitle("Johann Weber"))
    )
    let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/preview.provenencia"), store: FakeStore())
    return ConclusionPictureViewer(
        projectDir: "/tmp/preview.provenencia",
        pageIdentifier: "preview",
        gallery: gallery,
        viewer: gallery.viewer!,
        lead: ConclusionLeadModel(session: session, userID: "u1", entityId: "e1"),
        step: ConclusionPictureStep(tiles: tiles, showing: "o2")!,
        widthClass: .regular,
        paneHeight: 900,
        show: { _ in },
        open: { _, _ in }
    )
}
#endif
