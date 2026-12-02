import Foundation

/// One row a Source page write returned, for `CatalogMutation.wroteSourcePage`: what
/// `CatalogQueryPatch.sourcePageWrite()` writes into the cached page with no reload. A new
/// section of the page adds one case.
enum CatalogSourcePageWrite: Sendable, Equatable {
    /// An owner's whole board in display order (the Source, an Artifact, an Evidence graph).
    case metadataRows(owner: MetadataOwner, entries: [CatalogMetadataEntry])
    /// A note the engine returned: replaces the row with that id, else appends.
    case note(CatalogSourceNote)
    case deletedNote(id: String)
    case credibility(CatalogCredibilityAssessment)
    /// An Artifact the engine returned: replaces the row with that id, else appends.
    case artifact(CatalogArtifact)
    /// Drops the Artifact and its copy details.
    case deletedArtifact(id: String)
}

extension CatalogSourceWorkspace {
    /// Writes one page row into the workspace. Returns false and changes nothing when the
    /// workspace already holds it (an equal row) or lacks what it names (a delete of an id the
    /// page does not hold, an owner it cannot place).
    @discardableResult
    mutating func write(_ write: CatalogSourcePageWrite) -> Bool {
        switch write {
        case .metadataRows(let owner, let entries):
            return setMetadataRows(entries, for: owner)
        case .note(let note):
            if let index = notes.firstIndex(where: { $0.id == note.id }) {
                guard notes[index] != note else { return false }
                notes[index] = note
            } else {
                notes.append(note)
            }
            return true
        case .deletedNote(let id):
            let before = notes.count
            notes.removeAll { $0.id == id }
            return notes.count != before
        case .credibility(let assessment):
            guard credibility != assessment else { return false }
            credibility = assessment
            return true
        case .artifact(let art):
            if let index = artifacts.firstIndex(where: { $0.id == art.id }) {
                guard artifacts[index] != art else { return false }
                artifacts[index] = art
            } else {
                artifacts.append(art)
            }
            return true
        case .deletedArtifact(let id):
            let before = artifacts.count
            artifacts.removeAll { $0.id == id }
            let hadMetadata = artifactMetadata.removeValue(forKey: id) != nil
            return artifacts.count != before || hadMetadata
        }
    }
}
