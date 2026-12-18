import Foundation

/// What a card's actions do: edit, Add property, a row's edit and delete, Promote, Unpromote, Delete.
extension EvidenceGraphModel {
    /// Card action id from the pointer layer. Returns a place when the action navigates.
    ///
    /// An open row ends with no question before an action that stays on the graph (Edit, Delete, Move to Citation,
    /// Unpromote, a connection's Edit); Add property, and the edit of a row on a card, open their own (a name, a
    /// date or a picture in its sheet). An action that leaves the graph (Promote, the open handle) leaves the
    /// row to the leave check, which asks when it holds unsaved work, so a Discard answers it as Back does.
    /// The edit of a row the card cannot open (a Property the app no longer knows) does nothing.
    func performCardAction(subjectID: String, actionID: String) -> WorkspaceLocation? {
        switch actionID {
        case EvidenceSubjectCard.editActionID:
            entry.close()
            beginEdit(subjectID: subjectID)
            return nil
        case EvidenceBridgeCard.editTermActionID:
            Task { await beginEditConnection(subjectID: subjectID) }
            return nil
        case EvidenceBridgeCard.moveSentenceActionID:
            Task { await beginMoveSentence(subjectID: subjectID) }
            return nil
        case EvidenceSubjectCard.deleteActionID, EvidenceBridgeCard.deleteActionID:
            entry.close()
            Task { await beginDelete(subjectID: subjectID) }
            return nil
        case EvidenceSubjectCard.addPropertyActionID:
            return addProperty(subjectID: subjectID)
        case EvidenceSubjectCard.promoteActionID:
            return locations.promoteLocation(for: subjectID)
        case EvidenceSubjectCard.openHandleActionID:
            return locations.openHandle(subjectID: subjectID)
        case EvidenceSubjectCard.unpromoteActionID:
            entry.close()
            Task { await beginUnpromote(subjectID: subjectID) }
            return nil
        default:
            guard let (rowAction, observationID) = EvidenceRowAction.parse(actionID) else { return nil }
            if rowAction == .delete {
                entry.close()
                Task { await beginDeleteObservation(observationID, subjectID: subjectID) }
                return nil
            }
            if rowAction == .move {
                Task { await beginMoveRow(observationID: observationID, subjectID: subjectID) }
                return nil
            }
            // Select the Subject first: selecting it after the open ends an open row on another card.
            if selection.ids != [subjectID] { selectSubject(id: subjectID) }
            // A refusal is silent: a Property the list does not know, or a list whose failed read
            // the canvas's read error already names.
            guard entry.open(.edit(observationID: observationID, subjectID: subjectID)) else { return nil }
            Task { await selectRowCitation(subjectID: subjectID, observationID: observationID) }
            return nil
        }
    }

    /// Add property on a card. It opens the card's row on the selected Citation; with the shown
    /// Artifact listing none it goes to a new Citation instead.
    private func addProperty(subjectID: String) -> WorkspaceLocation? {
        switch citeAvailability {
        case .unavailable:
            return nil
        case .needsCitation:
            return newCitationLocation()
        case .ready:
            guard currentSnapshot()?.cardObservations(id: subjectID) != nil else { return nil }
            if selection.ids != [subjectID] { selectSubject(id: subjectID) }
            entry.open(.add(subjectID: subjectID))
            return nil
        }
    }

    /// Selects the Citation of the row being edited on the Citations control, showing its Artifact.
    /// The Citation is found on the Citations lists already loaded, the shown Artifact's first, else
    /// by one read. Nothing changes when the Citation cannot be found (a failed read is logged) or
    /// the row has closed meanwhile.
    func selectRowCitation(subjectID: String, observationID: String) async {
        guard let citationID = currentSnapshot()?.savedRow(observationID, onCard: subjectID)?.citationID,
              let citation = await rowCitation(id: citationID)
        else { return }
        guard entry.editingObservationID == observationID else { return }
        citations.selectCitation(citationID, onArtifact: citation.artifactID)
    }

    /// The Citation `citationID` of a row: found on the Citations lists already loaded, the shown
    /// Artifact's first, else by one read. Nil when it cannot be found; a failed read is logged.
    func rowCitation(id citationID: String) async -> CatalogCitation? {
        if let cached = await session.cachedCitation(
            graphID: graphID, citationID: citationID, preferring: citations.shownArtifactID,
            among: citations.artifactRows.map(\.id), warming: false
        ) {
            return cached
        }
        do {
            return try await store.getCitation(
                projectDir: session.projectKey.projectDir, graphID: graphID, citationID: citationID
            ).0
        } catch {
            NSLog("Could not read Citation %@ for the edited row: %@", citationID, String(describing: error))
            return nil
        }
    }

