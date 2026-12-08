import Foundation

/// One row an Observation write returned, for `CatalogMutation.wroteEvidenceGraph`: what
/// `CatalogQueryPatch.evidenceGraphWrite()` writes into the cached graph with no reload. A write
/// that makes a Subject or a claim is not one of these: it reloads the graph.
enum CatalogEvidenceGraphWrite: Sendable, Equatable {
    /// An Observation the engine returned as the graph read builds it: replaces the row with
    /// that id, else appends.
    case observation(CatalogObservation)
    /// Drops the Observation.
    case deletedObservation(id: String)
}
