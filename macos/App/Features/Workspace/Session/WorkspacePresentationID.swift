import Foundation

/// A place's identity, and the view `WorkspaceDestinationHost` mounts for it (S4-05+).
enum WorkspacePresentationID: Hashable, Sendable {
    case sourcesList
    case sourcePage
    case sourceGraph
    case sourceCitationComposer
    case sourcePromote
    case metadata
    case sourceTypes
    case sourceTypePage
    case properties
    /// A primary kind's list place and its record place.
    case conclusionList(EvidencePrimaryKind)
    case conclusionDetail(EvidencePrimaryKind)
}
