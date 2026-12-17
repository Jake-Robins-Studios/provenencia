import Foundation
import Observation

/// State for the individual Source page: hydrates the workspace from
/// `WorkspaceSession` and composes the section models (identity, credibility,
/// metadata, notes, artifacts).
@MainActor
@Observable
final class SourcePageModel {
    // `var` (not `let`) so SwiftUI can form writable key paths for
    // `$model.section.draft` bindings; the sections are never reassigned.
    var identity: SourceIdentitySection
    var credibility: SourceCredibilitySection
    var metadata: MetadataBoardModel
    var notes: SourceNotesSection
    var artifacts: SourceArtifactsSection
    var graphs: SourceGraphsSection
    /// The page's one clear confirm, for every board on it.
    let metadataDialogs = MetadataBoardDialogs()

    /// The Copy Source form while it is open.
    var copying: SourceCopyModel?
    /// The Move to another Source dialog while it is open.
    var moving: SourceMoveModel?

    let deleteImpact = DeleteImpactFlow()
    var pendingImpact: PVDeleteImpactRequest? {
        get { deleteImpact.request }
        set { deleteImpact.applyRequest(newValue) }
    }
    var isDeletingResource: Bool { deleteImpact.isRunning }

    /// Session contributor name for the note composer byline.
    let sessionDisplayName: String

    /// True while `copySourceListEntry` renders; the menu row is disabled meanwhile.
    private(set) var isBuildingSourceListEntry = false

    private let context: SourcePageContext
    /// The Source's own metadata board host: it remembers the rows the board last showed.
    let metadataHost: LiveMetadataBoardHost
    /// Where the source-list entry is written; the general pasteboard unless a test says otherwise.
    private let writeClipboard: (PVClipboardPayload) -> Void
    /// Bumped to bring the metadata board into view (Keep editing). A page token, not the
    /// board's: the board is bridged, not changed, so it keeps no draft the page can show.
    private(set) var metadataShowRequest = 0

    init(
        sourceID: String,
        session: WorkspaceSession,
        userID: String,
        sessionDisplayName: String = "",
        store: any GenealogyStore,
        writeClipboard: @escaping (PVClipboardPayload) -> Void = PVClipboardCopyState.writeToGeneralPasteboard
    ) {
        self.writeClipboard = writeClipboard
        let context = SourcePageContext(
            sourceID: sourceID,
            projectDir: session.projectKey.projectDir,
            userID: userID,
            store: store,
            session: session
        )
        self.context = context
        self.sessionDisplayName = sessionDisplayName
        identity = SourceIdentitySection(context: context)
        credibility = SourceCredibilitySection(context: context)
        let owner = MetadataOwner(level: .source, id: sourceID)
        let host = LiveMetadataBoardHost(
            owner: owner, store: store, session: session, projectDir: context.projectDir, userID: userID,
            fields: { [unowned context] in context.fields },
            rows: { [unowned context] in context.metadataRows(for: owner) },
            patch: { [unowned context] rows, effects in
                context.applyWrite([.metadataRows(owner: owner, entries: rows)], effects: effects)
            },
            fail: { [unowned context] in context.fail($0) },
            showFailure: { [unowned context] in context.showPageError($0) },
            clearFailure: { [unowned context] in context.clearPageError() }
        )
        metadataHost = host
        metadata = MetadataBoardModel(host: host)
        notes = SourceNotesSection(context: context)
        artifacts = SourceArtifactsSection(context: context)
        graphs = SourceGraphsSection(context: context)
        context.hasOpenOwnerForm = { [unowned self] in artifacts.sheet != nil || graphs.form != nil }
    }

    var workspace: CatalogSourceWorkspace? { context.workspace }

    /// The saved rows the page holds for an owner's board (the Artifact rows' details column).
    func metadataRows(for owner: MetadataOwner) -> [CatalogMetadataEntry] { context.metadataRows(for: owner) }

    var source: CatalogSource? { context.source }

    /// Project folder for resolving `objects/…` thumbnail paths.
    var pageProjectDir: String { context.projectDir }

    /// Non-field failure banner shared by the page sections.
    var pageError: SourcePageContext.PageError? { context.pageError }
    var pageErrorShownCount: Int { context.pageErrorShownCount }

    /// The notice a write set when it found this Source deleted; the page leaves while it is set.
    var gone: String? { context.gone }

    /// The page's cache key, the one the view's handle and `readAgain()` use.
    var workspaceKey: CatalogQueryKey { context.workspaceKey }

    /// What the page shows for its read: the page's one leave rule. `.gone` when a write set
    /// `context.gone` or the read reports `sources.not_found`, else the shared fold.
    func presentation(
        _ reading: QueryReading<CatalogSourceWorkspace>,
        isFetching: Bool
    ) -> ReadPresentation<CatalogSourceWorkspace> {
        if context.gone != nil { return .gone }
        return ReadPresentation(reading, isFetching: isFetching, gone: .sourceNotFound) { $0 }
    }

