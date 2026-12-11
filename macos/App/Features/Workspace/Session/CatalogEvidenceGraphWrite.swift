import Foundation

/// One row an Observation write returned, for `CatalogMutation.wroteEvidenceGraph`: what
/// `CatalogQueryPatch.evidenceGraphWrite()` writes into the cached graph with no reload. A write
/// that makes a Subject or a claim is not one of these: it reloads the graph. A deleted Observation
/// is not one either: its `deleted` id reaches the graph through `CatalogRemovableRows`.
enum CatalogEvidenceGraphWrite: Sendable, Equatable {
    /// An Observation the engine returned as the graph read builds it: replaces the row with
    /// that id, else appends.
    case observation(CatalogObservation)
}
