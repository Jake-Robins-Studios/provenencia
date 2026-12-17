import Foundation

/// The Metadata panel beside the Citation's fields. A saved Citation's board is live: its rows are the
/// open Citation's entry in the cached Citation list, and each confirmed value saves at once (the list
/// follows through `.wroteCitationBoard`). A new Citation's board is a draft over what it would
/// inherit, which Save citation writes with the Citation.
extension CitationComposerModel {
    /// Which panel is open at Regular width. Wide shows both.
    enum RegularPanel: Equatable {
        case citation
        case metadata
    }

    /// The board the Metadata panel shows and the host it writes through.
    enum MetadataPanelBoard {
        /// A saved Citation's board, with its host.
        case live(LiveMetadataBoardHost, MetadataBoardModel)
        /// A new Citation's board, with its host and the draft read it was built from.
        case draft(MetadataDraftHost, MetadataBoardModel, readID: Int)

        var board: MetadataBoardModel {
            switch self {
            case .live(_, let board), .draft(_, let board, _): board
            }
        }
    }

    /// Every metadata field the researcher can add to a board.
    var metadataFields: [CatalogMetadataField] { context.metadataFields }

    /// The panel open at Regular width, remembered after quit.
    var regularPanel: RegularPanel { regularShowsMetadata.value ? .metadata : .citation }

    /// Opens a panel at Regular width: the other becomes a rail.
    func openPanel(_ panel: RegularPanel) {
        regularShowsMetadata.value = panel == .metadata
    }

    /// Opens the Metadata panel at Regular width and brings its board into view.
    func showMetadataPanel() {
        openPanel(.metadata)
        metadataShowRequest += 1
    }

    /// The open Citation's board as the cached list holds it; nil for a new Citation, and while the
    /// list has no row for the open one.
    var metadataRows: [CatalogMetadataEntry]? {
        guard let id = activeCitationID else { return nil }
        return listedCitation(id)?.metadata
    }

    /// Why the panel shows an error: a failed write the board could not place on a row; for a new
    /// Citation, a board that could not be read; for a saved one, a list that could not be read, or one
    /// that is loaded and lacks it, unless its first save is still running (its id is set before the
    /// list reload ends).
    var metadataColumnError: String? {
        if let metadataWriteFailure { return metadataWriteFailure }
        guard let id = activeCitationID else { return draftMetadataFailure }
        guard let list = listedCitationsValue else {
            return listedCitationsHandle?.failure.map { L10n.Errors.message(for: $0) }
        }
        if list.contains(where: { $0.id == id }) || context.isCreatingCitation { return nil }
        return L10n.string(L10n.CitationComposer.metadataBoardUnavailable)
    }

    /// The panel header's count, or nil while no board shows: the board's own values and the values it
    /// inherits, as the board holds them now.
    var metadataCount: String? {
        guard let rows = metadataBoard?.entries else { return nil }
        let own = rows.filter(\.hasValue).count
        let inherited = rows.filter { !$0.hasValue && $0.inherited != nil }.count
        switch (own, inherited) {
        case (0, 0): return L10n.string(L10n.CitationComposer.metadataNone)
        case (_, 0): return L10n.CitationComposer.metadataCountOwn(own)
        case (0, _): return L10n.CitationComposer.metadataCountInherited(inherited)
        default: return L10n.CitationComposer.metadataCount(own: own, inherited: inherited)
        }
    }

    /// The Metadata rail shows a dot while the closed panel holds typing the researcher has not confirmed.
    var metadataRailShowsDot: Bool { metadataBoard?.hasUnconfirmedInput ?? false }

    /// The Citation rail shows a dot while the closed panel's fields differ from the saved Citation.
    var citationRailShowsDot: Bool { fields.isDirty }

    /// The metadata board's entry on the window's list of unsaved work, beside the fields' (`unsavedEntry`).
    /// It reports the board's own state: a write in flight is saving (a Citation switch waits), typing
    /// not confirmed (or, on a draft, a changed draft) is dirty; with no board it is nil. Discard builds
    /// the board again; Show opens the Metadata panel.
    var metadataUnsavedEntry: PVUnsavedAsked {
        PVUnsavedAsked(
            state: { [weak self] in self?.metadataBoard?.unsavedState },
            label: { L10n.string(L10n.CitationComposer.unsavedMetadata) },
            discard: { [weak self] in self?.rebuildMetadataBoard() },
            show: { [weak self] in self?.showMetadataPanel() },
            saveFailed: { [weak self] in self?.metadataBoard?.hasSaveFailure ?? false }
        )
    }

