import Foundation
@testable import Provenencia

/// A graph Subject as the vocabulary reads it: type id `type-<typeKey>`, ref `REF-<id>`.
func vocabularySubject(_ id: String, _ label: String, _ typeKey: String) -> ObservationVocabulary.Subject {
    ObservationVocabulary.Subject(
        id: id, label: label, ref: "REF-\(id)", typeID: "type-\(typeKey)", typeKey: typeKey, eventTypeKey: nil
    )
}

/// A vocabulary for the rules that need no session. `propertiesByTypeID` is keyed
/// by the Subject type's id; every Property in it is also found by id.
func observationVocabulary(
    subjects: [ObservationVocabulary.Subject] = [],
    properties: [CatalogProperty] = [],
    propertiesByTypeID: [String: [CatalogProperty]] = [:],
    terms: [String: [CatalogPropertyTerm]] = [:],
    valueTypeRules: [CatalogPropertyValueTypeRule] = [],
    connectRules: [CatalogConnectRule] = CatalogConnectRule.productMatrix
) -> ObservationVocabulary {
    var vocabulary = ObservationVocabulary.empty
    vocabulary.graphSubjects = subjects
    vocabulary.subjectsByID = Dictionary(subjects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    var byID: [String: CatalogProperty] = [:]
    for property in properties + propertiesByTypeID.values.flatMap({ $0 }) {
        byID[property.id] = property
    }
    vocabulary.propertiesByID = byID
    vocabulary.propertiesByTypeID = propertiesByTypeID
    vocabulary.termsByPropertyID = terms
    vocabulary.fields.valueTypeRules = valueTypeRules
    vocabulary.connectRules = connectRules
    return vocabulary
}

func property(_ id: String, _ key: String, _ label: String, _ valueType: String) -> CatalogProperty {
    CatalogProperty(id: id, key: key, origin: "provenencia", label: label, description: "", valueType: valueType)
}

let entryName = property("prop-name", "name", "Name", "name")
let entryOccupation = property("prop-occupation", "occupation", "Occupation", "text")
let entryCanRead = property("prop-can-read", "can_read", "Can read", "boolean")
/// Bound to no Subject type.
let entryAge = property("prop-age", "age", "Age", "integer")
/// A second text Property, bound to the Person by the card's harness, so a value can move between two.
let entryNotes = property("prop-notes", "notes", "Notes", "text")
let entryPersonEdge = property("prop-person-edge", "person", "Person", "subject")
let entryEventEdge = property("prop-event-edge", "event", "Event", "subject")
let entryRole = property("prop-role", "role", "Role", "term")

let entryWitnessTerm = CatalogPropertyTerm(
    id: "term-witness", propertyID: "prop-role", key: "witness", origin: "provenencia",
    label: "Witness", description: ""
)

let entryPerson = vocabularySubject("sub-person-1", "Margt.", "person")
let entryEvent = vocabularySubject("sub-event-1", "Birth", "event")

/// A Person and an Event; the Person binds `personProperties` (Name, Occupation, Can read
/// by default), the vocabulary also holds Age (bound to no type), the edge Properties and Role.
func personEventVocabulary(
    personProperties: [CatalogProperty]? = nil,
    connectRules: [CatalogConnectRule] = CatalogConnectRule.productMatrix
) -> ObservationVocabulary {
    observationVocabulary(
        subjects: [entryPerson, entryEvent],
        properties: [entryAge, entryPersonEdge, entryEventEdge, entryRole],
        propertiesByTypeID: [
            "type-person": personProperties ?? [entryName, entryOccupation, entryCanRead],
            "type-event": [entryEventEdge],
        ],
        terms: ["prop-role": [entryWitnessTerm]],
        valueTypeRules: [
            CatalogPropertyValueTypeRule(
                valueType: "boolean", researcherCreatable: true, singleOnly: true, negatable: false
            ),
        ],
        connectRules: connectRules
    )
}

/// A store holding one graph with a Person (`sub-person-1`) and an Event
/// (`sub-event-1`), the Properties the composer suite seeds (Name, Occupation,
/// Can read, the edge Properties, Role with the term `term-witness`) and the
/// product connect rules.
@MainActor
func observationEntryStore(projectDir: String, graphID: String) -> FakeStore {
    let store = FakeStore()
    func type(_ id: String, _ key: String, _ label: String, _ prefix: String) -> CatalogSubjectType {
        CatalogSubjectType(
            id: id, key: key, origin: "provenencia", label: label, description: "",
            refPrefix: prefix, candidateRefPrefix: "C" + prefix
        )
    }
    let source = "src-1"
    store.subjectTypesByProject[projectDir] = [
        type("type-person", "person", "Person", "PER"),
        type("type-event", "event", "Event", "EVT"),
        type("type-participation", "participation", "Participation", "PTN"),
    ]
    let name = entryName, occupation = entryOccupation, canRead = entryCanRead
    let personEdge = entryPersonEdge, eventEdge = entryEventEdge, role = entryRole
    store.propertiesByProject[projectDir] = [name, occupation, canRead, personEdge, eventEdge, role]
    store.valueTypeRules = [
        CatalogPropertyValueTypeRule(valueType: "text", researcherCreatable: true, singleOnly: false, negatable: true),
        CatalogPropertyValueTypeRule(valueType: "boolean", researcherCreatable: true, singleOnly: true, negatable: false),
    ]
    func field(_ property: CatalogProperty, _ order: Int) -> CatalogSubjectTypeProperty {
        CatalogSubjectTypeProperty(property: property, sortOrder: order, locked: false)
    }
    store.subjectTypePropertiesByType["type-person"] = [field(name, 0), field(occupation, 1), field(canRead, 2)]
    store.subjectTypePropertiesByType["type-event"] = [field(eventEdge, 0)]
    store.subjectTypePropertiesByType["type-participation"] = [field(personEdge, 0), field(eventEdge, 1), field(role, 2)]
    store.connectRules = CatalogConnectRule.productMatrix
    store.propertyTermsByProperty[role.id] = [entryWitnessTerm]
    store.sourcesByProject[projectDir] = [
        CatalogSource(id: source, ref: "SRC-1", sourceTypeID: "stype", title: "Census", description: ""),
    ]
    store.evidenceGraphsByProject[projectDir] = [
        CatalogEvidenceGraph(
            id: graphID, ref: "GPH-1", sourceID: source, name: "Default", description: "", artifactIDs: []
        ),
    ]
    store.subjectsByGraph[graphID] = [
        CatalogSubject(
            id: "sub-person-1", ref: "CPR-1", sourceID: source, subjectTypeID: "type-person", label: "Margt.", description: ""
        ),
        CatalogSubject(
            id: "sub-event-1", ref: "CEV-1", sourceID: source, subjectTypeID: "type-event", label: "Birth", description: ""
        ),
    ]
    store.subjectPositionsBySubject["sub-person-1"] = CatalogSubjectPosition(subjectID: "sub-person-1", gridX: 0, gridY: 0)
    store.subjectPositionsBySubject["sub-event-1"] = CatalogSubjectPosition(subjectID: "sub-event-1", gridX: 8, gridY: 0)
    store.nextWriteEffects = CatalogWriteEffects(
        evidenceGraphs: [graphID], reads: [CatalogWriteEffectsRead(read: .citations, ids: [graphID])],
        lists: [.propertyUsage]
    )
    return store
}
