import AppKit
import CoreGraphics
import Foundation
import PDFKit
import Testing
@testable import Provenencia

@MainActor
struct ArtifactRegionCropTests {
    @Test func cgImageRejectsEmptySize() {
        let image = NSImage(size: .zero)
        #expect(ArtifactRegionCrop.cgImage(from: image) == nil)
    }

    @Test func cgImageConvertsPaintedBitmap() throws {
        let image = try ArtifactFileFixtures.blankImage(width: 8, height: 8, topRed: true)
        let cgImage = try #require(ArtifactRegionCrop.cgImage(from: image))
        #expect(cgImage.width == 8)
        #expect(cgImage.height == 8)
    }

    @Test func cropRejectsZeroAreaPixelRect() throws {
        let image = try #require(makeRGBImage(width: 8, height: 8, topRed: true))
        #expect(ArtifactRegionCrop.crop(image, pixelRect: .zero) == nil)
        #expect(ArtifactRegionCrop.crop(image, pixelRect: CGRect(x: 2, y: 2, width: 0, height: 4)) == nil)
    }

    @Test func cropRejectsZeroAreaNormalizedRect() throws {
        let image = try #require(makeRGBImage(width: 8, height: 8, topRed: true))
        #expect(ArtifactRegionCrop.crop(image, normalizedRect: .zero) == nil)
    }

