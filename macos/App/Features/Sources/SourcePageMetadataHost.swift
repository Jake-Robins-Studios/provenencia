import Foundation

/// A host over the Source page: the Source's own rows inside the page's
/// workspace, its writes through the page's store, and its failures in the
/// page banner.
@MainActor
final class SourcePageMetadataHost: MetadataBoardHost {
    private let context: SourcePageContext
    private let owner: MetadataOwner

    init(context: SourcePageContext) {
        self.context = context
        self.owner = MetadataOwner(level: .source, id: context.sourceID)
    }

    /// The rows the board last showed: what its setter wrote, or what the page last synced.
    /// Nil before either. The board resets its drafts when the cached rows differ from these.
    private var shownRows: [CatalogMetadataEntry]?

    /// The cached page's rows. The setter records the rows, then patches the cache with them (the
    /// optimistic reorder, then each write's answer) with no effects: `didWrite` applies the
    /// effects, and its patch of the same rows changes nothing.
    var entries: [CatalogMetadataEntry] {
        get { context.metadataRows(for: owner) }
        set {
            shownRows = newValue
            context.applyWrite([.metadataRows(owner: owner, entries: newValue)], effects: .empty)
        }
    }

    /// Records the cached rows the page just synced and answers the rows the board showed before
    /// (nil on the first call, so the first sync resets as it always did).
    func takeCachedRows(_ rows: [CatalogMetadataEntry]) -> [CatalogMetadataEntry]? {
        defer { shownRows = rows }
        return shownRows
    }

    var fields: [CatalogMetadataField] { context.fields }
    var confirmsClear: Bool { true }
    var isChanged: Bool { false }

    func set(fieldID: String, valueText: String, mark: CatalogValueMark?) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await context.store.setMetadata(
                projectDir: context.projectDir, userID: context.userID, owner: owner,
                fieldID: fieldID, valueText: valueText, mark: mark
            )
        }
    }

    func clear(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await context.store.clearMetadata(
                projectDir: context.projectDir, userID: context.userID, owner: owner, fieldID: fieldID
            )
        }
    }

    func dismissSuggestion(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await context.store.dismissMetadataSuggestion(
                projectDir: context.projectDir, userID: context.userID, owner: owner, fieldID: fieldID
            )
        }
    }

    func reorder(fieldIDs: [String]) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        try await saved {
            try await context.store.reorderMetadata(
                projectDir: context.projectDir, userID: context.userID, owner: owner, fieldIDs: fieldIDs
            )
        }
    }

    /// A board write through the session's door. A write that saved while its call failed
    /// (`CatalogSavedWithoutRow`) answers the rows the board shows and no effects: the session
    /// already reloaded what the write touched, and that reload replaces the rows.
    private func saved(
        _ write: () async throws -> ([CatalogMetadataEntry], CatalogWriteEffects)
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        do {
            return try await context.session.saving(write)
        } catch is CatalogSavedWithoutRow {
            return (entries, .empty)
        }
    }

    func didWrite(_ effects: CatalogWriteEffects) {
        context.applyWrite([.metadataRows(owner: owner, entries: entries)], effects: effects)
    }
    func clearFailure() { context.clearPageError() }
    func failureMessage(for error: Error) -> String? { context.fail(error) }
    func showFailure(_ message: String) { context.showPageError(message) }
}
