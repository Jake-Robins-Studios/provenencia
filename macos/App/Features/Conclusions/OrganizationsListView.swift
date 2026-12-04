import SwiftUI

/// The Organizations list (S17-09, board S17-D5). The Organizations place, query key, and history
/// entry stay Organizations. The second line is the organization's type.
typealias OrganizationsListView = ConclusionListPage<OrganizationsList>

enum OrganizationsList: ConclusionListKind {
    static func key(project: ProjectKey) -> CatalogQueryKey { .organizationsList(project: project) }
    static var primaryKind: EvidencePrimaryKind { .organization }
    static var identifierRoot: String { "organizations" }
    static var emptyTitle: LocalizedStringResource { L10n.Workspace.organizationsEmptyTitle }
    static var emptyMessage: LocalizedStringResource { L10n.Workspace.organizationsEmptyMessage }
    static func countMeta(_ count: Int) -> String { L10n.Workspace.organizationCount(count) }

    static func ref(_ summary: CatalogOrganizationSummary) -> String { summary.entity.ref }
    static func updatedAt(_ summary: CatalogOrganizationSummary) -> String { summary.updated.at }
    /// An organization has no picture: the row shows the kind's mark.
    static func thumbnailRelPath(_: CatalogOrganizationSummary) -> String { "" }

    static func titleSource(_ summary: CatalogOrganizationSummary) -> PVTitleSource {
        ConclusionSummaryDisplay.titleSource(.organization(summary))
    }

    static func extraCount(_ summary: CatalogOrganizationSummary) -> Int { KeptNames.extraCount(summary.names) }

    static func accessibilityLabel(_ summary: CatalogOrganizationSummary) -> String {
        L10n.Workspace.organizationRowAccessibility(
            title: titleSource(summary).text,
            extra: extraCount(summary),
            type: OrganizationTypeDisplay.line(summary),
            ref: summary.entity.ref
        )
    }

    static func location(_ summary: CatalogOrganizationSummary) -> WorkspaceLocation {
        .organizationDetail(entityId: summary.entity.id, ref: summary.entity.ref, title: titleSource(summary).text)
    }

    @MainActor
    static func secondary(_ summary: CatalogOrganizationSummary) -> ConclusionListTextLine {
        ConclusionListTextLine(text: OrganizationTypeDisplay.line(summary), italic: false)
    }
}