    /// Shows the board the open Citation has: live for a saved Citation whose row the list holds, a
    /// draft for a new one whose inherited board was read, none otherwise. The board stays while it is
    /// still the open Citation's: a list that carries its own rows keeps an edit begun since, any other
    /// resets it.
    func syncMetadataBoard() {
        if let id = activeCitationID {
            guard let rows = listedCitation(id)?.metadata else {
                // A first save sets the id before the list reloads: the board shown stays until it does.
                if !context.isCreatingCitation { dropMetadataBoard() }
                return
            }
            if case .live(let host, let board)? = metadataPanelBoard, host.owner.id == id {
                board.resetIfChanged(from: host.takeCachedRows(rows), to: rows)
            } else {
                showLiveBoard(citationID: id, rows: rows)
            }
        } else if let rows = draftMetadataRows, let artifactID = selectedArtifactID, !artifactID.isEmpty {
            if case .draft(_, _, let readID)? = metadataPanelBoard, readID == draftMetadataReadID { return }
            showDraftBoard(rows: rows, artifactID: artifactID)
        } else {
            dropMetadataBoard()
        }
    }

    /// Throws the board away and builds it again from what the cache and the engine hold: Discard.
    func rebuildMetadataBoard() {
        dropMetadataBoard()
        syncMetadataBoard()
    }

    private func dropMetadataBoard() {
        metadataPanelBoard = nil
        metadataWriteFailure = nil
        metadataDialogs.pending = nil
    }

    private func showLiveBoard(citationID: String, rows: [CatalogMetadataEntry]) {
        let owner = MetadataOwner(level: .citation, id: citationID)
        let host = LiveMetadataBoardHost(
            owner: owner, store: store, session: session, projectDir: session.projectKey.projectDir, userID: userID,
            fields: { [weak self] in self?.metadataFields ?? [] },
            rows: { [weak self] in self?.listedCitation(citationID)?.metadata ?? [] },
            patch: { [weak self] rows, effects in
                self?.context.applyWrite(effects, board: (citationID, rows))
            },
            fail: { L10n.Errors.message(for: $0) },
            showFailure: { [weak self] in self?.metadataWriteFailure = $0 },
            clearFailure: { [weak self] in self?.metadataWriteFailure = nil }
        )
        _ = host.takeCachedRows(rows)
        dropMetadataBoard()
        let board = MetadataBoardModel(host: host)
        board.resetDrafts()
        metadataPanelBoard = .live(host, board)
    }

    private func showDraftBoard(rows: [CatalogMetadataEntry], artifactID: String) {
        let host = MetadataDraftHost(entries: rows, fields: metadataFields)
        host.annotate = store.draftBoardAnnotator(
            projectDir: session.projectKey.projectDir,
            level: .citation,
            owner: { nil },
            parents: [MetadataOwner(level: .graph, id: graphID), MetadataOwner(level: .artifact, id: artifactID)]
        )
        dropMetadataBoard()
        let board = MetadataBoardModel(host: host)
        board.resetDrafts()
        metadataPanelBoard = .draft(host, board, readID: draftMetadataReadID)
    }

    func clearDraftMetadata() {
        draftMetadataReadID += 1
        draftMetadataRows = nil
        draftMetadataFailure = nil
        syncMetadataBoard()
    }

    /// Reads the board a new Citation on the selected Artifact would start with. The answer is kept
    /// only if no newer read began, the same Artifact is selected, and no Citation opened meanwhile.
    func refreshDraftMetadata() {
        clearDraftMetadata()
        guard activeCitationID == nil, let artifactID = selectedArtifactID, !artifactID.isEmpty else { return }
        let readID = draftMetadataReadID
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let rows = try await store.getDraftMetadataBoard(
                    projectDir: session.projectKey.projectDir,
                    parents: [
                        MetadataOwner(level: .graph, id: graphID),
                        MetadataOwner(level: .artifact, id: artifactID),
                    ],
                    level: .citation,
                    owner: nil,
                    newSource: nil,
                    metadata: nil
                )
                guard isCurrentDraftRead(readID, artifactID: artifactID) else { return }
                draftMetadataRows = rows
                syncMetadataBoard()
            } catch {
                guard isCurrentDraftRead(readID, artifactID: artifactID) else { return }
                draftMetadataFailure = (error as? CoreInvokeError)?.engineCode == .sourceMetadataInvalid
                    ? L10n.string(L10n.CitationComposer.metadataBoardUnavailable)
                    : L10n.Errors.message(for: error)
            }
        }
    }

    private func isCurrentDraftRead(_ readID: Int, artifactID: String) -> Bool {
        readID == draftMetadataReadID && activeCitationID == nil && selectedArtifactID == artifactID
    }
}
