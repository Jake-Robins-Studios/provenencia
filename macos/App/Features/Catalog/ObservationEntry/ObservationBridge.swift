import Foundation

/// Why two Subjects cannot be connected, as facts: each host words it.
enum ObservationBridgeRefusal: Equatable {
    case sameSubject
    case typePair(from: ObservationVocabulary.Subject, to: ObservationVocabulary.Subject)
}

/// What the connect rules say about two ends, with no words in it.
enum ObservationBridgePair: Equatable {
    /// An end is empty or is not on the graph, or the rule's term Property is not loaded: no
    /// connection saves without its term.
    case incomplete
    case refused(ObservationBridgeRefusal)
    /// The rule that connects them and the term Property it asks for, if any.
    case ready(rule: CatalogConnectRule, termProperty: CatalogProperty?)

    static func resolve(
        endA: String,
        endB: String,
        vocabulary: ObservationVocabulary
    ) -> ObservationBridgePair {
        if endA.isEmpty || endB.isEmpty { return .incomplete }
        if endA == endB { return .refused(.sameSubject) }
        guard let subjectA = vocabulary.subjectsByID[endA],
              let subjectB = vocabulary.subjectsByID[endB]
        else { return .incomplete }
        let rule = CatalogConnectRule.match(
            from: subjectA.typeKey, to: subjectB.typeKey, in: vocabulary.connectRules
        )
        if rule.refuse { return .refused(.typePair(from: subjectA, to: subjectB)) }
        guard let termKey = rule.termPropertyKey else { return .ready(rule: rule, termProperty: nil) }
        guard let termProperty = vocabulary.property(key: termKey) else { return .incomplete }
        return .ready(rule: rule, termProperty: termProperty)
    }

    /// Whether the pair can be written with this term: ready, and a term chosen when the rule asks for one.
    func canSave(termID: String) -> Bool {
        guard case .ready(_, let termProperty) = self else { return false }
        return termProperty == nil || !termID.isEmpty
    }
}

/// A bridge and its edge Observations, ready for a Citation (`subjectID` empty:
/// the write fills in the new bridge).
struct ObservationBridgeWrite {
    var fromSubjectID: String
    var toSubjectID: String
    var bridgeTypeKey: String
    var observations: [CatalogObservationDraft]
}

/// What a host holds for a bridge before it is saved: the two ends and the chosen term.
struct ObservationBridgeValues: Equatable {
    var endA = ""
    var endB = ""
    var termID = ""

    /// The bridge's write, or why the ends or the term refuse it.
    func write(
        vocabulary: ObservationVocabulary
    ) -> Result<ObservationBridgeWrite, ObservationEntryRefusal> {
        guard case .ready(let matched, let termProperty) = ObservationBridgePair.resolve(
            endA: endA, endB: endB, vocabulary: vocabulary
        ) else { return .failure(.refusedPair) }
        if termProperty != nil, termID.isEmpty { return .failure(.termNotChosen) }
        guard let rule = CatalogConnectRule.bridge(matched.bridgeTypeKey, in: vocabulary.connectRules),
              let subjectA = vocabulary.subjectsByID[endA],
              let subjectB = vocabulary.subjectsByID[endB],
              let bindings = ConnectEndpointBinding.bind(
                  rule: rule,
                  fromID: endA,
                  fromTypeKey: subjectA.typeKey,
                  fromLabel: subjectA.label,
                  toID: endB,
                  toTypeKey: subjectB.typeKey,
                  toLabel: subjectB.label
              )
        else { return .failure(.refusedPair) }
        var drafts: [CatalogObservationDraft] = []
        for binding in bindings {
            guard let property = vocabulary.property(key: binding.propertyKey) else {
                return .failure(.refusedPair)
            }
            drafts.append(
                CatalogObservationDraft(
                    subjectID: "",
                    propertyID: property.id,
                    polarity: ObservationPolarity.positive.rawValue,
                    valueSubjectID: binding.subjectID
                )
            )
        }
        if let termProperty {
            drafts.append(ObservationBridgeTermRow.draft(termProperty: termProperty, termID: termID, bridgeID: ""))
        }
        return .success(
            ObservationBridgeWrite(
                fromSubjectID: endA,
                toSubjectID: endB,
                bridgeTypeKey: matched.bridgeTypeKey,
                observations: drafts
            )
        )
    }
}

/// A bridge's term row (its Role, its Relationship type): the saved row updated, or a draft to add.
/// The one builder of it: the Connect sheet, the composer's role edit and `ObservationBridgeValues.write` all call it.
enum ObservationBridgeTermRow {
    case update(CatalogObservation)
    case add(CatalogObservationDraft)

    /// The term row of bridge `bridgeID` with `termID`: the `saved` row (its id and ref) with the new term, on
    /// `citationID`, or a new row when there is none saved.
    static func make(
        bridgeID: String,
        termProperty: CatalogProperty,
        termID: String,
        citationID: String,
        saved: (id: String, ref: String)?,
        vocabulary: ObservationVocabulary
    ) -> Result<Self, ObservationEntryRefusal> {
        guard !termID.isEmpty else { return .failure(.termNotChosen) }
        guard let saved else {
            return .success(.add(draft(termProperty: termProperty, termID: termID, bridgeID: bridgeID)))
        }
        var values = ObservationRowValues()
        values.subjectID = bridgeID
        values.propertyID = termProperty.id
        values.valueFields.valueTermID = termID
        switch values.updated(id: saved.id, ref: saved.ref, property: termProperty, vocabulary: vocabulary) {
        case .failure(let refusal):
            return .failure(refusal)
        case .success(var observation):
            observation.citationID = citationID
            return .success(.update(observation))
        }
    }

    /// A new term row's draft; `bridgeID` is empty for a bridge not yet written.
    static func draft(termProperty: CatalogProperty, termID: String, bridgeID: String) -> CatalogObservationDraft {
        CatalogObservationDraft(
            subjectID: bridgeID,
            propertyID: termProperty.id,
            polarity: ObservationPolarity.positive.rawValue,
            valueTermID: termID
        )
    }
}
