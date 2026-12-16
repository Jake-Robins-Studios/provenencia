import Foundation
import Observation

/// What the Artifact sheet's text fields hold.
struct ArtifactSheetDraft: Equatable {
    var label = ""
    var description = ""
}

/// The Artifact sheet: one Artifact's label, description, Evidence graph links
/// and copy details, edited together and written by one Save, and the file to
/// ingest when the Artifact has none. Nothing is written until Save; Cancel
/// drops the model with everything in it.
@MainActor
@Observable
final class ArtifactSheetModel {
    enum Mode {
        case edit(CatalogArtifact)
        /// A new Artifact; `entries` are the engine's draft board: the Source type's suggestions, empty.
        case create(entries: [CatalogMetadataEntry])
    }

    /// Which part of the sheet its body opens at the top of.
    enum Section: Hashable {
        case top
        case graphs
        case copyDetails
        case file
    }

    let mode: Mode
    let opensAt: Section

    var draft: ArtifactSheetDraft
    /// What the text fields are measured against: what the sheet opened with, or what the
    /// last write wrote.
    private(set) var prefill: ArtifactSheetDraft
    var labelError: String?
    /// Why the last Save stopped, shown at the top of the sheet; nil otherwise.
    var saveError: String?
    private(set) var isSaving = false
    /// Where the scrolling body opened, and its return to the top when a Save stops with a message.
    private(set) var scroll: PVFormDialogScroll

    // MARK: File

    /// The file to ingest after the Artifact's other changes are written: in add mode any file,
    /// in edit mode only for an Artifact that takes its first file.
    var file = IngestFileChoice()
    /// The Artifact as the last write answered: the edited one before a Save, nil in add mode
    /// until the first Save makes it. After a refused file a retry saves onto it instead of
    /// creating another.
    private(set) var written: CatalogArtifact?
    /// The graph ids the last write left linking the Artifact; nil before a write. The retry
    /// measures the boxes against it: the session's graphs may not have reloaded yet.
    private(set) var savedGraphIDs: [String]?

    // MARK: Evidence graph links

    /// The Source's graphs when the sheet opened (or when the list first
    /// arrived), in the session's name order; nil while the session has none.
    private(set) var graphIDs: [String]?
    /// The unchecked graph ids, seeded with the graphs that do not link the Artifact.
    var excludedGraphIDs: Set<String> = []
    /// The engine's refusals to unlink this Artifact, from its preflight. Each
    /// locks its graph; Swift decides no lock.
    private let locks: UnlinkLocks
    var linkLoadState: PVFormLoadState { locks.state }
    /// The graph link read, so a test can await it.
    @ObservationIgnored var linkLoadTask: Task<Void, Never>?

    // MARK: Copy details

    let host: MetadataDraftHost
    let board: MetadataBoardModel

    private let context: SourcePageContext
    private let onSaved: @MainActor (CatalogArtifact, [CatalogMetadataEntry]?, CatalogWriteEffects) -> Void

    init(
        context: SourcePageContext,
        mode: Mode,
        opensAt: Section,
        onSaved: @escaping @MainActor (CatalogArtifact, [CatalogMetadataEntry]?, CatalogWriteEffects) -> Void
    ) {
        self.context = context
        self.mode = mode
        self.opensAt = opensAt
        scroll = PVFormDialogScroll(opensAt: opensAt == .top ? nil : AnyHashable(opensAt))
        self.onSaved = onSaved
        let initial: ArtifactSheetDraft
        switch mode {
        case .edit(let artifact):
            initial = ArtifactSheetDraft(label: artifact.label, description: artifact.description)
            written = artifact
            let rows = context.metadataRows(for: MetadataOwner(level: .artifact, id: artifact.id))
            host = MetadataDraftHost(entries: rows, fields: context.fields)
            locks = UnlinkLocks()
        case .create(let entries):
            initial = ArtifactSheetDraft()
            host = MetadataDraftHost(entries: entries, fields: context.fields)
            // A new Artifact is in no graph yet: nothing can keep it, so no lock is read.
            locks = UnlinkLocks(state: .ready)
        }
        prefill = initial
        draft = initial
        board = MetadataBoardModel(host: host)
        host.annotate = context.store.draftBoardAnnotator(
            projectDir: context.projectDir,
            level: .artifact,
            owner: { [weak self] in self?.artifactID.map { MetadataOwner(level: .artifact, id: $0) } },
            parents: context.draftParents
        )
        if visibleGraphs != nil { graphsChanged() }
    }

    /// "SRC-4KD2P · title" under the sheet's title.
    var subtitle: String {
        guard let source = context.source else { return "" }
        return "\(source.ref) · \(source.title)"
    }

    var isCreate: Bool {
        if case .create = mode { return true }
        return false
    }

