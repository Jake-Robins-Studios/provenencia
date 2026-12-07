import Testing
@testable import Provenencia

@Suite
struct EvidenceGraphToolTests {
    @Test func togglingArmsSwitchesAndDisarms() {
        #expect(EvidenceGraphTool.toggling(nil, to: .place(.person)) == .place(.person))
        #expect(EvidenceGraphTool.toggling(.place(.person), to: .place(.person)) == nil)
        #expect(EvidenceGraphTool.toggling(.place(.person), to: .place(.event)) == .place(.event))
        #expect(EvidenceGraphTool.toggling(.connect(origin: "p1"), to: .connect(origin: nil)) == nil)
        #expect(EvidenceGraphTool.toggling(.select, to: .place(.place)) == .place(.place))
        #expect(EvidenceGraphTool.toggling(.select, to: .select) == nil)

        #expect(EvidenceGraphTool.place(.person).isCiteTool)
        #expect(EvidenceGraphTool.connect(origin: nil).isCiteTool)
        #expect(!EvidenceGraphTool.select.isCiteTool)
        #expect(EvidenceGraphTool.place(.event).placingKind == .event)
        #expect(EvidenceGraphTool.connect(origin: "p1").connectOrigin == "p1")
    }
}
