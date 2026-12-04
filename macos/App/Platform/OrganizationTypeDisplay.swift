import Foundation

/// An Organization's type, as the text under its title and in its rows. Go returns the kept
/// `organization_type` term and its disagreement count; this words the rank-1 term and the
/// callers draw "no type" and mixed themselves. Not a view.
enum OrganizationTypeDisplay {
    /// The rank-1 term's name; "" when no type is recorded.
    static func line(_ summary: CatalogOrganizationSummary) -> String {
        guard let term = summary.type.term else { return "" }
        return PropertyTermDisplay.name(term, propertyKey: SeededPropertyKey.organizationType) ?? ""
    }
}
