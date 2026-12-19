import Foundation
import Observation

/// What the Copy Source form lets the researcher choose: the Source fields, whether the original's
/// credibility comes over, and which Artifacts come over. Artifacts are opt-in: none is checked
/// until the researcher checks it. The metadata board is the model's.
struct SourceCopyChoices {
    var draft: SourcesModel.Draft
    var includeCredibility = true
    var includedArtifactIDs: Set<String> = []

    /// The same choices when the same head would be sent (so More options, or a trailing space, is no
    /// change) and the same parts are kept.
    func hasSameChoices(as other: SourceCopyChoices) -> Bool {
        draft.sent == other.draft.sent
            && includeCredibility == other.includeCredibility
            && includedArtifactIDs == other.includedArtifactIDs
    }
}

/// State of the Copy Source form: the Source fields filled from the original when it opens, the
/// original's metadata as a board the researcher edits, which parts the original has, what the
/// researcher kept, and the copy itself. Both hosts (the Source page and the Sources list) present the
/// same model through `View.sourceCopyDialog`.
@MainActor
@Observable
final class SourceCopyModel {
    /// Where the metadata board stands: being read for the first time, held (and edited), or not
    /// readable (the opening read or the fields list failed).
    enum BoardPhase {
        case opening
        case ready(MetadataBoardModel, MetadataDraftHost)
        case failed
    }

    let original: CatalogSource
    /// A changed Type reads the board again (`typeChanged`): every value stays, the empty suggestions
    /// are the new type's.
    var choices: SourceCopyChoices {
        didSet {
            let type = choices.draft.sourceTypeID
            if type != oldValue.draft.sourceTypeID, !type.isEmpty { typeChanged() }
        }
    }
    let prefill: SourceCopyChoices
    var titleError: String?
    var copyError: String?
    private(set) var isSaving = false
    /// The body's return to the top when a refused copy shows its Callout there.
    private(set) var scroll = PVFormDialogScroll()
    private(set) var phase: BoardPhase = .opening
    /// The opening read, then the fields list; tests await it.
    @ObservationIgnored private(set) var boardTask: Task<Void, Never>?
    /// A type change's, or Read again's, re-read of the rows; tests await it.
    @ObservationIgnored private(set) var rereadTask: Task<Void, Never>?

    private let session: WorkspaceSession
    private let userID: String
    private let store: any GenealogyStore
    private let workspaceKey: CatalogQueryKey
    private let workspaceHandle: QueryHandle<CatalogSourceWorkspace>
    private let typesHandle: QueryHandle<[CatalogSourceType]>
    private let fieldsKey: CatalogQueryKey
    /// The one annotator every board read goes through: the opening read (no draft) and the host's
    /// re-reads. Built at the end of `init`.
    @ObservationIgnored private var annotator: MetadataDraftHost.Annotate?

