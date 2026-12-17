import Foundation

/// A place's identity, and the view `WorkspaceDestinationHost` mounts for it (S4-05+).
enum WorkspacePresentationID: Hashable, Sendable {
    case sourcesList
    case sourcePage
    /// An Evidence graph: its cards and its Citation composer, two pages of one place.
    case sourceGraph
    case sourcePromote
    case metadata
    case sourceTypes
    case sourceTypePage
    case properties
    /// A primary kind's list place and its record place.
    case conclusionList(EvidencePrimaryKind)
    case conclusionDetail(EvidencePrimaryKind)
}
