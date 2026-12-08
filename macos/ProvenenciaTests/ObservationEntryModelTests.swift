import Foundation
import Testing
@testable import Provenencia

@Suite(.serialized)
@MainActor
struct ObservationEntryModelTests {
    private let pdf = ArtifactLocatorCapabilities(
        supportsPageLocator: true, supportsRegionLocator: false, supportsSpatialZoom: false,
        supportsTimeRangeLocator: false
    )

    private func property(_ id: String, _ key: String, _ label: String, _ valueType: String) -> CatalogProperty {
        CatalogProperty(
            id: id, key: key, origin: "provenencia", label: label, description: "", valueType: valueType
        )
    }

    private var name: CatalogProperty { property("prop-name", "name", "Name", "name") }
    private var occupation: CatalogProperty { property("prop-occupation", "occupation", "Occupation", "text") }
    private var canRead: CatalogProperty { property("prop-can-read", "can_read", "Can read", "boolean") }
    private var age: CatalogProperty { property("prop-age", "age", "Age", "integer") }
    private var personEdge: CatalogProperty { property("prop-person-edge", "person", "Person", "subject") }
    private var eventEdge: CatalogProperty { property("prop-event-edge", "event", "Event", "subject") }
    private var role: CatalogProperty { property("prop-role", "role", "Role", "term") }

    private let person = vocabularySubject("sub-person-1", "Margt.", "person")
    private let event = vocabularySubject("sub-event-1", "Birth", "event")

    private func witness() -> CatalogPropertyTerm {
        CatalogPropertyTerm(
            id: "term-witness", propertyID: "prop-role", key: "witness", origin: "provenencia",
            label: "Witness", description: ""
        )
    }

    /// A Person and an Event; the Person binds Name, Occupation and Can read, and the
    /// vocabulary also holds Age (not bound to the Person), the edge Properties and Role.
    private func vocabulary(
        personProperties: [CatalogProperty]? = nil,
        connectRules: [CatalogConnectRule] = CatalogConnectRule.productMatrix
    ) -> ObservationVocabulary {
        observationVocabulary(
            subjects: [person, event],
            properties: [age, personEdge, eventEdge, role],
            propertiesByTypeID: [
                "type-person": personProperties ?? [name, occupation, canRead],
                "type-event": [eventEdge],
            ],
            terms: ["prop-role": [witness()]],
            valueTypeRules: [
                CatalogPropertyValueTypeRule(
                    valueType: "boolean", researcherCreatable: true, singleOnly: true, negatable: false
                ),
            ],
            connectRules: connectRules
        )
    }

    private func labels(_ properties: [CatalogProperty]) -> [String] { properties.map(\.label) }

    // MARK: T-1

