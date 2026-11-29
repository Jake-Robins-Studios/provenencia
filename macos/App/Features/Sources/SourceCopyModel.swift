import Foundation
import Observation

/// What the Copy Source form lets the researcher choose: the Source fields, which of the original's
/// metadata and credibility come over, and which Artifacts are left out.
struct SourceCopyChoices {
    var draft: SourcesModel.Draft
    var includeMetadata = true
    var includeCredibility = true
    var excludedArtifactIDs: Set<String> = []

    /// The same choices when the same head would be sent (so More options, or a trailing space, is no
    /// change) and the same parts are kept.
    func hasSameChoices(as other: SourceCopyChoices) -> Bool {
        draft.sent == other.draft.sent
            && includeMetadata == other.includeMetadata
            && includeCredibility == other.includeCredibility
            && excludedArtifactIDs == other.excludedArtifactIDs
    }
}

/// State of the Copy Source form: the Source fields filled from the original when it opens, which parts
/// the original has, what the researcher kept, and the copy itself. Both hosts (the Source page and the
/// Sources list) present the same model through `View.sourceCopyDialog`.
@MainActor
@Observable
final class SourceCopyModel {
    let original: CatalogSource
    var choices: SourceCopyChoices
    let prefill: SourceCopyChoices
    var titleError: String?
    var typeError: String?
    var copyError: String?
    private(set) var isSaving = false
    /// The body's return to the top when a refused copy shows its Callout there.
    private(set) var scroll = PVFormDialogScroll()

    private let session: WorkspaceSession
    private let userID: String
    private let store: any GenealogyStore
    private let workspaceKey: CatalogQueryKey
    private let workspaceHandle: QueryHandle<CatalogSourceWorkspace>
    private let typesHandle: QueryHandle<[CatalogSourceType]>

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

    var metadataAvailable: Bool {
        guard let workspace else { return false }
        return !workspace.metadata.isEmpty
    }

    var credibilityAvailable: Bool { workspace?.credibility != nil }

    /// The original's Artifacts in workspace order, minus the unchecked ones.
    var artifactIDsToCopy: [String] {
        PVChecklistState.checkedIDs(
            ids: (workspace?.artifacts ?? []).map(\.id),
            excluded: choices.excludedArtifactIDs,
            locked: []
        )
    }

    var canCopy: Bool {
        loadState == .ready && !isSaving && choices.draft.validation.isValid
    }

    var isDirty: Bool { !choices.hasSameChoices(as: prefill) }

    // MARK: Actions

    /// Reads the original's parts again, in every state.
    func reloadWorkspace() {
        let _: QueryHandle<CatalogSourceWorkspace> = session.reread(workspaceKey)
    }

    /// On success returns the copy for the host to open. On failure the form
    /// keeps every choice.
    func copy() async -> CatalogSource? {
        guard !isSaving else { return nil }
        let validation = choices.draft.validation
        titleError = validation.titleError
        typeError = validation.typeError
        guard validation.isValid else { return nil }

        isSaving = true
        defer { isSaving = false }
        copyError = nil
        do {
            let (copy, effects) = try await store.copySource(
                projectDir: session.projectKey.projectDir,
                userID: userID,
                sourceID: original.id,
                fields: choices.draft.sent,
                copyMetadata: choices.includeMetadata && metadataAvailable,
                copyCredibility: choices.includeCredibility && credibilityAvailable,
                artifactIDs: artifactIDsToCopy
            )
            session.apply(effects, .createdSource(copy))
            return copy
        } catch {
            copyError = L10n.Errors.message(for: error)
            scroll.toTop()
            return nil
        }
    }
}
