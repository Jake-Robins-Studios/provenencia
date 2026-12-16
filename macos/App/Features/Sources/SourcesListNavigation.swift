import Foundation

/// Pure navigation helpers for the Sources list rows and graph rows and
/// the Source page graph cards, and graph-on-a-Subject locations for links from elsewhere.
enum SourcesListNavigation {
    /// Opens the Source filing page.
    static func pageLocation(for source: CatalogSource) -> WorkspaceLocation {
        pageLocation(sourceId: source.id, ref: source.ref, title: source.title)
    }

    /// Opens the Source filing page from the fields of a Source a read carries.
    static func pageLocation(sourceId: String, ref: String, title: String) -> WorkspaceLocation {
        .sourcePage(sourceId: sourceId, ref: ref, title: title)
    }

    /// What a row of the Sources list opens: a Source's page, or a graph's canvas (nil when it links no
    /// Artifact). Nil for the placeholder of graphs not in the list yet.
    static func location(for row: SourcesOutlineRow) -> WorkspaceLocation? {
        switch row.kind {
        case .source(let source, _): pageLocation(for: source)
        case .graph(let graph, let source): graphLocation(for: source, graph: graph)
        case .pendingGraph: nil
        }
    }

    /// Why one graph's Open is blocked: it links no Artifact. Nil when it opens.
    static func graphBlockedReason(for graph: CatalogEvidenceGraph) -> String? {
        graph.hasArtifact ? nil : L10n.string(L10n.Sources.graphNeedsArtifactTooltip)
    }

    /// Opens one graph's canvas when it links at least one Artifact; `nil`
    /// keeps its Open blocked (`graphBlockedReason(for:)` says why).
    static func graphLocation(for source: CatalogSource, graph: CatalogEvidenceGraph) -> WorkspaceLocation? {
        guard graph.hasArtifact else { return nil }
        return canvasLocation(for: source, graph: graph)
    }

    /// One graph's canvas, whether or not it links an Artifact: what the Sources
    /// list's graph row and an omnibar graph hit both open. The location
    /// carries the Source's ref and title, as Go's `deleteimpact.graphLocation` does.
    static func canvasLocation(for source: CatalogSource, graph: CatalogEvidenceGraph) -> WorkspaceLocation {
        canvasLocation(
            sourceId: source.id,
            sourceRef: source.ref,
            sourceTitle: source.title,
            graphId: graph.id,
            subjectId: nil
        )
    }

    /// The graph of a reconciler record, opened with its Subject selected and in view. The record
    /// carries no Source ref, so the location's `ref` is empty; a ref is not identity.
    static func canvasLocation(for outcome: CatalogReconcilerOutcome) -> WorkspaceLocation {
        canvasLocation(
            sourceId: outcome.sourceID,
            sourceRef: "",
            sourceTitle: outcome.sourceTitle,
            graphId: outcome.graphID,
            subjectId: outcome.subjectID
        )
    }

    /// One graph's canvas from the fields a read carries; a `subjectId` opens it with that
    /// Subject selected and in view.
    static func canvasLocation(
        sourceId: String,
        sourceRef: String,
        sourceTitle: String,
        graphId: String,
        subjectId: String?
    ) -> WorkspaceLocation {
        .evidenceGraph(
            sourceId: sourceId,
            graphId: graphId,
            subjectId: subjectId,
            ref: sourceRef,
            title: sourceTitle,
            sourceTitle: sourceTitle
        )
    }
}
