import Foundation

/// One row a Source page write returned, for `CatalogMutation.wroteSourcePage`: what
/// `CatalogQueryPatch.sourcePageWrite()` writes into the cached page with no reload. A new
/// section of the page adds one case. A row the write deleted is not one of these: the write's
/// `deleted` ids reach the page through `CatalogRemovableRows`.
enum CatalogSourcePageWrite: Sendable, Equatable {
    /// An owner's whole board in display order (the Source, an Artifact, an Evidence graph).
    case metadataRows(owner: MetadataOwner, entries: [CatalogMetadataEntry])
    /// A note the engine returned: replaces the row with that id, else appends.
    case note(CatalogSourceNote)
    case credibility(CatalogCredibilityAssessment)
    /// An Artifact the engine returned: replaces the row with that id, else appends.
    case artifact(CatalogArtifact)
}
