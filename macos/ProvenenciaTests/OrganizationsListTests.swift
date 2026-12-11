import Foundation
import Testing
@testable import Provenencia

struct OrganizationsListTests {
    private func summary(
        _ ref: String,
        names: [String] = [],
        label: String = "",
        type: String? = nil
    ) -> CatalogOrganizationSummary {
        CatalogOrganizationSummary(
            entity: CatalogCanonicalEntity(id: "id-\(ref)", ref: ref, subjectTypeID: "t", label: label),
            names: names,
            type: CatalogTermFacts(
                term: type.map { .term(id: "term-\($0)", key: $0, label: $0.capitalized, origin: "provenencia") },
                count: type == nil ? 0 : 1,
                propertyLabel: "Type"
            ),
            titleSource: names.isEmpty ? (label.isEmpty ? .ref : .label) : .name
        )
    }

    @Test func headerMetaCountsAndShowsRefreshing() {
        let one = [summary("ORG-1", names: ["Smith"])]
        let four = one + [summary("ORG-2"), summary("ORG-3"), summary("ORG-4")]
        #expect(ConclusionListPresentation.rows(one, refreshing: false).meta(
            count: OrganizationsList.countMeta, refreshing: OrganizationsList.refreshingMeta
        ) == "1 organization · by name")
        #expect(ConclusionListPresentation.rows(four, refreshing: false).meta(
            count: OrganizationsList.countMeta, refreshing: OrganizationsList.refreshingMeta
        ) == "4 organizations · by name")
        #expect(ConclusionListPresentation.rows(four, refreshing: true).meta(
            count: OrganizationsList.countMeta, refreshing: OrganizationsList.refreshingMeta
        ) == "4 organizations · by name · refreshing")
        #expect(ConclusionListPresentation<CatalogOrganizationSummary>.empty.meta(
            count: OrganizationsList.countMeta, refreshing: OrganizationsList.refreshingMeta
        ) == nil)
    }

    @Test func rowShowsTypeAndExtra() {
        let smith = summary("ORG-1", names: ["Smith", "Smith family"], type: "household")
        #expect(OrganizationsList.titleSource(smith) == .name("Smith"))
        #expect(OrganizationsList.extraCount(smith) == 1)
        #expect(OrganizationTypeDisplay.line(smith) == "Household")

        let brown = summary("ORG-2", label: "the Brown household", type: "household")
        #expect(OrganizationsList.titleSource(brown) == .label("the Brown household"))
        #expect(OrganizationsList.extraCount(brown) == 0)

        let bare = summary("ORG-7QW3E")
        #expect(OrganizationsList.titleSource(bare) == .ref("ORG-7QW3E"))
        #expect(OrganizationTypeDisplay.line(bare) == "")
        #expect(OrganizationsList.thumbnailRelPath(bare) == "")
        #expect(OrganizationsList.primaryKind == .organization)
    }

    @Test func rowAccessibilityNamesExtraAndType() {
        #expect(L10n.Workspace.organizationRowAccessibility(
            title: "Smith", extra: 1, type: "Household", ref: "ORG-1"
        ) == "Smith, and 1 other name, Household, ORG-1")
        #expect(L10n.Workspace.organizationRowAccessibility(
            title: "Smith", extra: 2, type: "", ref: "ORG-1"
        ) == "Smith, and 2 other names, ORG-1")
        #expect(L10n.Workspace.organizationRowAccessibility(
            title: "Smith", extra: 0, type: "Household", ref: "ORG-1"
        ) == "Smith, Household, ORG-1")
        #expect(L10n.Workspace.organizationRowAccessibility(
            title: "Smith", extra: 0, type: "", ref: "ORG-1"
        ) == "Smith, ORG-1")
        let smith = summary("ORG-1", names: ["Smith", "Smith family"], type: "household")
        #expect(OrganizationsList.accessibilityLabel(smith) == "Smith, and 1 other name, Household, ORG-1")
    }

    @Test func rowOpensTheOrganizationPage() {
        let smith = summary("ORG-1", names: ["Smith"], type: "household")
        let location = OrganizationsList.location(smith)
        #expect(location == .conclusionDetail(.organization, entityId: "id-ORG-1", ref: "ORG-1", title: "Smith"))
        let project = ProjectKey(projectDir: "/tmp/p.provenencia")
        let resolved = PlaceRegistry.standard.resolve(location, project: project)
        #expect(resolved?.presentation == .conclusionDetail(.organization))
        #expect(resolved?.queryKeys == [.conclusionDetail(project: project, entityId: "id-ORG-1")])
    }

    @Test func emptyListShowsTheEmptyState() {
        let empty: QueryRead<[CatalogOrganizationSummary]> = .loaded([])
        #expect(ConclusionListPresentation(empty, isFetching: false) == .empty)
        #expect(ConclusionListPresentation(empty, isFetching: true) == .empty)
        #expect(L10n.string(OrganizationsList.emptyTitle) == "No organizations yet")
    }
}
