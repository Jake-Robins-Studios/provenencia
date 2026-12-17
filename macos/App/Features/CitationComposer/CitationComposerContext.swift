import Foundation
import Observation

/// Shared write surface and catalog snapshot for composer children.
@MainActor
@Observable
final class CitationComposerContext {
    let store: any GenealogyStore
    let session: WorkspaceSession
    let userID: String
    let sourceID: String
    /// The Evidence graph the composer works on: its saved Citations read it.
    let graphID: String

    /// The Citation open in the composer; the model names it in the current location once a change
    /// has resolved (``CitationComposerModel``'s `writeLocation()`).
    var citationID: String?
    var artifactID: String?

    /// True from the start of a first save until its Citation and the list reload end.
    @ObservationIgnored
    private(set) var isCreatingCitation = false

    init(
        store: any GenealogyStore,
        session: WorkspaceSession,
        userID: String,
        sourceID: String,
        graphID: String
    ) {
        self.store = store
        self.session = session
        self.userID = userID
        self.sourceID = sourceID
        self.graphID = graphID
    }

    var projectDir: String { session.projectKey.projectDir }

    /// Citation writes.
    /// The location names the selected Artifact, so its citations key is visible
    /// and `apply` revalidates it from the write's `citations` read (a Citation's
    /// own edits) and its `citation_boards` read (a metadata value at any level);
    /// nothing queries afterward.
    ///
    /// A write on the open Citation's board passes `board`: its whole rows, which the cached Citation
    /// list takes with no reload (`.wroteCitationBoard`).
    func applyWrite(_ effects: CatalogWriteEffects, board: (citationID: String, entries: [CatalogMetadataEntry])? = nil) {
        session.apply(
            effects,
            board.map { CatalogMutation.wroteCitationBoard(citationId: $0.citationID, entries: $0.entries) }
        )
    }

    /// Every metadata field the researcher can add to a board.
    var metadataFields: [CatalogMetadataField] {
        let handle: QueryHandle<[CatalogMetadataField]>? = session.queryHandle(
            .metadataFieldsList(project: session.projectKey)
        )
        return handle?.value ?? []
    }

    /// The Citations of one Artifact as this graph sees them.
    func citationsKey(artifactID: String) -> CatalogQueryKey {
        .citationsByArtifact(project: session.projectKey, graphId: graphID, artifactId: artifactID)
    }

    /// The open Citation's id; a first save creates the Citation.
    /// `metadata` is the draft board a first save writes with the Citation.
    func ensureCitationID(_ values: CitationFieldsDraft.Values, metadata: CatalogMetadataDraft? = nil) async throws -> String {
        if let citationID, !citationID.isEmpty {
            return citationID
        }
        isCreatingCitation = true
        defer { isCreatingCitation = false }
        return try await createCitationIfNeeded(values, metadata: metadata)
    }

    private func createCitationIfNeeded(_ values: CitationFieldsDraft.Values, metadata: CatalogMetadataDraft?) async throws -> String {
        if let citationID, !citationID.isEmpty {
            return citationID
        }
        guard let artifactID, !artifactID.isEmpty else {
            throw CitationComposerNeedArtifact()
        }
        let created = try await session.saving {
            try await store.createCitationWithObservations(
                projectDir: projectDir,
                userID: userID,
                graphID: graphID,
                artifactID: artifactID,
                locatorJSON: values.locator.encodeJSON(),
                transcription: values.transcription,
                description: values.description,
                transcriptionUncertain: values.transcriptionUncertain,
                transcriptionNote: values.transcriptionNote,
                citationNotes: [],
                observations: [],
                metadata: metadata
            )
        }
        citationID = created.0.id
        applyWrite(created.2)
        await reloadListedCitations()
        return created.0.id
    }

    func reloadListedCitations() async {
        guard let artifactID else { return }
        let key = citationsKey(artifactID: artifactID)
        let _: QueryHandle<[CatalogListedCitation]> = session.query(key)
        _ = await session.readyValue(key) as [CatalogListedCitation]?
    }
}

struct CitationComposerNeedArtifact: Error {}
