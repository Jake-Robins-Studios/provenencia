import AppKit
import CoreGraphics
import Foundation
import PDFKit
import UniformTypeIdentifiers
@testable import Provenencia

enum ArtifactFileFixtureError: Error {
    case failed
}

/// An `openObject` stand-in that suspends each call until the test resumes it.
@MainActor
final class SuspendedOpener {
    private(set) var calls = 0
    private var waiting: [CheckedContinuation<ProjectFiles.ObjectRefusal?, Never>] = []

    func open(_ projectDir: String, _ relPath: String) async -> ProjectFiles.ObjectRefusal? {
        calls += 1
        return await withCheckedContinuation { waiting.append($0) }
    }

    /// Lets the oldest suspended call finish with `refusal`.
    func resume(with refusal: ProjectFiles.ObjectRefusal? = nil) {
        waiting.removeFirst().resume(returning: refusal)
    }

    /// Returns once a call is suspended.
    func untilCalled() async {
        while calls == 0 { await Task.yield() }
    }
}

/// Artifact files on disk for tests: an image (PNG, JPEG, TIFF), a PDF, raw
/// bytes, and the catalog row that points at them.
enum ArtifactFileFixtures {
    static func uniqueProjectDir() -> String {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("pv-artifact-\(UUID().uuidString).provenencia", isDirectory: true)
            .path
    }

    /// Writes `data` to a file called `named` in a fresh unique folder and returns its URL.
    static func writeTemp(_ data: Data, named: String) throws -> URL {
        let dir = uniqueProjectDir()
        try write(data, projectDir: dir, relPath: named)
        return URL(fileURLWithPath: dir).appendingPathComponent(named)
    }