    /// The Artifact this sheet writes: the edited one, or in add mode the one the first Save made.
    var artifactID: String? { written?.id }

    /// The name the File field shows read-only: the edited Artifact's file, or its ref when the
    /// file row is damaged. Nil draws the drop row: in add mode and for an Artifact that takes
    /// its first file.
    var keptFileName: String? {
        guard case .edit(let artifact) = mode, !artifact.takesFirstFile else { return nil }
        return artifact.fileDisplayName
    }

    // MARK: Graphs

    /// The Source's Evidence graphs when the session has them; nil otherwise,
    /// so no group shows.
    var visibleGraphs: [CatalogEvidenceGraph]? { context.evidenceGraphs }

    /// True while the graph list has not arrived, so the group shows its loading state.
    var awaitingGraphs: Bool { graphIDs == nil && context.evidenceGraphsLoading }

    /// The graph list changed: a sheet opened before it arrived gets its group
    /// now. Sets the graph choices and starts the lock read, once.
    func graphsChanged() {
        guard graphIDs == nil, let graphs = visibleGraphs else { return }
        graphIDs = graphs.map(\.id)
        excludedGraphIDs = Set(graphs.filter { !links($0) }.map(\.id))
        if !isCreate { linkLoadTask = Task { await loadLinkLocks() } }
    }

    /// Whether the graph links the Artifact for the sheet's purposes: the edited Artifact's
    /// links, or in add mode every graph (a new Artifact's untouched boxes are all checked).
    /// After the create the boxes are locked and a retry sends no links, so the made Artifact's
    /// links are never compared.
    private func links(_ graph: CatalogEvidenceGraph) -> Bool {
        switch mode {
        case .edit(let artifact): graph.links(artifact.id)
        case .create: true
        }
    }

    /// Add mode: the Artifact exists, so its graph boxes are read-only; a retry keeps its links.
    var graphsLocked: Bool { isCreate && written != nil }

    /// The graph ids whose session graph links the Artifact now.
    private var linkedGraphIDs: [String] {
        (graphIDs ?? []).filter {
            context.session.evidenceGraph(id: $0).map(links) == true
        }
    }

    /// Graph id to the hint under its locked row: one lock per graph, from the
    /// first block that names it.
    var lockedGraphs: [String: String] {
        locks.locked(by: \.graphID)
    }

    /// The checked graph ids in list order; a locked graph is always checked.
    var checkedGraphIDs: [String] {
        guard graphIDs != nil else { return [] }
        return PVChecklistState.checkedIDs(
            ids: graphIDs ?? [], excluded: excludedGraphIDs, locked: Set(lockedGraphs.keys)
        )
    }

    /// The graphs the sheet offers, read from the session in the order they were captured.
    var graphs: [CatalogEvidenceGraph] {
        (graphIDs ?? []).compactMap { context.session.evidenceGraph(id: $0) }
    }

    /// The graph boxes are read and none is checked: saving leaves the Artifact in no graph.
    var inNoGraph: Bool {
        graphIDs != nil && linkLoadState == .ready && checkedGraphIDs.isEmpty
    }

    /// A box was checked or unchecked since the sheet opened.
    var linksChanged: Bool {
        guard graphIDs != nil else { return false }
        return Set(checkedGraphIDs) != Set(savedGraphIDs ?? linkedGraphIDs)
    }

    /// Reads which graphs must keep the Artifact: one unlink preflight over a
    /// pair for every graph that links it. Every block the engine reports locks its graph.
    func loadLinkLocks() async {
        guard case .edit(let artifact) = mode, let graphIDs else { return }
        let artifactID = artifact.id
        let pairs = graphIDs.compactMap { graphID -> CatalogEvidenceGraphArtifactPair? in
            guard context.session.evidenceGraph(id: graphID)?.links(artifactID) == true else { return nil }
            return CatalogEvidenceGraphArtifactPair(graphID: graphID, artifactID: artifactID)
        }
        await locks.load(
            store: context.store,
            projectDir: context.projectDir,
            pairs: pairs,
            include: { $0.artifactID == artifactID },
            onError: { context.fail($0) }
        )
    }

    // MARK: Dirty and Save

    private var textChanged: Bool {
        let label = draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
        return label != prefill.label || description != prefill.description
    }

    /// Anything differs from what the sheet opened with, or text sits typed and
    /// unconfirmed in the board, or a file is chosen. In add mode the graph boxes
    /// count only until the first write locks them.
    var isDirty: Bool {
        textChanged || (!graphsLocked && linksChanged) || board.hasUnsavedChanges
            || file.filePath != nil
    }

