import Foundation

/// Frozen arrival query for the citation composer. Parsed once from
/// `WorkspaceLocation`; identity switches do not write it back. The composer edits the Citation
/// only: a Subject or Observation the location names is ignored.
enum CitationComposerEntry: Equatable, Sendable {
    case edit(sourceID: String, graphID: String, citationID: String, artifactID: String?)
    /// A blank Citation on an Artifact, from the Citations control or the graph form's link: a
    /// location naming an Artifact and no Citation.
    case newCitation(sourceID: String, graphID: String, artifactID: String)

    var sourceID: String {
        switch self {
        case .edit(let sourceID, _, _, _), .newCitation(let sourceID, _, _):
            return sourceID
        }
    }

    var graphID: String {
        switch self {
        case .edit(_, let graphID, _, _), .newCitation(_, let graphID, _):
            return graphID
        }
    }

    var citationID: String? {
        switch self {
        case .edit(_, _, let citationID, _):
            return citationID
        case .newCitation:
            return nil
        }
    }

    var artifactID: String? {
        switch self {
        case .edit(_, _, _, let artifactID):
            return artifactID
        case .newCitation(_, _, let artifactID):
            return artifactID
        }
    }

    var isNewCitation: Bool {
        if case .newCitation = self { return true }
        return false
    }

    /// Remount key: the frozen query, not the live document. It starts with the Source, so a
    /// graph that moved to another Source remounts the composer on it. Edit and New Citation share
    /// one key (the Source and graph): the composer writes its open Citation and Artifact into the
    /// location in place (`WorkspaceNavigation.followCitation`, `followArtifact`), which can change
    /// the kind the location parses as, and must not remount it.
    var identityKey: String {
        "\(sourceID)-cite-\(graphID)-"
    }

    /// Fail-closed parse. Host mounts only when this succeeds. A location with a Citation is an
    /// edit; one with only an Artifact is a new Citation; one with neither is no entry.
    init?(location: WorkspaceLocation) {
        guard location.sourceSurface == .citationComposer,
              let sourceID = location.sourceId, !sourceID.isEmpty,
              let graphID = location.graphId, !graphID.isEmpty
        else { return nil }

        if let citationID = location.citationId, !citationID.isEmpty {
            self = .edit(
                sourceID: sourceID,
                graphID: graphID,
                citationID: citationID,
                artifactID: location.artifactId
            )
            return
        }
        guard let artifactID = location.artifactId, !artifactID.isEmpty else { return nil }
        self = .newCitation(sourceID: sourceID, graphID: graphID, artifactID: artifactID)
    }
}
