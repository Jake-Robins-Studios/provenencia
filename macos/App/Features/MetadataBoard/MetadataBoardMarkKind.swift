import Foundation
import SwiftUI

/// What a board's status mark says about an empty suggested field, in the words the legend
/// under "Suggested by this type" uses. Display only: the engine decided the requirement; this
/// reads it (`CatalogMetadataEntry.citationMark`).
enum MetadataBoardMarkKind: Sendable, Equatable, CaseIterable {
    /// Needed for the citation, and no other field would answer it.
    case required
    /// Needed for the citation, and another field of its chain would also answer it.
    case possiblyRequired
    /// Needed for the citation, and another field or an inherited value already answers it.
    case covered
    /// Used in the citation if filled.
    case optional
}

extension CatalogMetadataEntry {
    /// The kind of mark the row draws; nil for a row with a value or a field no format reads.
    var boardMarkKind: MetadataBoardMarkKind? {
        guard let mark = citationMark, let requirement else { return nil }
        switch mark {
        case .needed:
            return requirement.alternatives.isEmpty ? .required : .possiblyRequired
        case .used:
            return requirement.need == .needed ? .covered : .optional
        }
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
