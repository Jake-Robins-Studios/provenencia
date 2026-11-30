import Foundation
import Observation

/// Shared dependencies and workspace state for the Source page section
/// models (identity, credibility, metadata, notes, artifacts).
///
/// The workspace is the single source of truth: sections read saved values
/// from it and mutate it directly after successful writes. Non-field
/// failures surface through `pageError`; section-specific validation stays
/// on the owning section.
@MainActor
@Observable
final class SourcePageContext {
    let sourceID: String
    let projectDir: String
    let userID: String
    let store: any GenealogyStore
    let session: WorkspaceSession

    var workspace: CatalogSourceWorkspace?
    /// Non-field failure banner shared by the page sections: one value, so a title can never
    /// pair with another write's message. Written only through `showPageError`.
    struct PageError: Equatable {
        var title: String?
        var message: String
    }

    private(set) var pageError: PageError?
    /// How many times a page error has been shown; clearing does not change it. The page folds
    /// it into its scroll-reset key so a new error scrolls up to the banner.
    private(set) var pageErrorShownCount = 0
    /// The notice to show when a write found this Source deleted; the page leaves
    /// for the Sources list while it is set.
    var gone: String?

    /// After a file is attached: when the engine could not read its image for a thumbnail,
    /// a warning toast says so, since the Artifact shows the plain fallback with no reason.
    func noteThumbnailRefused(_ refused: Bool, filename: String) {
        guard refused else { return }
        session.toasts.add(
            tone: .warning,
            title: L10n.Sources.toastNoPreviewTitle,
            message: L10n.Sources.toastNoPreviewBody(name: filename)
        )
    }

    /// Clears the shared banner before a new section mutation.
    func clearPageError() {
        pageError = nil
    }

    /// Shows `message` (with an optional bold `title`) in the shared banner.
    func showPageError(_ message: String, title: String? = nil) {
        pageError = PageError(title: title, message: message)
        pageErrorShownCount += 1
    }

    /// The one door for a failed Source page write. A Source deleted while this page was cached sets `gone`
    /// and returns nil: the caller returns without writing any state, the page is leaving.
    /// Any other failure returns its message for the caller to show.
    func fail(_ error: Error) -> String? {
        if (error as? CoreInvokeError)?.engineCode == .sourceNotFound {
            gone = L10n.Sources.sourceDeletedNotice(title: source?.title ?? "")
            return nil
        }
        return L10n.Errors.message(for: error)
    }

    /// A failed write whose answer is the page banner: `fail`, then the banner, with `wrap`
    /// shaping the message (and `title` heading it). False when the Source was deleted
    /// and the page is leaving, so the caller returns without writing state.
    @discardableResult
    func showFailure(
        _ error: Error,
        title: String? = nil,
        wrap: (String) -> String = { $0 }
    ) -> Bool {
        guard let message = fail(error) else { return false }
        showPageError(wrap(message), title: title)
        return true
    }

    init(
        sourceID: String,
        projectDir: String,
        userID: String,
        store: any GenealogyStore,
        session: WorkspaceSession
    ) {
        self.sourceID = sourceID
        self.projectDir = projectDir
        self.userID = userID
        self.store = store
        self.session = session
    }

    var source: CatalogSource? { workspace?.source }

    /// The Source's Evidence graphs in the session's name order when the
    /// session has them; nil otherwise (the list is loading, failed, or not
    /// refreshed), so no graph group shows.
    var evidenceGraphs: [CatalogEvidenceGraph]? {
        guard case .loaded(let graphs) = session.evidenceGraphsRead(sourceID: sourceID) else { return nil }
        return graphs
    }

    /// True while the graph list has not arrived.
    var evidenceGraphsLoading: Bool {
        if case .loading = session.evidenceGraphsRead(sourceID: sourceID) { return true }
        return false
    }

    // MARK: Shared vocabulary

    // Read from the shared list caches rather than the page payload: one cache
    // owns each list, so adding a field on the Metadata page shows up here
    // without busting the page. Empty until the list loads — `PlaceRegistry`
    // warms all three alongside the workspace.

    var types: [CatalogSourceType] {
        let handle: QueryHandle<[CatalogSourceType]>? = session.sourceTypesHandle
        return handle?.value ?? []
    }

    /// The Source's type icon, for Artifact thumbnails and covers that have no file.
    var sourceTypeIconKey: String? {
        types.iconKey(forTypeID: source?.sourceTypeID)
    }

    var grades: [CatalogCredibilityGrade] {
        let handle: QueryHandle<[CatalogCredibilityGrade]>? = session.queryHandle(
            .credibilityGradesList(project: session.projectKey)
        )
        return handle?.value ?? []
    }