    /// Opens the menu for a right-click on a saved row or on a cited connection's sentence, and closes
    /// it for a click on anything else. A row opens no menu while it is the one open for editing: its
    /// band is the live row. Nothing opens for a row the card does not hold, or for a sentence with no
    /// rows of its own (a card whose rule has not loaded).
    func openRowMenu(_ click: GraphCanvasSecondaryClick) {
        guard let subjectID = click.itemID, let actionID = click.actionID,
              let target = menuTarget(subjectID: subjectID, actionID: actionID)
        else {
            rowMenu = nil
            return
        }
        rowMenu = EvidenceRowMenu(subjectID: subjectID, target: target, origin: click.viewPoint)
    }

    /// What the menu of the part `actionID` on card `subjectID` is on, or nil when it has none: the
    /// rule the right-click and VoiceOver's row actions share. A sentence has a menu when it has
    /// rows of its own; a saved row has one unless it is the row open for editing.
    func menuTarget(subjectID: String, actionID: String) -> EvidenceRowMenu.Target? {
        if actionID == EvidenceBridgeCard.sentenceActionID {
            guard hasSentence(subjectID: subjectID) else { return nil }
            return .sentence(editsTerm: editsTerm(subjectID: subjectID))
        }
        guard let (action, observationID) = EvidenceRowAction.parse(actionID), action == .edit,
              observationID != entry.editingObservationID,
              currentSnapshot()?.savedRow(observationID, onCard: subjectID) != nil
        else { return nil }
        return .row(observationID: observationID)
    }

    /// Whether the connection `subjectID` has a term its sentence's Edit changes. With rows of its own sentence it is what makes the sentence something to edit (``EvidenceBridgeCard/editsSentence(_:)``).
    func editsTerm(subjectID: String) -> Bool {
        currentSnapshot()?.bridge(id: subjectID).map(EvidenceBridgeCard.editsTerm) ?? false
    }

    /// Whether the card for `subjectID` is a bridge with rows of its own sentence.
    func hasSentence(subjectID: String) -> Bool {
        currentSnapshot()?.bridge(id: subjectID).map(EvidenceBridgeCard.hasSentence) ?? false
    }

    /// Closes `menu` when it is still the open one. The popup's close for a menu can arrive after a
    /// click on another row has opened that row's menu; it must not drop the new one.
    func closeRowMenu(_ menu: EvidenceRowMenu) {
        if rowMenu == menu { rowMenu = nil }
    }

    /// Runs a menu item: the card action `actionID` on the menu's target. Does nothing when the row
    /// has left its card, or the sentence its rows, since the menu opened.
    func performRowMenuAction(menu: EvidenceRowMenu, actionID: String) -> WorkspaceLocation? {
        performMenuAction(subjectID: menu.subjectID, target: menu.target, actionID: actionID)
    }

    /// Runs a menu item on `target` of card `subjectID`: the one runner the right-click menu and a
    /// row's VoiceOver actions share, so both skip a row that has gone.
    func performMenuAction(subjectID: String, target: EvidenceRowMenu.Target, actionID: String) -> WorkspaceLocation? {
        switch target {
        case .row(let observationID):
            guard currentSnapshot()?.savedRow(observationID, onCard: subjectID) != nil else { return nil }
        case .sentence:
            guard hasSentence(subjectID: subjectID) else { return nil }
        }
        return performCardAction(subjectID: subjectID, actionID: actionID)
    }

    /// Fetches Impact and presents the DeleteImpact recipe. The card never gates.
    func beginDelete(subjectID: String) async {
        let snapshot = currentSnapshot()
        let title: String
        let ref: String
        if let primary = snapshot?.primary(id: subjectID) {
            title = primary.subject.label.isEmpty ? primary.subject.ref : primary.subject.label
            ref = primary.subject.ref
        } else if let snapshot, let bridge = snapshot.bridge(id: subjectID) {
            title = EvidenceBridgeEdgeSummary.sentence(for: bridge, in: snapshot, orders: session.nameFormat)
            ref = bridge.subject.ref
        } else {
            return
        }
        await askDeleteImpact(kind: .subject, id: subjectID, ref: ref, title: title)
    }

