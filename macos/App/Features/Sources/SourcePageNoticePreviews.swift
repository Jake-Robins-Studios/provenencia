#if DEBUG
import SwiftUI

/// The whole Source page over a `FakeStore` that fails a read on purpose, so the notices of
/// S18-D3 can be seen in Xcode's canvas: a page that cannot be read, and a page whose reload
/// failed behind its shown rows.
private struct SourcePageNoticePreview: View {
    static let sourceID = "preview-source"
    static let projectDir = "/tmp/preview.provenencia"

    enum Failure {
        case page
        case pageStale
    }

    let failure: Failure
    let width: CGFloat

    @State private var session: WorkspaceSession
    @State private var navigation = WorkspaceNavigation()
    private let store: FakeStore

    init(failure: Failure, width: CGFloat) {
        self.failure = failure
        self.width = width
        let dir = Self.projectDir
        let store = FakeStore()
        store.sourcesByProject[dir] = [CatalogSource(
            id: Self.sourceID, ref: "SRC-7K2QM", sourceTypeID: "type-album", title: "Family album",
            description: "Prints kept by the Weber family, 1880–1912."
        )]
        store.sourceTypesByProject[dir] = [CatalogSourceType(
            id: "type-album", key: "photo_album", origin: "user", label: "Photograph album", description: ""
        )]
        store.artifactsBySource[Self.sourceID] = ["Front cover", "Page 4"].enumerated().map { index, label in
            CatalogArtifact(
                id: "preview-artifact-\(index)", ref: "ART-0000\(index)", sourceID: Self.sourceID,
                fileID: "", label: label, description: "", file: nil
            )
        }
        store.notesBySource[Self.sourceID] = [CatalogSourceNote(
            id: "preview-note", sourceID: Self.sourceID, body: "Bought at an estate sale in 1998.",
            authorDisplayName: "Preview", createdAt: "2026-11-19T10:00:00Z"
        )]
        if failure == .page { store.getSourceWorkspaceError = PersonSourcesPreviewData.previewFailure }
        self.store = store
        _session = State(initialValue: WorkspaceSession(projectKey: ProjectKey(projectDir: dir), store: store))
    }

    var body: some View {
        SourcePageView(sourceID: Self.sourceID, session: session, userID: "preview-user", store: store)
            .environment(session)
            .environment(navigation)
            .environment(\.pvWidthClass, PVWidthClass(paneWidth: width))
            .frame(width: width, height: 900)
            .background(PVColor.surfacePage)
            .task { await failTheWorkspaceAfterTheFirstAnswer() }
    }

    /// "Page stale": the page is read once, then the next read of it fails and is asked for.
    private func failTheWorkspaceAfterTheFirstAnswer() async {
        guard failure == .pageStale else { return }
        await PersonSourcesPreviewData.failAfterFirstAnswer(
            .sourceWorkspace(project: session.projectKey, sourceId: Self.sourceID),
            as: CatalogSourceWorkspace.self,
            session: session
        ) { $0.getSourceWorkspaceError = PersonSourcesPreviewData.previewFailure }
    }
}

#Preview("Page failed") { SourcePageNoticePreview(failure: .page, width: 1102) }
#Preview("Page failed, Wide") { SourcePageNoticePreview(failure: .page, width: 2296) }
#Preview("Page stale") { SourcePageNoticePreview(failure: .pageStale, width: 1102) }
#Preview("Page stale, Wide") { SourcePageNoticePreview(failure: .pageStale, width: 2296) }
#endif