    @Test func unusedPropertiesComeFirst() {
        let vocabulary = vocabulary()
        #expect(labels(vocabulary.propertyOptions(
            forSubjectID: person.id, capabilities: pdf, used: ["prop-name"]
        )) == ["Can read", "Occupation", "Name"])
        #expect(labels(vocabulary.propertyOptions(
            forSubjectID: person.id, capabilities: pdf
        )) == ["Can read", "Name", "Occupation"])
        // A used id the type does not offer changes nothing.
        #expect(labels(vocabulary.propertyOptions(
            forSubjectID: person.id, capabilities: pdf, used: ["prop-age"]
        )) == ["Can read", "Name", "Occupation"])
        // The held Property stays last, used or not.
        #expect(labels(vocabulary.propertyOptions(
            forSubjectID: person.id, keeping: "prop-can-read", capabilities: pdf, used: ["prop-can-read"]
        )) == ["Name", "Occupation", "Can read"])
        #expect(labels(vocabulary.propertyOptions(
            forSubjectID: "", keeping: "prop-age", capabilities: pdf
        )) == ["Age"])
    }

    // MARK: T-2 to T-4

    private func values(
        subject: ObservationVocabulary.Subject? = nil, property: CatalogProperty? = nil, text: String = ""
    ) -> ObservationRowValues {
        var values = ObservationRowValues()
        values.subjectID = (subject ?? person).id
        values.propertyID = property?.id ?? ""
        values.valueFields.valueText = text
        return values
    }

    @Test func propertyAndSubjectChangesKeepWhatStillFits() {
        let vocabulary = vocabulary()
        var row = values(property: occupation, text: "Farmer")
        row.setProperty("prop-occupation")
        #expect(row.valueFields.valueText == "Farmer")
        row.setProperty("prop-name")
        #expect(row.propertyID == "prop-name")
        #expect(row.valueFields.valueText.isEmpty)

        row = values(property: occupation, text: "Farmer")
        row.setSubject(person.id, vocabulary: vocabulary, capabilities: pdf)
        #expect(row.propertyID == "prop-occupation" && row.valueFields.valueText == "Farmer")
        row.setSubject(event.id, vocabulary: vocabulary, capabilities: pdf)
        #expect(row.subjectID == event.id)
        #expect(row.propertyID.isEmpty && row.valueFields.valueText.isEmpty)
    }

    @Test func aRowBecomesAnObservationOrSaysWhyNot() throws {
        let vocabulary = vocabulary()
        let farmer = try values(property: occupation, text: "Farmer")
            .observation(property: occupation, vocabulary: vocabulary).get()
        #expect(farmer.subjectID == person.id && farmer.propertyID == "prop-occupation")
        #expect(farmer.valueText == "Farmer")
        #expect(farmer.polarity == ObservationPolarity.positive.rawValue)

        var noSubject = values(property: occupation, text: "Farmer")
        noSubject.subjectID = ""
        guard case .failure(let missingSubject) = noSubject.observation(vocabulary: vocabulary) else {
            Issue.record("expected a refusal")
            return
        }
        #expect(missingSubject == .subjectRequired)

        var badAge = values(property: age)
        badAge.valueFields.valueIntegerText = "abc"
        guard case .failure(let invalid) = badAge.observation(property: age, vocabulary: vocabulary) else {
            Issue.record("expected a refusal")
            return
        }
        #expect(invalid == .value(.invalidInteger))

        var unknown = values(property: occupation, text: "Farmer")
        unknown.propertyID = "prop-gone"
        guard case .failure(let missingProperty) = unknown.observation(vocabulary: vocabulary) else {
            Issue.record("expected a refusal")
            return
        }
        #expect(missingProperty == .missingProperty)

        // Can read takes no negative, so a negative row saves as a positive.
        var negative = values(property: canRead)
        negative.valueFields.valueBoolean = true
        negative.polarity = ObservationPolarity.negative.rawValue
        let saved = try negative.observation(property: canRead, vocabulary: vocabulary).get()
        #expect(saved.polarity == ObservationPolarity.positive.rawValue)
    }

    private func savedOccupation(text: String) -> CatalogObservation {
        CatalogObservation(
            id: "obs-1", ref: "OBS-ABC", citationID: "cit-1", subjectID: person.id,
            propertyID: "prop-occupation", polarity: ObservationPolarity.positive.rawValue,
            valueText: text, valueInteger: nil, valueDateID: "", valueNameID: "", valueSubjectID: "",
            valueTermID: "", propertyKey: "occupation", propertyLabel: "Occupation", propertyValueType: "text"
        )
    }

    @Test func aSavedRowLoadsAndUpdates() throws {
        let vocabulary = vocabulary()
        var row = ObservationRowValues(saved: savedOccupation(text: "Farmer"))
        #expect(row.subjectID == person.id && row.propertyID == "prop-occupation")
        #expect(row.valueFields.valueText == "Farmer")
        row.valueFields.valueText = "Miller"
        let updated = try row.updated(
            id: "obs-1", ref: "OBS-ABC", property: occupation, vocabulary: vocabulary
        ).get()
        #expect(updated.id == "obs-1" && updated.ref == "OBS-ABC")
        #expect(updated.valueText == "Miller")
        #expect(updated.propertyKey == "occupation" && updated.propertyLabel == "Occupation")
        #expect(updated.propertyValueType == "text")
        #expect(updated.citationID.isEmpty)

        var readable = values(property: canRead)
        #expect(!readable.isComplete(vocabulary: vocabulary))
        readable.valueFields.valueBoolean = true
        #expect(readable.isComplete(vocabulary: vocabulary))
        #expect(!values(property: occupation, text: "").isComplete(vocabulary: vocabulary))
        #expect(values(property: occupation, text: "Farmer").isComplete(vocabulary: vocabulary))
    }

    // MARK: T-5 to T-7

    @Test func aPairResolvesOrIsRefused() {
        let vocabulary = vocabulary()
        guard case .ready(let rule, let termProperty) = ObservationBridgePair.resolve(
            endA: person.id, endB: event.id, vocabulary: vocabulary
        ) else {
            Issue.record("expected a ready pair")
            return
        }
        #expect(rule.bridgeTypeKey == "participation")
        #expect(termProperty?.id == "prop-role")

        #expect(ObservationBridgePair.resolve(
            endA: person.id, endB: person.id, vocabulary: vocabulary
        ) == .refused(.sameSubject))
        // The same id refuses before the graph is asked for it.
        #expect(ObservationBridgePair.resolve(
            endA: "gone", endB: "gone", vocabulary: vocabulary
        ) == .refused(.sameSubject))
        #expect(ObservationBridgePair.resolve(endA: person.id, endB: "", vocabulary: vocabulary) == .incomplete)
        #expect(ObservationBridgePair.resolve(endA: person.id, endB: "gone", vocabulary: vocabulary) == .incomplete)

        let birth = vocabularySubject("sub-event-2", "Death", "event")
        let twoEvents = observationVocabulary(subjects: [event, birth])
        #expect(ObservationBridgePair.resolve(
            endA: event.id, endB: birth.id, vocabulary: twoEvents
        ) == .refused(.typePair(from: event, to: birth)))

        let ready = ObservationBridgePair.resolve(endA: person.id, endB: event.id, vocabulary: vocabulary)
        #expect(!ready.canSave(termID: ""))
        #expect(ready.canSave(termID: "term-witness"))
        #expect(!ObservationBridgePair.incomplete.canSave(termID: "term-witness"))
    }

    @Test func aBridgeWriteNeedsItsTerm() throws {
        let vocabulary = vocabulary()
        var bridge = ObservationBridgeValues(endA: person.id, endB: event.id, termID: "")
        guard case .failure(let refusal) = bridge.write(vocabulary: vocabulary) else {
            Issue.record("expected a refusal")
            return
        }
        #expect(refusal == .termNotChosen)
        bridge.termID = "term-witness"
        let write = try bridge.write(vocabulary: vocabulary).get()
        #expect(write.bridgeTypeKey == "participation")
        #expect(write.observations.count == 3)

        for (endA, endB) in [(person.id, person.id), ("gone", event.id)] {
            let refused = ObservationBridgeValues(endA: endA, endB: endB, termID: "term-witness")
            guard case .failure(let refusal) = refused.write(vocabulary: vocabulary) else {
                Issue.record("expected a refusal")
                return
            }
            #expect(refusal == .refusedPair)
        }
        let twoEvents = observationVocabulary(subjects: [event, vocabularySubject("sub-event-2", "Death", "event")])
        guard case .failure(let typePair) = ObservationBridgeValues(endA: event.id, endB: "sub-event-2")
            .write(vocabulary: twoEvents)
        else {
            Issue.record("expected a refusal")
            return
        }
        #expect(typePair == .refusedPair)
    }

    @Test func aBridgeWriteCarriesItsEdges() throws {
        let vocabulary = vocabulary()
        let write = try ObservationBridgeValues(endA: person.id, endB: event.id, termID: "term-witness")
            .write(vocabulary: vocabulary).get()
        #expect(write.fromSubjectID == person.id && write.toSubjectID == event.id)
        #expect(write.observations.map(\.propertyID) == ["prop-person-edge", "prop-event-edge", "prop-role"])
        #expect(write.observations.map(\.valueSubjectID) == [person.id, event.id, ""])
        #expect(write.observations.last?.valueTermID == "term-witness")
        #expect(write.observations.allSatisfy { $0.subjectID.isEmpty })
        #expect(write.observations.allSatisfy { $0.polarity == ObservationPolarity.positive.rawValue })
        // Picked event first, the edges still bind each end to its own Property.
        let reversed = try ObservationBridgeValues(endA: event.id, endB: person.id, termID: "term-witness")
            .write(vocabulary: vocabulary).get()
        #expect(reversed.observations.map(\.valueSubjectID) == [person.id, event.id, ""])
    }
}
