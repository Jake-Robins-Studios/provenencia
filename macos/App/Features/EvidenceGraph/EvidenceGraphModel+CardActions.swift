import Foundation

/// What a card's actions do: edit, Add property, Promote, Unpromote, Delete.
extension EvidenceGraphModel {
    /// Card action id from the pointer layer. Returns a composer place when the action navigates.
    func performCardAction(subjectID: String, actionID: String) -> WorkspaceLocation? {
        switch actionID {
        case EvidenceSubjectCard.editActionID, EvidenceBridgeCard.editActionID:
            beginEdit(subjectID: subjectID)
            return nil
        case EvidenceBridgeCard.editCitationActionID:
            return locations.composerLocationForBridgeCitation(subjectID: subjectID)
        case EvidenceSubjectCard.deleteActionID, EvidenceBridgeCard.deleteActionID:
            Task { await beginDelete(subjectID: subjectID) }
            return nil
        case EvidenceSubjectCard.addPropertyActionID:
            return locations.composerLocation(for: subjectID)
        case EvidenceSubjectCard.promoteActionID:
            return locations.promoteLocation(for: subjectID)
        case EvidenceSubjectCard.openHandleActionID:
            return locations.openHandle(subjectID: subjectID)
        case EvidenceSubjectCard.unpromoteActionID:
            Task { await beginUnpromote(subjectID: subjectID) }
            return nil
        default:
            guard let observationID = EvidenceSubjectCard.observationID(fromEditPropertyAction: actionID)
            else { return nil }
            return locations.composerLocation(forObservationID: observationID, subjectID: subjectID)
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
        await deleteImpact.ask(kind: "subject", id: subjectID, ref: ref, title: title, orders: session.nameFormat) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: "subject",
                id: subjectID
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
            selection.remove(target.id)
        }
    }
}
