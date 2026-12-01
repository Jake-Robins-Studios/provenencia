import Testing

@testable import Provenencia

struct PVReorderStringsTests {
    @Test func movedAnnouncementNamesThePlace() {
        #expect(L10n.DesignSystem.reorderMoved(label: "Provider", position: 2, count: 3) == "Provider, 2 of 3")
        #expect(L10n.DesignSystem.reorderHandleNamed(label: "Provider") == "Reorder Provider")
    }
}
