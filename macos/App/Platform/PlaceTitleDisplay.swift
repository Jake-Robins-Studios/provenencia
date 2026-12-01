import Foundation

/// A Place's title. Go returns the kept names and chooses which of the first name, the label and
/// the ref titles the Place; this draws the first name and `ConclusionSummaryDisplay` draws the
/// source. The chain line is formatted by PlaceChainDisplay.
enum PlaceTitleDisplay {
    static func title(_ summary: CatalogPlaceSummary) -> String {
        titleSource(summary).text
    }

    static func titleSource(_ summary: CatalogPlaceSummary) -> PVTitleSource {
        ConclusionSummaryDisplay.titleSource(summary.titleSource, entity: summary.entity, name: firstName(summary.names))
    }

    static func titleSource(_ place: CatalogChainedPlace) -> PVTitleSource {
        ConclusionSummaryDisplay.titleSource(place.titleSource, entity: place.entity, name: firstName(place.names))
    }

    /// The first kept name with text.
    private static func firstName(_ names: [String]) -> PVTitleSource? {
        names.map(trimmed).first { !$0.isEmpty }.map { .name($0) }
    }

    fileprivate static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension CatalogPlaceSummary {
    /// Kept names beyond the one shown, for a later +N.
    var extraNameCount: Int {
        max(0, names.map(PlaceTitleDisplay.trimmed).filter { !$0.isEmpty }.count - 1)
    }
}
