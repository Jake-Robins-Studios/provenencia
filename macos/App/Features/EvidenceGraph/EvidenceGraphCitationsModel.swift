import Foundation
import Observation

/// The Citations control's model (S10-20, S19-06): the Artifacts the graph links, which one
/// is shown, the Open that hands its file to its app, the shown Artifact's Citations and the
/// selected one, and whether the control is collapsed. The pure rules stay in
/// ``EvidenceGraphArtifacts`` and ``EvidenceGraphCitations``.
@MainActor
@Observable
final class EvidenceGraphCitationsModel {
    private let graphID: String
    private let sourceID: String
    private let session: WorkspaceSession

    /// The Artifact shown and the Citation selected on each, as the session remembers them for
    /// this graph. Read from the session each time; every write goes to it.
    var memory: EvidenceGraphCitationMemory { session.graphCitations(for: graphID) }
    /// The Citations control is collapsed to its compact form. App-wide, kept after quit.
    var isCollapsed: Bool { collapsed.value }
    private let collapsed: RememberedFlag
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
        collapsed = RememberedFlag(key: "pv.evidenceGraph.citationsCollapsed", defaults: defaults)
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

    /// Starts the reads the Citations control needs.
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
        guard let openError, openError.artifactID == shownArtifactID else { return nil }
        return openError.message
    }

    /// Drops the missing-file notice, as arming a tool does.
    func clearFileOpenError() {
        openError = nil
    }

    func selectArtifact(_ id: String) {
        guard !shownArtifactID.isEmpty else { return }
        openError = nil
        let next = memory.showing(artifactID: id)
        session.setGraphCitations(next, for: graphID)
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
        listedCitationsHandle(artifactID: shownArtifactID)
    }

    /// An Artifact's Citation list, once the session holds it; nil for no Artifact.
    func listedCitationsHandle(artifactID: String) -> QueryHandle<[CatalogListedCitation]>? {
        guard !artifactID.isEmpty else { return nil }
        return session.queryHandle(citationsKey(artifactID: artifactID))
    }

    private func citationsKey(artifactID: String) -> CatalogQueryKey {
        .citationsByArtifact(project: session.projectKey, graphId: graphID, artifactId: artifactID)
    }

    /// Starts the read of the shown Artifact's Citations.
    func warmShownCitations() {
        warmCitations(artifactID: shownArtifactID)
    }

    /// Starts the read of an Artifact's Citations.
    func warmCitations(artifactID: String) {
        guard !artifactID.isEmpty else { return }
        let _: QueryHandle<[CatalogListedCitation]> = session.query(citationsKey(artifactID: artifactID))
    }

    /// Reads the shown Artifact's Citations again after a failed read.
    func readCitationsAgain() {
        rereadCitations(artifactID: shownArtifactID)
    }

    /// Reads an Artifact's Citations again after a failed read.
    func rereadCitations(artifactID: String) {
        guard !artifactID.isEmpty else { return }
        let _: QueryHandle<[CatalogListedCitation]> = session.reread(citationsKey(artifactID: artifactID))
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

    /// Whether the list shows Citation rows: the shown Artifact's list is read and not empty. Go to
    /// Citations lands on the list then, else on New Citation.
    var listShowsRows: Bool {
        listedCitationsHandle?.value?.isEmpty == false
    }

    /// The Citation the keyboard is on in the list, kept while the keyboard is away. Not the
    /// selection: an arrow moves it and Return or Space selects. Nil until the list first holds the
    /// keys; a Citation no longer listed is replaced by the list's own entry rule.
    var listCursor: String?

    /// Selects a Citation of the shown Artifact, or of `onArtifact`, which it then shows. Selecting
    /// the selected one changes nothing; there is no deselect. The list's cursor goes to it.
    func selectCitation(_ id: String, onArtifact: String? = nil) {
        let artifactID = onArtifact ?? shownArtifactID
        guard !artifactID.isEmpty else { return }
        listCursor = id
        guard memory.citationByArtifact[artifactID] != id || memory.artifactID != artifactID else { return }
        session.setGraphCitations(memory.selecting(citationID: id, artifactID: artifactID), for: graphID)
    }

    /// What VoiceOver says for the listed Citation `id`: its line, and that it is the selected one.
    func spokenListItem(_ id: String) -> String? {
        listedCitationsHandle?.value?.first { $0.id == id }.map { item in
            let label = EvidenceGraphCitationRow.spokenLabel(CitationLineDisplay.listed(item))
            return id == selectedCitationID
                ? L10n.list([label, L10n.string(L10n.EvidenceGraph.citationSelectedSpoken)])
                : label
        }
    }

    /// What VoiceOver says for the item the list's ring starts on, by the list's own entry rule.
    var listEntrySpoken: String? {
        let ids = listedCitationsHandle?.value?.map(\.id) ?? []
        return PVKeyboardCursor.entry(ids: ids, preferences: [listCursor, selectedCitationID]).flatMap(spokenListItem)
    }

    func toggleCollapsed() {
        collapsed.value.toggle()
    }

    /// Writes the shown Artifact into the current entry, so the place's visible keys name its
    /// Citation list. Waits while the rows have not loaded: "" is not yet an answer.
    func followShownArtifact(in navigation: WorkspaceNavigation) {
        guard !artifactRows.isEmpty else { return }
        navigation.followArtifact(shownArtifactID, graphID: graphID)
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