    init(
        original: CatalogSource,
        session: WorkspaceSession,
        userID: String,
        store: any GenealogyStore
    ) {
        self.original = original
        self.session = session
        self.userID = userID
        self.store = store
        let key = CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: original.id)
        workspaceKey = key
        workspaceHandle = session.query(key)
        typesHandle = session.query(session.sourceTypesKey)
        let prefill = SourceCopyChoices(
            draft: SourcesModel.Draft(
                sourceTypeID: original.sourceTypeID,
                title: L10n.Sources.copySourceTitlePrefill(original.title),
                description: original.description,
                date: original.date.map(DateValueDraft.init(from:)) ?? .empty(),
                isPrivate: !original.isPublic,
                dateMark: original.dateMark
            )
        )
        self.prefill = prefill
        choices = prefill
        fieldsKey = .metadataFieldsList(project: session.projectKey)
        annotator = store.draftBoardAnnotator(
            projectDir: session.projectKey.projectDir,
            level: .source,
            owner: { nil },
            parents: [],
            newSource: { [weak self] in self?.newSource }
        )
        openBoard()
    }

    /// What the board reads send: the type the sheet shows, the original as the seed, and the date
    /// and mark the sheet holds.
    private var newSource: CatalogNewSource {
        let sent = choices.draft.sent
        return CatalogNewSource(
            sourceTypeID: sent.sourceTypeID, seedSourceID: original.id, date: sent.date, dateMark: sent.dateMark
        )
    }

    // MARK: Reads

    var workspace: CatalogSourceWorkspace? { workspaceHandle.value }

    /// Project folder for resolving `objects/…` thumbnail paths.
    var projectDir: String { session.projectKey.projectDir }

    var types: [CatalogSourceType] { typesHandle.value ?? [] }

    /// The original's type icon, for Artifact thumbnails that have no file.
    var sourceTypeIconKey: String? {
        types.iconKey(forTypeID: original.sourceTypeID)
    }

    /// A value wins: a failed refetch keeps the stale parts and stays `.ready`.
    var loadState: PVFormLoadState { workspaceHandle.read.formLoadState }

    /// The metadata board once it is read; kept while a later read fails or runs.
    var board: MetadataBoardModel? {
        if case .ready(let board, _) = phase { return board }
        return nil
    }

    /// The host the board's draft and re-reads go through, once the board is read.
    private var draftHost: MetadataDraftHost? {
        if case .ready(_, let host) = phase { return host }
        return nil
    }

    /// What the Metadata field shows: loading until the first read and the fields list are in; a
    /// failure in the board's place (the opening read, or a re-read that failed); else the board.
    var boardLoadState: PVFormLoadState {
        switch phase {
        case .opening: return .loading
        case .failed: return .failed(Self.loadFailureMessage)
        case .ready:
            if case .failed = draftHost?.rowsState { return .failed(Self.loadFailureMessage) }
            return .ready
        }
    }

    /// What the board's place shows when it cannot be read, whatever the cause.
    private static var loadFailureMessage: String {
        L10n.string(L10n.Sources.copySourceMetadataLoadErrorMessage)
    }

    /// A re-read of the rows is running: the board shows as it was, not editable.
    var isReadingBoard: Bool { draftHost?.rowsState == .due }

    var credibilityAvailable: Bool { workspace?.credibility != nil }

    private var artifactIDs: [String] { (workspace?.artifacts ?? []).map(\.id) }

    /// The original's checked Artifacts in workspace order.
    var artifactIDsToCopy: [String] {
        artifactIDs.filter(choices.includedArtifactIDs.contains)
    }

    /// The unchecked Artifacts, as ``PVArtifactChecklist`` binds them: every Artifact not opted in.
    var excludedArtifactIDs: Set<String> {
        get { Set(artifactIDs).subtracting(choices.includedArtifactIDs) }
        set { choices.includedArtifactIDs = Set(artifactIDs).subtracting(newValue) }
    }

    var canCopy: Bool {
        loadState == .ready && boardLoadState == .ready && !isReadingBoard && !isSaving
            && choices.draft.validation.isValid
    }

    var isDirty: Bool { !choices.hasSameChoices(as: prefill) || (board?.hasUnsavedChanges ?? false) }

    // MARK: Actions

    /// Reads the original's parts again, in every state.
    func reloadWorkspace() {
        let _: QueryHandle<CatalogSourceWorkspace> = session.reread(workspaceKey)
    }

    /// Reads the metadata board again after a failure: the opening read from the start, or a type
    /// change's rows with every edit kept.
    func readBoardAgain() {
        switch phase {
        case .opening:
            return
        case .failed:
            openBoard()
        case .ready(let board, let host):
            guard case .failed = host.rowsState else { return }
            rereadTask = Task { @MainActor in await board.rereadRows(on: host) }
        }
    }

    /// The opening read, then the fields list; with both, the host and its board. A newer opening
    /// (a type change before the board was built) makes this one return without touching `phase`.
    private func openBoard() {
        boardTask?.cancel()
        phase = .opening
        guard let annotator else { return }
        // Warmed on every opening: `readyValue` starts no load, and a failed list is read again here.
        let _: QueryHandle<[CatalogMetadataField]> = session.query(fieldsKey)
        boardTask = Task { @MainActor [weak self] in
            do {
                let rows = try await annotator(nil)
                if Task.isCancelled { return }
                guard let self else { return }
                let fields: [CatalogMetadataField]? = await session.readyValue(fieldsKey)
                if Task.isCancelled { return }
                guard let fields else {
                    phase = .failed
                    return
                }
                let host = MetadataDraftHost(entries: rows, fields: fields)
                host.annotate = annotator
                phase = .ready(MetadataBoardModel(host: host), host)
            } catch {
                if Task.isCancelled { return }
                self?.phase = .failed
            }
        }
    }

    private func typeChanged() {
        if case .ready(let board, let host) = phase {
            rereadTask = Task { @MainActor in await board.rereadRows(on: host) }
        } else {
            openBoard()
        }
    }

    /// `.saved` carries the copy for the host to open; `.savedWithoutRow` closes the form with no
    /// row (the write saved and its reply was lost). On failure the form keeps every choice.
    func copy() async -> CatalogSheetSave<CatalogSource> {
        guard !isSaving else { return .failed }
        copyError = nil
        if let message = board?.unconfirmedInputMessage {
            copyError = message
            scroll.toTop()
            return .failed
        }
        let validation = choices.draft.validation
        titleError = validation.titleError
        guard validation.isValid else { return .failed }

        isSaving = true
        defer { isSaving = false }
        copyError = nil
        do {
            let (copy, effects) = try await session.saving {
                try await store.copySource(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    sourceID: original.id,
                    fields: choices.draft.sent,
                    metadata: draftHost?.draft,
                    copyCredibility: choices.includeCredibility && credibilityAvailable,
                    artifactIDs: artifactIDsToCopy
                )
            }
            // The row reaches the list through the effects' `source_holdings` re-read.
            session.apply(effects)
            return .saved(copy)
        } catch is CatalogSavedWithoutRow {
            return .savedWithoutRow
        } catch {
            if board?.showRefusal(error) == true { return .failed }
            copyError = L10n.Errors.message(for: error)
            scroll.toTop()
            return .failed
        }
    }
}