    /// Fetches the Impact of deleting Citation `citationID` of the shown Artifact and presents it on
    /// the one DeleteImpact sheet. Does not select the Citation. Does nothing for a Citation the
    /// control does not list.
    func beginDeleteCitation(_ citationID: String) async {
        guard let listed = citations.listedCitationsHandle?.value?.first(where: { $0.id == citationID }) else { return }
        let label = CitationLineDisplay.listed(listed).label
        await askDeleteImpact(
            kind: .citation,
            id: citationID,
            ref: listed.citation.ref,
            title: label.isEmpty ? L10n.string(L10n.CitationComposer.untitledCitation) : label
        )
    }

    /// Fetches the Impact of deleting the saved row `observationID` of card `subjectID` and presents it
    /// on the one DeleteImpact sheet, titled with the row's own words. Does nothing for a row the card
    /// does not hold. (No card row is an edge Observation, so the engine's refusal of one never shows here.)
    func beginDeleteObservation(_ observationID: String, subjectID: String) async {
        guard let row = currentSnapshot()?.savedRow(observationID, onCard: subjectID) else { return }
        await askDeleteImpact(
            kind: .observation,
            id: observationID,
            ref: row.ref,
            title: EvidenceCardRowLayout.spoken(for: row, orders: session.nameFormat)
        )
    }

    /// The one Impact ask of this graph's three deletes.
    private func askDeleteImpact(kind: DeleteImpactKind, id: String, ref: String, title: String) async {
        await deleteImpact.ask(kind: kind, id: id, ref: ref, title: title, orders: session.nameFormat) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: kind,
                id: id
            )
        }
    }

    /// The one end of the graph's three confirmed deletes: runs `write`, then the success toast with `ref`.
    /// A write that saved but left no row to read back still counts as done.
    private func finishDelete(
        toast: LocalizedStringResource,
        ref: String,
        write: () async throws -> Void
    ) async throws {
        do {
            try await write()
        } catch is CatalogSavedWithoutRow {}
        session.toasts.add(
            tone: .success,
            title: L10n.string(toast),
            message: L10n.EvidenceGraph.toastDeletedBody(ref: ref)
        )
    }

    // MARK: Unpromote (S10-44)

    /// Opens the Unpromote confirm for a promoted primary. The connections it
    /// lists come from the engine's preflight (`UnpromoteFlow.open`). Does
    /// nothing otherwise.
    func beginUnpromote(subjectID: String) async {
        guard let snapshot = currentSnapshot(),
              let placed = snapshot.primary(id: subjectID),
              placed.membership != nil
        else { return }
        await unpromote.open(
            subjectID: placed.id,
            name: placed.displayName(orders: session.nameFormat),
            kind: placed.kind,
            handleID: placed.membership?.entity.id,
            graphID: graphID,
            session: session
        )
    }

    @discardableResult
    func confirmPendingImpact() async -> Bool {
        return await deleteImpact.confirm { target in
            switch DeleteImpactKind(rawValue: target.kind) {
            case .subject:
                try await finishDelete(toast: L10n.EvidenceGraph.toastSubjectDeletedTitle, ref: target.ref) {
                    let effects = try await session.saving {
                        try await store.deleteSubject(
                            projectDir: session.projectKey.projectDir,
                            userID: userID,
                            subjectID: target.id
                        )
                    }
                    session.apply(effects)
                }
                selection.remove(target.id)
            case .citation:
                // The effects refresh the control's list, the counts and the cards' rows; the
                // selection falls back by the control's rule when it was this Citation.
                try await finishDelete(toast: L10n.EvidenceGraph.toastCitationDeletedTitle, ref: target.ref) {
                    let effects = try await session.saving {
                        try await store.deleteCitation(
                            projectDir: session.projectKey.projectDir,
                            userID: userID,
                            citationID: target.id
                        )
                    }
                    session.apply(effects)
                }
            case .observation:
                // The write's patch drops the row from the graph and its effects refresh the counts.
                try await finishDelete(toast: L10n.EvidenceGraph.toastObservationDeletedTitle, ref: target.ref) {
                    try await entry.entry.deleteObservation(id: target.id)
                }
            default:
                break
            }
        }
    }
}
