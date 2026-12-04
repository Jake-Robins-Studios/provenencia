import Foundation

/// A Place's title. Go returns the kept names and chooses which of the first name, the label and
/// the ref titles the Place; this draws the first name and `ConclusionSummaryDisplay` draws the
/// source. The chain line is formatted by PlaceChainDisplay.
enum PlaceTitleDisplay {
    static func title(_ summary: CatalogPlaceSummary) -> String {
        titleSource(summary).text
    }

    static func titleSource(_ summary: CatalogPlaceSummary) -> PVTitleSource {
        ConclusionSummaryDisplay.titleSource(summary.titleSource, entity: summary.entity, names: summary.names)
    }

    static func titleSource(_ place: CatalogChainedPlace) -> PVTitleSource {
        ConclusionSummaryDisplay.titleSource(place.titleSource, entity: place.entity, names: place.names)
    }
}

extension CatalogPlaceSummary {
    /// Kept names beyond the one shown, for a later +N.
    var extraNameCount: Int {
        KeptNames.extraCount(names)
    }
}
