import Foundation

/// Frozen arrival query for the citation composer. Parsed once from
/// `WorkspaceLocation`; identity switches do not write it back.
enum CitationComposerEntry: Equatable, Sendable {
    case addProperty(
        sourceID: String,
        graphID: String,
        subjectID: String,
        artifactID: String?,
        citationID: String?
    )
    case edit(
        sourceID: String,
        graphID: String,
        subjectID: String,
        citationID: String,
        artifactID: String?,
        observationID: String?
    )
    case connect(
        sourceID: String,
        graphID: String,
        fromSubjectID: String,
        toSubjectID: String,
        bridgeTypeKey: String
    )
    /// A blank Citation on an Artifact, from the Citations control or the graph form's link: a
    /// location naming an Artifact and no Subject, Citation or Connect prefill.
    case newCitation(sourceID: String, graphID: String, artifactID: String)

    var sourceID: String {
        switch self {
        case .addProperty(let sourceID, _, _, _, _),
             .edit(let sourceID, _, _, _, _, _),
             .connect(let sourceID, _, _, _, _),
             .newCitation(let sourceID, _, _):
            return sourceID
        }
    }

    var graphID: String {
        switch self {
        case .addProperty(_, let graphID, _, _, _),
             .edit(_, let graphID, _, _, _, _),
             .connect(_, let graphID, _, _, _),
             .newCitation(_, let graphID, _):
            return graphID
        }
    }

    var subjectID: String {
        switch self {
        case .addProperty(_, _, let subjectID, _, _),
             .edit(_, _, let subjectID, _, _, _):
            return subjectID
        case .connect, .newCitation:
            return ""
        }
    }

    var citationID: String? {
        switch self {
        case .edit(_, _, _, let citationID, _, _),
             .addProperty(_, _, _, _, let citationID?):
            return citationID
        case .addProperty, .connect, .newCitation:
            return nil
        }
    }

    var artifactID: String? {
        switch self {
        case .addProperty(_, _, _, let artifactID, _),
             .edit(_, _, _, _, let artifactID, _):
            return artifactID
        case .newCitation(_, _, let artifactID):
            return artifactID
        case .connect:
            return nil
        }
    }

    var observationID: String? {
        switch self {
        case .edit(_, _, _, _, _, let observationID):
            return observationID
        case .addProperty, .connect, .newCitation:
            return nil
        }
    }

    var isConnect: Bool {
        if case .connect = self { return true }
        return false
    }

    var isNewCitation: Bool {
        if case .newCitation = self { return true }
        return false
    }

    /// Save returns to the graph: the entries the Citations control opens, which name no Subject
    /// and are not Connect. S19-28 makes every entry do it.
    var savesBackToGraph: Bool {
        switch self {
        case .newCitation: true
        case .edit(_, _, let subjectID, _, _, _): subjectID.isEmpty
        case .addProperty, .connect: false
        }
    }

    var connectFromSubjectID: String? {
        if case .connect(_, _, let from, _, _) = self { return from }
        return nil
    }

    var connectToSubjectID: String? {
        if case .connect(_, _, _, let to, _) = self { return to }
        return nil
    }

    var connectBridgeTypeKey: String? {
        if case .connect(_, _, _, _, let key) = self { return key }
        return nil
    }

    /// Remount key: the frozen query, not the live document. It starts with the Source, so a
    /// graph that moved to another Source remounts the composer on it. Add property, Edit and New
    /// Citation share one key (the Source, graph and Subject): the composer writes its open
    /// Citation and Artifact into the location in place (`WorkspaceNavigation.followCitation`,
    /// `followArtifact`), which can change the kind the location parses as, and must not remount
    /// it. Connect keeps its own: it has no Subject and no such write.
    var identityKey: String {
        switch self {
        case let .addProperty(sourceID, graphID, subjectID, _, _),
             let .edit(sourceID, graphID, subjectID, _, _, _):
            return "\(sourceID)-cite-\(graphID)-\(subjectID)"
        case let .newCitation(sourceID, graphID, _):
            return "\(sourceID)-cite-\(graphID)-"
        case let .connect(sourceID, graphID, fromID, toID, bridge):
            return "\(sourceID)-connect-\(graphID)-\(fromID)-\(toID)-\(bridge)"
        }
    }

    /// Fail-closed parse. Host mounts only when this succeeds.
    /// Connect ignores leftover location term / grid keys (S8-11.7). A location with only an
    /// Artifact is a new Citation.
    init?(location: WorkspaceLocation) {
        guard location.sourceSurface == .citationComposer,
              let sourceID = location.sourceId, !sourceID.isEmpty,
              let graphID = location.graphId, !graphID.isEmpty
        else { return nil }

        if location.composerEntry == .addProperty,
           let subjectID = location.subjectId, !subjectID.isEmpty
        {
            self = .addProperty(
                sourceID: sourceID,
                graphID: graphID,
                subjectID: subjectID,
                artifactID: location.artifactId,
                citationID: location.citationId
            )
            return
        }

        // Connect first: its prefill wins over a Citation the composer has since written.
        if location.isConnectPrefill,
           let fromID = location.connectFromSubjectId, !fromID.isEmpty,
           let toID = location.connectToSubjectId, !toID.isEmpty,
           let bridge = location.connectBridgeTypeKey, !bridge.isEmpty
        {
            self = .connect(
                sourceID: sourceID,
                graphID: graphID,
                fromSubjectID: fromID,
                toSubjectID: toID,
                bridgeTypeKey: bridge
            )
            return
        }

        if let citationID = location.citationId, !citationID.isEmpty {
            self = .edit(
                sourceID: sourceID,
                graphID: graphID,
                subjectID: location.subjectId ?? "",
                citationID: citationID,
                artifactID: location.artifactId,
                observationID: location.observationId
            )
            return
        }

        guard let subjectID = location.subjectId, !subjectID.isEmpty else {
            guard location.subjectId == nil,
                  let artifactID = location.artifactId, !artifactID.isEmpty
            else { return nil }
            self = .newCitation(sourceID: sourceID, graphID: graphID, artifactID: artifactID)
            return
        }
        self = .addProperty(
            sourceID: sourceID,
            graphID: graphID,
            subjectID: subjectID,
            artifactID: location.artifactId,
            citationID: nil
        )
    }
}
