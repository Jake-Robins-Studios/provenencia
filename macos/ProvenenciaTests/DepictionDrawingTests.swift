import CoreGraphics
import Foundation
import Testing
@testable import Provenencia

@Suite(.serialized)
@MainActor
struct DepictionDrawingTests {
    private let pdf = ArtifactViewerKind.pdf.locatorCapabilities
    private let image = ArtifactViewerKind.image.locatorCapabilities

    private func rect() -> ArtifactRegionDraft {
        ArtifactRegionDraft(
            kind: .rectangle,
            points: ArtifactRegionGeometry.rectanglePoints(
                from: CGPoint(x: 0.1, y: 0.1),
                to: CGPoint(x: 0.5, y: 0.5)
            )
        )
    }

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
        capabilities: ArtifactLocatorCapabilities? = nil
    ) -> DepictionDrawingInput {
        DepictionDrawingInput(
            draft: draft,
            savedDraft: savedDraft,
            citationPage: page,
            citationRegion: nil,
            citationIsSaved: saved,
            artifactID: "art-1",
            capabilities: capabilities ?? pdf,
            isBlocked: false
        )
    }

    private func drawing(_ input: DepictionDrawingInput) -> DepictionDrawing {
        let model = DepictionDrawing(viewer: ArtifactViewerModel(store: FakeStore()))
        model.attach { input }
        return model
    }

    @Test func noDraft() {
        let model = drawing(input())
        #expect(!model.imageBlocksSave)
        #expect(model.previewState == .none)
        #expect(!model.canStartDrawing)
        #expect(model.commit(rect()) == DepictionCommit(stampCitationPage: nil, draft: nil))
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
        let commit = model.commit(rect())
        #expect(commit.stampCitationPage == 1)
        let drawn = try #require(commit.draft)
        #expect(drawn.hasRegion)
        #expect(drawn.locator.page == 1)
    }

    @Test func unchangedEditShowsTheSavedImage() throws {
        let saved = draft(region: rect(), imageRelPath: "objects/a.png")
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
