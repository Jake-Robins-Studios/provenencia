import SwiftUI

/// The mark choice on a value: Unknown (the record does not give it) and Supplied (taken from
/// elsewhere), and Remove mark when a mark is shown. A recipe, not a view: it builds the
/// `PVActionMenuItem`s for a `PVMenuButton` (or `.pvActionMenu`) to list, so a host can add its own
/// row actions after them. The item for the shown mark is disabled.
enum PVValueMarkMenu {
    /// `shown` is the mark the value shows now (nil for none); `onChoose` takes the chosen mark, or
    /// nil for Remove mark. Item identifiers are `<identifierPrefix>.valueMark.unknown`, `.supplied`
    /// and `.remove`.
    static func items(
        shown: CatalogValueMark?,
        identifierPrefix: String,
        onChoose: @escaping (CatalogValueMark?) -> Void
    ) -> [PVActionMenuItem] {
        var items = [
            PVActionMenuItem(
                title: L10n.ValueMark.unknown, isEnabled: shown != .unknown,
                accessibilityIdentifier: "\(identifierPrefix).valueMark.unknown"
            ) { onChoose(.unknown) },
            PVActionMenuItem(
                title: L10n.ValueMark.supplied, isEnabled: shown != .supplied,
                accessibilityIdentifier: "\(identifierPrefix).valueMark.supplied"
            ) { onChoose(.supplied) },
        ]
        if shown != nil {
            items.append(PVActionMenuItem(
                title: L10n.ValueMark.remove, accessibilityIdentifier: "\(identifierPrefix).valueMark.remove"
            ) { onChoose(nil) })
        }
        return items
    }
}
