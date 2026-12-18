import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct PVSidebarNavTests {
    private func counts() -> CatalogCounts {
        CatalogCounts(projectDir: "/tmp/sidebar-nav.provenencia", store: FakeStore(), toasts: PVToastList())
    }

    private func item(_ id: String, children: [PVSidebarNavItem] = []) -> PVSidebarNavItem {
        PVSidebarNavItem(
            id: id, label: L10n.Workspace.sourcesTitle, glyph: .symbol(.library),
            accessibilityIdentifier: id, children: children
        )
    }

    @Test func rowIDsFollowTheDrawnOrder() {
        let sections = WorkspaceSidebarSections.make(counts: counts())
        #expect(PVSidebarNav.rowIDs(sections.map(\.items)) == [
            "sources", "persons", "events", "places", "organizations", "source-types", "metadata", "properties",
        ])
        let parent = item("parent", children: [item("child-1"), item("child-2")])
        #expect(PVSidebarNav.rowIDs([[parent], [item("next")]]) == ["parent", "child-1", "child-2", "next"])
    }

    @Test func entryRowIsTheSelection() {
        let ids = ["sources", "persons", "events"]
        #expect(PVSidebarNav.entryRow(rowIDs: ids, selection: "events") == "events")
        #expect(PVSidebarNav.entryRow(rowIDs: ids, selection: "nowhere") == "sources")
        #expect(PVSidebarNav.entryRow(rowIDs: [], selection: "events") == nil)
    }
}
