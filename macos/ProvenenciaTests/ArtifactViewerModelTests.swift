import AppKit
import Foundation
import PDFKit
import Testing
import UniformTypeIdentifiers
@testable import Provenencia

private let allowedImageTypes: [(String, String, NSBitmapImageRep.FileType, UTType?)] = [
    ("image/jpeg", ".jpg", .jpeg, nil),
    ("image/png", ".png", .png, nil),
    ("image/gif", ".gif", .gif, nil),
    ("image/tiff", ".tiff", .tiff, nil),
    ("image/tif", ".tiff", .tiff, nil),
    ("image/bmp", ".bmp", .bmp, nil),
    ("image/heic", ".heic", .png, .heic),
    ("image/heif", ".heif", .png, .heic),
]

@Suite
@MainActor
struct ArtifactViewerModelTests {
    @Test func classifiesMediaTypes() {
        #expect(ArtifactViewerKind.classify(mediaType: "image/png") == .image)
        #expect(ArtifactViewerKind.classify(mediaType: "image/jpeg") == .image)
        #expect(ArtifactViewerKind.classify(mediaType: "application/pdf") == .pdf)
        #expect(ArtifactViewerKind.classify(mediaType: "application/x-pdf") == .pdf)
        #expect(ArtifactViewerKind.classify(mediaType: "audio/mpeg") == .audio)
        #expect(ArtifactViewerKind.classify(mediaType: "video/mp4") == .video)
        #expect(ArtifactViewerKind.classify(mediaType: "text/plain") == .unsupported)
        #expect(ArtifactViewerKind.classify(mediaType: "") == .unsupported)
    }

    @Test func capabilitiesMatchKind() {
        let image = ArtifactViewerKind.image.locatorCapabilities
        #expect(!image.supportsPageLocator)
        #expect(image.supportsRegionLocator)
        #expect(image.supportsSpatialZoom)
        #expect(!image.supportsTimeRangeLocator)

        let pdf = ArtifactViewerKind.pdf.locatorCapabilities
        #expect(pdf.supportsPageLocator)
        #expect(pdf.supportsRegionLocator)
        #expect(pdf.supportsSpatialZoom)
        #expect(!pdf.supportsTimeRangeLocator)

        let audio = ArtifactViewerKind.audio.locatorCapabilities
        #expect(!audio.supportsPageLocator)
        #expect(!audio.supportsRegionLocator)
        #expect(!audio.supportsSpatialZoom)
        #expect(audio.supportsTimeRangeLocator)

        let video = ArtifactViewerKind.video.locatorCapabilities
        #expect(!video.supportsPageLocator)
        #expect(!video.supportsRegionLocator)
        #expect(video.supportsTimeRangeLocator)

        let unsupported = ArtifactViewerKind.unsupported.locatorCapabilities
        #expect(!unsupported.supportsPageLocator)
        #expect(!unsupported.supportsRegionLocator)
        #expect(!unsupported.supportsTimeRangeLocator)
        #expect(!ArtifactViewerKind.video.isRenderableInS706)
    }

    @Test func clampsZoomAndPage() {
        #expect(ArtifactViewerModel.clampZoom(0.1) == ArtifactViewerModel.minZoom)
        #expect(ArtifactViewerModel.clampZoom(9) == ArtifactViewerModel.maxZoom)
        #expect(ArtifactViewerModel.clampZoom(1.5) == 1.5)
        #expect(ArtifactViewerModel.clampPage(0, pageCount: 5) == 1)
        #expect(ArtifactViewerModel.clampPage(99, pageCount: 5) == 5)
        #expect(ArtifactViewerModel.clampPage(3, pageCount: 5) == 3)
    }

