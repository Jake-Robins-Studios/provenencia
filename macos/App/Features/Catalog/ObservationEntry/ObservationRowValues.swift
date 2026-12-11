import Foundation

/// What one Observation row holds before it is saved: the Subject, the Property,
/// the polarity and the value fields. The rules for offering, completing, saving
/// and updating a row live here; each host keeps its own draft around them.
struct ObservationRowValues: Equatable {
    var subjectID: String = ""
    var propertyID: String = ""
    var polarity: String = ObservationPolarity.positive.rawValue
    var valueFields = ObservationValueInput.Fields()

    /// Whether the row is typed as a negative Observation.
    var isNegative: Bool {
        get { polarity == ObservationPolarity.negative.rawValue }
        set { polarity = (newValue ? ObservationPolarity.negative : ObservationPolarity.positive).rawValue }
    }

    /// Resets every value field; subject, property, and polarity stay.
    mutating func clearValue() {
        valueFields = .init()
    }

    /// Choosing the Property already held keeps its value; another one clears it.
    mutating func setProperty(_ propertyID: String) {
        guard propertyID != self.propertyID else { return }
        self.propertyID = propertyID
        clearValue()
    }

    /// A Property the new Subject also offers keeps its value, so a run of
    /// likenesses keeps Likeness while the person changes.
    mutating func setSubject(
        _ subjectID: String,
        vocabulary: ObservationVocabulary,
        capabilities: ArtifactLocatorCapabilities
    ) {
        self.subjectID = subjectID
        guard !propertyID.isEmpty else { return }
        let offered = vocabulary.propertyOptions(forSubjectID: subjectID, capabilities: capabilities)
        if !offered.contains(where: { $0.id == propertyID }) {
            propertyID = ""
            clearValue()
        }
    }

    /// Whether the row can be saved: a Subject, a known Property and a complete value.
    func isComplete(vocabulary: ObservationVocabulary) -> Bool {
        guard !subjectID.isEmpty, !propertyID.isEmpty else { return false }
        guard let property = vocabulary.property(id: propertyID) else { return false }
        return ObservationValueInput.isComplete(valueType: property.valueType, fields: valueFields)
    }

    /// The value as a save writes it: the text and whole-number text trimmed of outer whitespace.
    /// The composer saves what it holds untrimmed; a card's row writes this.
    func trimmedValue() -> ObservationRowValues {
        var trimmed = self
        trimmed.valueFields.valueText = valueFields.valueText.trimmingCharacters(in: .whitespacesAndNewlines)
        trimmed.valueFields.valueIntegerText = valueFields.valueIntegerText
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed
    }

    /// Whether the typed value differs from `saved`'s, as a Save treats it: text and whole-number
    /// text trimmed, a term id, and whether a yes or no is picked. The Property is not compared:
    /// a Property alone, or an unpicked query, is not typed work.
    func valueDiffers(from saved: ObservationRowValues) -> Bool {
        let a = trimmedValue().valueFields, b = saved.trimmedValue().valueFields
        return a.valueText != b.valueText
            || a.valueIntegerText != b.valueIntegerText
            || a.valueTermID != b.valueTermID
            || (a.valueBoolean != nil) != (b.valueBoolean != nil)
    }

    /// Whether an edit differs from the `saved` row it started from, as a save writes it: the
    /// whole value compared after trimming, so a polarity, a yes to no, and later a date, a name or
    /// a picture count. An add compares with ``valueDiffers(from:)``.
    func differsAsEdit(from saved: ObservationRowValues) -> Bool {
        trimmedValue() != saved.trimmedValue()
    }

    /// The row's Property from the vocabulary, then `observation(property:vocabulary:)`.
    func observation(
        vocabulary: ObservationVocabulary
    ) -> Result<CatalogObservationDraft, ObservationEntryRefusal> {
        guard let property = vocabulary.property(id: propertyID) else {
            return .failure(.missingProperty)
        }
        return observation(property: property, vocabulary: vocabulary)
    }

