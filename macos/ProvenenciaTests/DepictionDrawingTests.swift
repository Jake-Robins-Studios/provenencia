import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Provenencia

@Suite(.serialized)
@MainActor
struct DepictionDrawingTests {
    private let pdf = ArtifactViewerKind.pdf.locatorCapabilities
    private let image = ArtifactViewerKind.image.locatorCapabilities

    private var rect: ArtifactRegionDraft { RegionFixtures.rectangle(0.1, 0.1, 0.5, 0.5) }

    private func draft(
        region: ArtifactRegionDraft? = nil,
        imageRelPath: String = "",
        page: Int? = nil
    ) -> DepictionValueDraft {
        var locator = CitationLocatorDraft.artifactOnly()
        if let region {
            _ = locator.setRegion(region, capabilities: pdf, viewerPage: page ?? 1)
        }
        return DepictionValueDraft(locator: locator, valueDepictionID: "", imageRelPath: imageRelPath)
    }

    private func input(
        draft: DepictionValueDraft? = nil,
        savedDraft: DepictionValueDraft? = nil,
        page: Int? = nil,
        saved: Bool = true,
        capabilities: ArtifactLocatorCapabilities? = nil,
        blocked: Bool = false
    ) -> DepictionDrawingInput {
        DepictionDrawingInput(
            draft: draft,
            savedDraft: savedDraft,
            citationPage: page,
            citationRegion: nil,
            citationIsSaved: saved,
            artifactID: "art-1",
            capabilities: capabilities ?? pdf,
            isBlocked: blocked
        )
    }

    private func drawing(_ input: DepictionDrawingInput) -> DepictionDrawing {
        let model = DepictionDrawing(viewer: ArtifactViewerModel(store: FakeStore()))
        model.attach { input }
        return model
    }

