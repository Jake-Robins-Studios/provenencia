import Foundation
import Observation

/// The Artifact files the Evidence graph's header lists and opens (S10-20): which one
/// is selected, the Open that hands it to its app, and the Citation counts on the menu.
/// The pure rules (which Artifacts have a file, in what order) stay in ``EvidenceGraphFiles``.
@MainActor
@Observable
final class EvidenceGraphArtifactModel {
    private let graphID: String
    private let sourceID: String
    private let session: WorkspaceSession

    /// The Artifact file the header select shows. May name a file that is gone;
    /// read ``resolvedFileArtifactID``.
    var selectedFileArtifactID = ""
    /// Set when Open could not find the selected file. Cleared by choosing a file.
    var fileOpenError: String?
    /// True while Open makes the copy it hands to the file's app; a second Open waits for it.
    private(set) var isOpeningFile = false
    /// Replaced by tests.
    var openObject: @MainActor (String, String) async -> ProjectFiles.ObjectRefusal? = {
        await ProjectFiles.openObject(projectDir: $0, relPath: $1)
    }

    init(graphID: String, sourceID: String, session: WorkspaceSession) {
        self.graphID = graphID
        self.sourceID = sourceID
        self.session = session
    }

    private var workspaceKey: CatalogQueryKey {
        CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: sourceID)
    }

    private var citationCountsKey: CatalogQueryKey {
        CatalogQueryKey.citationCounts(project: session.projectKey, graphId: graphID)
    }

    /// The project folder the thumbnails and files are in.
    var projectDir: String { session.projectKey.projectDir }

    private var coverArtifactID: String? {
        session.source(id: sourceID)?.coverArtifactID
    }

    /// Starts the reads the files row needs.
    func warm() {
        let _: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        let _: QueryHandle<[String: Int]> = session.query(citationCountsKey)
    }

    /// Waits for the reads ``warm()`` started.
    func ready() async {
        _ = await session.readyValue(workspaceKey) as CatalogSourceWorkspace?
        _ = await session.readyValue(citationCountsKey) as [String: Int]?
    }

    /// The Artifacts this graph links that have a file, in page order. Empty
    /// until the workspace loads and when it fails to, and while the graph list
    /// has no value.
    var fileRows: [EvidenceGraphFiles.Row] {
        guard let handle: QueryHandle<CatalogSourceWorkspace> = session.queryHandle(workspaceKey),
              handle.status == .ready,
              let workspace = handle.value
        else { return [] }
        return EvidenceGraphFiles.fileBearing(
            session.linkedArtifacts(graphID: graphID, artifacts: workspace.artifacts) ?? [],
            coverArtifactID: coverArtifactID
        )
    }

    /// The selected file when it is still listed, otherwise the cover or the first file.
    var resolvedFileArtifactID: String {
        let rows = fileRows
        if rows.contains(where: { $0.id == selectedFileArtifactID }) {
            return selectedFileArtifactID
        }
        return EvidenceGraphFiles.initialID(in: rows, coverArtifactID: coverArtifactID) ?? ""
    }

    /// The row ``resolvedFileArtifactID`` names, or nil with no files.
    var resolvedRow: EvidenceGraphFiles.Row? {
        let id = resolvedFileArtifactID
        return fileRows.first { $0.id == id }
    }

    func citationCount(for artifactID: String) -> Int {
        let handle: QueryHandle<[String: Int]>? = session.queryHandle(citationCountsKey)
        return handle?.value?[artifactID] ?? 0
    }

    func selectFile(_ id: String) {
        selectedFileArtifactID = id
        fileOpenError = nil
    }

    /// Opens the selected file in its own app. Leaves the card selection and camera alone.
    func openSelectedFile() async {
        guard !isOpeningFile else { return }
        guard let row = resolvedRow else { return }
        selectedFileArtifactID = row.id
        fileOpenError = nil
        isOpeningFile = true
        defer { isOpeningFile = false }
        guard let refusal = await openObject(projectDir, row.relPath) else { return }
        fileOpenError = L10n.ObjectOpen.message(
            for: refusal,
            filename: row.displayFilename,
            missing: L10n.EvidenceGraph.fileNotFoundMessage(name: row.title, filename: row.displayFilename)
        )
    }
}
