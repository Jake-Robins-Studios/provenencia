import Foundation
import SwiftUI

extension CatalogMetadataEntry {
    /// The kind of mark the row draws; nil for a row with a value or a field no format reads.
    var boardMarkKind: MetadataBoardMarkKind? {
        requirement?.markKind(hasValue: hasValue)
    }
}

extension MetadataBoardMarkKind {
    /// The dot a kind draws; the legend draws the same four.
    var dotStyle: PVStatusDot.Style {
        switch self {
        case .required: .solid(PVColor.danger)
        case .possiblyRequired: .ring(PVColor.warning)
        case .covered: .checked(PVColor.success)
        case .optional: .quiet
        }
    }
}

extension CatalogMetadataEntry {
    /// "Or fill in Author" for a possibly required field a chain option would also answer; nil otherwise.
    var boardChainHint: String? {
        guard boardMarkKind == .possiblyRequired, let requirement else { return nil }
        let names = L10n.CitationFormats.optionNames(requirement.alternatives)
        return names.isEmpty ? nil : L10n.Sources.metadataNeededAlternatives(names)
    }
}