    @Test func cropNormalizedQuarterIsHalfSize() throws {
        let image = try #require(makeRGBImage(width: 8, height: 8, topRed: true))
        let cropped = ArtifactRegionCrop.crop(
            image,
            normalizedRect: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5)
        )
        #expect(cropped?.width == 4)
        #expect(cropped?.height == 4)
    }

    @Test func cropYDownTopHalfIsRed() throws {
        let image = try #require(makeRGBImage(width: 8, height: 8, topRed: true))
        let cropped = try #require(
            ArtifactRegionCrop.crop(image, normalizedRect: CGRect(x: 0, y: 0, width: 1, height: 0.5))
        )
        #expect(cropped.width == 8)
        #expect(cropped.height == 4)
        let pixel = try #require(firstPixel(cropped))
        #expect(pixel.0 > 200 && pixel.1 < 40 && pixel.2 < 40)
    }

    @Test func imageCropIsTheBoundingBox() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writePNG(
            projectDir: projectDir, relPath: "objects/a.png", width: 8, height: 8, topHalfRed: true
        )
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/a.png", "image/png"))
        let middle = try #require(
            await ArtifactRegionCrop.render(viewer, page: nil, region: RegionFixtures.rectangle(0.25, 0.25, 0.75, 0.75))
        )
        #expect(middle.width == 4)
        #expect(middle.height == 4)
        let top = try #require(
            await ArtifactRegionCrop.render(viewer, page: nil, region: RegionFixtures.rectangle(0, 0, 1, 0.25))
        )
        let pixel = try #require(firstPixel(top))
        #expect(pixel.0 > 200 && pixel.1 < 40 && pixel.2 < 40)
    }

    @Test func cropIsCappedAt2048() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/wide.png", width: 4096, height: 1024)
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/wide.png", "image/png"))
        let image = try #require(await ArtifactRegionCrop.render(viewer, page: nil, region: RegionFixtures.rectangle(0, 0, 1, 1)))
        #expect(image.width == 2048)
        #expect(image.height == 512)
    }

    @Test func pdfRegionFollowsTheDisplayedPage() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 90)
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/m.pdf", "application/pdf"))
        // Rotated 90 degrees the unrotated top-left square sits at the displayed top-right.
        let topRight = try #require(
            await ArtifactRegionCrop.render(viewer, page: 1, region: RegionFixtures.rectangle(0.5, 0, 1, 0.5))
        )
        let topLeft = try #require(
            await ArtifactRegionCrop.render(viewer, page: 1, region: RegionFixtures.rectangle(0, 0, 0.5, 0.5))
        )
        #expect(containsBlack(topRight))
        #expect(!containsBlack(topLeft))
        #expect(topRight.width == 2 * topRight.height)
        #expect(topLeft.width == 2 * topLeft.height)
    }

    @Test func pdfCutDrawsOnlyTheBox() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/m.pdf", "application/pdf"))
        // 5 x 20 pt at 4 px/pt; the black square covers the top-left corner of the page.
        let cut = try #require(
            await ArtifactRegionCrop.render(viewer, page: 1, region: RegionFixtures.rectangle(0, 0, 0.05, 0.1))
        )
        #expect(cut.width == 20)
        #expect(cut.height == 80)
        let bytes = ArtifactFileFixtures.rgbaBytes(cut)
        let first = Array(bytes.prefix(3))
        let last = Array(bytes.suffix(4).prefix(3))
        #expect(first.allSatisfy { $0 < 60 })
        #expect(last.allSatisfy { $0 > 200 })
    }

    @Test func pdfCutKeepsAnnotations() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        let url = URL(fileURLWithPath: projectDir).appendingPathComponent("objects/m.pdf")
        let document = try #require(PDFDocument(url: url))
        let annotation = PDFAnnotation(
            bounds: CGRect(x: 0, y: 0, width: 100, height: 20),
            forType: .square,
            withProperties: nil
        )
        annotation.color = .black
        annotation.interiorColor = .black
        try #require(document.page(at: 0)).addAnnotation(annotation)
        #expect(document.write(to: url))
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/m.pdf", "application/pdf"))
        // The annotation covers the bottom 20 pt of the page; the page itself is white there.
        let cut = try #require(
            await ArtifactRegionCrop.render(viewer, page: 1, region: RegionFixtures.rectangle(0, 0.9, 1, 1))
        )
        #expect(containsBlack(cut))
    }

    @Test func pdfSnapshotNeedsTheLoadedDocument() async throws {
        let viewer = ArtifactViewerModel(store: FakeStore())
        #expect(ArtifactRegionCrop.snapshot(viewer, page: 1) == nil)
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        await viewer.load(source(projectDir, "objects/m.pdf", "application/pdf"))
        guard case .pdf(let source, let pageIndex) = ArtifactRegionCrop.snapshot(viewer, page: 1) else {
            Issue.record("a loaded PDF should snapshot")
            return
        }
        #expect(pageIndex == 0)
        #expect(source == self.source(projectDir, "objects/m.pdf", "application/pdf"))
        #expect(ArtifactRegionCrop.snapshot(viewer, page: 0) == nil)
        viewer.unload()
        #expect(ArtifactRegionCrop.snapshot(viewer, page: 1) == nil)
    }

    @Test func pdfSnapshotCarriesTheSource() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/m.pdf", "application/pdf"))
        let snapshot = try #require(ArtifactRegionCrop.snapshot(viewer, page: 1))
        guard case .pdf(let carried, let pageIndex) = snapshot else {
            Issue.record("a loaded PDF should snapshot as .pdf")
            return
        }
        #expect(carried == source(projectDir, "objects/m.pdf", "application/pdf"))
        #expect(pageIndex == 0)
    }

    @Test func pdfCutRefusesASwappedObject() async throws {
        let fm = FileManager.default
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? fm.removeItem(atPath: projectDir) }
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(source(projectDir, "objects/m.pdf", "application/pdf"))
        let snapshot = try #require(ArtifactRegionCrop.snapshot(viewer, page: 1))
        let region = RegionFixtures.rectangle(0, 0, 0.05, 0.1)
        #expect(ArtifactRegionCrop.cut(snapshot, region: region) != nil)

        let object = projectDir + "/objects/m.pdf"
        let copy = projectDir + "/elsewhere.pdf"
        try fm.moveItem(atPath: object, toPath: copy)
        try fm.createSymbolicLink(atPath: object, withDestinationPath: copy)
        #expect(ArtifactRegionCrop.cut(snapshot, region: region) == nil)
    }

    @Test func temporaryPNGIsAPNG() throws {
        let image = try #require(makeRGBImage(width: 8, height: 8, topRed: true))
        let url = try ArtifactRegionCrop.writeTemporaryPNG(image)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(url.deletingLastPathComponent().standardizedFileURL
            == FileManager.default.temporaryDirectory.standardizedFileURL)
        let head = try Data(contentsOf: url).prefix(8)
        #expect(Array(head) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    }
    @Test func wholePageIsTheDisplayedPage() throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        let upright = source(projectDir, "objects/m.pdf", "application/pdf")
        let page = try #require(ArtifactRegionCrop.wholePage(source: upright, pageIndex: 0))
        #expect(page.width == 400)
        #expect(page.height == 800)
        let bytes = ArtifactFileFixtures.rgbaBytes(page)
        #expect(Array(bytes.prefix(3)).allSatisfy { $0 < 60 })
        #expect(Array(bytes.suffix(4).prefix(3)).allSatisfy { $0 > 200 })
        #expect(ArtifactRegionCrop.wholePage(source: upright, pageIndex: 1) == nil)

        // Turned 90 degrees, the page's top-left mark sits at the drawn top-right.
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/r.pdf", rotation: 90)
        let turned = try #require(
            ArtifactRegionCrop.wholePage(source: source(projectDir, "objects/r.pdf", "application/pdf"), pageIndex: 0)
        )
        #expect(turned.width == 800)
        #expect(turned.height == 400)
        let turnedBytes = ArtifactFileFixtures.rgbaBytes(turned)
        let topRight = (turned.width - 1) * 4
        #expect(Array(turnedBytes[topRight..<topRight + 3]).allSatisfy { $0 < 60 })
        #expect(Array(turnedBytes.prefix(3)).allSatisfy { $0 > 200 })
    }

    // MARK: - Helpers

    private func source(_ projectDir: String, _ relPath: String, _ mediaType: String) -> ArtifactViewerSource {
        ArtifactViewerSource(
            projectDir: projectDir, relPath: relPath, mediaType: mediaType,
            typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: mediaType)
        )
    }

    /// The fixture's painted image as a `CGImage`.
    private func makeRGBImage(width: Int, height: Int, topRed: Bool) -> CGImage? {
        guard let image = try? ArtifactFileFixtures.blankImage(width: width, height: height, topRed: topRed) else { return nil }
        return ArtifactRegionCrop.cgImage(from: image)
    }

    private func firstPixel(_ image: CGImage) -> (UInt8, UInt8, UInt8)? {
        pixels(image).first
    }

    private func containsBlack(_ image: CGImage) -> Bool {
        pixels(image).contains { $0.0 < 60 && $0.1 < 60 && $0.2 < 60 }
    }

    /// RGB triples read through ``ArtifactFileFixtures/rgbaBytes(_:)``.
    private func pixels(_ image: CGImage) -> [(UInt8, UInt8, UInt8)] {
        let data = ArtifactFileFixtures.rgbaBytes(image)
        return stride(from: 0, to: data.count, by: 4).map { (data[$0], data[$0 + 1], data[$0 + 2]) }
    }
}
