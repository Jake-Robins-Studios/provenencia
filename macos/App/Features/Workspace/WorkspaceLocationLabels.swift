import Foundation

/// Names read from the session's lists, so a rename shows at once. `.none`
/// knows no name; labels then fall back to what the location carries.
struct LocationNames {
    var sourceTitle: @MainActor (String) -> String?
    var graphName: @MainActor (String) -> String?
    var sourceTypeLabel: @MainActor (String) -> String?
    /// A Person, Event, Place or Organization's title, from its cached page; nil while the page
    /// has no value, so a record never read keeps the title its location carries.
    var conclusionTitle: @MainActor (String) -> String?

    static var none: LocationNames {
        LocationNames(sourceTitle: { _ in nil }, graphName: { _ in nil })
    }

    init(
        sourceTitle: @escaping @MainActor (String) -> String?,
        graphName: @escaping @MainActor (String) -> String?,
        sourceTypeLabel: @escaping @MainActor (String) -> String? = { _ in nil },
        conclusionTitle: @escaping @MainActor (String) -> String? = { _ in nil }
    ) {
        self.sourceTitle = sourceTitle
        self.graphName = graphName
        self.sourceTypeLabel = sourceTypeLabel
        self.conclusionTitle = conclusionTitle
    }

    @MainActor
    init(session: WorkspaceSession) {
        self.init(
            sourceTitle: { session.source(id: $0)?.title },
            graphName: { session.evidenceGraph(id: $0)?.name },
            sourceTypeLabel: { session.sourceType(id: $0)?.label },
            conclusionTitle: { entityId in
                let page: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(
                    .conclusionDetail(project: session.projectKey, entityId: entityId)
                )
                return page?.value?.summary.map {
                    ConclusionSummaryDisplay.titleSource($0, orders: session.nameFormat).text
                }
            }
        )
    }
}

/// What a location is called in the crumbs, the Back / Forward menus and the
/// canvas's VoiceOver label: one home for all three.
@MainActor
enum WorkspaceLocationLabels {
    /// The record (`title ?? ref`) and the open section of its page, the first one
    /// included, by name. On an Evidence graph, its composer or its Promote page the leaf is
    /// the graph's name and the section is the surface.
    static func labels(
        for location: WorkspaceLocation,
        names: LocationNames = .none
    ) -> (leaf: String?, section: String?) {
        if let graphID = location.graphSurfaceID {
            return (graphLabel(graphID: graphID, names: names), surfaceLabel(for: location))
        }
        if let typeID = location.typeId {
            return (liveLabel(live: names.sourceTypeLabel(typeID), carried: location.title), nil)
        }
        let carried = location.title?.trimmedNonEmpty ?? location.ref?.trimmedNonEmpty
        return (
            location.entityId.flatMap { liveLabel(live: names.conclusionTitle($0), carried: carried) } ?? carried,
            location.openPageSection.map { L10n.string($0.label) }
        )
    }

    /// A row of the Back / Forward menus: the leaf, then the open section, joined as a
    /// record's section is. On an Evidence graph, its composer or its Promote page the
    /// Source's title comes first, as the crumbs name it, so two Sources' "Default"
    /// graphs read apart.
    static func historyRowLabel(for location: WorkspaceLocation, names: LocationNames = .none) -> String? {
        let labels = labels(for: location, names: names)
        guard let leaf = labels.leaf else { return nil }
        let named = graphSourceLabel(for: location, names: names)
            .map { L10n.Conclusions.pageSectionLeaf($0, leaf) } ?? leaf
        return labels.section.map { L10n.Conclusions.pageSectionLeaf(named, $0) } ?? named
    }

    /// The Source of an Evidence graph, its composer or its Promote page: its title, else
    /// the one the location carries (the canvas carries it as its title). Nil elsewhere.
    static func graphSourceLabel(for location: WorkspaceLocation, names: LocationNames) -> String? {
        guard location.graphSurfaceID != nil, let sourceID = location.sourceId else { return nil }
        let carried = location.sourceSurface == .graph ? location.title : location.sourceTitle
        return sourceTitle(sourceID: sourceID, carried: carried, names: names)
    }

    /// The graph's name, when the session knows one.
    static func graphName(graphID: String, names: LocationNames) -> String? {
        names.graphName(graphID)?.trimmedNonEmpty
    }

    /// The Source's title, when the session knows one, else the title the
    /// location carries. Blank titles count as none.
    static func sourceTitle(sourceID: String, carried: String?, names: LocationNames) -> String? {
        liveLabel(live: names.sourceTitle(sourceID), carried: carried)
    }

    /// The one rule for a record's displayed name: the live one, else the carried
    /// one. Blank names count as none.
    static func liveLabel(live: String?, carried: String?) -> String? {
        live?.trimmedNonEmpty ?? carried?.trimmedNonEmpty
    }

    /// The graph's name, else "Evidence graph".
    static func graphLabel(graphID: String, names: LocationNames) -> String {
        graphName(graphID: graphID, names: names) ?? L10n.string(L10n.Workspace.evidenceGraphTitle)
    }

    /// The surface on a graph: the composer's Citation, the Promote page. The
    /// canvas and every other location have none.
    static func surfaceLabel(for location: WorkspaceLocation) -> String? {
        switch location.sourceSurface {
        case .promote:
            return location.promoteAll
                ? L10n.string(L10n.EvidenceGraph.promoteAll)
                : L10n.Promote.breadcrumb(ref: location.ref?.trimmedNonEmpty ?? scope(of: location))
        case .citationComposer:
            // A location with no title: the Citations control's places, and reconciler links and card
            // locations whose Subject is gone, name no Subject.
            guard location.title?.trimmedNonEmpty != nil else {
                return L10n.string(L10n.CitationComposer.breadcrumbCitations)
            }
            return L10n.CitationComposer.breadcrumbCitationFor(scope: scope(of: location))
        default:
            return nil
        }
    }

    /// What the surface is about: the title, else the ref, else an ellipsis.
    private static func scope(of location: WorkspaceLocation) -> String {
        location.title?.trimmedNonEmpty ?? location.ref?.trimmedNonEmpty ?? "…"
    }
}

extension String {
    var trimmedNonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

extension Optional where Wrapped == String {
    var trimmedNonEmpty: String? {
        self?.trimmedNonEmpty
    }
}