    /// The draft to add to a Citation. A negative is saved only for a Property that offers one.
    func observation(
        property: CatalogProperty,
        vocabulary: ObservationVocabulary
    ) -> Result<CatalogObservationDraft, ObservationEntryRefusal> {
        if subjectID.isEmpty {
            return .failure(.subjectRequired)
        }
        var draft = CatalogObservationDraft(
            subjectID: subjectID,
            propertyID: property.id,
            polarity: polarity == ObservationPolarity.negative.rawValue
                && vocabulary.offersNegative(propertyID: property.id)
                ? ObservationPolarity.negative.rawValue
                : ObservationPolarity.positive.rawValue
        )
        if let failure = ObservationValueInput.apply(
            valueType: property.valueType,
            fields: valueFields,
            to: &draft
        ) {
            return .failure(.value(failure))
        }
        return .success(draft)
    }

    /// The saved Observation `id`, on Citation `citationID`, with these values: the row's Property from
    /// the vocabulary, then `updated(id:ref:property:vocabulary:)`.
    func updated(
        id: String,
        ref: String,
        citationID: String,
        vocabulary: ObservationVocabulary
    ) -> Result<CatalogObservation, ObservationEntryRefusal> {
        guard let property = vocabulary.property(id: propertyID) else {
            return .failure(.missingProperty)
        }
        return updated(id: id, ref: ref, property: property, vocabulary: vocabulary).map {
            var written = $0
            written.citationID = citationID
            return written
        }
    }

    /// The saved Observation `id` with these values. The Citation id is left empty for the write's caller.
    func updated(
        id: String,
        ref: String,
        property: CatalogProperty,
        vocabulary: ObservationVocabulary
    ) -> Result<CatalogObservation, ObservationEntryRefusal> {
        switch observation(property: property, vocabulary: vocabulary) {
        case .failure(let refusal):
            return .failure(refusal)
        case .success(let draft):
            return .success(
                CatalogObservation(
                    id: id,
                    ref: ref,
                    citationID: "",
                    subjectID: draft.subjectID,
                    propertyID: draft.propertyID,
                    polarity: draft.polarity,
                    valueText: draft.valueText,
                    valueInteger: draft.valueInteger,
                    valueBoolean: draft.valueBoolean,
                    valueDateID: draft.valueDateID,
                    date: draft.date,
                    valueNameID: draft.valueNameID,
                    nameForm: draft.nameForm,
                    nameParts: draft.nameParts,
                    valueSubjectID: draft.valueSubjectID,
                    valueTermID: draft.valueTermID,
                    propertyKey: property.key,
                    propertyLabel: property.label,
                    propertyValueType: property.valueType,
                    valueDepictionID: valueFields.depictionDraft.valueDepictionID
                )
            )
        }
    }
}

extension ObservationRowValues {
    /// The values of a saved Observation, as an edit of it starts from them.
    init(saved observation: CatalogObservation) {
        var fields = ObservationValueInput.Fields(
            valueText: observation.valueText,
            valueIntegerText: observation.valueInteger.map(String.init) ?? "",
            valueBoolean: observation.valueBoolean,
            valueTermID: observation.valueTermID,
            valueSubjectID: observation.valueSubjectID,
            dateDraft: observation.date.map(DateValueDraft.init(from:)) ?? .empty(),
            nameDraft: NameValueDraft(from: observation),
            depictionDraft: DepictionValueDraft(from: observation)
        )
        if fields.valueText.isEmpty, !observation.nameForm.isEmpty {
            fields.valueText = observation.nameForm
        }
        self.init(
            subjectID: observation.subjectID,
            propertyID: observation.propertyID,
            polarity: observation.polarity.isEmpty
                ? ObservationPolarity.positive.rawValue
                : observation.polarity,
            valueFields: fields
        )
    }
}