    /// The notice to show as the page leaves: the write path's (`context.gone`), else the
    /// "no longer exists" copy. Nil unless `presentation` is `.gone`. Pure and read at body time,
    /// so a Back visit to a deleted Source already has it on the first pass.
    func goneNotice(_ presentation: ReadPresentation<CatalogSourceWorkspace>) -> String? {
        guard presentation == .gone else { return nil }
        return context.gone ?? L10n.string(L10n.Errors.sourcesNotFound)
    }

    /// Reads the page's workspace again while the handle keeps its value and error, so the notice and
    /// the rows stay up during the retry; the notice's Try again.
    func readAgain() {
        let _: QueryHandle<CatalogSourceWorkspace> = context.session.reread(context.workspaceKey)
    }

    /// The content pane takes a file drop when the page holds its Source and no sheet is already up.
    var acceptsArtifactPageDrop: Bool {
        workspace != nil
            && !context.isOpeningForm
            && !context.hasOpenOwnerForm()
            && metadataDialogs.pending == nil
            && notes.pendingDelete == nil
            && pendingImpact == nil
    }

    /// Loads the workspace and page vocabulary, then syncs section state
    /// (tests and previews; navigation warms the same keys via `PlaceRegistry`).
    func warmFromSession() async {
        let session = context.session
        let handle: QueryHandle<CatalogSourceWorkspace> = session.reread(context.workspaceKey)
        let types: QueryHandle<[CatalogSourceType]> = session.query(session.sourceTypesKey)
        let grades: QueryHandle<[CatalogCredibilityGrade]> = session.query(
            .credibilityGradesList(project: session.projectKey)
        )
        let fields: QueryHandle<[CatalogMetadataField]> = session.query(
            .metadataFieldsList(project: session.projectKey)
        )
        let _: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        var waited: UInt64 = 0
        let step: UInt64 = 10_000_000
        while waited < 2_000_000_000 {
            if handle.status == .error { break }
            if handle.status == .ready, !handle.isFetching,
               types.status != .loading, grades.status != .loading, fields.status != .loading
            {
                break
            }
            await Task.yield()
            try? await Task.sleep(nanoseconds: step)
            waited += step
        }
        sync(from: handle)
    }

    /// Resets the board from a new cached value.
    func sync(from handle: QueryHandle<CatalogSourceWorkspace>) {
        guard let workspace = handle.value else { return }
        apply(workspace)
    }

    private func apply(_ workspace: CatalogSourceWorkspace) {
        // The page reads the cached value, so there is nothing to copy. The board resets only
        // when the cached rows differ from the rows it last showed (the host remembers them), so a
        // patch that carries the board's own rows keeps an edit begun since. The page banner stays
        // until the next write clears it: a patch (the revert after a failed reorder) must not wipe it.
        let rows = workspace.metadataRows(for: MetadataOwner(level: .source, id: context.sourceID)) ?? []
        metadata.resetIfChanged(from: metadataHost.takeCachedRows(rows), to: rows)
    }

    /// The page's entries on the window's list of unsaved work, in page order: each inline draft
    /// (title, type, description, credibility), the live metadata board, then the notes. The page
    /// installs them once; each closure is read when the leave check asks.
    var unsavedEntries: [PVUnsavedAsked] {
        identity.unsavedEntries + credibility.unsavedEntries + [metadataEntry] + notes.unsavedEntries
    }

    /// The metadata board's entry. Every leave unmounts the board, so its draft is asked here:
    /// it reports its own state, Discard does nothing (the unmount drops it), and Keep editing
    /// brings the board into view.
    private var metadataEntry: PVUnsavedAsked {
        PVUnsavedAsked(
            state: { [weak self] in self?.metadata.unsavedState },
            label: { L10n.string(L10n.Sources.unsavedMetadata) },
            discard: {},
            show: { [weak self] in self?.metadataShowRequest += 1 },
            saveFailed: { [weak self] in self?.metadata.hasSaveFailure ?? false }
        )
    }

    /// Whether the menu offers Copy source-list entry: the Source's type has a list format. False
    /// while the types list is unloaded or lacks the type.
    var offersSourceListEntry: Bool {
        guard let source else { return false }
        return context.session.sourceType(id: source.sourceTypeID)?.hasListFormat == true
    }

    /// Renders the Source's list form and copies it as rich text and plain text, then says so in a
    /// toast. Renders on each call and holds nothing. An empty render and a failure say so in a toast
    /// and copy nothing; a Source deleted meanwhile leaves the page through `context.fail`.
    func copySourceListEntry() async {
        isBuildingSourceListEntry = true
        defer { isBuildingSourceListEntry = false }
        let toasts = context.session.toasts
        do {
            let preview = try await context.store.renderCitationPreview(
                projectDir: context.projectDir,
                form: .list,
                format: nil,
                fieldChoices: [:],
                sourceID: context.sourceID
            )
            let render = preview.render
            if render.isEmpty {
                toasts.add(
                    tone: .info,
                    title: L10n.string(L10n.Sources.toastSourceListEntryEmptyTitle),
                    message: nil
                )
                return
            }
            writeClipboard(PVClipboardPayload(plain: render.plain, rich: render.styled))
            toasts.add(
                tone: .success,
                title: L10n.string(L10n.Sources.toastSourceListEntryCopiedTitle),
                message: render.plain
            )
        } catch {
            guard let message = context.fail(error) else { return }
            toasts.add(
                tone: .danger,
                title: L10n.string(L10n.Sources.toastSourceListEntryFailedTitle),
                message: message
            )
        }
    }