    @Test func audioKindShowsComingSoonWithoutCrash() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/aa/bb/dummy.mp3"
        try ArtifactFileFixtures.write(Data([1, 2, 3]), projectDir: project, relPath: rel)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "audio/mpeg"
            )
        )
        #expect(model.kind == .audio)
        #expect(model.emptyReason == .mediaNotYetAvailable)
        #expect(model.displayImage == nil)
        #expect(!model.supportsPages)
    }

    @Test func missingFileSetsEmptyReason() async {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: "objects/aa/bb/nope.png",
                mediaType: "image/png",
                typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: "image/png")
            )
        )
        #expect(model.emptyReason == .missingFile)
    }

    @Test func symlinkedObjectSetsMissingFile() async throws {
        let fm = FileManager.default
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let rel = "objects/ab/cd/x.png"
        let outside = try ArtifactFileFixtures.linkToOutsidePNG(at: project + "/" + rel)
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: outside)
        }
        let source = ArtifactViewerSource(
            projectDir: project, relPath: rel, mediaType: "image/png",
            typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: "image/png")
        )
        await model.load(source)
        #expect(model.emptyReason == .missingFile)

        try fm.removeItem(atPath: project + "/" + rel)
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)
        await model.load(source)
        #expect(model.emptyReason == .idle)
        #expect(model.displayImage != nil)
    }

    @Test func loadsPNGImageViaProjectFiles() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/sample.png"
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "image/png",
                typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: "image/png")
            )
        )
        #expect(model.kind == .image)
        #expect(model.emptyReason == .idle)
        #expect(model.displayImage != nil)
        #expect(model.pageCount == 1)
        #expect(model.supportsSpatialZoom)
    }

    private func loadImage(
        _ model: ArtifactViewerModel, project: String, relPath: String, mediaType: String
    ) async {
        await model.load(ArtifactViewerSource(
            projectDir: project, relPath: relPath, mediaType: mediaType,
            typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: mediaType)
        ))
    }

    @Test func refusesAMismatchedType() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeImage(projectDir: project, relPath: "objects/ab/cd/x.jpg", fileType: .png)
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: "objects/ab/cd/x.jpg", mediaType: "image/jpeg")
        #expect(model.emptyReason == .loadFailed)
        #expect(model.displayImage == nil)
        #expect(model.displayRaster == nil)
    }

    @Test func refusesAnOverBudgetDeclaration() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeDeclaredPNGHeader(
            projectDir: project, relPath: "objects/ab/cd/x.png", width: 20000, height: 20000)
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: "objects/ab/cd/x.png", mediaType: "image/png")
        #expect(model.emptyReason == .imageTooLarge)
        #expect(model.displayImage == nil)
    }

    @Test func refusesA16BitDeclarationOverHalfTheBudget() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeDeclaredPNGHeader(
            projectDir: project, relPath: "objects/ab/cd/x.png", width: 12000, height: 12000, bitDepth: 16)
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: "objects/ab/cd/x.png", mediaType: "image/png")
        #expect(model.emptyReason == .imageTooLarge)
        #expect(model.displayImage == nil)
    }

    @Test func reducesAnImageOverTheDecodeBudget() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: "objects/ab/cd/x.jpg",
            width: 12000, height: 6000, fileType: .jpeg, grayscale: true)
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: "objects/ab/cd/x.jpg", mediaType: "image/jpeg")
        #expect(model.emptyReason == .idle)
        let raster = try #require(model.displayRaster)
        #expect(raster.width * raster.height <= BoundedImageDecode.maxDecodePixels)
        #expect(abs(raster.width - 2 * raster.height) <= 2)
        #expect(model.imagePixelSize?.width == 12000)
        #expect(model.imagePixelSize?.height == 6000)
        #expect(model.displayImage?.size == CGSize(width: 12000, height: 6000))
    }

    @Test func keepsAnImageWithinTheBudgetAtFullSize() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/x.png"
        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: rel, width: 3000, height: 2000, fileType: .png, dpi: 300)
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: rel, mediaType: "image/png")
        let raster = try #require(model.displayRaster)
        #expect(raster.width == 3000 && raster.height == 2000)
        let expected = try #require(NSImage(contentsOf: URL(fileURLWithPath: project).appendingPathComponent(rel)))
        let size = try #require(model.displayImage?.size)
        #expect(abs(size.width - expected.size.width) < 0.01)
        #expect(abs(size.height - expected.size.height) < 0.01)
        #expect(model.imagePixelSize?.width == 3000)
    }

    @Test func orientsAsNSImageDoes() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/x.jpg"
        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: rel, width: 300, height: 200, fileType: .jpeg, orientation: 6)
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: rel, mediaType: "image/jpeg")
        let expected = try #require(NSImage(contentsOf: URL(fileURLWithPath: project).appendingPathComponent(rel)))
        let size = try #require(model.displayImage?.size)
        #expect(abs(size.width - expected.size.width) < 0.01)
        #expect(abs(size.height - expected.size.height) < 0.01)
        let raster = try #require(model.displayRaster)
        #expect(raster.width == Int(expected.size.width.rounded()))
        #expect(raster.height == Int(expected.size.height.rounded()))
    }

    @Test func decodeTurnsRotatedImages() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let limits = ThumbnailDecodePolicy.limits
        func url(_ rel: String) -> URL { URL(fileURLWithPath: project).appendingPathComponent(rel) }

        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: "objects/ab/cd/a.png", width: 300, height: 200, fileType: .png)
        let plain = try BoundedImageDecode.decode(url: url("objects/ab/cd/a.png"), limits: limits).get().pixelSize
        #expect(plain.width == 300 && plain.height == 200)

        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: "objects/ab/cd/b.jpg", width: 300, height: 200, fileType: .jpeg,
            orientation: 6)
        let turned = try BoundedImageDecode.decode(url: url("objects/ab/cd/b.jpg"), limits: limits).get().pixelSize
        #expect(turned.width == 200 && turned.height == 300)

        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: "objects/ab/cd/c.gif", width: 30, height: 20, fileType: .gif)
        #expect(refusal(BoundedImageDecode.decode(url: url("objects/ab/cd/c.gif"), limits: limits)) == .unreadable)

        try ArtifactFileFixtures.writeDeclaredPNGHeader(
            projectDir: project, relPath: "objects/ab/cd/d.png", width: 5000, height: 10)
        #expect(
            refusal(BoundedImageDecode.decode(url: url("objects/ab/cd/d.png"), limits: limits))
                == .tooLarge)
    }

    @Test func decodeRefusesAnOversizedFile() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeDeclaredPNGHeader(
            projectDir: project, relPath: "objects/ab/cd/big.png", width: 30, height: 20)
        let url = URL(fileURLWithPath: project).appendingPathComponent("objects/ab/cd/big.png")
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: UInt64(ThumbnailDecodePolicy.maxDecodeBytes) + 1)
        try handle.close()

        #expect(refusal(BoundedImageDecode.decode(url: url, limits: ThumbnailDecodePolicy.limits)) == .tooLarge)
        var unbounded = ThumbnailDecodePolicy.limits
        unbounded.maxBytes = nil
        #expect(refusal(BoundedImageDecode.decode(url: url, limits: unbounded)) != .tooLarge)
    }

    private func refusal<T>(_ result: Result<T, BoundedImageDecode.Refusal>) -> BoundedImageDecode.Refusal? {
        if case .failure(let refusal) = result { refusal } else { nil }
    }

    @Test func maxPixelSizeAtTheBudget() {
        #expect(BoundedImageDecode.maxPixelSize(width: 8000, height: 8000) == 8000)
        #expect(BoundedImageDecode.maxPixelSize(width: 8000, height: 8001) == 8000)
        #expect(BoundedImageDecode.maxPixelSize(width: 3000, height: 2000) == 3000)
        #expect(BoundedImageDecode.maxPixelSize(width: 12000, height: 6000) == 11313)
        #expect(BoundedImageDecode.maxPixelSize(width: 10000, height: 10000, depth: 16) == 5656)
        #expect(BoundedImageDecode.maxPixelSize(width: 10000, height: 10000, depth: 8) == 8000)
    }

    /// Every image type on Go's allowlist that ImageIO writes opens under the media type
    /// Go stores it with, or the extension Go gives it when macOS has no type for that string.
    @Test(arguments: allowedImageTypes)
    func opensEveryAllowedImageType(
        _ mediaType: String, _ ext: String, _ fileType: NSBitmapImageRep.FileType, _ contentType: UTType?
    ) async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/x" + ext
        try ArtifactFileFixtures.writeImage(
            projectDir: project, relPath: rel, fileType: fileType, contentType: contentType
        )
        let model = ArtifactViewerModel(store: FakeStore())
        await loadImage(model, project: project, relPath: rel, mediaType: mediaType)
        #expect(model.emptyReason == .idle)
        #expect(model.displayRaster != nil)
    }

    @Test func loadsPDFAndPages() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/sample.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 3)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        #expect(model.kind == .pdf)
        #expect(model.pageCount == 3)
        #expect(model.page == 1)
        #expect(model.pdfDocument != nil)
        #expect(model.displayImage == nil)

        model.goToNextPage()
        #expect(model.page == 2)
        #expect(model.pdfDocument != nil)
        #expect(model.displayImage == nil)
        model.setPage(99)
        #expect(model.page == 3)
        model.goToPreviousPage()
        #expect(model.page == 2)
    }

    @Test func aHeldPageStays() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/held.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 40)
        await model.load(
            ArtifactViewerSource(projectDir: project, relPath: rel, mediaType: "application/pdf")
        )

        model.hold(page: 23)
        #expect(model.page == 23)
        #expect(model.heldPage == 23)
        model.setPage(24)
        #expect(model.page == 23)
        model.goToNextPage()
        #expect(model.page == 23)
        model.unload()
        #expect(model.heldPage == nil)
    }

    @Test func setPageNoOpWhenUnchanged() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/sample.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 3)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        model.setPage(2)
        model.setPage(2)
        #expect(model.page == 2)
    }

    @Test func unloadClearsUserSelection() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/sample.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 2)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        model.installUserSelectionForTesting(text: "Alice", page: 2)
        #expect(model.hasUserSelection)
        #expect(model.userSelectionPage == 2)

        model.unload()
        #expect(!model.hasUserSelection)
        #expect(model.userSelectionPage == nil)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        #expect(!model.hasUserSelection)
    }

    @Test func findHitsChangePageAndWrap() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/find.pdf"
        try ArtifactFileFixtures.writeTextPDF(projectDir: project, relPath: rel, pages: [
            "Alice lived in Boston",
            "Boston city register",
            "Alice later moved",
        ])

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        #expect(model.findHasTextLayer)
        model.setPage(2)
        model.openFind()
        model.findQuery = "Alice"
        #expect(model.findMatchCount == 2)
        #expect(model.page == 1)
        #expect(model.activeFindIndex == 0)
        #expect(model.findNote == .match(page: 1, jumped: true, nextMatchPage: 3))

        model.findNext()
        #expect(model.page == 3)
        #expect(model.activeFindIndex == 1)

        model.findNext()
        #expect(model.page == 1)
        #expect(model.activeFindIndex == 0)
        #expect(model.findNote == .wrappedFirst(page: 1))

        model.findPrevious()
        #expect(model.page == 3)
        #expect(model.findNote == .wrappedLast(page: 3))
    }

    @Test func emptyFindQueryDoesNotChangePage() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/find.pdf"
        try ArtifactFileFixtures.writeTextPDF(projectDir: project, relPath: rel, pages: [
            "Alice lived in Boston",
            "Boston city register",
            "Alice later moved",
        ])

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        model.setPage(2)
        model.openFind()
        model.findQuery = "   "
        model.findNext()
        #expect(model.page == 2)
        #expect(model.findMatchCount == 0)
        #expect(model.findNote == .idle)
        #expect(model.activeFindSelection == nil)
    }

    @Test func findNoMatchesLeavesPageAndNotes() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/find.pdf"
        try ArtifactFileFixtures.writeTextPDF(projectDir: project, relPath: rel, pages: [
            "Alice lived in Boston",
            "Boston city register",
            "Alice later moved",
        ])

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        model.setPage(2)
        model.openFind()
        model.findQuery = "zzzz-no-match"
        #expect(model.page == 2)
        #expect(model.findMatchCount == 0)
        #expect(model.findNote == .noMatches(pageCount: 3))
        #expect(model.findIsInvalid)
        #expect(model.findCountSuffix == "0")
        #expect(model.findStatusNote == L10n.ArtifactViewer.findNoteNoMatches(pageCount: 3))
    }

    @Test func findOnScannedPDFShowsNoTextLayer() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/scan.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 2)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "application/pdf"
            )
        )
        await model.settleTextLayer()
        #expect(!model.findHasTextLayer)
        model.openFind()
        #expect(model.isFindPresented)
        #expect(model.findNote == .noTextLayer)
        #expect(model.findStatusNote == L10n.string(L10n.ArtifactViewer.findNoteNoTextLayer))
        model.findQuery = "Alice"
        #expect(model.findMatchCount == 0)
        #expect(model.page == 1)
        #expect(model.findNote == .noTextLayer)
    }

    // Proves D-12's re-run of the search on the late-answer path: 200 pages keep the check running
    // while Find opens and a query is typed.
    @Test func findOpenBeforeTheAnswerShowsNoTextLayer() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/scan.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 200)

        await model.load(ArtifactViewerSource(projectDir: project, relPath: rel, mediaType: "application/pdf"))
        model.openFind()
        model.findQuery = "Alice"
        await model.settleTextLayer()
        #expect(model.findNote == .noTextLayer)
        #expect(model.findMatchCount == 0)
    }

    @Test func aNewerLoadDropsTheOlderAnswer() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: "objects/ab/cd/scan.pdf", pageCount: 2)
        try ArtifactFileFixtures.writeTextPDF(projectDir: project, relPath: "objects/ab/cd/text.pdf", pages: ["Alice"])

        await model.load(ArtifactViewerSource(projectDir: project, relPath: "objects/ab/cd/scan.pdf", mediaType: "application/pdf"))
        await model.load(ArtifactViewerSource(projectDir: project, relPath: "objects/ab/cd/text.pdf", mediaType: "application/pdf"))
        await model.settleTextLayer()
        #expect(model.findHasTextLayer)
        model.unload()
        await model.settleTextLayer()
        #expect(model.findHasTextLayer)
    }

    @Test func unloadDropsThePendingAnswer() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/scan.pdf"
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 200)

        await model.load(ArtifactViewerSource(projectDir: project, relPath: rel, mediaType: "application/pdf"))
        model.unload()
        await model.settleTextLayer()
        #expect(model.findHasTextLayer)
    }

    @Test func textLayerIsAskedOffTheMainActor() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writeTextPDF(projectDir: project, relPath: "objects/ab/cd/text.pdf", pages: ["", "Alice"])
        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: "objects/ab/cd/scan.pdf", pageCount: 3)
        func source(_ relPath: String) -> ArtifactViewerSource {
            ArtifactViewerSource(projectDir: project, relPath: relPath, mediaType: "application/pdf")
        }

        let text = source("objects/ab/cd/text.pdf")
        let scan = source("objects/ab/cd/scan.pdf")
        let gone = source("objects/ab/cd/gone.pdf")
        #expect(await Task.detached { ArtifactViewerModel.documentHasTextLayer(source: text) }.value)
        #expect(await !Task.detached { ArtifactViewerModel.documentHasTextLayer(source: scan) }.value)
        #expect(await !Task.detached { ArtifactViewerModel.documentHasTextLayer(source: gone) }.value)
        let cancelled = await Task.detached { () -> Bool in
            withUnsafeCurrentTask { $0?.cancel() }
            return ArtifactViewerModel.documentHasTextLayer(source: text)
        }.value
        #expect(!cancelled)
    }

    @Test func linkToOpenReturnsTheEngineHref() async throws {
        let store = FakeStore()
        store.openHrefByAddress["https://Example.COM/Record"] = "https://example.com/Record"
        let model = ArtifactViewerModel(store: store)
        let url = try #require(URL(string: "https://Example.COM/Record"))
        #expect(await model.linkToOpen(url) == URL(string: "https://example.com/Record"))
        let calls = store.script.calls(CoreMethod.getOpenHref)
        #expect(calls.count == 1)
        #expect(calls.first?.arguments(as: String.self) == "https://Example.COM/Record")
    }

    @Test func linkToOpenDropsWhatTheEngineRefuses() async throws {
        let store = FakeStore()
        let model = ArtifactViewerModel(store: store)
        let file = try #require(URL(string: "file:///etc/hosts"))
        #expect(await model.linkToOpen(file) == nil)

        let web = try #require(URL(string: "https://example.com/a"))
        store.openHrefByAddress[web.absoluteString] = web.absoluteString
        store.script.fail(CoreMethod.getOpenHref, with: ArtifactFileFixtureError.failed)
        #expect(await model.linkToOpen(web) == nil)
    }

    @Test func findIsNoOpOnImage() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/sample.png"
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "image/png",
                typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: "image/png")
            )
        )
        model.openFind()
        model.findQuery = "Alice"
        model.findNext()
        #expect(!model.isFindPresented)
        #expect(model.findMatchCount == 0)
        #expect(model.kind == .image)
        #expect(model.page == 1)
    }

    @Test func zoomStepsClamp() async throws {
        let model = ArtifactViewerModel(store: FakeStore())
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/sample.png"
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)

        await model.load(
            ArtifactViewerSource(
                projectDir: project,
                relPath: rel,
                mediaType: "image/png",
                typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: "image/png")
            )
        )
        model.zoomOut()
        #expect(model.zoom == ArtifactViewerModel.minZoom || model.zoom < 1)
        model.setZoom(10)
        #expect(model.zoom == ArtifactViewerModel.maxZoom)
        #expect(model.zoomPercentLabel.hasSuffix("%"))
    }
}
