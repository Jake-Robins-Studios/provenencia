import Foundation

/// The two steps of a card's open row: the property is picked, then its value is typed or picked.
enum EvidenceCardRowStep: Equatable, Sendable {
    case property
    case value

    /// What a Return or Escape in a step's control does to the row.
    ///
    /// - property: Escape closes the row (the kit's picker clears a typed query first and
    ///   reports Escape only when none is left); Return goes on to the value when a Property is
    ///   kept, else it does nothing.
    /// - value: Escape goes back to the property, or closes the row while it edits a saved row,
    ///   which has no property step; Return saves when there is a value, else it does nothing.
    func move(
        for command: GraphCanvasControlCommand, hasProperty: Bool, hasValue: Bool, isEditing: Bool = false
    ) -> EvidenceCardRowMove {
        switch (self, command) {
        case (.property, .cancel): .close
        case (.property, .submit): hasProperty ? .forward : .none
        case (.value, .cancel): isEditing ? .close : .back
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
    /// The chosen Property's label, the row's title in the value step. Empty before one is chosen.
    var propertyLabel: String
    /// The refusal or the failed save's message; nil shows none.
    var error: String?
    var isSaving: Bool
    /// Whether the value step shows the Negative checkbox. Whether it is checked is the draft's.
    var offersNegative: Bool = false
    /// The saved Observation the row edits, which the open row takes the place of; nil on a new row.
    var observationID: String? = nil
    /// Whether the value step's value is edited in the sheet over the graph, so the row has no
    /// control: it reads that the value is in the sheet.
    var inSheet = false
    /// An edit's value as it was saved, which the row reads while the sheet edits it; nil on a new row.
    var savedValue: SavedValue? = nil

    /// The row edits a saved picture: its image tile shows beside the title.
    var editsPicture: Bool {
        if case .likeness? = savedValue { true } else { false }
    }

    /// A saved value as the open row shows it in place of a control: its words
    /// (``ObservationValueDisplay``), or a picture's image, as the saved row chooses.
    enum SavedValue: Equatable {
        case text(String)
        case likeness(relPath: String)
    }
}

/// What the open row asks the graph to show in a sheet over it: a name, a date or a picture to edit, for the
/// row `target` on `propertyID`. It holds no value: the controller's draft is the one owner of what
/// the sheet edits.
struct EvidenceCardValueSheet: Equatable, Sendable {
    var target: EvidenceCardRowTarget
    var propertyID: String
    var kind: ObservationValueSheet
}

/// Which row of a card the open row is: a new one at the end of a Subject's rows, or the saved
/// Observation it edits, in its place.
enum EvidenceCardRowTarget: Equatable, Sendable {
    case add(subjectID: String)
    case edit(observationID: String, subjectID: String)

    /// The Subject whose card holds the row.
    var subjectID: String {
        switch self {
        case .add(let subjectID), .edit(_, let subjectID): subjectID
        }
    }
}

/// The open row's draft: which row it is and the values typed into it. A saved row is found by
/// its target, as a note edit is found by its id.
struct EvidenceCardRowDraft: Equatable {
    var target: EvidenceCardRowTarget
    var values: ObservationRowValues
}