    @Test func inputFromALocatorAndArtifact() {
        func input(_ mediaType: String, locatorJSON: String) -> DepictionDrawingInput {
            DepictionDrawingInput(
                locator: CitationLocatorDraft.decode(locatorJSON),
                citationIsSaved: true,
                artifact: catalogFileArtifact("art-0", mediaType: mediaType),
                draft: nil,
                savedDraft: nil,
                isBlocked: false
            )
        }
        let onPage = input("application/pdf", locatorJSON: entryLocatorJSON(page: 23))
        #expect(!onPage.needsPage)
        #expect(onPage.capabilities.supportsRegionLocator)
        #expect(onPage.citationPage == 23)
        #expect(input("application/pdf", locatorJSON: entryLocatorJSON(page: nil)).needsPage)
        #expect(!input("image/jpeg", locatorJSON: "{}").needsPage)
        #expect(!input("audio/mpeg", locatorJSON: "{}").capabilities.supportsRegionLocator)
        #expect(DepictionDrawingInput(
            locator: .artifactOnly(), citationIsSaved: true, artifact: nil, draft: nil, savedDraft: nil, isBlocked: false
        ).capabilities == .none)
    }

    @Test func noDraft() {
        let model = drawing(input())
        #expect(!model.imageBlocksSave)
        #expect(model.previewState == .none)
        #expect(!model.canStartDrawing)
        #expect(model.commit(rect) == DepictionCommit(stampCitationPage: nil, draft: nil))
    }

    @Test func pageRule() {
        let onPage3 = input(page: 3)
        #expect(onPage3.pageCheck(viewerPage: 3) == .ok)
        #expect(onPage3.pageCheck(viewerPage: 5) == .wrongPage(3))
        let noPage = input()
        #expect(noPage.needsPage)
        #expect(noPage.pageCheck(viewerPage: 1) == .needsPage)
        let unsaved = input(saved: false)
        #expect(!unsaved.needsPage)
        #expect(unsaved.pageCheck(viewerPage: 1) == .stampViewerPage)
        #expect(input(capabilities: image).pageCheck(viewerPage: 1) == .ok)
    }

    @Test func blockedAndStamped() throws {
        let blocked = drawing(input())
        #expect(blocked.drawBlocked)
        #expect(blocked.captionState == .needsPage)

        let open = draft()
        let model = drawing(input(draft: open, saved: false))
        let commit = model.commit(rect)
        #expect(commit.stampCitationPage == 1)
        let drawn = try #require(commit.draft)
        #expect(drawn.hasRegion)
        #expect(drawn.locator.page == 1)
    }

    /// A drawing whose viewer holds a loaded PDF, so ``DepictionDrawing/canCut`` is true and
    /// only the host's block, the page rule and the draft decide what may start.
    private func loadedDrawing(_ input: DepictionDrawingInput) async throws -> DepictionDrawing {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(ArtifactViewerSource(
            projectDir: projectDir, relPath: "objects/m.pdf", mediaType: "application/pdf",
            typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: "application/pdf")
        ))
        let model = DepictionDrawing(viewer: viewer)
        model.attach { input }
        return model
    }

    @Test func eachTermAloneStopsDrawing() async throws {
        let open = draft()
        let ready = try await loadedDrawing(input(draft: open, page: 1))
        #expect(ready.canCut)
        #expect(!ready.drawBlocked)
        #expect(ready.canStartDrawing)

        // The page rule alone: a saved PDF Citation with no page.
        let noPage = try await loadedDrawing(input(draft: open))
        #expect(noPage.canCut)
        #expect(noPage.drawBlocked)
        #expect(!noPage.canStartDrawing)

        // The host's block alone.
        let blocked = try await loadedDrawing(input(draft: open, page: 1, blocked: true))
        #expect(blocked.drawBlocked)
        #expect(!blocked.canStartDrawing)

        // The draft alone: nothing blocks Draw, yet no picture dialog is open.
        let noDraft = try await loadedDrawing(input(page: 1))
        #expect(!noDraft.drawBlocked)
        #expect(!noDraft.canStartDrawing)
    }

    @Test func blockedHostCommitsNothing() {
        let model = drawing(input(draft: draft(), page: 1, blocked: true))
        #expect(model.commit(rect) == DepictionCommit(stampCitationPage: nil, draft: nil))
    }

    @Test func unchangedEditShowsTheSavedImage() throws {
        let saved = draft(region: rect, imageRelPath: "objects/a.png")
        let edit = drawing(input(draft: saved, savedDraft: saved, page: 1))
        #expect(!edit.input.isRedrawn)
        #expect(edit.previewState == .saved(relPath: "objects/a.png"))
        #expect(!edit.imageBlocksSave)

        let authoring = drawing(input(draft: saved, page: 1))
        #expect(!authoring.input.isRedrawn)
        #expect(authoring.previewState == .unavailable)

        #expect(!input(savedDraft: saved).isRedrawn)
        #expect(!DepictionValueDraft.empty().isRedrawn(from: .empty()))
        #expect(!DepictionValueDraft.empty().isRedrawn(from: nil))
        #expect(DepictionDrawing.regionTools == [.rectangle])
    }

    // MARK: - Rules the composer's tests held (S19-16)

    /// The host: it holds the input a drawing reads and applies each commit's draft to it.
    private final class DrawingHost {
        var input: DepictionDrawingInput
        init(_ input: DepictionDrawingInput) { self.input = input }
    }

    private enum HostedFile { case photo, markedPDF, blankPDF }

    /// A drawing on a viewer that holds a real file, and the host that hands it its input.
    private func hosted(
        _ file: HostedFile,
        draft: DepictionValueDraft? = nil,
        savedDraft: DepictionValueDraft? = nil,
        page: Int? = nil
    ) async throws -> (drawing: DepictionDrawing, host: DrawingHost, projectDir: String) {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let relPath: String
        let mediaType: String
        switch file {
        case .photo:
            relPath = "objects/photo.png"
            mediaType = "image/png"
            try ArtifactFileFixtures.writePNG(
                projectDir: projectDir, relPath: relPath, width: 8, height: 8, topHalfRed: true
            )
        case .markedPDF:
            relPath = "objects/m.pdf"
            mediaType = "application/pdf"
            try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: relPath, rotation: 0)
        case .blankPDF:
            relPath = "objects/news.pdf"
            mediaType = "application/pdf"
            try ArtifactFileFixtures.writeBlankPDF(projectDir: projectDir, relPath: relPath, pageCount: 2)
        }
        let viewer = ArtifactViewerModel(store: FakeStore())
        await viewer.load(ArtifactViewerSource(
            projectDir: projectDir, relPath: relPath, mediaType: mediaType,
            typeIdentifiers: FakeStore.typeIdentifiers(forMediaType: mediaType)
        ))
        let host = DrawingHost(input(
            draft: draft, savedDraft: savedDraft, page: page, capabilities: file == .photo ? image : pdf
        ))
        let model = DepictionDrawing(viewer: viewer)
        model.attach { host.input }
        return (model, host, projectDir)
    }

    /// The host applies a commit: the draft it returns becomes the open one.
    @discardableResult
    private func commit(_ region: ArtifactRegionDraft, on drawing: DepictionDrawing, host: DrawingHost) -> Bool {
        guard let drafted = drawing.commit(region).draft else { return false }
        host.input.draft = drafted
        return true
    }

    @Test func hiddenRegionAsksForARedrawUntilACommit() async throws {
        let hidden = DepictionValueDraft(locator: .artifactOnly(), valueDepictionID: "dep-1", imageRelPath: "objects/a.png")
        let (drawing, host, _) = try await hosted(.photo, draft: hidden, savedDraft: hidden)
        #expect(host.input.draft?.regionHidden == true)
        #expect(drawing.captionState == .hidden)
        #expect(commit(rect, on: drawing, host: host))
        #expect(host.input.draft?.regionHidden == false)
    }

    @Test func captionStateOrder() async throws {
        let (drawing, host, _) = try await hosted(.photo, draft: draft())
        #expect(drawing.captionState == .empty)
        host.input.draft = draft(region: rect)
        #expect(drawing.captionState == .box)

        let saved = draft(region: rect, imageRelPath: "objects/a.png")
        host.input.savedDraft = saved
        host.input.draft = saved
        #expect(drawing.captionState == .box)
        host.input.draft = draft(region: RegionFixtures.rectangle(0.5, 0.5, 0.9, 0.9), imageRelPath: "objects/a.png")
        #expect(drawing.captionState == .redrawn)
    }

    @Test func previewIsCutAfterACommit() async throws {
        let (drawing, host, _) = try await hosted(.photo, draft: draft())
        #expect(commit(RegionFixtures.rectangle(0.25, 0.25, 0.75, 0.75), on: drawing, host: host))
        #expect(drawing.previewState == .cutting)
        await drawing.renderPreview()
        guard case .cut(let cut) = drawing.previewState else {
            Issue.record("the preview should be cut")
            return
        }
        #expect(cut.size == CGSize(width: 4, height: 4))
    }

    /// The PNG `withSaveInput` hands over holds the preview's pixels, exists while `perform` runs and
    /// is gone after.
    private func expectSavedPixelsAreThePreview(_ file: HostedFile, region: ArtifactRegionDraft) async throws {
        let (drawing, host, _) = try await hosted(file, draft: draft(), page: file == .photo ? nil : 1)
        #expect(commit(region, on: drawing, host: host))
        await drawing.renderPreview()
        let preview = try #require(drawing.previewMemo.entry?.value?.cgImage)
        let open = try #require(host.input.draft)
        var sentPath = ""
        // Decode inside the closure: the file is removed when it returns.
        let sent: (width: Int, height: Int, bytes: [UInt8]) = try await drawing.withSaveInput(for: open) { input in
            sentPath = input.imagePath
            #expect(FileManager.default.fileExists(atPath: input.imagePath))
            let source = try #require(CGImageSourceCreateWithURL(URL(fileURLWithPath: input.imagePath) as CFURL, nil))
            let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            return (decoded.width, decoded.height, ArtifactFileFixtures.rgbaBytes(decoded))
        }
        #expect(!FileManager.default.fileExists(atPath: sentPath))
        #expect(sent.width == preview.width)
        #expect(sent.height == preview.height)
        #expect(!sent.bytes.isEmpty)
        let samePixels = sent.bytes == ArtifactFileFixtures.rgbaBytes(preview)
        #expect(samePixels)
    }

    @Test func savedPixelsAreThePreviewPixels() async throws {
        try await expectSavedPixelsAreThePreview(.photo, region: RegionFixtures.rectangle(0.25, 0.25, 0.75, 0.75))
        try await expectSavedPixelsAreThePreview(.markedPDF, region: RegionFixtures.rectangle(0, 0, 0.5, 0.5))
    }

    @Test func staleCutIsNotStored() async throws {
        let (drawing, host, _) = try await hosted(.photo, draft: draft())
        #expect(commit(RegionFixtures.rectangle(0.25, 0.25, 0.75, 0.75), on: drawing, host: host))
        let first = try #require(host.input.draft)
        #expect(commit(RegionFixtures.rectangle(0, 0, 1, 1), on: drawing, host: host))
        _ = await drawing.image(for: first)
        #expect(drawing.previewState == .cutting)
        #expect(drawing.previewMemo.entry == nil)
        await drawing.renderPreview()
        guard case .cut(let cut) = drawing.previewState else {
            Issue.record("the current region should be cut")
            return
        }
        #expect(cut.size == CGSize(width: 8, height: 8))
    }

    @Test func editWithNoSavedImageDoesNotCut() async throws {
        let region = RegionFixtures.rectangle(0.1, 0.1, 0.4, 0.4)
        var saved = draft(region: region, imageRelPath: "")
        saved.valueDepictionID = "dep-1"
        let (drawing, _, _) = try await hosted(.photo, draft: saved, savedDraft: saved)
        #expect(drawing.previewKey == nil)
        #expect(drawing.previewState == .none)
    }

    @Test func failedCutBlocksSaveAndRetries() async throws {
        let (drawing, host, projectDir) = try await hosted(.blankPDF, draft: draft(), page: 1)
        try FileManager.default.removeItem(atPath: projectDir + "/objects/news.pdf")
        let region = RegionFixtures.rectangle(0.5, 0.5, 0.9, 0.9)
        #expect(commit(region, on: drawing, host: host))
        #expect(drawing.pendingCutKey == drawing.previewKey)
        await drawing.renderPreview()
        #expect(drawing.previewState == .failed)
        #expect(drawing.captionState == .cutFailed)
        #expect(drawing.imageBlocksSave)
        #expect(drawing.pendingCutKey == nil)

        // The file is back: the same region committed again cuts.
        try ArtifactFileFixtures.writeBlankPDF(projectDir: projectDir, relPath: "objects/news.pdf", pageCount: 2)
        #expect(commit(region, on: drawing, host: host))
        let key = try #require(drawing.previewKey)
        #expect(drawing.pendingCutKey == key)
        await drawing.renderPreview()
        guard case .cut = drawing.previewState else {
            Issue.record("the retried preview should be cut")
            return
        }
        #expect(!drawing.imageBlocksSave)
    }

    @Test func savedPreviewBecomesUnsavedOnACommit() async throws {
        let saved = draft(region: rect, imageRelPath: "objects/a.png")
        let (drawing, host, _) = try await hosted(.photo, draft: saved, savedDraft: saved)
        #expect(drawing.previewState == .saved(relPath: "objects/a.png"))
        #expect(commit(RegionFixtures.rectangle(0.5, 0.5, 0.9, 0.9), on: drawing, host: host))
        #expect(drawing.previewState != .saved(relPath: "objects/a.png"))
    }

    @Test func wrongPageCommitsNoDraft() async throws {
        let (drawing, _, _) = try await hosted(.markedPDF, draft: draft(), page: 3)
        #expect(drawing.commit(rect).draft == nil)
    }

    @Test func wholeFileTitleFollowsTheFile() {
        #expect(L10n.string(input().wholeFileTitle) == L10n.string(L10n.Depiction.useWholePage))
        #expect(L10n.string(input(capabilities: image).wholeFileTitle) == L10n.string(L10n.Depiction.useWholePhoto))
    }
}
