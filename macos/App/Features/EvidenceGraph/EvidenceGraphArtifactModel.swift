import Foundation
import Observation

/// The Citations control's model (S10-20, S19-06): the Artifacts the graph links, which one
/// is shown, the Open that hands its file to its app, the shown Artifact's Citations and the
/// selected one, and whether the control is collapsed. The pure rules stay in
/// ``EvidenceGraphArtifacts`` and ``EvidenceGraphCitations``.
@MainActor
@Observable
final class EvidenceGraphArtifactModel {
    /// The `UserDefaults` key of the app-wide collapsed flag.
    static let collapsedDefaultsKey = "pv.evidenceGraph.citationsCollapsed"

    private let graphID: String
    private let sourceID: String
    private let session: WorkspaceSession
    @ObservationIgnored private let defaults: UserDefaults

    /// The Artifact shown and the Citation selected on each, as the session remembers them for
    /// this graph. Every write goes through to the session.
    private(set) var memory: EvidenceGraphCitationMemory
    /// The Citations control is collapsed to its compact form. App-wide, kept after quit.
    private(set) var isCollapsed: Bool
    /// Set when Open could not find the shown Artifact's file, with the Artifact it was set on.
    private var openError: (artifactID: String, message: String)?
    /// True while Open makes the copy it hands to the file's app; a second Open waits for it.
    private(set) var isOpeningFile = false
    /// Replaced by tests.
    var openObject: @MainActor (String, String) async -> ProjectFiles.ObjectRefusal? = {
        await ProjectFiles.openObject(projectDir: $0, relPath: $1)
    }

