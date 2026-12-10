import Foundation

/// What one Evidence graph remembers of its Citations control while the app is open:
/// the Artifact it shows and, per Artifact, the Citation selected on it. UI state,
/// not catalog data; `WorkspaceSession` keeps it per graph.
struct EvidenceGraphCitationMemory: Equatable, Sendable {
    var artifactID: String?
    var citationByArtifact: [String: String] = [:]
}

/// The pure rules of the Citations control's selection.
enum EvidenceGraphCitations {
    /// The selected Citation: the remembered one when listed; else the only one when
    /// exactly one is listed; else nil. With no list value yet (`listed` nil), the
    /// remembered one.
    static func resolvedID(remembered: String?, listed: [CatalogListedCitation]?) -> String? {
        guard let listed else { return remembered }
        if let remembered, listed.contains(where: { $0.citation.id == remembered }) {
            return remembered
        }
        return listed.count == 1 ? listed[0].citation.id : nil
    }
}
