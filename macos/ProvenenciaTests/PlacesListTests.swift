import Foundation
import Testing
@testable import Provenencia

struct PlacesListTests {

    private func summary(
        _ ref: String,
        names: [String] = [],
        label: String = "",
        parents: [String] = [],
        candidates: Bool = false
    ) -> CatalogPlaceSummary {
        CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "id-\(ref)", ref: ref, subjectTypeID: "t", label: label),
            names: names,
            parents: parents,
            parentsAreCandidates: candidates,
            titleSource: names.isEmpty ? (label.isEmpty ? .ref : .label) : .name
        )
    }

    @Test func headerMetaCountsAndShowsRefreshing() {
        let one = [summary("PLC-1", names: ["York"])]
        let two = one + [summary("PLC-2")]
        #expect(ConclusionListPresentation.rows(one, refreshing: false).meta(
            count: L10n.Workspace.placeCount, refreshing: PlacesList.refreshingMeta
        ) == "1 place · by name")
        #expect(ConclusionListPresentation.rows(two, refreshing: false).meta(
            count: L10n.Workspace.placeCount, refreshing: PlacesList.refreshingMeta
        ) == "2 places · by name")
        #expect(ConclusionListPresentation.rows(two, refreshing: true).meta(
            count: L10n.Workspace.placeCount, refreshing: PlacesList.refreshingMeta
        ) == "2 places · by name · refreshing")
        #expect(ConclusionListPresentation<[CatalogPlaceSummary]>.empty.meta(
            count: L10n.Workspace.placeCount, refreshing: PlacesList.refreshingMeta
        ) == nil)
    }

    @Test func rowAccessibilityNamesTheChain() {
        #expect(L10n.Workspace.placeRowAccessibility(
            title: "Montréal", chain: "", ref: "PLC-2MT40"
        ) == "Montréal, PLC-2MT40")
        #expect(L10n.Workspace.placeRowAccessibility(
            title: "Montréal", chain: "Québec, Canada", ref: "PLC-2MT40"
        ) == "Montréal, in Québec, Canada, PLC-2MT40")
        var summary = CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "pl1", ref: "PLC-2MT40", subjectTypeID: "t", label: ""),
            names: ["Montréal", "Montreal"]
        )
        summary.titleSource = .name
        summary.parents = ["Québec", "Canada"]
        #expect(PlacesList.accessibilityLabel(summary) == "Montréal, in Québec, Canada, PLC-2MT40")
    }

    @Test func chainLineJoinsParentsAndOmitsAnEmptyChain() {
        #expect(PlaceChainDisplay.line(parents: []) == "")
        #expect(PlaceChainDisplay.line(parents: [" ", ""]) == "")
        #expect(PlaceChainDisplay.line(parents: [" Ontario ", "Canada"]) == "Ontario, Canada")
    }

    @Test func chainLineTruncatesFromTheTopOfTheHierarchy() {
        let deep = ["Ward", "City", "County", "Province", "Country", "Continent"]
        #expect(PlaceChainDisplay.line(parents: deep) == "Ward, City, County, Province")
        #expect(PlaceChainDisplay.line(parents: deep, maxSegments: 2) == "Ward, City")
    }

    @Test func chainLineJoinsSimultaneousParentsWithOr() {
        #expect(PlaceChainDisplay.line(
            parents: ["Upper Canada", "Province of Canada"],
            candidates: true
        ) == "Upper Canada or Province of Canada")
        #expect(PlaceChainDisplay.line(parents: ["A", "B", "C"], candidates: true)
            == "A, B or C")
    }

    @Test func rowOpensThePlaceDetailPlace() {
        let place = summary("PLC-1", names: ["York"])
        let location = WorkspaceLocation.conclusionDetail(
            .place,
            entityId: place.entity.id,
            ref: place.entity.ref,
            title: PlaceTitleDisplay.titleSource(place).text
        )
        #expect(location.section == .places)
        #expect(location.entityId == "id-PLC-1")
        let resolved = PlaceRegistry.standard.resolve(location, project: ProjectKey(projectDir: "/tmp/p.provenencia"))
        #expect(resolved?.presentation == .conclusionDetail(.place))
        #expect(resolved?.queryKeys == [
            .conclusionDetail(project: ProjectKey(projectDir: "/tmp/p.provenencia"), entityId: "id-PLC-1"),
        ])
        #expect(PlaceChainDisplay.line(parents: place.parents) == "")
    }
}