    /// Opens the Copy Source form for this page's Source.
    func openCopy() {
        guard let source else { return }
        copying = SourceCopyModel(
            original: source,
            session: context.session,
            userID: context.userID,
            store: context.store
        )
    }

    /// Opens the Move dialog for one of this page's Artifacts; nothing opens for an id the page does not hold.
    func openMove(artifactID: String) {
        guard let art = artifacts.items.first(where: { $0.id == artifactID }) else { return }
        openMove(seed: .artifact(art.id), title: art.displayTitle, ref: art.ref)
    }

    /// Opens the Move dialog for one of this page's Evidence graphs; nothing opens for an id the page does not hold.
    func openMove(graphID: String) {
        guard let graph = graphs.ownGraph(id: graphID) else { return }
        openMove(seed: .graph(graph.id), title: graph.name, ref: graph.ref)
    }

    private func openMove(seed: CatalogSourceMoveSeed, title: String, ref: String) {
        guard let source else { return }
        moving = SourceMoveModel(
            seed: seed,
            origin: source,
            seedTitle: title,
            seedRef: ref,
            sourceTypeIconKey: context.sourceTypeIconKey,
            session: context.session,
            userID: context.userID,
            store: context.store
        )
    }

    func askDeleteSource() async {
        guard let source else { return }
        await presentImpact(kind: .source, id: source.id, ref: source.ref, title: source.title)
    }

    func askDeleteGraph(id: String) async {
        guard let graph = graphs.ownGraph(id: id) else { return }
        await presentImpact(kind: .evidenceGraph, id: graph.id, ref: graph.ref, title: graph.name)
    }

    func askDeleteArtifact(id: String) async {
        guard let art = artifacts.items.first(where: { $0.id == id }) else { return }
        await presentImpact(kind: .artifact, id: art.id, ref: art.ref, title: art.displayTitle)
    }

    /// Returns true when the Source itself was erased. `leave` runs once, inside the write's
    /// application, when it was; a failed write does not run it.
    @discardableResult
    func confirmResourceDelete(leaving leave: () -> Void) async -> Bool {
        let kind = deleteImpact.request.flatMap { DeleteImpactKind(rawValue: $0.target.kind) }
        let erasedSource = await deleteImpact.confirm { target in
            switch DeleteImpactKind(rawValue: target.kind) {
            case .source:
                do {
                    let effects = try await context.session.saving {
                        try await context.store.deleteSource(
                            projectDir: context.projectDir,
                            userID: context.userID,
                            sourceID: target.id
                        )
                    }
                    context.session.apply(effects, leavingPage: leave)
                } catch is CatalogSavedWithoutRow {
                    // Saved: the session reloaded what the Source touched, so only the page is left.
                    context.session.apply(.empty, leavingPage: leave)
                }
            case .artifact:
                let effects: CatalogWriteEffects
                do {
                    effects = try await context.session.saving {
                        try await context.store.deleteArtifact(
                            projectDir: context.projectDir,
                            userID: context.userID,
                            artifactID: target.id
                        )
                    }
                } catch is CatalogSavedWithoutRow {
                    return
                }
                context.session.toasts.add(
                    tone: .success,
                    title: L10n.string(L10n.Sources.toastArtifactDeletedTitle),
                    message: L10n.Sources.toastArtifactDeletedBody(ref: target.ref)
                )
                // The row leaves at once through the effects' `deleted` Artifact id; they also
                // report `source_holdings` for the Source, so the page reloads once (the cover and
                // `hasArtifact` follow) and its Sources list row is re-read by id.
                context.session.apply(effects)
            case .evidenceGraph:
                // The effects refresh the graph list; a graph changes no
                // workspace field and no cover.
                let effects: CatalogWriteEffects
                do {
                    effects = try await context.session.saving {
                        try await context.store.deleteEvidenceGraph(
                            projectDir: context.projectDir,
                            userID: context.userID,
                            graphID: target.id
                        )
                    }
                } catch is CatalogSavedWithoutRow {
                    return
                }
                context.session.toasts.add(
                    tone: .success,
                    title: L10n.string(L10n.Sources.toastGraphDeletedTitle),
                    message: L10n.Sources.toastGraphDeletedBody(ref: target.ref)
                )
                context.session.apply(effects)
            default:
                return
            }
        }
        return erasedSource && kind == .source
    }

    private func presentImpact(kind: DeleteImpactKind, id: String, ref: String, title: String) async {
        context.clearPageError()
        await deleteImpact.ask(kind: kind, id: id, ref: ref, title: title) {
            try await self.context.store.getDeleteImpact(
                projectDir: self.context.projectDir,
                kind: kind,
                id: id
            )
        }
        if deleteImpact.request == nil, let message = deleteImpact.error {
            context.showPageError(message)
        }
    }
}
