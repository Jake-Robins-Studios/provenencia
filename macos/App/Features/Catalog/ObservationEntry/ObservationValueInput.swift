import Foundation

/// Validation and save-draft fill for one Observation value.
enum ObservationValueInput {
    struct Fields: Equatable {
        var valueText: String = ""
        var valueIntegerText: String = ""
        /// nil is "not chosen"; a yes/no is saved only once one is picked.
        var valueBoolean: Bool?
        var valueTermID: String = ""
        var valueSubjectID: String = ""
        var dateDraft: DateValueDraft = .empty()
        var nameDraft: NameValueDraft = .empty()
        var depictionDraft: DepictionValueDraft = .empty()

        /// What a save writes of the value: trimmed text and whole-number text, the term id, the
        /// yes or no, the date, the name's form and parts and the picture's region as the drafts write them. Equal when a
        /// save would write the same. The one list of what counts as a value change; a drafts' own
        /// ids and display flags (`showAdvanced`) are not in it.
        var written: Written {
            let name = nameDraft.toInput()
            let trimmed = trimmed()
            return Written(
                valueText: trimmed.valueText,
                valueIntegerText: trimmed.valueIntegerText,
                valueTermID: valueTermID,
                valueBoolean: valueBoolean,
                date: dateDraft.toInput(),
                nameForm: name.form,
                nameParts: name.parts,
                depictionLocator: depictionDraft.locator
            )
        }

        /// The text and whole-number text trimmed of outer whitespace: the one trim a save writes.
        func trimmed() -> Fields {
            var fields = self
            fields.valueText = valueText.trimmingCharacters(in: .whitespacesAndNewlines)
            fields.valueIntegerText = valueIntegerText.trimmingCharacters(in: .whitespacesAndNewlines)
            return fields
        }
    }

    /// The value as a save writes it: see ``Fields/written``.
    struct Written: Equatable {
        var valueText: String
        var valueIntegerText: String
        var valueTermID: String
        var valueBoolean: Bool?
        var date: CatalogDateValueInput
        var nameForm: String
        var nameParts: [CatalogNameValuePart]
        var depictionLocator: CitationLocatorDraft
    }

    enum Failure: Equatable {
        case invalidInteger
        case invalidDate
        case unsupported
    }

    /// Whether the value can be saved. Subject values are saved from loaded rows, not picked in the dialog.
    static func isComplete(valueType: String, fields: Fields) -> Bool {
        switch PropertyValueType(rawValue: valueType) {
        case .text:
            return !fields.trimmed().valueText.isEmpty
        case .integer:
            return Int64(fields.trimmed().valueIntegerText) != nil
        case .boolean:
            return fields.valueBoolean != nil
        case .term:
            return !fields.valueTermID.isEmpty
        case .date:
            return fields.dateDraft.isValid
        case .name:
            return fields.nameDraft.isValid
        case .depiction:
            return fields.depictionDraft.hasRegion
        case .subject, nil:
            return false
        }
    }

    /// Writes the value onto `draft`. Returns a failure when the value cannot be saved.
    static func apply(
        valueType: String,
        fields: Fields,
        to draft: inout CatalogObservationDraft
    ) -> Failure? {
        switch PropertyValueType(rawValue: valueType) {
        case .text:
            draft.valueText = fields.valueText
        case .integer:
            guard let value = Int64(fields.valueIntegerText) else { return .invalidInteger }
            draft.valueInteger = value
        case .boolean:
            guard let value = fields.valueBoolean else { return .unsupported }
            draft.valueBoolean = value
        case .term:
            draft.valueTermID = fields.valueTermID
        case .date:
            guard fields.dateDraft.isValid else { return .invalidDate }
            draft.date = fields.dateDraft.toInput()
        case .name:
            guard fields.nameDraft.isValid else { return .unsupported }
            let input = fields.nameDraft.toInput()
            draft.nameForm = input.form
            draft.nameParts = input.parts
        case .subject:
            guard !fields.valueSubjectID.isEmpty else { return .unsupported }
            draft.valueSubjectID = fields.valueSubjectID
        case .depiction:
            // The model attaches the rendered image after this (it cannot render here).
            guard fields.depictionDraft.hasRegion else { return .unsupported }
        case nil:
            return .unsupported
        }
        return nil
    }

    static func message(for failure: Failure) -> String {
        switch failure {
        case .invalidInteger:
            return L10n.string(L10n.CitationComposer.invalidIntegerError)
        case .invalidDate:
            return L10n.string(L10n.CitationComposer.invalidDateError)
        case .unsupported:
            return L10n.string(L10n.CitationComposer.unsupportedValueTypeError)
        }
    }
}
