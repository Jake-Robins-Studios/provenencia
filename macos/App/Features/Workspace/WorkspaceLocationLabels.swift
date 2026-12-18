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

/// One crumb of a location's trail. `ref` is set only by the plain leaf, which the toolbar shows
/// in place of its `label`; the menu shows the `label`. A crumb with a `target` goes there.
struct LocationCrumb: Identifiable, Equatable {
    let id: String
    let label: String
    var ref: String?
    var glyph: PVGlyph?
    var target: WorkspaceLocation?

    init(id: String, label: String, ref: String? = nil, glyph: PVGlyph? = nil, target: WorkspaceLocation? = nil) {
        self.id = id
        self.label = label
        self.ref = ref
        self.glyph = glyph
        self.target = target
    }
}

/// What a location is called: `crumbs(for:names:)` is the one home for how a place layers into
/// crumbs, read by the toolbar's breadcrumb and the Back / Forward menu's rows.
@MainActor
enum WorkspaceLocationLabels {
    /// The record (`title ?? ref`) and the open section of its page, the first one
    /// included, by name. Read by `crumbs(for:names:)` for a type or a record; a graph's crumbs
    /// are built there.
    static func labels(
        for location: WorkspaceLocation,
        names: LocationNames = .none
    ) -> (leaf: String?, section: String?) {
        if let typeID = location.typeId {
            return (liveLabel(live: names.sourceTypeLabel(typeID), carried: location.title), nil)
        }
        let carried = location.title?.trimmedNonEmpty ?? location.ref?.trimmedNonEmpty
        return (
            location.entityId.flatMap { liveLabel(live: names.conclusionTitle($0), carried: carried) } ?? carried,
            location.openPageSection.map { L10n.string($0.label) }
        )
    }

    /// The location as a trail of crumbs, the one home for how a place layers: the toolbar's
    /// breadcrumb and the Back / Forward menu's rows both read it.
    /// Graph (S12-11): `Sources › {Source title} › {graph name}`; the Source crumb goes to the
    /// Source page.
    /// Composer (S7-D4): `Sources › {Source title} › {graph name} › Citations` with a tappable
    /// graph segment back to the graph's cards.
    /// Promote (S9-11): `Sources › {Source title} › {graph name} › Promote {ref}`, the same way.
    /// The first crumb is the section; a crumb with no target is the page itself.
    static func crumbs(for location: WorkspaceLocation, names: LocationNames = .none) -> [LocationCrumb] {
        let sectionLabel = L10n.string(location.section.label)
        let sectionID = "section-\(location.section.rawValue)"
        let isDeep = location.sourceId != nil || location.fieldId != nil || location.typeId != nil
            || location.subjectTypeKey != nil || location.propertyId != nil || location.entityId != nil
        if !isDeep {
            return [LocationCrumb(id: sectionID, label: sectionLabel)]
        }

        var crumbs: [LocationCrumb] = [
            LocationCrumb(id: sectionID, label: sectionLabel, target: .sectionRoot(location.section)),
        ]

        if let graphID = location.graphSurfaceID, let sourceID = location.sourceId {
            let onCanvas = location.sourceSurface == .graph
            let sourceLabel = graphSourceLabel(for: location, names: names)
            if let sourceLabel {
                crumbs.append(
                    LocationCrumb(
                        id: "source-\(sourceID)",
                        label: sourceLabel,
                        target: .sourcePage(sourceId: sourceID, title: sourceLabel)
                    )
                )
            }
            // The composer's graph segment is its own graph's cards, the Artifact kept; a
            // Promote page has no cards page of its own to show.
            let graphTarget: WorkspaceLocation? = onCanvas ? nil : (
                location.sourceSurface == .citationComposer
                    ? location.showingCards()
                    : .evidenceGraph(sourceId: sourceID, graphId: graphID, sourceTitle: sourceLabel)
            )
            crumbs.append(
                LocationCrumb(
                    id: "graph-\(graphID)",
                    label: graphLabel(graphID: graphID, names: names),
                    glyph: .symbol(.network),
                    target: graphTarget
                )
            )
            if onCanvas { return crumbs }
            crumbs.append(
                LocationCrumb(
                    id: location.sourceSurface == .promote ? "promote-\(graphID)" : "composer-\(graphID)",
                    label: surfaceLabel(for: location) ?? ""
                )
            )
            return crumbs
        }

        var ref: String?
        let leaf: String
        if location.sourceSurface == .graph, location.sourceId != nil {
            leaf = L10n.string(L10n.Workspace.evidenceGraphTitle)
        } else if location.typeId != nil {
            leaf = labels(for: location, names: names).leaf ?? "…"
        } else if location.entityId != nil {
            let labels = labels(for: location, names: names)
            leaf = labels.leaf ?? "…"
            if let section = labels.section {
                // A section of the page: the record's crumb goes back to its first section.
                crumbs.append(
                    LocationCrumb(
                        id: "entity-\(location.section.rawValue)",
                        label: leaf,
                        target: location.withPageSection(nil)
                    )
                )
                crumbs.append(LocationCrumb(id: "leaf-\(location.section.rawValue)", label: section))
                return crumbs
            }
        } else {
            ref = location.ref?.trimmedNonEmpty
            let live = location.sourceId.flatMap {
                sourceTitle(sourceID: $0, carried: location.title, names: names)
            }
            leaf = live ?? location.title?.trimmedNonEmpty ?? ref ?? "…"
        }
        crumbs.append(LocationCrumb(id: "leaf-\(location.section.rawValue)", label: leaf, ref: ref))
        return crumbs
    }

    /// The Source of an Evidence graph, its composer or its Promote page: its title, else
    /// the one the location carries as its `sourceTitle`. Nil elsewhere.
    static func graphSourceLabel(for location: WorkspaceLocation, names: LocationNames) -> String? {
        guard location.graphSurfaceID != nil, let sourceID = location.sourceId else { return nil }
        return sourceTitle(sourceID: sourceID, carried: location.sourceTitle, names: names)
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

    /// The surface on a graph: "Citations" for the composer, the Promote page. The
    /// canvas and every other location have none.
    static func surfaceLabel(for location: WorkspaceLocation) -> String? {
        switch location.sourceSurface {
        case .promote:
            return location.promoteAll
                ? L10n.string(L10n.EvidenceGraph.promoteAll)
                : L10n.Promote.breadcrumb(ref: location.ref?.trimmedNonEmpty ?? scope(of: location))
        case .citationComposer:
            return L10n.string(L10n.CitationComposer.breadcrumbCitations)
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
