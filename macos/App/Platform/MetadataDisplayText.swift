import Foundation

/// How a metadata value reads wherever it is shown: as the citation prints it. The engine prints
/// (`citationformat.Display`): a value marked unknown reads its field's unknown text ("n.p."), a
/// supplied one reads in square brackets ("[Topeka]"). Swift never builds either.
enum MetadataDisplayText {
    /// The text a value draws: the engine's printed form when it sent one; else "Unknown" for an
    /// unknown value with no text (its field prints none); else the value's own text.
    static func shown(displayText: String, valueText: String, mark: CatalogValueMark?) -> String {
        if !displayText.isEmpty { return displayText }
        if mark == .unknown, valueText.isEmpty { return L10n.string(L10n.Sources.metadataUnknownValue) }
        return valueText
    }

    /// What VoiceOver reads for a marked own value: its field and the printed form with the mark
    /// ("Place of publication, unknown: n.p."); nil for an unmarked one, which reads as it draws.
    static func spoken(field: String, entry: CatalogMetadataEntry) -> String? {
        guard let mark = entry.mark else { return nil }
        let value = shown(displayText: entry.displayText, valueText: entry.valueText, mark: mark)
        return L10n.Sources.metadataMarkedValueAccessibility(field: field, mark: mark, value: value)
    }
}
