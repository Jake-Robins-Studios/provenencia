import Foundation

/// A host over a saved owner's board: each write goes through the store and the session's door, and
/// the rows live where the place that holds the owner keeps them (the Source page's workspace, the
/// composer's cached Citation list). A page builds one with closures over its own context; the host
/// never learns which page it is on.
@MainActor
final class LiveMetadataBoardHost: MetadataBoardHost {
    private let owner: MetadataOwner
    private let store: any GenealogyStore
    private let session: WorkspaceSession
    private let projectDir: String
    private let userID: String
    private let fieldsProvider: () -> [CatalogMetadataField]
    private let rows: () -> [CatalogMetadataEntry]
    private let patch: ([CatalogMetadataEntry], CatalogWriteEffects) -> Void
    private let fail: (Error) -> String?
    private let showsFailure: (String) -> Void
    private let clearsFailure: () -> Void

    /// - Parameters:
    ///   - rows: the owner's cached rows.
    ///   - patch: writes rows (and a write's effects) into the cache.
    ///   - fail: the message for a failed write, nil when the owner is gone and its page is leaving.
    ///   - showFailure: shows a failure message where the page's failures show.
    ///   - clearFailure: clears the failure a previous write showed.
    init(
        owner: MetadataOwner,
        store: any GenealogyStore,
        session: WorkspaceSession,
        projectDir: String,
        userID: String,
        fields: @escaping () -> [CatalogMetadataField],
        rows: @escaping () -> [CatalogMetadataEntry],
        patch: @escaping ([CatalogMetadataEntry], CatalogWriteEffects) -> Void,
        fail: @escaping (Error) -> String?,
        showFailure: @escaping (String) -> Void,
        clearFailure: @escaping () -> Void
    ) {
        self.owner = owner
        self.store = store
        self.session = session
        self.projectDir = projectDir
        self.userID = userID
        self.fieldsProvider = fields
        self.rows = rows
        self.patch = patch
        self.fail = fail
        self.showsFailure = showFailure
        self.clearsFailure = clearFailure
    }

    /// The rows the board last showed: what its setter wrote, or what the page last synced.
    /// Nil before either. The board resets its drafts when the cached rows differ from these.
    private var shownRows: [CatalogMetadataEntry]?

    /// The cached rows. The setter records the rows, then patches the cache with them (the
    /// optimistic reorder, then each write's answer) with no effects: `didWrite` applies the
    /// effects, and its patch of the same rows changes nothing.
    var entries: [CatalogMetadataEntry] {
        get { rows() }
        set {
            shownRows = newValue
            patch(newValue, .empty)
        }
    }

    /// Records the cached rows the page just synced and answers the rows the board showed before
    /// (nil on the first call, so the first sync resets as it always did).
    func takeCachedRows(_ rows: [CatalogMetadataEntry]) -> [CatalogMetadataEntry]? {
        defer { shownRows = rows }
        return shownRows
    }

    var fields: [CatalogMetadataField] { fieldsProvider() }
    var confirmsClear: Bool { true }
    var isChanged: Bool { false }

    func set(fieldID: String, valueText: String, mark: CatalogValueMark?) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await store.setMetadata(
                projectDir: projectDir, userID: userID, owner: owner,
                fieldID: fieldID, valueText: valueText, mark: mark
            )
        }
    }

    func clear(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await store.clearMetadata(projectDir: projectDir, userID: userID, owner: owner, fieldID: fieldID)
        }
    }

    func dismissSuggestion(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await store.dismissMetadataSuggestion(projectDir: projectDir, userID: userID, owner: owner, fieldID: fieldID)
        }
    }

    func reorder(fieldIDs: [String]) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await store.reorderMetadata(projectDir: projectDir, userID: userID, owner: owner, fieldIDs: fieldIDs)
        }
    }

    /// A board write through the session's door. A write that saved while its call failed
    /// (`CatalogSavedWithoutRow`) answers the rows the board shows and no effects: the session
    /// already reloaded what the write touched, and that reload replaces the rows.
    private func saved(
        _ write: () async throws -> ([CatalogMetadataEntry], CatalogWriteEffects)
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        do {
            return try await session.saving(write)
        } catch is CatalogSavedWithoutRow {
            return (entries, .empty)
        }
    }

    func didWrite(_ effects: CatalogWriteEffects) {
        patch(entries, effects)
    }
    func clearFailure() { clearsFailure() }
    func failureMessage(for error: Error) -> String? { fail(error) }
    func showFailure(_ message: String) { showsFailure(message) }
}
