import Foundation
import Testing
@testable import Provenencia

@MainActor @Suite
struct WorkspaceToolbarBreadcrumbTests {
    @Test func conclusionDetailCrumbPrefersTheTitle() {
        var wentTo: WorkspaceLocation?
        let items = WorkspaceToolbar.breadcrumbItems(
            for: .conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: "Fire at York"),
            goTo: { wentTo = $0 }
        )
        #expect(items.count == 2)
        #expect(items[0].label == L10n.string(L10n.Workspace.eventsTitle))
        #expect(items[1].label == "Fire at York")
        items[0].action?()
        #expect(wentTo == .sectionRoot(.events))
    }

    @Test func sectionRootIsSingleNonNavigatingCrumb() {
        let items = WorkspaceToolbar.breadcrumbItems(
            for: .sectionRoot(.sourceTypes),
            goTo: { _ in }
        )
        #expect(items.count == 1)
        #expect(items[0].action == nil)
        #expect(items[0].label == L10n.string(L10n.Workspace.sourceTypesTitle))
    }

    @Test func deepLocationHasNavigableSectionAndLeaf() {
        var wentTo: WorkspaceLocation?
        let items = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(
                section: .sources,
                sourceId: "src-1",
                ref: "SRC-AAAA",
                title: "Deed"
            ),
            goTo: { wentTo = $0 }
        )
        #expect(items.count == 2)
        #expect(items[0].action != nil)
        #expect(items[1].action == nil)
        #expect(items[1].label == "SRC-AAAA")
        items[0].action?()
        #expect(wentTo == .sectionRoot(.sources))
    }

    @Test func deepLeafFallsBackToTitleThenEllipsis() {
        let titled = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(section: .metadata, fieldId: "f1", title: "Author"),
            goTo: { _ in }
        )
        #expect(titled.last?.label == "Author")

        let bare = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(section: .metadata, fieldId: "f1"),
            goTo: { _ in }
        )
        #expect(bare.last?.label == "…")
    }

    @Test func propertiesCategoryAndPropertyAreDeep() {
        var wentTo: WorkspaceLocation?
        let category = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(section: .properties, subjectTypeKey: "person", title: "Person"),
            goTo: { wentTo = $0 }
        )
        #expect(category.count == 2)
        #expect(category.last?.label == "Person")
        category[0].action?()
        #expect(wentTo == .sectionRoot(.properties))

        let property = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(
                section: .properties,
                subjectTypeKey: "person",
                propertyId: "prop-1",
                title: "Name"
            ),
            goTo: { _ in }
        )
        #expect(property.count == 2)
        #expect(property.last?.label == "Name")
    }

    private let names = LocationNames(
        sourceTitle: { $0 == "src-1" ? "1851 census" : nil },
        graphName: { $0 == "g-1" ? "Jones household" : nil }
    )

    @Test func evidenceGraphCrumbsNameSourceAndGraph() {
        var wentTo: WorkspaceLocation?
        let items = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(
                section: .sources,
                sourceId: "src-1",
                graphId: "g-1",
                sourceSurface: .graph,
                ref: "SRC-AAAA",
                title: "Deed"
            ),
            names: names,
            goTo: { wentTo = $0 }
        )
        // The names come from the lists, not from the title the location carries.
        #expect(items.map(\.label) == [L10n.string(L10n.Workspace.sourcesTitle), "1851 census", "Jones household"])
        #expect(items[1].action != nil)
        #expect(items[2].action == nil)
        items[1].action?()
        #expect(wentTo == .sourcePage(sourceId: "src-1"))
        #expect(wentTo?.sourceSurface == .page)
        #expect(wentTo?.title == "1851 census")
    }

    /// T-3 (AC-2.2, D-6): a Source type's crumb and history label read the live label.
    @Test func sourceTypeLeafReadsTheLiveLabel() {
        let typeNames = LocationNames(
            sourceTitle: { _ in nil },
            graphName: { _ in nil },
            sourceTypeLabel: { $0 == "typ-1" ? "Population census" : nil }
        )
        let location = WorkspaceLocation.sourceTypePage(typeId: "typ-1", title: "Census")
        let live = WorkspaceToolbar.breadcrumbItems(for: location, names: typeNames, goTo: { _ in })
        #expect(live.map(\.label) == [L10n.string(L10n.Workspace.sourceTypesTitle), "Population census"])
        let carried = WorkspaceToolbar.breadcrumbItems(for: location, goTo: { _ in })
        #expect(carried.last?.label == "Census")
        let blankNames = LocationNames(
            sourceTitle: { _ in nil }, graphName: { _ in nil }, sourceTypeLabel: { _ in "  " }
        )
        let blank = WorkspaceToolbar.breadcrumbItems(for: location, names: blankNames, goTo: { _ in })
        #expect(blank.last?.label == "Census")
        #expect(WorkspaceLocationLabels.labels(for: location, names: typeNames).leaf == "Population census")
        #expect(WorkspaceLocationLabels.labels(for: location).leaf == "Census")
        #expect(WorkspaceLocationLabels.labels(for: location, names: blankNames).leaf == "Census")
    }

    /// After a research label is saved, the crumb and the history row read the cached page's
    /// title, not the one the location carried; a record with no cached page keeps its carried title.
    @Test func organizationCrumbReadsTheLiveTitle() async {
        let store = FakeStore()
        let entity = CatalogCanonicalEntity(id: "org-1", ref: "ORG-1", subjectTypeID: "t", label: "Hartley Mill workers")
        store.seededConclusionDetails["org-1"] = CatalogConclusionDetail(
            entity: entity,
            fields: [],
            summary: .organization(CatalogOrganizationSummary(entity: entity, titleSource: .label))
        )
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/p.provenencia"), store: store)
        let page: QueryHandle<CatalogConclusionDetail> = session.query(
            .conclusionDetail(project: session.projectKey, entityId: "org-1")
        )
        await waitForQuery(page)
        let names = LocationNames(session: session)

        let location = WorkspaceLocation.conclusionDetail(.organization, entityId: "org-1", ref: "ORG-1", title: "Hartley Mill")
        let items = WorkspaceToolbar.breadcrumbItems(for: location, names: names, goTo: { _ in })
        #expect(items.map(\.label) == [L10n.string(L10n.Workspace.organizationsTitle), "Hartley Mill workers"])
        #expect(WorkspaceLocationLabels.labels(for: location, names: names).leaf == "Hartley Mill workers")

        let uncached = WorkspaceLocation.conclusionDetail(.organization, entityId: "org-2", ref: "ORG-2", title: "Brewers' guild")
        #expect(WorkspaceToolbar.breadcrumbItems(for: uncached, names: names, goTo: { _ in }).last?.label == "Brewers' guild")
        #expect(WorkspaceLocationLabels.labels(for: uncached, names: names).leaf == "Brewers' guild")
    }

    /// A Person's crumb reads the name the page draws, in the session's name order.
    @Test func personCrumbReadsTheLiveNameInTheSessionOrder() async {
        let store = FakeStore()
        let entity = CatalogCanonicalEntity(id: "per-1", ref: "PER-1", subjectTypeID: "t", label: "")
        let john = CatalogNameValue(form: "John Smith", parts: [
            CatalogNameValuePart(value: "John", type: "given"),
            CatalogNameValuePart(value: "Smith", type: "surname"),
        ])
        store.seededConclusionDetails["per-1"] = CatalogConclusionDetail(
            entity: entity,
            fields: [],
            summary: .person(CatalogPersonSummary(entity: entity, name: john, nameValueCount: 1, titleSource: .name))
        )
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/p.provenencia"), store: store)
        session.nameFormat = NameFormatOrders(natural: [
            NameFormatPart(partType: "surname", trailingSeparator: ", "),
            NameFormatPart(partType: "given", trailingSeparator: ""),
        ])
        let page: QueryHandle<CatalogConclusionDetail> = session.query(
            .conclusionDetail(project: session.projectKey, entityId: "per-1")
        )
        await waitForQuery(page)

        let location = WorkspaceLocation.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "J. Smith")
        let items = WorkspaceToolbar.breadcrumbItems(for: location, names: LocationNames(session: session), goTo: { _ in })
        // A Person page names its open section last; the record's crumb is the one before it.
        #expect(items.dropLast().last?.label == "Smith, John")
    }

    /// A blank session title does not hide the title the location carries.
    @Test func blankSessionTitleFallsBackToTheCarriedOne() {
        let blank = LocationNames(sourceTitle: { _ in "  " }, graphName: { _ in nil })
        #expect(WorkspaceLocationLabels.sourceTitle(sourceID: "src-1", carried: "Census", names: blank) == "Census")
        #expect(WorkspaceLocationLabels.sourceTitle(sourceID: "src-1", carried: "  ", names: blank) == nil)
        #expect(WorkspaceLocationLabels.sourceTitle(sourceID: "src-1", carried: "Census", names: names) == "1851 census")
        let items = WorkspaceToolbar.breadcrumbItems(
            for: .promote(
                sourceId: "src-1", graphId: "g-1", subjectId: "sub-1", kind: .person,
                ref: "SUB-AAAAA", title: "James Robins", sourceTitle: "Census"
            ),
            names: blank,
            goTo: { _ in }
        )
        #expect(items[1].label == "Census")
    }

    @Test func citationComposerCrumbsNameSourceAndGraph() {
        var wentTo: WorkspaceLocation?
        let items = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(
                section: .sources,
                sourceId: "src-1",
                graphId: "g-1",
                subjectId: "sub-1",
                sourceSurface: .citationComposer,
                title: "John Jones",
                sourceTitle: "Old title"
            ),
            names: names,
            goTo: { wentTo = $0 }
        )
        #expect(items.count == 4)
        #expect(items[0].label == L10n.string(L10n.Workspace.sourcesTitle))
        #expect(items[1].label == "1851 census")
        #expect(items[2].label == "Jones household")
        #expect(items[2].action != nil)
        #expect(items[3].label == L10n.CitationComposer.breadcrumbCitationFor(scope: "John Jones"))
        #expect(items[3].action == nil)
        items[2].action?()
        #expect(wentTo?.sourceId == "src-1")
        #expect(wentTo?.graphId == "g-1")
        #expect(wentTo?.sourceSurface == .graph)
        #expect(wentTo?.title == "1851 census")
    }

    /// T-11 (D-7): the Citations control's places carry no title, and the crumb reads "Citations".
    @Test func composerWithNoTitleReadsCitations() {
        let items = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation.evidenceGraph(sourceId: "src-1", graphId: "g-1").showingComposer(citationID: nil, artifactID: "art-1"),
            names: names,
            goTo: { _ in }
        )
        #expect(items.last?.label == L10n.string(L10n.CitationComposer.breadcrumbCitations))
        #expect(items.last?.action == nil)
        let edit = WorkspaceLocationLabels.labels(
            for: WorkspaceLocation.evidenceGraph(sourceId: "S1", graphId: "G1").showingComposer(citationID: "c1", artifactID: "art-1"),
            names: graphNames
        )
        #expect(edit.section == "Citations")
    }

    @Test func promoteCrumbsNameSourceAndGraph() {
        var wentTo: WorkspaceLocation?
        let items = WorkspaceToolbar.breadcrumbItems(
            for: .promote(
                sourceId: "src-1", graphId: "g-1", subjectId: "sub-1", kind: .person,
                ref: "SUB-AAAAA", title: "James Robins", sourceTitle: "1851 census"
            ),
            names: names,
            goTo: { wentTo = $0 }
        )
        #expect(items.count == 4)
        #expect(items[1].label == "1851 census")
        #expect(items[2].label == "Jones household")
        #expect(items[3].label == L10n.Promote.breadcrumb(ref: "SUB-AAAAA"))
        #expect(items[3].action == nil)
        items[1].action?()
        #expect(wentTo?.sourceSurface == .page)
        #expect(wentTo?.sourceId == "src-1")
        items[2].action?()
        #expect(wentTo?.sourceSurface == .graph)
        #expect(wentTo?.sourceId == "src-1")
        #expect(wentTo?.graphId == "g-1")
    }

    @Test func graphCrumbsFallBackWithoutNames() {
        let canvas = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(
                section: .sources, sourceId: "src-1", graphId: "g-1",
                sourceSurface: .graph, ref: "SRC-AAAA", title: "1851 census"
            ),
            goTo: { _ in }
        )
        #expect(canvas.map(\.label) == [
            L10n.string(L10n.Workspace.sourcesTitle),
            "1851 census",
            L10n.string(L10n.Workspace.evidenceGraphTitle),
        ])

        let composer = WorkspaceToolbar.breadcrumbItems(
            for: WorkspaceLocation(
                section: .sources, sourceId: "src-1", graphId: "g-1", subjectId: "sub-1",
                sourceSurface: .citationComposer, title: "John Jones"
            ),
            goTo: { _ in }
        )
        #expect(composer.map(\.label) == [
            L10n.string(L10n.Workspace.sourcesTitle),
            L10n.string(L10n.Workspace.evidenceGraphTitle),
            L10n.CitationComposer.breadcrumbCitationFor(scope: "John Jones"),
        ])
    }

    @Test func pageSectionAddsACrumb() {
        var wentTo: WorkspaceLocation?
        let gallery = WorkspaceLocation.conclusionDetail(
            .person,
            entityId: "per-1", ref: "PER-1", title: "Jane Doe", pageSection: .gallery
        )
        let items = WorkspaceToolbar.breadcrumbItems(for: gallery, goTo: { wentTo = $0 })
        #expect(items.map(\.label) == [
            L10n.string(L10n.Workspace.personsTitle), "Jane Doe", L10n.string(L10n.Conclusions.pageSectionGallery),
        ])
        #expect(items[2].action == nil)
        items[1].action?()
        #expect(wentTo == .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe"))
        #expect(wentTo?.pageSection == nil)

        var vitalsWentTo: WorkspaceLocation?
        let vitals = WorkspaceToolbar.breadcrumbItems(
            for: .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe"),
            goTo: { vitalsWentTo = $0 }
        )
        #expect(vitals.map(\.label) == [
            L10n.string(L10n.Workspace.personsTitle), "Jane Doe", L10n.string(L10n.Conclusions.pageSectionVitals),
        ])
        #expect(vitals[1].action != nil)
        vitals[1].action?()
        #expect(vitalsWentTo == .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe"))
        #expect(vitalsWentTo?.pageSection == nil)
        #expect(vitals[2].action == nil)

        let event = WorkspaceToolbar.breadcrumbItems(
            for: .conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: "Birth"),
            goTo: { _ in }
        )
        #expect(event.count == 2)
    }

    @Test func locationLabelsNameTheSection() {
        let family = WorkspaceLocationLabels.labels(
            for: .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe", pageSection: .family)
        )
        #expect(family.leaf == "Jane Doe")
        #expect(family.section == L10n.string(L10n.Conclusions.pageSectionFamily))

        let vitals = WorkspaceLocationLabels.labels(
            for: .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe")
        )
        #expect(vitals.leaf == "Jane Doe")
        #expect(vitals.section == L10n.string(L10n.Conclusions.pageSectionVitals))

        let bare = WorkspaceLocationLabels.labels(
            for: .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: nil)
        )
        #expect(bare.leaf == "PER-1")

        let source = WorkspaceLocationLabels.labels(
            for: .sourcePage(sourceId: "src-1", ref: "SRC-AAAA", title: "Deed")
        )
        #expect(source.leaf == "Deed")
        #expect(source.section == nil)

        let root = WorkspaceLocationLabels.labels(for: .sectionRoot(.metadata))
        #expect(root.leaf == nil)
        #expect(root.section == nil)
    }

    private let graphNames = LocationNames(
        sourceTitle: { _ in "1881 Census" },
        graphName: { $0 == "G1" ? "Jones household" : nil }
    )

    @Test func locationLabelsNameTheGraph() {
        let canvas = WorkspaceLocationLabels.labels(
            for: .evidenceGraph(sourceId: "S1", graphId: "G1", ref: "SRC-1", sourceTitle: "1881 Census"),
            names: graphNames
        )
        #expect(canvas.leaf == "Jones household")
        #expect(canvas.section == nil)

        let page = WorkspaceLocationLabels.labels(for: .sourcePage(sourceId: "S1", title: "1881 Census"))
        #expect(page.leaf == "1881 Census")
        #expect(page.section == nil)
    }

    /// S20-21Q: two Sources whose graphs are both "Default" give Back menu rows that read apart,
    /// because a graph's row names its Source first, as the crumbs do.
    @Test func graphHistoryRowsNameTheirSource() {
        let defaults = LocationNames(
            sourceTitle: { ["S1": "1881 Census", "S2": "Parish register"][$0] },
            graphName: { _ in "Default" }
        )
        let canvas = { (sourceID: String) in
            WorkspaceLocationLabels.historyRowLabel(
                for: .evidenceGraph(sourceId: sourceID, graphId: "G-\(sourceID)"), names: defaults
            )
        }
        #expect(canvas("S1") == "1881 Census · Default")
        #expect(canvas("S2") == "Parish register · Default")

        let composer = WorkspaceLocationLabels.historyRowLabel(
            for: WorkspaceLocation.evidenceGraph(sourceId: "S1", graphId: "G1", ref: "CIT-K4M2P").showingComposer(citationID: nil, artifactID: nil),
            names: defaults
        )
        #expect(composer == "1881 Census · Default · Citation for CIT-K4M2P")

        let promote = WorkspaceLocationLabels.historyRowLabel(
            for: WorkspaceLocation(
                section: .sources, sourceId: "S2", graphId: "G2", sourceSurface: .promote, ref: "PER-7H2Q"
            ),
            names: defaults
        )
        #expect(promote == "Parish register · Default · \(L10n.Promote.breadcrumb(ref: "PER-7H2Q"))")

        // With no names, the row reads the title the location carries, as the crumb does.
        let carriedCanvas = WorkspaceLocationLabels.historyRowLabel(
            for: .evidenceGraph(sourceId: "S1", graphId: "G1", sourceTitle: "1881 Census")
        )
        #expect(carriedCanvas == "1881 Census · \(L10n.string(L10n.Workspace.evidenceGraphTitle))")
        let carriedPromote = WorkspaceLocationLabels.historyRowLabel(
            for: .promote(
                sourceId: "S1", graphId: "G1", subjectId: "sub-1", kind: .person,
                ref: "SUB-AAAAA", title: "James Robins", sourceTitle: "1881 Census"
            )
        )
        #expect(
            carriedPromote
                == "1881 Census · \(L10n.string(L10n.Workspace.evidenceGraphTitle)) · \(L10n.Promote.breadcrumb(ref: "SUB-AAAAA"))"
        )

        // A record page's row is unchanged.
        let person = WorkspaceLocationLabels.historyRowLabel(
            for: .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe", pageSection: .family)
        )
        #expect(person == "Jane Doe · \(L10n.string(L10n.Conclusions.pageSectionFamily))")
    }

    @Test func locationLabelsFallBackToEvidenceGraph() {
        let labels = WorkspaceLocationLabels.labels(
            for: .evidenceGraph(sourceId: "S1", graphId: "G1", ref: "SRC-1", sourceTitle: "1881 Census"),
            names: .none
        )
        #expect(labels.leaf == L10n.string(L10n.Workspace.evidenceGraphTitle))
    }

    @Test func composerAndPromoteLabelsCarryTheSurface() {
        let composer = WorkspaceLocationLabels.labels(
            for: WorkspaceLocation.evidenceGraph(sourceId: "S1", graphId: "G1", ref: "CIT-K4M2P").showingComposer(citationID: nil, artifactID: nil),
            names: graphNames
        )
        #expect(composer.leaf == "Jones household")
        #expect(composer.section == L10n.CitationComposer.breadcrumbCitationFor(scope: "CIT-K4M2P"))
        #expect(
            composer.leaf.flatMap { leaf in composer.section.map { L10n.Conclusions.pageSectionLeaf(leaf, $0) } }
                == "Jones household · Citation for CIT-K4M2P"
        )

        let promote = WorkspaceLocationLabels.labels(
            for: WorkspaceLocation(
                section: .sources, sourceId: "S1", graphId: "G1", sourceSurface: .promote, ref: "PER-7H2Q"
            ),
            names: graphNames
        )
        #expect(promote.section == L10n.Promote.breadcrumb(ref: "PER-7H2Q"))

        let all = WorkspaceLocationLabels.labels(
            for: WorkspaceLocation(
                section: .sources, sourceId: "S1", graphId: "G1", sourceSurface: .promote, promoteAll: true
            ),
            names: graphNames
        )
        #expect(all.section == L10n.string(L10n.EvidenceGraph.promoteAll))
    }
}
