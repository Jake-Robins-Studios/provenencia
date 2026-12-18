import Foundation

/// The term being added to a term-valued Property: the label typed, whether its save is
/// running, and its error. Every host (the Citation composer's dialog, the card's sheet) keeps
/// one in its own dialog state and writes it back around the save, because an enum case's
/// struct cannot publish from async code; the rules are here.
struct ObservationNewTermDraft: Equatable {
    var propertyID: String
    var label: String = ""
    var error: String?
    var isSaving = false

    /// A draft with typed text: the dialog asks before it drops one.
    var isDirty: Bool { !trimmedLabel.isEmpty }

    /// The label can be added: it has a character, and no save is running.
    var canConfirm: Bool { !trimmedLabel.isEmpty && !isSaving }

    private var trimmedLabel: String {
        label.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The researcher typed `text`: it is the label, and the error is cleared.
    mutating func type(_ text: String) {
        label = text
        error = nil
    }

    /// Starts the save: the trimmed label to add, with `isSaving` set and the error cleared;
    /// nil, changing nothing, when the label is blank or a save is already running.
    mutating func beginConfirm() -> String? {
        guard canConfirm else { return nil }
        isSaving = true
        error = nil
        return trimmedLabel
    }

    /// The save failed: shows `message`, keeps the label, and ends the save.
    mutating func fail(_ message: String) {
        error = message
        isSaving = false
    }
}