    /// A temp file named scan.png that holds only the first six bytes of a PNG signature: it passes for a PNG by name and type, and decodes to nothing.
    static func writeStubPNG() throws -> URL {
        try writeTemp(Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]), named: "scan.png")
    }

    /// An all-red PNG, or with `topHalfRed` a red top half over a blue bottom half.
    static func writePNG(
        projectDir: String,
        relPath: String,
        width: Int = 8,
        height: Int = 8,
        topHalfRed: Bool = false
    ) throws {
        try writeImage(
            projectDir: projectDir, relPath: relPath,
            width: width, height: height, fileType: .png, topHalfRed: topHalfRed
        )
    }

    /// An all-red image of `fileType`, or with `topHalfRed` a red top half over a blue bottom half.
    /// `dpi` and `orientation` (EXIF 1...8) are written into the file when given;
    /// `grayscale` writes one gray channel, so a large JPEG stays small in memory.
    /// `contentType` names a type `NSBitmapImageRep.FileType` has no case for (HEIC) and wins over `fileType`.
    static func writeImage(
        projectDir: String,
        relPath: String,
        width: Int = 8,
        height: Int = 8,
        fileType: NSBitmapImageRep.FileType = .png,
        topHalfRed: Bool = false,
        dpi: CGFloat? = nil,
        orientation: Int? = nil,
        grayscale: Bool = false,
        contentType: UTType? = nil
    ) throws {
        // A bitmap context, not NSImage.lockFocus: that draws at the display's
        // backing scale and would double the pixel size on a Retina Mac.
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: grayscale ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: grayscale ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw ArtifactFileFixtureError.failed }
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        if topHalfRed {
            // CGContext's origin is bottom-left: the blue lower half is the bottom of the picture.
            context.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height / 2))
        }
        let type: UTType
        switch fileType {
        case .jpeg: type = .jpeg
        case .tiff: type = .tiff
        case .bmp: type = .bmp
        case .gif: type = .gif
        default: type = .png
        }
        let writtenType = contentType ?? type
        var properties: [CFString: Any] = [:]
        if let dpi {
            properties[kCGImagePropertyDPIWidth] = dpi
            properties[kCGImagePropertyDPIHeight] = dpi
        }
        if let orientation { properties[kCGImagePropertyOrientation] = orientation }
        let data = NSMutableData()
        guard let cgImage = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(data, writtenType.identifier as CFString, 1, nil)
        else { throw ArtifactFileFixtureError.failed }
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw ArtifactFileFixtureError.failed }
        try write(data as Data, projectDir: projectDir, relPath: relPath)
    }

    /// A PNG that declares `width` x `height` at `bitDepth` bits per component and holds no real pixels: its IDAT is filler.
    /// ImageIO reads the declared size from it and nothing decodes. ImageIO refuses a header
    /// whose data is far too small for the size it declares, so the filler is one byte in
    /// 3,000 pixels (per byte of depth).
    static func declaredPNGHeaderData(width: Int, height: Int, bitDepth: Int = 8) -> Data {
        func be32(_ value: UInt32) -> [UInt8] {
            [UInt8(value >> 24), UInt8((value >> 16) & 0xff), UInt8((value >> 8) & 0xff), UInt8(value & 0xff)]
        }
        func chunk(_ type: String, _ body: [UInt8]) -> [UInt8] {
            let typed = Array(type.utf8) + body
            return be32(UInt32(body.count)) + typed + be32(crc32(typed))
        }
        let ihdr = be32(UInt32(width)) + be32(UInt32(height)) + [UInt8(bitDepth), 2, 0, 0, 0]
        let filler = [UInt8(0x78), 0x9c] + [UInt8](repeating: 0, count: max(1, width * height * (bitDepth / 8) / 3000))
        let signature: [UInt8] = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]
        return Data(signature + chunk("IHDR", ihdr) + chunk("IDAT", filler) + chunk("IEND", []))
    }

    static func writeDeclaredPNGHeader(
        projectDir: String, relPath: String, width: Int, height: Int, bitDepth: Int = 8
    ) throws {
        try write(
            declaredPNGHeaderData(width: width, height: height, bitDepth: bitDepth),
            projectDir: projectDir, relPath: relPath
        )
    }

    private static func crc32(_ bytes: [UInt8]) -> UInt32 {
        var crc: UInt32 = 0xffff_ffff
        for byte in bytes {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xedb8_8320 : crc >> 1
            }
        }
        return ~crc
    }

    static func blankPDFDocument(pageCount: Int) -> PDFDocument {
        let document = PDFDocument()
        for _ in 0..<pageCount {
            document.insert(PDFPage(), at: document.pageCount)
        }
        return document
    }

    /// Two blank 200×200 pt pages. Page 1 holds one link per URL (a `PDFActionURL`, 20 pt tall,
    /// stacked from the top), then one link that jumps to page 2 (a `PDFActionGoTo`).
    static func linkedPDFDocument(urls: [URL]) -> PDFDocument {
        let document = PDFDocument()
        for index in 0..<2 {
            let page = PDFPage()
            page.setBounds(CGRect(x: 0, y: 0, width: 200, height: 200), for: .mediaBox)
            document.insert(page, at: index)
        }
        guard let first = document.page(at: 0), let second = document.page(at: 1) else { return document }
        func link(row: Int, action: PDFAction) {
            let annotation = PDFAnnotation(
                bounds: CGRect(x: 10, y: 200 - 20 * CGFloat(row + 1), width: 180, height: 20),
                forType: .link,
                withProperties: nil
            )
            annotation.action = action
            first.addAnnotation(annotation)
        }
        for (row, url) in urls.enumerated() {
            link(row: row, action: PDFActionURL(url: url))
        }
        link(row: urls.count, action: PDFActionGoTo(destination: PDFDestination(page: second, at: .zero)))
        return document
    }

    /// One blank page whose media box is `size`.
    static func sizedPDFDocument(size: CGSize) -> PDFDocument {
        let document = PDFDocument()
        let page = PDFPage()
        page.setBounds(CGRect(origin: .zero, size: size), for: .mediaBox)
        document.insert(page, at: 0)
        return document
    }

    /// A PDF host sized 400×500, synced to page 1 of `document` and observing page changes.
    @MainActor
    static func pdfHost(
        document: PDFDocument,
        onPageChange: @escaping (Int) -> Void = { _ in }
    ) -> ArtifactPDFHostView {
        let host = ArtifactPDFHostView()
        host.frame = NSRect(x: 0, y: 0, width: 400, height: 500)
        host.onPageChange = onPageChange
        host.sync(
            document: document,
            page: 1,
            zoom: 1,
            resetPage: true,
            selectionEnabled: true,
            findSelection: nil,
            findActivationID: 0
        )
        host.startObserving()
        return host
    }

    static func writeBlankPDF(projectDir: String, relPath: String, pageCount: Int) throws {
        guard let data = blankPDFDocument(pageCount: pageCount).dataRepresentation() else {
            throw ArtifactFileFixtureError.failed
        }
        try write(data, projectDir: projectDir, relPath: relPath)
    }

    /// Born-digital pages, one per entry of `pages`, with `/Tj` strings so a viewer finds a text
    /// layer and `PDFDocument.findString` can hit.
    static func writeTextPDF(projectDir: String, relPath: String, pages: [String]) throws {
        func escape(_ text: String) -> String {
            text
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "(", with: "\\(")
                .replacingOccurrences(of: ")", with: "\\)")
        }

        var body = "%PDF-1.4\n"
        var offsets: [Int] = [0]

        func addObject(_ object: String) {
            offsets.append(body.utf8.count)
            body += object
        }

        var nextObject = 4
        var pageObjects: [Int] = []
        var contents: [(page: Int, contents: Int, text: String)] = []
        for text in pages {
            pageObjects.append(nextObject)
            contents.append((page: nextObject, contents: nextObject + 1, text: text))
            nextObject += 2
        }

        let kids = pageObjects.map { "\($0) 0 R" }.joined(separator: " ")
        addObject("1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n")
        addObject("2 0 obj << /Type /Pages /Kids [\(kids)] /Count \(pages.count) >> endobj\n")
        addObject("3 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n")
        for item in contents {
            addObject(
                "\(item.page) 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents \(item.contents) 0 R /Resources << /Font << /F1 3 0 R >> >> >> endobj\n"
            )
            let stream = "BT /F1 24 Tf 72 720 Td (\(escape(item.text))) Tj ET\n"
            addObject(
                "\(item.contents) 0 obj << /Length \(stream.utf8.count) >> stream\n\(stream)endstream\nendobj\n"
            )
        }

        let xrefOffset = body.utf8.count
        var xref = "xref\n0 \(offsets.count)\n0000000000 65535 f \n"
        for offset in offsets.dropFirst() {
            xref += String(format: "%010d 00000 n \n", offset)
        }
        body += xref
        body += "trailer << /Size \(offsets.count) /Root 1 0 R >>\nstartxref\n\(xrefOffset)\n%%EOF\n"
        try write(Data(body.utf8), projectDir: projectDir, relPath: relPath)
    }

    /// One 100×200 pt page with a black 10×10 pt square at its unrotated
    /// top-left, shown at `rotation` degrees.
    static func writeMarkedPDF(projectDir: String, relPath: String, rotation: Int) throws {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 100, height: 200)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &box, nil)
        else { throw ArtifactFileFixtureError.failed }
        context.beginPDFPage(nil)
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(box)
        context.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 190, width: 10, height: 10))
        context.endPDFPage()
        context.closePDF()
        guard let document = PDFDocument(data: data as Data), let page = document.page(at: 0) else {
            throw ArtifactFileFixtureError.failed
        }
        page.rotation = rotation
        guard let rotated = document.dataRepresentation() else { throw ArtifactFileFixtureError.failed }
        try write(rotated, projectDir: projectDir, relPath: relPath)
    }

    /// Makes a symlink at `linkPath` to a PNG in a fresh outside folder, creating
    /// the link's parent folders. Returns the outside folder; the caller removes it.
    static func linkToOutsidePNG(at linkPath: String) throws -> String {
        let outside = uniqueProjectDir()
        try writePNG(projectDir: outside, relPath: "outside.png")
        let link = URL(fileURLWithPath: linkPath)
        try FileManager.default.createDirectory(
            at: link.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try FileManager.default.createSymbolicLink(
            atPath: linkPath,
            withDestinationPath: outside + "/outside.png"
        )
        return outside
    }

    /// Writes a Finder alias (bookmark file) at `aliasPath` to a PNG in a fresh
    /// outside folder, creating the alias's parent folders. Returns the outside
    /// folder; the caller removes it.
    static func aliasToOutsidePNG(at aliasPath: String) throws -> String {
        let outside = uniqueProjectDir()
        try writePNG(projectDir: outside, relPath: "outside.png")
        let alias = URL(fileURLWithPath: aliasPath)
        try FileManager.default.createDirectory(
            at: alias.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try URL(fileURLWithPath: outside + "/outside.png").bookmarkData(
            options: .suitableForBookmarkFile,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        try URL.writeBookmarkData(data, to: alias)
        return outside
    }

    /// Makes a symlink at `linkPath` to a fresh outside folder holding a PNG at
    /// `relPath`, creating the link's parent folders. Returns the outside folder;
    /// the caller removes it.
    static func linkToOutsideFolder(at linkPath: String, holding relPath: String) throws -> String {
        let outside = uniqueProjectDir()
        try writePNG(projectDir: outside, relPath: relPath)
        try FileManager.default.createDirectory(
            at: URL(fileURLWithPath: linkPath).deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try FileManager.default.createSymbolicLink(atPath: linkPath, withDestinationPath: outside)
        return outside
    }

    static func seedArtifact(_ store: FakeStore, sourceID: String = "src-1", mediaType: String, relPath: String) {
        store.artifactsBySource[sourceID] = [
            CatalogArtifact(
                id: "art-0",
                ref: "ART-0",
                sourceID: sourceID,
                fileID: "file-0",
                label: "Scan 1",
                description: "",
                file: CatalogFileRef(
                    id: "file-0",
                    relPath: relPath,
                    originalFilename: URL(fileURLWithPath: relPath).lastPathComponent,
                    mediaType: mediaType,
                    byteSize: 10,
                    typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: mediaType)
                )
            ),
        ]
    }

    /// The image as flat RGBA bytes (premultiplied, row 0 at the top), read
    /// through a redraw into a known layout so any source layout works. Empty
    /// when the bitmap cannot be made.
    static func rgbaBytes(_ image: CGImage) -> [UInt8] {
        let width = image.width
        let height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? data : []
    }

    /// An RGBA image of the given pixel size, as the viewer's tests install. Unfilled (clear) by
    /// default; with `topRed` it is filled, the bottom half blue and the top half red (`true`) or
    /// blue (`false`), in y-down (top-left origin) terms.
    static func blankImage(width: Int, height: Int, topRed: Bool? = nil) throws -> NSImage {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw ArtifactFileFixtureError.failed }
        if let topRed {
            // CGContext's origin is bottom-left: fill bottom then top.
            context.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height / 2))
            context.setFillColor(red: topRed ? 1 : 0, green: 0, blue: topRed ? 0 : 1, alpha: 1)
            context.fill(CGRect(x: 0, y: height / 2, width: width, height: height / 2))
        }
        guard let image = context.makeImage() else { throw ArtifactFileFixtureError.failed }
        return NSImage(cgImage: image, size: NSSize(width: width, height: height))
    }

    /// Writes `data` at `relPath` under `projectDir` and sets its permission bits to
    /// `mode`, so a test can make an object with an execute bit.
    static func write(_ data: Data, projectDir: String, relPath: String, mode: mode_t = 0o644) throws {
        let url = URL(fileURLWithPath: projectDir).appendingPathComponent(relPath)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url)
        guard chmod(url.path, mode) == 0 else { throw ArtifactFileFixtureError.failed }
    }
}
