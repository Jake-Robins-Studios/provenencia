import Foundation
import Testing
@testable import Provenencia

@Suite
struct PlaceTitleDisplayTests {
    private func place(
        names: [String] = [],
        label: String = "",
        ref: String = "PLC-1",
        source: CatalogTitleSource
    ) -> CatalogPlaceSummary {
        CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "p", ref: ref, subjectTypeID: "t", label: label),
            names: names,
            titleSource: source
        )
    }

    @Test func firstNameWins() {
        let summary = place(names: [" Montréal ", "Montreal"], label: "Home", ref: "PLC-9", source: .name)
        #expect(PlaceTitleDisplay.titleSource(summary) == .name("Montréal"))
        #expect(summary.extraNameCount == 1)
    }

    @Test func aBlankFirstNameIsSkipped() {
        let summary = place(names: ["  ", "Leeds"], source: .name)
        #expect(PlaceTitleDisplay.titleSource(summary) == .name("Leeds"))
        #expect(summary.extraNameCount == 0)
    }

    @Test func labelWhenTheEngineSaysLabel() {
        let summary = place(label: "Home", ref: "PLC-9", source: .label)
        #expect(PlaceTitleDisplay.titleSource(summary) == .label("Home"))
        #expect(summary.extraNameCount == 0)
    }

    @Test func refWhenTheEngineSaysRef() {
        let summary = place(ref: "PLC-9", source: .ref)
        #expect(PlaceTitleDisplay.titleSource(summary) == .ref("PLC-9"))
        #expect(summary.extraNameCount == 0)
    }

    @Test func aChainedPlaceTitlesTheSameWay() {
        let entity = CatalogCanonicalEntity(id: "p", ref: "PLC-1", subjectTypeID: "t", label: "Home")
        #expect(PlaceTitleDisplay.titleSource(CatalogChainedPlace(entity: entity, names: ["Leeds"], titleSource: .name)) == .name("Leeds"))
        #expect(PlaceTitleDisplay.titleSource(CatalogChainedPlace(entity: entity, titleSource: .label)) == .label("Home"))
        #expect(PlaceTitleDisplay.titleSource(CatalogChainedPlace(entity: entity, titleSource: .ref)) == .ref("PLC-1"))
    }

    @Test func chainStaysEmpty() {
    }
}
