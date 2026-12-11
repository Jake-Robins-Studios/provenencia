import CoreGraphics
import Foundation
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
}