    /// Edit: Save is on unless a write runs, the graph lock read has not finished or the chosen
    /// file is refused; the label is checked in `save()`, as the graph form does. Add: also off
    /// until the label has text.
    var canSave: Bool {
        switch mode {
        case .edit:
            !isSaving && !file.isRefused && (graphIDs == nil || linkLoadState == .ready)
        case .create:
            !isSaving && !file.isRefused
                && !draft.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// One Save, the same sequence in both modes: create the Artifact (add, first Save) or
    /// update it (text, links or copy details changed) with one `createArtifact` or
    /// `updateArtifact` carrying the label, the description, the links and the copy details
    /// draft; then ingest the chosen file as its own write. After a refused file a retry saves
    /// onto the written Artifact and sends only what changed since. Each write applies all of
    /// its parts or none. True when the sheet may close; on false it stays open with every
    /// field, box and row as the researcher set it.
    func save() async -> Bool {
        guard !isSaving else { return false }
        saveError = nil
        labelError = nil
        if let message = board.unconfirmedInputMessage {
            saveError = message
            scroll.toTop()
            return false
        }
        let label = draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
        if label.isEmpty {
            labelError = L10n.string(L10n.Sources.artifactLabelRequired)
            scroll.toTop()
            return false
        }
        if file.isRefused { return false }
        if case .edit = mode, graphIDs != nil, linkLoadState != .ready { return false }
        // After an add's first write the boxes are locked: a retry sends no links.
        let editGraphIDs: [String]? = !graphsLocked && linksChanged ? checkedGraphIDs : nil
        let metadata = host.draft
        if !isCreate, !textChanged, editGraphIDs == nil, metadata == nil, file.filePath == nil { return true }
        context.clearPageError()
        isSaving = true
        defer { isSaving = false }
        do {
            try await writeAndAttach(
                label: label, description: description, graphIDs: editGraphIDs, metadata: metadata
            )
            return true
        } catch is CatalogSavedWithoutRow {
            // Saved: the session reloaded the page. The write that lost its reply named any file it
            // lacks (`writeAndAttach`); a lost ingest reply means the file saved.
            return true
        } catch {
            if file.refuse(ifIngestRefusal: error) {
                scroll.toTop()
                return false
            }
            if let unattached = error as? FileNotAttached {
                // The Artifact exists and the page shows it; only the file is missing.
                guard let message = context.fail(unattached.underlying) else { return true }
                if (unattached.underlying as? CoreInvokeError)?.engineCode == .artifactsFileAlreadyAttached {
                    file.failAlreadyAttached(message: message)
                } else {
                    file.failNotAttached(
                        body: isCreate
                            ? L10n.Sources.artifactFileNotAttachedBody(message)
                            : L10n.Sources.artifactFileNotAttachedEditBody(message)
                    )
                }
                scroll.toTop()
                return false
            }
            guard let message = context.fail(error) else { return true }
            if board.showRefusal(error) { return false }
            // Read the locks again: the engine's refusal says which graph keeps the Artifact.
            if !isCreate, editGraphIDs != nil { await loadLinkLocks() }
            saveError = saveErrorBody(message)
            scroll.toTop()
            return false
        }
    }

    /// The file's ingest failed with something other than a refusal, after the Artifact was made.
    private struct FileNotAttached: Error {
        let underlying: Error
    }

    /// The Save's writes in order: the create or the update, then the file, then the toast. A
    /// write a file follows shows its row now with no effects and hands them to `attachFile`,
    /// which applies them once with the ingest's. Assignments follow each `try`, so a failed
    /// write leaves `written`, `prefill`, the baselines and the host as they were.
    private func writeAndAttach(
        label: String, description: String, graphIDs editGraphIDs: [String]?, metadata: CatalogMetadataDraft?
    ) async throws {
        let creating = written == nil
        let follows = file.filePath != nil
        var held: CatalogWriteEffects?
        if creating || textChanged || editGraphIDs != nil || metadata != nil {
            let result: (CatalogArtifact, [CatalogMetadataEntry], CatalogWriteEffects)
            do {
                if let current = written {
                    result = try await writeUpdate(
                        id: current.id, label: label, description: description,
                        graphIDs: editGraphIDs, metadata: metadata
                    )
                } else {
                    result = try await writeCreate(label: label, description: description, metadata: metadata)
                }
            } catch is CatalogSavedWithoutRow {
                // Saved, but no row came back: no id to ingest onto, so say which file is missing.
                if follows, let name = file.fileName {
                    context.session.toasts.add(
                        tone: .warning,
                        title: L10n.string(L10n.Sources.artifactFileNotAttachedTitle),
                        message: creating
                            ? L10n.Sources.artifactFileNotAttachedSavedBody(name: name)
                            : L10n.Sources.artifactFileNotAttachedEditSavedBody(name: name)
                    )
                }
                throw CatalogSavedWithoutRow()
            }
            let (art, rows, effects) = result
            // Shown before the file is ingested: if the file is refused, the Artifact the engine
            // wrote still reads on the page, with the rows it answered.
            onSaved(art, creating || metadata != nil ? rows : nil, follows ? .empty : effects)
            held = follows ? effects : nil
            written = art
            prefill = ArtifactSheetDraft(label: label, description: description)
            if creating || editGraphIDs != nil { savedGraphIDs = checkedGraphIDs }
            // What the engine stored for the draft: the board shows it, though the file may be refused.
            if metadata != nil { board.markSaved(rows, on: host) }
        }
        guard var art = written else { return }
        var attached: (name: String, thumbnailRefused: Bool)?
        if let path = file.filePath {
            let ingested = try await attachFile(path: path, to: art, held: held)
            art = ingested.artifact
            written = art
            attached = (ingested.file.originalFilename, ingested.thumbnailRefused)
        }
        if isCreate {
            context.session.toasts.add(
                tone: .success,
                title: L10n.Sources.toastArtifactCreatedTitle(ref: art.ref),
                message: art.fileID.isEmpty
                    ? L10n.Sources.toastArtifactCreatedFileless
                    : L10n.Sources.toastArtifactCreatedWithFile
            )
        } else if let attached {
            context.session.toasts.add(
                tone: .success,
                title: L10n.Sources.toastFileAttachedTitle,
                message: L10n.Sources.toastFileAttachedBody(name: attached.name)
            )
        }
        if let attached { context.noteThumbnailRefused(attached.thumbnailRefused, filename: attached.name) }
    }

    /// One `updateArtifact`; nothing is applied to the page.
    private func writeUpdate(
        id: String, label: String, description: String, graphIDs: [String]?,
        metadata: CatalogMetadataDraft?
    ) async throws -> (CatalogArtifact, [CatalogMetadataEntry], CatalogWriteEffects) {
        try await context.session.saving {
            try await context.store.updateArtifact(
                projectDir: context.projectDir,
                userID: context.userID,
                artifactID: id,
                label: label,
                description: description,
                graphIDs: graphIDs,
                metadata: metadata
            )
        }
    }

    /// One `createArtifact` with no file; nothing is applied to the page.
    private func writeCreate(
        label: String, description: String, metadata: CatalogMetadataDraft?
    ) async throws -> (CatalogArtifact, [CatalogMetadataEntry], CatalogWriteEffects) {
        try await context.session.saving {
            try await context.store.createArtifact(
                projectDir: context.projectDir,
                userID: context.userID,
                sourceID: context.sourceID,
                fileID: "",
                label: label,
                description: description,
                // Nil when the boxes are hidden: the engine links every graph.
                graphIDs: graphIDs == nil ? nil : checkedGraphIDs,
                metadata: metadata
            )
        }
    }

    /// The file's ingest, applied to the page with the effects `held` from the write before it.
    /// On failure the held effects apply alone, then the error is rethrown: the file saved and
    /// its reply was lost (`CatalogSavedWithoutRow`), the engine refused it, or it did not
    /// attach (`FileNotAttached`, which `save()` says in its own copy).
    private func attachFile(
        path: String, to art: CatalogArtifact, held: CatalogWriteEffects?
    ) async throws -> (artifact: CatalogArtifact, file: CatalogFileRef, thumbnailRefused: Bool) {
        let ingested: (
            artifact: CatalogArtifact, file: CatalogFileRef, reused: Bool, effects: CatalogWriteEffects,
            thumbnailRefused: Bool
        )
        do {
            ingested = try await context.session.saving {
                try await context.store.ingestArtifactFile(
                    projectDir: context.projectDir,
                    userID: context.userID,
                    artifactID: art.id,
                    path: path
                )
            }
        } catch {
            // The Artifact the engine wrote stays: its effects apply now, not with the file's.
            if let held { onSaved(art, nil, held) }
            if error is CatalogSavedWithoutRow { throw error }
            // A refusal is the file's own message.
            var probe = file
            if probe.refuse(ifIngestRefusal: error) { throw error }
            throw FileNotAttached(underlying: error)
        }
        onSaved(ingested.artifact, nil, held.map { $0.merged(with: ingested.effects) } ?? ingested.effects)
        return (ingested.artifact, ingested.file, ingested.thumbnailRefused)
    }

    /// The save-error body. Nothing was written, so it never speaks of a partial
    /// save: it names the graph the engine says keeps the Artifact when the
    /// researcher unchecked it, else says the changes are kept.
    private func saveErrorBody(_ message: String) -> String {
        if linkLoadState == .ready {
            let locked = lockedGraphs
            let kept = (graphIDs ?? []).first { excludedGraphIDs.contains($0) && locked[$0] != nil }
            if let kept, let graph = context.session.evidenceGraph(id: kept) {
                return L10n.Sources.artifactCardSaveErrorGraphKeeps(graph: graph.name, error: message)
            }
        }
        return L10n.Sources.artifactCardSaveErrorKept(message)
    }
}
