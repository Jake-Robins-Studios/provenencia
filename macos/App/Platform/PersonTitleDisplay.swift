import Foundation

/// Text for a Person summary (S9-07). Go returns structures and chooses which of the name, the
/// label and the ref titles the handle; this draws the name (the one place a Person's name is
/// formatted for a title) and `ConclusionSummaryDisplay` draws the source, so a row can style each
/// case (S9-D2: name plain, label italic, ref mono).
enum PersonTitleDisplay {
    static func titleSource(
        _ summary: CatalogPersonSummary,
        style: NameDisplayStyle = .natural,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> PVTitleSource {
        ConclusionSummaryDisplay.titleSource(
            summary.titleSource,
            entity: summary.entity,
            name: summary.name.map { name in
                let d = NameValueDisplay.display(for: name, style: style, orders: orders)
                return .name(d.text, styled: d.styled, spoken: d.spoken)
            }
        )
    }

    static func title(
        _ summary: CatalogPersonSummary,
        style: NameDisplayStyle = .natural,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> String {
        titleSource(summary, style: style, orders: orders).text
    }
}
