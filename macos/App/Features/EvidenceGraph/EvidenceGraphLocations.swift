import Foundation

/// The places an Evidence graph card leads to: the Citation composer, Promote, a
/// promoted card's handle. Pure functions of the graph's snapshot and the Source it
/// stands on, so ``EvidenceGraphModel/locations`` builds one per call.
struct EvidenceGraphLocations {
    var snapshot: EvidenceGraphSnapshot?
    var graphID: String
    var sourceID: String
    var sourceTitle: String?
    var orders: NameFormatOrders
    /// False when the graph links no Artifact: the composer locations are nil.
    var canCite: Bool
    /// The Artifact the Citations control shows; "" when the graph links none.
    var shownArtifactID: String
    /// The Citation the Citations control has selected; nil when none is.
    var selectedCitationID: String?

    /// The composer on a blank Citation on the shown Artifact: it names no Subject, title or ref.
    /// Nil when the graph shows no Artifact.
    func newCitationLocation() -> WorkspaceLocation? {
        citationLocation(citationID: nil)
    }

    /// The composer on Citation `citationID` of the shown Artifact. It does not select the Citation:
    /// the composer's location does (`WorkspaceSession.selectFromComposer(_:)`). Nil when the graph
    /// shows no Artifact.
    func editCitationLocation(_ citationID: String) -> WorkspaceLocation? {
        citationLocation(citationID: citationID)
    }

    private func citationLocation(citationID: String?) -> WorkspaceLocation? {
        guard canCite, !shownArtifactID.isEmpty else { return nil }
        return .citationComposer(
            sourceId: sourceID,
            graphId: graphID,
            citationId: citationID,
            artifactId: shownArtifactID,
            sourceTitle: sourceTitle
        )
    }

    /// Citation composer place for Add property: the composer opens on the shown Artifact and
    /// the selected Citation, or on a new Citation when none is selected.
    func composerLocation(for subjectID: String) -> WorkspaceLocation? {
        composerLocation(
            for: subjectID,
            citationID: selectedCitationID,
            artifactID: shownArtifactID,
            composerEntry: .addProperty
        )
    }

    /// Citation composer place for editing an existing citation (property row pencil).
    func composerLocation(
        for subjectID: String,
        citationID: String?,
        observationID: String? = nil,
        artifactID: String? = nil,
        composerEntry: CitationComposerEntryKind? = nil
    ) -> WorkspaceLocation? {
        guard canCite else { return nil }
        let title: String?
        let ref: String?
        if let primary = snapshot?.primary(id: subjectID) {
            title = primary.subject.label
            ref = primary.subject.ref
        } else if let snapshot, let bridge = snapshot.bridge(id: subjectID) {
            title = EvidenceBridgeEdgeSummary.sentence(for: bridge, in: snapshot, orders: orders)
            ref = bridge.subject.ref
        } else {
            title = nil
            ref = nil
        }
        return .citationComposer(
            sourceId: sourceID,
            graphId: graphID,
            subjectId: subjectID,
            citationId: citationID,
            artifactId: artifactID,
            observationId: observationID,
            composerEntry: composerEntry,
            ref: ref,
            title: title,
            sourceTitle: sourceTitle
        )
    }

    /// Opens the citation composer for the Observation's citation (shared across rows).
    func composerLocation(forObservationID observationID: String, subjectID: String) -> WorkspaceLocation? {
        if let primary = snapshot?.primary(id: subjectID),
           let observation = primary.observations.first(where: { $0.id == observationID })
        {
            return composerLocation(
                for: subjectID,
                citationID: observation.citationID,
                observationID: observation.id
            )
        }
        if let bridge = snapshot?.bridge(id: subjectID),
           let observation = bridge.observations.first(where: { $0.id == observationID })
        {
            return composerLocation(
                for: subjectID,
                citationID: observation.citationID,
                observationID: observation.id
            )
        }
        return nil
    }

    /// Opens the citation that cites this bridge's edge Observations (or a new cite).
    func composerLocationForBridgeCitation(subjectID: String) -> WorkspaceLocation? {
        guard let bridge = snapshot?.bridge(id: subjectID) else {
            return nil
        }
        let first = bridge.observations.first
        return composerLocation(
            for: subjectID,
            citationID: first?.citationID,
            observationID: first?.id
        )
    }

    /// The composer opened on a connected pair, for the bridge `rule` makes.
    func connectComposerLocation(
        fromID: String,
        toID: String,
        fromKind: EvidencePrimaryKind,
        toKind: EvidencePrimaryKind,
        fromLabel: String,
        toLabel: String,
        rule: CatalogConnectRule
    ) -> WorkspaceLocation {
        let sentence = ConnectEndpointBinding.pendingSentence(
            rule: rule,
            fromID: fromID,
            fromTypeKey: fromKind.rawValue,
            fromLabel: fromLabel,
            toID: toID,
            toTypeKey: toKind.rawValue,
            toLabel: toLabel
        )
        return .citationComposer(
            sourceId: sourceID,
            graphId: graphID,
            connectFromSubjectId: fromID,
            connectToSubjectId: toID,
            connectBridgeTypeKey: rule.bridgeTypeKey,
            title: sentence,
            sourceTitle: sourceTitle
        )
    }

    // MARK: Promote (S9-04 v1)

    /// The Promote place for an unpromoted primary (S9-11): the card's Promote
    /// opens the flow, which files the subject and returns here. Nil for a
    /// promoted or unknown subject.
    func promoteLocation(for subjectID: String) -> WorkspaceLocation? {
        guard let placed = snapshot?.primary(id: subjectID),
              placed.membership == nil
        else { return nil }
        return .promote(
            sourceId: sourceID,
            graphId: graphID,
            subjectId: placed.id,
            kind: placed.kind,
            ref: placed.subject.ref,
            title: placed.displayName(orders: orders),
            sourceTitle: sourceTitle
        )
    }

    /// Promote with every subject expanded. Promote stays open after the cards
    /// are filed, so a bridge left unfiled by an older catalog or a refused
    /// filing can be filed from this page.
    /// Nil when the graph has no primary subjects.
    func promoteAllLocation() -> WorkspaceLocation? {
        let subjects = snapshot?.subjects ?? []
        let placed = subjects
            .filter { $0.membership == nil }
            .min { $0.id < $1.id }
            ?? subjects.min { $0.id < $1.id }
        guard let placed else { return nil }
        return .promote(
            sourceId: sourceID,
            graphId: graphID,
            subjectId: placed.id,
            kind: placed.kind,
            ref: placed.subject.ref,
            title: placed.displayName(orders: orders),
            sourceTitle: sourceTitle,
            mapAll: true
        )
    }

    /// Location of a promoted subject's handle page, as the engine sent it, titled by the handle's
    /// name or label, else the card's name. Nil for a handle with no page.
    func openHandle(subjectID: String) -> WorkspaceLocation? {
        guard let placed = snapshot?.primary(id: subjectID),
              let membership = placed.membership,
              var location = membership.location
        else { return nil }
        location.title = ConclusionSummaryDisplay.namedTitle(membership: membership, orders: orders)?.text
            ?? placed.displayName(orders: orders)
        return location
    }
}
