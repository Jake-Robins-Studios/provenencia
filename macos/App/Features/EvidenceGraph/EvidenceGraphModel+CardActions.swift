import Foundation

/// What a card's actions do: edit, Add property, Promote, Unpromote, Delete.
extension EvidenceGraphModel {
    /// Card action id from the pointer layer. Returns a composer place when the action navigates.
    ///
    /// An open row ends with no question before an action that stays on the graph (Edit, Delete,
    /// Unpromote); Add property on a card opens its own. An action that leaves the graph (Promote, the
    /// open handle, a bridge's Edit Citation, a cited row's edit) leaves the row to the leave check,
    /// which asks when it holds unsaved work, so a Discard answers it as Back does.
    func performCardAction(subjectID: String, actionID: String) -> WorkspaceLocation? {
        switch actionID {
        case EvidenceSubjectCard.editActionID, EvidenceBridgeCard.editActionID:
            entry.close()
            beginEdit(subjectID: subjectID)
            return nil
        case EvidenceBridgeCard.editCitationActionID:
            return locations.composerLocationForBridgeCitation(subjectID: subjectID)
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
            guard let observationID = EvidenceSubjectCard.observationID(fromEditPropertyAction: actionID)
            else { return nil }
            return locations.composerLocation(forObservationID: observationID, subjectID: subjectID)
        }
    }

    /// Add property on a card. A subject card opens its row on the selected Citation; with the shown
    /// Artifact listing none it goes to a new Citation instead; a bridge goes to the composer.
    private func addProperty(subjectID: String) -> WorkspaceLocation? {
        switch addPropertyAvailability {
        case .unavailable:
            return nil
        case .needsCitation:
            return newCitationLocation()
        case .ready:
            guard currentSnapshot()?.primary(id: subjectID) != nil else {
                return locations.composerLocation(for: subjectID)
            }
            if selection.ids != [subjectID] { selectSubject(id: subjectID) }
            entry.open(subjectID: subjectID)
            return nil
        }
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
        await deleteImpact.ask(kind: .subject, id: subjectID, ref: ref, title: title, orders: session.nameFormat) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: .subject,
                id: subjectID
            )
        }
    }

    /// Fetches the Impact of deleting Citation `citationID` of the shown Artifact and presents it on
    /// the one DeleteImpact sheet. Does not select the Citation. Does nothing for a Citation the
    /// control does not list.
    func beginDeleteCitation(_ citationID: String) async {
        guard let listed = citations.listedCitationsHandle?.value?.first(where: { $0.id == citationID }) else { return }
        let label = CitationLineDisplay.listed(listed).label
        await deleteImpact.ask(
            kind: .citation,
            id: citationID,
            ref: listed.citation.ref,
            title: label.isEmpty ? L10n.string(L10n.CitationComposer.untitledCitation) : label,
            orders: session.nameFormat
        ) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: .citation,
                id: citationID
            )
        }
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
                do {
                    let effects = try await session.saving {
                        try await store.deleteSubject(
                            projectDir: session.projectKey.projectDir,
                            userID: userID,
                            subjectID: target.id
                        )
                    }
                    session.apply(effects)
                } catch is CatalogSavedWithoutRow {}
                session.toasts.add(
                    tone: .success,
                    title: L10n.string(L10n.EvidenceGraph.toastSubjectDeletedTitle),
                    message: L10n.EvidenceGraph.toastDeletedBody(ref: target.ref)
                )
                selection.remove(target.id)
            case .citation:
                // The effects refresh the control's list, the counts and the cards' rows; the
                // selection falls back by the control's rule when it was this Citation.
                do {
                    let effects = try await session.saving {
                        try await store.deleteCitation(
                            projectDir: session.projectKey.projectDir,
                            userID: userID,
                            citationID: target.id
                        )
                    }
                    session.apply(effects)
                } catch is CatalogSavedWithoutRow {}
                session.toasts.add(
                    tone: .success,
                    title: L10n.string(L10n.EvidenceGraph.toastCitationDeletedTitle),
                    message: L10n.EvidenceGraph.toastDeletedBody(ref: target.ref)
                )
            default:
                break
            }
        }
    }
}
