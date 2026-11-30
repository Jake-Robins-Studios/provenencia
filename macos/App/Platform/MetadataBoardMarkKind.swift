import Foundation

/// What a status mark says about an empty field the citation reads, in the words the boards' legend
/// under "Suggested by this type" uses. Display only: the engine decided the requirement; this reads it
/// (`CatalogCitationRequirement.markKind(hasValue:)`).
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

extension CatalogCitationRequirement {
    /// The kind of mark a field with this requirement draws; nil for a field with a value (`mark(hasValue:)`
    /// is nil). The one kind rule every board and header calls.
    func markKind(hasValue: Bool) -> MetadataBoardMarkKind? {
        guard let mark = mark(hasValue: hasValue) else { return nil }
        switch mark {
        case .needed:
            return alternatives.isEmpty ? .required : .possiblyRequired
        case .used:
            return need == .needed ? .covered : .optional
        }
    }
}