    init(graphID: String, sourceID: String, session: WorkspaceSession, defaults: UserDefaults = .standard) {
        self.graphID = graphID
        self.sourceID = sourceID
        self.session = session
        self.defaults = defaults
        memory = session.graphCitations(for: graphID)
        isCollapsed = defaults.bool(forKey: Self.collapsedDefaultsKey)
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

    /// The Artifacts this graph links, in page order. Empty until the workspace loads and
    /// when it fails to, and while the graph list has no value.
    var artifactRows: [EvidenceGraphArtifacts.Row] {
        guard let handle: QueryHandle<CatalogSourceWorkspace> = session.queryHandle(workspaceKey),
              handle.status == .ready,
              let workspace = handle.value
        else { return [] }
        return EvidenceGraphArtifacts.linked(
            session.linkedArtifacts(graphID: graphID, artifacts: workspace.artifacts) ?? [],
            coverArtifactID: coverArtifactID
        )
    }

    /// The remembered Artifact when it is still listed, otherwise the default one
    /// (``EvidenceGraphArtifacts/defaultID(in:citationCounts:selectedID:)``); "" with no rows.
    /// Display only: the fallback is not written to the memory.
    var shownArtifactID: String {
        let rows = artifactRows
        if let remembered = memory.artifactID, rows.contains(where: { $0.id == remembered }) {
            return remembered
        }
        return EvidenceGraphArtifacts.defaultID(in: rows, citationCounts: citationCounts, selectedID: nil) ?? ""
    }

    /// The row ``shownArtifactID`` names, or nil with no Artifacts.
    var shownRow: EvidenceGraphArtifacts.Row? {
        let id = shownArtifactID
        return artifactRows.first { $0.id == id }
    }

    private var citationCounts: [String: Int] {
        let handle: QueryHandle<[String: Int]>? = session.queryHandle(citationCountsKey)
        return handle?.value ?? [:]
    }

    func citationCount(for artifactID: String) -> Int {
        citationCounts[artifactID] ?? 0
    }

    /// Set when Open could not find the shown Artifact's file; read as nil while another
    /// Artifact is shown. Cleared by choosing an Artifact.
    var fileOpenError: String? {
        get {
            guard let openError, openError.artifactID == shownArtifactID else { return nil }
            return openError.message
        }
        set {
            openError = newValue.map { (shownArtifactID, $0) }
        }
    }

    func selectArtifact(_ id: String) {
        guard !shownArtifactID.isEmpty else { return }
        openError = nil
        write { $0.artifactID = id }
    }

    /// Moves the shown Artifact one place along the rows; does nothing past an end or with
    /// fewer than two rows.
    func stepArtifact(by offset: Int) {
        let rows = artifactRows
        guard rows.count >= 2, let index = rows.firstIndex(where: { $0.id == shownArtifactID }) else { return }
        let target = index + offset
        guard rows.indices.contains(target) else { return }
        selectArtifact(rows[target].id)
    }

    /// The shown Artifact's Citation list, once the session holds it.
    var listedCitationsHandle: QueryHandle<[CatalogListedCitation]>? {
        let id = shownArtifactID
        guard !id.isEmpty else { return nil }
        return session.queryHandle(citationsKey(artifactID: id))
    }

    /// The shown Artifact's Citations, in the order the engine lists them (oldest first);
    /// empty until the list first loads.
    var listedCitations: [CatalogListedCitation] { listedCitationsHandle?.value ?? [] }

    private func citationsKey(artifactID: String) -> CatalogQueryKey {
        .citationsByArtifact(project: session.projectKey, graphId: graphID, artifactId: artifactID)
    }

    /// Starts the read of the shown Artifact's Citations.
    func warmShownCitations() {
        let id = shownArtifactID
        guard !id.isEmpty else { return }
        let _: QueryHandle<[CatalogListedCitation]> = session.query(citationsKey(artifactID: id))
    }

    /// Reads the shown Artifact's Citations again after a failed read.
    func readCitationsAgain() {
        let id = shownArtifactID
        guard !id.isEmpty else { return }
        let _: QueryHandle<[CatalogListedCitation]> = session.reread(citationsKey(artifactID: id))
    }

    /// The selected Citation on the shown Artifact (``EvidenceGraphCitations/resolvedID(remembered:listed:)``);
    /// nil with no Artifact.
    var selectedCitationID: String? {
        let id = shownArtifactID
        guard !id.isEmpty else { return nil }
        return EvidenceGraphCitations.resolvedID(
            remembered: memory.citationByArtifact[id],
            listed: listedCitationsHandle?.value
        )
    }

    /// Selects a Citation of the shown Artifact. Selecting the selected one changes nothing;
    /// there is no deselect.
    func selectCitation(_ id: String) {
        let artifactID = shownArtifactID
        guard !artifactID.isEmpty else { return }
        guard memory.citationByArtifact[artifactID] != id || memory.artifactID != artifactID else { return }
        write {
            $0.artifactID = artifactID
            $0.citationByArtifact[artifactID] = id
        }
    }

    func toggleCollapsed() {
        isCollapsed.toggle()
        defaults.set(isCollapsed, forKey: Self.collapsedDefaultsKey)
    }

    /// Writes the shown Artifact into the current entry, so the place's visible keys name its
    /// Citation list. Waits while the rows have not loaded: "" is not yet an answer.
    func followShownArtifact(in navigation: WorkspaceNavigation) {
        guard !artifactRows.isEmpty else { return }
        navigation.followArtifact(shownArtifactID, surface: .graph, graphID: graphID)
    }

    private func write(_ change: (inout EvidenceGraphCitationMemory) -> Void) {
        var next = memory
        change(&next)
        guard next != memory else { return }
        memory = next
        session.setGraphCitations(next, for: graphID)
    }

    /// Opens the shown Artifact's file in its own app. Leaves the card selection, the camera
    /// and the memory alone.
    func openShownFile() async {
        guard !isOpeningFile else { return }
        guard let row = shownRow, let relPath = row.openableRelPath else { return }
        openError = nil
        isOpeningFile = true
        defer { isOpeningFile = false }
        guard let refusal = await openObject(projectDir, relPath) else { return }
        openError = (row.id, L10n.ObjectOpen.message(
            for: refusal,
            filename: row.displayFilename,
            missing: L10n.EvidenceGraph.fileNotFoundMessage(
                name: row.artifact.displayTitle,
                filename: row.displayFilename
            )
        ))
    }
}
