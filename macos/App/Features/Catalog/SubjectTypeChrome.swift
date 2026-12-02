import SwiftUI

/// Strip / chip chrome for Subject types — TYPES + VT_COLOR tables shared by
/// Properties, Evidence graph, and the composer.
enum PropertiesTypeChrome {
    /// Micro-label “BRIDGE” on Relationship / Participation / Location strip cards.
    /// Source is a reification, not a bridge — do not label it as one.
    static func showsBridgeLabel(presentation: CatalogSubjectTypePresentation?) -> Bool {
        presentation?.role == "bridge"
    }

    static func ink(typeKey: String, presentation: CatalogSubjectTypePresentation?) -> Color {
        // Bridges stay muted; every other type draws its kind's ink, neutral for a key with no set.
        if showsBridgeLabel(presentation: presentation) { return PVColor.textMuted }
        return PVKindColors(typeKey: typeKey).ink
    }

    /// Board VT_COLOR — mono pill foreground.
    static func valueTypeForeground(_ valueType: String) -> Color {
        guard let type = PropertyValueType(rawValue: valueType) else { return PVColor.textSecondary }
        switch type {
        case .text: return PVColor.valueTypeTextInk
        case .integer: return PVColor.valueTypeIntegerInk
        case .date: return PVColor.valueTypeDateInk
        case .name: return PVColor.valueTypeNameInk
        case .subject: return PVColor.valueTypeSubjectInk
        case .term: return PVColor.valueTypeTermInk
        case .boolean: return PVColor.valueTypeBooleanInk
        case .depiction: return PVColor.valueTypeDepictionInk
        }
    }
}
