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
}
