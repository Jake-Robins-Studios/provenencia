import Foundation
import Observation

/// What the Artifact sheet's text fields hold.
struct ArtifactSheetDraft: Equatable {
    var label = ""
    var description = ""
}

/// The Artifact sheet: one Artifact's label, description, Evidence graph links
/// and copy details, edited together and written by one Save; in add mode also
/// the file to ingest. Nothing is written until Save; Cancel drops the model
/// with everything in it.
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
    }

    let mode: Mode
    let opensAt: Section

    var draft: ArtifactSheetDraft
    /// What the text fields are measured against: what the sheet opened with, or what the
    /// add mode's create last wrote.
    private(set) var prefill: ArtifactSheetDraft
    var labelError: String?
    /// Why the last Save stopped, shown at the top of the sheet; nil otherwise.
    var saveError: String?
    private(set) var isSaving = false
    /// Where the scrolling body opened, and its return to the top when a Save stops with a message.
    private(set) var scroll: PVFormDialogScroll

    // MARK: File (add mode)

    /// The file to ingest after the Artifact is created. Unused in edit mode.
    var file = IngestFileChoice()
    /// The Artifact the first Save made; nil before it and always in edit mode. After a refused
    /// file a retry saves onto it instead of creating another.
    private(set) var created: CatalogArtifact?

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
    var artifactID: String? {
        switch mode {
        case .edit(let artifact): artifact.id
        case .create: created?.id
        }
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
    var graphsLocked: Bool { created != nil }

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
        return Set(checkedGraphIDs) != Set(linkedGraphIDs)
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
    /// unconfirmed in the board. In add mode a chosen file counts, and the graph
    /// boxes only until the first write locks them.
    var isDirty: Bool {
        switch mode {
        case .edit:
            textChanged || linksChanged || board.hasUnsavedChanges
        case .create:
            textChanged || (created == nil && linksChanged) || board.hasUnsavedChanges
                || file.filePath != nil
        }
    }

    /// Edit: Save is on unless a write runs or the graph lock read has not finished; the label
    /// is checked in `save()`, as the graph form does. Add: also off until the label has text
    /// and while the chosen file is refused.
    var canSave: Bool {
        switch mode {
        case .edit:
            !isSaving && (graphIDs == nil || linkLoadState == .ready)
        case .create:
            !isSaving && !file.isRefused
                && !draft.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// One Save. Edit: one `updateArtifact` with the label, the description, every link when a
    /// box changed and the copy details draft. Add: one `createArtifact` with the same, then the
    /// file as its own write; after a refused file a retry saves onto the made Artifact and
    /// sends only what changed since. Each write applies all of its parts or none. True when
    /// the sheet may close; on false it stays open with every field, box and row as the
    /// researcher set it.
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
        switch mode {
        case .create:
            if file.isRefused { return false }
        case .edit:
            if graphIDs != nil, linkLoadState != .ready { return false }
        }
        let editGraphIDs: [String]? = linksChanged ? checkedGraphIDs : nil
        let metadata = host.draft
        if !isCreate, !textChanged, editGraphIDs == nil, metadata == nil { return true }
        context.clearPageError()
        isSaving = true
        defer { isSaving = false }
        do {
            switch mode {
            case .edit(let artifact):
                _ = try await writeUpdate(
                    id: artifact.id, label: label, description: description,
                    graphIDs: editGraphIDs, metadata: metadata
                )
            case .create:
                try await saveCreate(label: label, description: description, metadata: metadata)
            }
            return true
        } catch is CatalogSavedWithoutRow {
            // Saved: the session reloaded the page. A create with no row has no id, so no file was
            // ingested: say which file the Artifact lacks.
            if isCreate, created == nil, let name = file.fileName, file.filePath != nil {
                context.session.toasts.add(
                    tone: .warning,
                    title: L10n.string(L10n.Sources.artifactFileNotAttachedTitle),
                    message: L10n.Sources.artifactFileNotAttachedSavedBody(name: name)
                )
            }
            return true
        } catch {
            if isCreate, file.refuse(ifIngestRefusal: error) {
                scroll.toTop()
                return false
            }
            if let unattached = error as? FileNotAttached {
                // The Artifact exists and the page shows it; only the file is missing.
                guard let message = context.fail(unattached.underlying) else { return true }
                file.failAfterCreate(message: message)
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

    /// One `updateArtifact`, applied to the page; the edit Save and an add retry both use it.
    private func writeUpdate(
        id: String, label: String, description: String, graphIDs: [String]?,
        metadata: CatalogMetadataDraft?
    ) async throws -> (CatalogArtifact, [CatalogMetadataEntry]) {
        let (updated, rows, effects) = try await context.session.saving {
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
        onSaved(updated, metadata == nil ? nil : rows, effects)
        return (updated, rows)
    }

    /// The add Save: create the Artifact (or update the one a refused file left), move the
    /// baselines to what was written, then ingest the file as its own write. Assignments follow
    /// each `try`, so a failed write leaves `created`, `prefill` and the host as they were.
    private func saveCreate(label: String, description: String, metadata: CatalogMetadataDraft?) async throws {
        // The create's effects, held while a file follows: the create and the ingest each report
        // `source_holdings`, and applying both would read the Source page twice.
        var heldEffects: CatalogWriteEffects?
        if let made = created {
            if textChanged || metadata != nil {
                let (updated, rows) = try await writeUpdate(
                    id: made.id, label: label, description: description, graphIDs: nil, metadata: metadata
                )
                created = updated
                if metadata != nil { board.markSaved(rows, on: host) }
            }
        } else {
            let (art, rows, effects) = try await context.session.saving {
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
            // Shown before the file is ingested: if the file is refused, the Artifact the
            // engine made still reads on the page, with the rows it answered.
            if file.filePath == nil {
                onSaved(art, rows, effects)
            } else {
                onSaved(art, rows, .empty)
                heldEffects = effects
            }
            created = art
            // What the engine stored for the draft: the board shows it, though the file may be refused.
            if metadata != nil { board.markSaved(rows, on: host) }
        }
        prefill = ArtifactSheetDraft(label: label, description: description)
        guard var art = created else { return }
        var refused: (thumbnail: Bool, filename: String)?
        if let path = file.filePath {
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
                // The Artifact the engine made stays: its effects apply now, not with the file's.
                if let heldEffects { onSaved(art, nil, heldEffects) }
                // The file saved and its reply was lost: the sheet closes as saved (`save()`).
                if error is CatalogSavedWithoutRow { throw error }
                // A refusal is the file's own message; any other failure leaves the Artifact
                // made without its file, which `save()` says in its own copy.
                var probe = file
                if probe.refuse(ifIngestRefusal: error) { throw error }
                throw FileNotAttached(underlying: error)
            }
            art = ingested.artifact
            created = art
            refused = (ingested.thumbnailRefused, ingested.file.originalFilename)
            onSaved(art, nil, heldEffects.map { $0.merged(with: ingested.effects) } ?? ingested.effects)
        }
        context.session.toasts.add(
            tone: .success,
            title: L10n.Sources.toastArtifactCreatedTitle(ref: art.ref),
            message: art.fileID.isEmpty
                ? L10n.Sources.toastArtifactCreatedFileless
                : L10n.Sources.toastArtifactCreatedWithFile
        )
        if let refused { context.noteThumbnailRefused(refused.thumbnail, filename: refused.filename) }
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