    var fields: [CatalogMetadataField] {
        let handle: QueryHandle<[CatalogMetadataField]>? = session.queryHandle(
            .metadataFieldsList(project: session.projectKey)
        )
        return handle?.value ?? []
    }

    /// The rows the page holds for an owner's board, empty when it holds none: the one reader
    /// every section and board host uses.
    func metadataRows(for owner: MetadataOwner) -> [CatalogMetadataEntry] {
        workspace?.metadataRows(for: owner) ?? []
    }

    /// Puts a Save's rows for an owner on the page, then applies its effects with the cache
    /// patch that carries the same rows, so no reload follows for the owner's own rows: the one
    /// apply every owner's metadata write uses (the Artifact sheet, the graph form, the Source's
    /// live board). A Source's value write also reports `inherited_values`, which reloads the
    /// page, since the boards below it show that value and flag a list field it now holds or lacks.
    func applySavedMetadata(_ rows: [CatalogMetadataEntry], owner: MetadataOwner, effects: CatalogWriteEffects) {
        workspace?.setMetadataRows(rows, for: owner)
        session.apply(effects, .wroteMetadataBoard(sourceId: sourceID, owner: owner, entries: rows))
    }

    /// True while any owner's form (Artifact sheet, graph form) is up; the page model supplies it.
    var hasOpenOwnerForm: @MainActor () -> Bool = { false }

    /// True while an owner's Add form is reading the draft board, whichever section started it: one
    /// read at a time, and no edit or drop opens a form meanwhile.
    private(set) var isOpeningForm = false

    /// The owners directly above a new Artifact or graph: this Source. What an Add form's draft board
    /// reads and re-reads against.
    var draftParents: [MetadataOwner] { [MetadataOwner(level: .source, id: sourceID)] }

    /// The read-first half of every owner's Add: the engine's draft board the new owner starts with
    /// (`GetDraftMetadataBoard`), read once when the form opens, so it is not a cached query (a
    /// form's rows live as long as the form). Nil when another form is already opening or any owner's form is open, before the
    /// read and again after it (a form opened while it ran, from a pencil or "+n more", is not
    /// replaced), or when the read failed (the page banner shows the message).
    func readDraftBoardForAdd(level: Level) async -> [CatalogMetadataEntry]? {
        guard !isOpeningForm, !hasOpenOwnerForm() else { return nil }
        isOpeningForm = true
        defer { isOpeningForm = false }
        do {
            let rows = try await store.getDraftMetadataBoard(
                projectDir: projectDir,
                parents: draftParents,
                level: level,
                owner: nil,
                newSource: nil,
                metadata: nil
            )
            return hasOpenOwnerForm() ? nil : rows
        } catch {
            showFailure(error)
            return nil
        }
    }

    /// Applies an enriched Source (cover fields included) to the workspace and
    /// list cache. Pass `typeChanged` when the write moved the Source to another
    /// type, so its suggested metadata rows and per-type counts refetch. The
    /// write's `effects` name its graphs and Source activity; the mutation
    /// carries the enriched row.
    func applySource(_ source: CatalogSource, effects: CatalogWriteEffects, typeChanged: Bool = false) {
        workspace?.source = source
        session.apply(effects, typeChanged ? .changedSourceType(source) : .updatedSource(source))
    }

    /// Applies a non-identity page write (note, artifact, credibility): the
    /// write's effects move the cached lists, and this page's workspace follows
    /// the mutation.
    func applyWrite(_ effects: CatalogWriteEffects) {
        session.apply(effects, .mutatedSourceWorkspace(sourceId: sourceID))
    }

    /// Sets this page's workspace and writes the same value to the cached
    /// workspace, so a later patch of that cache starts from what the page shows.
    func setWorkspace(_ ws: CatalogSourceWorkspace) {
        workspace = ws
        session.setQueryValue(
            CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: sourceID),
            value: ws
        )
    }

    /// Pins a file-bearing Artifact as cover, or reverts to the type icon.
    func setSourceCover(mode: String, primaryArtifactID: String = "") async -> Bool {
        clearPageError()
        do {
            let (updated, effects) = try await store.setSourceCover(
                projectDir: projectDir,
                userID: userID,
                sourceID: sourceID,
                coverMode: mode,
                primaryArtifactID: primaryArtifactID
            )
            applySource(updated, effects: effects)
            return true
        } catch {
            // A gone Source: the page is leaving, nothing is shown.
            showFailure(error)
            return false
        }
    }
}
