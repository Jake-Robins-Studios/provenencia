import Foundation

/// Maps `WorkspaceLocation` to catalog query keys and presentation ids.
struct PlaceRegistry: Sendable {
    static let standard = PlaceRegistry()

    private struct Spec {
        let id: PlaceID
        let presentation: WorkspacePresentationID
        let priority: Int
        let matches: @Sendable (WorkspaceLocation) -> Bool
        let queryKeys: @Sendable (ProjectKey, WorkspaceLocation) -> [CatalogQueryKey]
        /// The id this place's view resets on: a different value remounts the destination. `nil` keeps one view across locations (list roots, master–detail places that follow `currentLocation`).
        let viewIdentity: @Sendable (WorkspaceLocation) -> String?
        /// Whether the place names its graph's Source in the location, so an entry made before the graph moved to another Source is rewritten to the new one (`ResolvedPlace.pendingGraphSourceCorrection`).
        var followsGraphSource: Bool = false
    }

    /// Higher priority wins when multiple specs could match.
    private let specs: [Spec] = [
        Spec(
            id: .sourcePromote,
            presentation: .sourcePromote,
            priority: 120,
            matches: {
                $0.section == .sources
                    && $0.sourceId != nil
                    && $0.sourceSurface == .promote
                    && $0.subjectId != nil
            },
            queryKeys: { project, location in
                guard location.sourceId != nil, let graphId = location.graphId else { return [] }
                return [
                    .evidenceGraph(project: project, graphId: graphId),
                    .sourcesList(project: project),
                    .sourceTypesList(project: project),
                    .propertiesWorkspace(project: project),
                    .connectRules(project: project),
                    .evidenceGraphsList(project: project),
                ]
            },
            viewIdentity: { PromoteEntry(location: $0)?.identityKey },
            followsGraphSource: true
        ),
        Spec(
            id: .sourceCitationComposer,
            presentation: .sourceCitationComposer,
            priority: 120,
            matches: {
                $0.section == .sources
                    && $0.sourceId != nil
                    && $0.sourceSurface == .citationComposer
                    && ($0.subjectId != nil || $0.isConnectPrefill || $0.citationId != nil
                        || CitationComposerEntry(location: $0)?.isNewCitation == true)
            },
            queryKeys: { project, location in
                guard let sourceId = location.sourceId, let graphId = location.graphId else { return [] }
                return CatalogQueryKey.placedEvidenceGraphKeys(project: project, graphId: graphId) + [
                    .sourcesList(project: project),
                    .sourceWorkspace(project: project, sourceId: sourceId),
                    .sourceTypesList(project: project),
                    .citationCounts(project: project, graphId: graphId),
                    .evidenceGraphsList(project: project),
                    .metadataFieldsList(project: project),
                ] + CatalogQueryKey.shownArtifactCitationKeys(project: project, location: location)
            },
            viewIdentity: { CitationComposerEntry(location: $0)?.identityKey },
            followsGraphSource: true
        ),
        Spec(
            id: .sourceGraph,
            presentation: .sourceGraph,
            priority: 110,
            matches: {
                $0.section == .sources && $0.sourceId != nil && $0.sourceSurface == .graph
            },
            queryKeys: { project, location in
                guard let sourceId = location.sourceId, let graphId = location.graphId else { return [] }
                return CatalogQueryKey.placedEvidenceGraphKeys(project: project, graphId: graphId) + [
                    .sourcesList(project: project),
                    .sourceWorkspace(project: project, sourceId: sourceId),
                    .citationCounts(project: project, graphId: graphId),
                    .evidenceGraphsList(project: project),
                ] + CatalogQueryKey.shownArtifactCitationKeys(project: project, location: location)
            },
            // The view is built from the Subject the location opens on, so each one is a fresh mount,
            // and from the Source the graph is on, so a graph that moved remounts on its new Source.
            viewIdentity: { location in
                guard let sourceId = location.sourceId, let graphId = location.graphId else { return nil }
                guard let subjectId = location.subjectId, !subjectId.isEmpty else { return "\(sourceId)#\(graphId)" }
                return "\(sourceId)#\(graphId)#\(subjectId)"
            },
            followsGraphSource: true
        ),
        Spec(
            id: .sourceDetail,
            presentation: .sourcePage,
            priority: 100,
            matches: {
                $0.section == .sources && $0.sourceId != nil && $0.sourceSurface == .page
            },
            queryKeys: { project, location in
                guard let sourceId = location.sourceId else { return [] }
                // The page's vocabulary (type picker, credibility chips,
                // Add-metadata list) comes from the shared lists, which are
                // usually already warm from the sidebar and list places.
                return [
                    .sourceWorkspace(project: project, sourceId: sourceId),
                    .sourceTypesList(project: project),
                    .metadataFieldsList(project: project),
                    .credibilityGradesList(project: project),
                    .evidenceGraphsList(project: project),
                    .evidenceGraphProgress(project: project),
                ]
            },
            viewIdentity: { $0.sourceId }
        ),
        Spec(
            id: .sourceTypesDetail,
            presentation: .sourceTypePage,
            priority: 90,
            matches: { $0.section == .sourceTypes && $0.typeId != nil },
            queryKeys: { project, location in
                guard let typeId = location.typeId else { return [] }
                return [
                    .sourceTypesList(project: project),
                    .metadataFieldsList(project: project),
                    .typeSuggestions(project: project, typeId: typeId),
                ]
            },
            viewIdentity: { $0.typeId }
        ),
        Spec(
            id: .metadata,
            presentation: .metadata,
            priority: 80,
            matches: { $0.section == .metadata },
            queryKeys: { project, _ in
                [.metadataFieldsList(project: project)]
            },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .properties,
            presentation: .properties,
            priority: 80,
            matches: { $0.section == .properties },
            queryKeys: { project, _ in
                [.propertiesWorkspace(project: project), .usedBy(project: project, kind: .property)]
            },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .sourcesList,
            presentation: .sourcesList,
            priority: 10,
            matches: { $0.section == .sources && $0.sourceId == nil },
            queryKeys: { project, _ in
                [
                    .sourcesList(project: project),
                    .sourceTypesList(project: project),
                    .evidenceGraphsList(project: project),
                    .evidenceGraphProgress(project: project),
                ]
            },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .sourceTypes,
            presentation: .sourceTypes,
            priority: 10,
            matches: { $0.section == .sourceTypes && $0.typeId == nil },
            queryKeys: { project, _ in
                [.sourceTypesList(project: project)]
            },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .personsList,
            presentation: .personsList,
            priority: 10,
            matches: { $0.section == .persons && $0.entityId == nil },
            queryKeys: { project, _ in [.personsList(project: project)] },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .personDetail,
            presentation: .personDetail,
            priority: 20,
            matches: { $0.section == .persons && $0.entityId != nil },
            queryKeys: { project, location in
                guard let entityId = location.entityId else { return [] }
                return [.conclusionDetail(project: project, entityId: entityId)]
                    + (location.openPageSection?.reads(project: project, entityId: entityId)
                        .filter(\.role.warmsWithPlace).map(\.key) ?? [])
            },
            viewIdentity: { $0.entityId }
        ),
        Spec(
            id: .eventsList,
            presentation: .eventsList,
            priority: 10,
            matches: { $0.section == .events && $0.entityId == nil },
            queryKeys: { project, _ in [.eventsList(project: project)] },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .eventDetail,
            presentation: .eventDetail,
            priority: 20,
            matches: { $0.section == .events && $0.entityId != nil },
            queryKeys: { project, location in
                location.entityId.map { [.conclusionDetail(project: project, entityId: $0)] } ?? []
            },
            viewIdentity: { $0.entityId }
        ),
        Spec(
            id: .placesList,
            presentation: .placesList,
            priority: 10,
            matches: { $0.section == .places && $0.entityId == nil },
            queryKeys: { project, _ in [.placesList(project: project)] },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .placeDetail,
            presentation: .placeDetail,
            priority: 20,
            matches: { $0.section == .places && $0.entityId != nil },
            queryKeys: { project, location in
                location.entityId.map { [.conclusionDetail(project: project, entityId: $0)] } ?? []
            },
            viewIdentity: { $0.entityId }
        ),
        Spec(
            id: .organizationsList,
            presentation: .organizationsList,
            priority: 10,
            matches: { $0.section == .organizations && $0.entityId == nil },
            queryKeys: { project, _ in [.organizationsList(project: project)] },
            viewIdentity: { _ in nil }
        ),
        Spec(
            id: .organizationDetail,
            presentation: .organizationDetail,
            priority: 20,
            matches: { $0.section == .organizations && $0.entityId != nil },
            queryKeys: { project, location in
                location.entityId.map { [.conclusionDetail(project: project, entityId: $0)] } ?? []
            },
            viewIdentity: { $0.entityId }
        ),
    ]

    private var orderedSpecs: [Spec] {
        specs.sorted { $0.priority > $1.priority }
    }

    func resolve(_ location: WorkspaceLocation, project: ProjectKey) -> ResolvedPlace? {
        guard let spec = orderedSpecs.first(where: { $0.matches(location) }) else {
            return nil
        }
        return ResolvedPlace(
            placeID: spec.id,
            presentation: spec.presentation,
            queryKeys: spec.queryKeys(project, location),
            viewIdentity: spec.viewIdentity(location),
            followsGraphSource: spec.followsGraphSource
        )
    }

    func allPlaceIDs() -> [PlaceID] {
        specs.map(\.id)
    }
}
