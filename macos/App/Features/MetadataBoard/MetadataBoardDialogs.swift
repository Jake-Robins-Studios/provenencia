import Foundation
import Observation

/// Snapshot for the metadata board's confirm (`pvConfirm(item:)`): the removal it asks about and
/// the board it runs on.
struct MetadataBoardConfirmItem: Identifiable, Equatable {
    /// What the researcher is asked to confirm.
    enum Action: Equatable {
        /// Clearing a saved value (the trash).
        case clear
        /// Marking a value that has text unknown, which removes the text.
        case markUnknown

        /// The confirm's chrome: a clear is danger, marking a value unknown only removes its text.
        var tone: PVConfirmTone {
            switch self {
            case .clear: .danger
            case .markUnknown: .removesText
            }
        }

        /// The prefix of the confirm's accessibility identifiers.
        var accessibilityIdentifierPrefix: String {
            switch self {
            case .clear: "sources.page.metadata.delete"
            case .markUnknown: "sources.page.metadata.markUnknown"
            }
        }
    }

    var id: String { fieldID }
    var action: Action
    var fieldID: String
    var label: String
    /// The saved text a mark-unknown removes, for the confirm's message.
    var valueText: String
    let board: MetadataBoardModel

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.action == rhs.action && lhs.fieldID == rhs.fieldID && lhs.label == rhs.label
            && lhs.valueText == rhs.valueText && ObjectIdentifier(lhs.board) == ObjectIdentifier(rhs.board)
    }
}

/// A page's one metadata confirm, for clearing a value and for marking one unknown. It targets the
/// board that asked. Adding a field is the board's own inline row (`MetadataBoardView`), not a dialog.
@MainActor
@Observable
final class MetadataBoardDialogs {
    /// Confirm target for the removal a board asked about.
    var pending: MetadataBoardConfirmItem?
    private(set) var isRunning = false

    /// Opens the confirm for `action` on `board`'s saved value of `fieldID`; nothing when it has none.
    func ask(_ action: MetadataBoardConfirmItem.Action, on board: MetadataBoardModel, fieldID: String) {
        guard let entry = board.savedEntry(fieldID: fieldID) else { return }
        pending = MetadataBoardConfirmItem(
            action: action, fieldID: fieldID, label: entry.field.label, valueText: entry.valueText, board: board
        )
    }

    func confirm() async {
        guard let item = pending, !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        let done = switch item.action {
        case .clear: await item.board.clear(fieldID: item.fieldID)
        case .markUnknown: await item.board.markUnknown(fieldID: item.fieldID)
        }
        if done { pending = nil }
    }
}
