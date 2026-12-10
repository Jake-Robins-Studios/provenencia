import AppKit
import PDFKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct ArtifactPDFLinkTests {
    private func annotations(of document: PDFDocument) throws -> [PDFAnnotation] {
        try #require(document.page(at: 0)).annotations
    }

    @Test func everyLinkClickGoesToTheModel() throws {
        let web = try #require(URL(string: "https://example.com/a"))
        let file = try #require(URL(string: "file:///Applications/Calculator.app"))
        let document = ArtifactFileFixtures.linkedPDFDocument(urls: [web, file])
        let host = ArtifactFileFixtures.pdfHost(document: document)
        var opened: [URL] = []
        host.onOpenLink = { opened.append($0) }
        #expect(host.pdfView.delegate === host)

        for annotation in try annotations(of: document) {
            guard let action = annotation.action as? PDFActionURL, let url = action.url else { continue }
            host.pdfViewWillClick(onLink: host.pdfView, with: url)
        }
        #expect(opened == [web, file])
    }

    @Test func aRemoteGoToOpensNothing() throws {
        let host = ArtifactFileFixtures.pdfHost(document: ArtifactFileFixtures.linkedPDFDocument(urls: []))
        var opened: [URL] = []
        host.onOpenLink = { opened.append($0) }
        let action = PDFActionRemoteGoTo(pageIndex: 0, at: .zero, fileURL: URL(fileURLWithPath: "/tmp/other.pdf"))
        host.pdfViewOpenPDF(host.pdfView, forRemoteGoToAction: action)
        #expect(opened.isEmpty)
    }

    @Test func aPageJumpStillMoves() async throws {
        let web = try #require(URL(string: "https://example.com/a"))
        let document = ArtifactFileFixtures.linkedPDFDocument(urls: [web])
        var reported: [Int] = []
        let host = ArtifactFileFixtures.pdfHost(document: document) { reported.append($0) }
        var opened: [URL] = []
        host.onOpenLink = { opened.append($0) }
        hostInBorderlessWindow(nsView: host, size: CGSize(width: 400, height: 500))

        let jump = try #require(try annotations(of: document).compactMap { $0.action as? PDFActionGoTo }.first)
        host.pdfView.perform(jump)
        #expect(await waitUntil { reported.last == 2 })
        #expect(opened.isEmpty)
    }
}
