import Foundation

/// The Organization page, worded from one `CatalogConclusionDetail` (S17-08, board S17-D4).
/// Pure: views only lay it out.
struct OrganizationDetailContent: ConclusionDetailBody {
    var title: PVTitleSource
    var ref: String
    var members: String
    /// The type's name, or the sentence that none is recorded.
    var type: String
    var typeIsRecorded: Bool
    var rows: [ReconciledValueRowModel]
    /// An Organization has no pictures: no tiles and no lead to choose.
    var gallery: ConclusionDetailGallery
    var thumbnail: ConclusionDetailThumbnail

    init(detail: CatalogConclusionDetail, locale: Locale = .autoupdatingCurrent) {
        let summary = detail.summary?.organization
        title = summary.map { ConclusionSummaryDisplay.titleSource(.organization($0)) }
            ?? ConclusionSummaryDisplay.unsummarized(detail.entity)
        ref = detail.entity.ref
        members = L10n.Conclusions.memberCount(detail.memberCount)
        let line = summary.map(OrganizationTypeDisplay.line) ?? ""
        typeIsRecorded = !line.isEmpty
        type = typeIsRecorded ? line : L10n.string(L10n.Conclusions.organizationNoType)
        rows = [
            Self.namesRow(detail.fields.first { $0.propertyKey == SeededPropertyKey.organizationName }, locale: locale),
            Self.typeRow(detail.fields.first { $0.propertyKey == SeededPropertyKey.organizationType }, locale: locale),
        ]
        gallery = .none(fallbackMark: .subjectOrganization)
        thumbnail = ConclusionDetailThumbnail(
            mark: .subjectOrganization,
            label: L10n.Conclusions.organizationNoImage
        )
    }

    /// The Names row is the `organization_name` field, relabeled. Several kept names are all
    /// listed. An Organization with no name states that none is recorded.
    static func namesRow(_ field: CatalogConclusionField?, locale: Locale) -> ReconciledValueRowModel {
        .recorded(
            field,
            id: "names",
            label: L10n.string(L10n.Conclusions.organizationNames),
            emptyText: L10n.string(L10n.Conclusions.emptyOrganizationNames),
            locale: locale
        )
    }

    /// The Type row is the `organization_type` field, relabeled. Two kept types read mixed.
    static func typeRow(_ field: CatalogConclusionField?, locale: Locale) -> ReconciledValueRowModel {
        .recorded(
            field,
            id: "type",
            label: L10n.string(L10n.Conclusions.organizationType),
            emptyText: L10n.string(L10n.Conclusions.organizationNoType),
            locale: locale
        )
    }
}
