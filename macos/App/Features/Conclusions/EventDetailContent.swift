import Foundation

/// The Event page, worded from one `CatalogConclusionDetail` and the Event
/// summary it carries (S9-24, board S9-D6). The summary supplies the title, the
/// kept date or span (the band) and the places. The date's records open in
/// the provenance sheet from this page's date row.
struct EventDetailContent: ConclusionDetailBody {
    var title: PVTitleSource
    var ref: String
    var members: String
    /// Compact date under the title, from the summary's kept date or span. Nil when it has none.
    var secondaryDate: String?
    /// First place name under the title, from the summary's places. Nil when it has none.
    var secondaryPlace: String?
    var rows: [ReconciledValueRowModel]
    /// The pictures recorded for the Event, earliest first.
    var gallery: ConclusionDetailGallery
    /// Leads with the gallery's lead picture.
    var thumbnail: ConclusionDetailThumbnail

    init(
        detail: CatalogConclusionDetail,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) {
        let summary = detail.summary?.event
        title = summary.map { EventTitleDisplay.titleSource($0, locale: locale, orders: orders) }
            ?? ConclusionSummaryDisplay.unsummarized(detail.entity)
        ref = detail.entity.ref
        members = L10n.Conclusions.memberCount(detail.memberCount)
        let line = summary.map { EventSecondaryDisplay.content($0, locale: locale) }
        secondaryDate = line.flatMap { $0.date.isEmpty ? nil : $0.date }
        secondaryPlace = line.flatMap { $0.place.isEmpty ? nil : $0.place }
        rows = [Self.dateRow(detail.fields, summary: summary, locale: locale), Self.placeRow(summary)]
        gallery = .pictures(from: detail, fallbackMark: .subjectEvent, choose: .eventThumbnail)
        thumbnail = .leading(
            gallery: gallery,
            noImage: L10n.Conclusions.eventNoImage,
            withImage: L10n.Conclusions.eventPictureThumb,
            leadLabel: L10n.Conclusions.pictureFrom
        )
    }

    /// The Date row: `ReconciledValueRowModel.dating` over the Event's dating and the Properties behind
    /// it. Stated empty when nothing is recorded.
    static func dateRow(
        _ fields: [CatalogConclusionField],
        summary: CatalogEventSummary?,
        locale: Locale
    ) -> ReconciledValueRowModel {
        .dating(
            id: "date",
            label: L10n.string(L10n.Conclusions.eventDate),
            emptyText: L10n.string(L10n.Conclusions.emptyEventDate),
            dating: summary?.dating,
            properties: summary?.datingProperties ?? [],
            fields: fields,
            locale: locale
        )
    }

    /// The Place row. The first kept name, mixed when more survived. No
    /// provenance control: its records stay on the Place, which the row opens.
    static func placeRow(_ summary: CatalogEventSummary?) -> ReconciledValueRowModel {
        let label = L10n.string(L10n.Conclusions.eventPlace)
        let empty = L10n.string(L10n.Conclusions.emptyEventPlace)
        let places = summary?.places ?? []
        return .derived(
            id: "place", label: label, face: .place, lead: DerivedPlace.name(places),
            emptyText: empty, mixed: DerivedPlace.extra(places) > 0,
            opens: places.first.map(ReconciledValueRowModel.Opens.place)
        )
    }
}
