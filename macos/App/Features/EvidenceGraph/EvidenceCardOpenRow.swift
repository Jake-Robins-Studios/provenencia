import Foundation

/// The two steps of a card's open row: the property is picked, then its value is typed or picked.
enum EvidenceCardRowStep: Equatable, Sendable {
    case property
    case value

    /// What a Return or Escape in a step's control does to the row.
    ///
    /// A Return in the value step saves from any of its stops (the property field, the value, Negative);
/// Tab and Shift-Tab only move between them (the live row's key view loop), never save.
///
/// - property: Escape closes the row (the kit's picker clears a typed query first and
    ///   reports Escape only when none is left); Return goes on to the value when a Property is
    ///   kept, else it does nothing.
    /// - value: Escape goes back to the property; Return saves when there is a value, else it
    ///   does nothing.
    func move(for command: GraphCanvasControlCommand, hasProperty: Bool, hasValue: Bool) -> EvidenceCardRowMove {
        switch (self, command) {
        case (.property, .cancel): .close
        case (.property, .submit): hasProperty ? .forward : .none
        case (.value, .cancel): .back
        case (.value, .submit): hasValue ? .save : .none
        }
    }
}

/// Where a key takes a card's open row.
enum EvidenceCardRowMove: Equatable, Sendable {
    case close
    case back
    case forward
    case save
    case none
}

/// What a card draws for its open row, as a value: the step, the Property chosen, the error under
/// it and whether its save is running. The row is the same height in every step.
struct EvidenceCardOpenRow: Equatable {
    var step: EvidenceCardRowStep
    /// The chosen Property's label, which the value step's live property field shows. Empty before one is chosen.
    var propertyLabel: String
    /// The refusal or the failed save's message; nil shows none.
    var error: String?
    var isSaving: Bool
    /// Whether the value step shows the Negative checkbox. Whether it is checked is the draft's.
    var offersNegative: Bool = false
}
