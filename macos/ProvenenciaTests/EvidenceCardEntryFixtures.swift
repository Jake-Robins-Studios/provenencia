import Foundation
@testable import Provenencia

/// Breaks the cycle between the harness and the closures it hands the controller.
final class EvidenceCardEntryHolder {
    weak var harness: EvidenceCardEntryHarness?
}

/// The controller over a store holding a Person; `citationID` is what the Citations control would select.
@MainActor
final class EvidenceCardEntryHarness {
    let store: FakeStore
    let session: WorkspaceSession
    let model: ObservationEntryModel
    let controller: EvidenceCardEntryController
    var citationID: String? = "cit-1"
    var snapshot: EvidenceGraphSnapshot
    var announced: [String] = []
    /// How many times the controller read the graph's snapshot.
    var snapshotReads = 0

    /// `warmsTerms: false` leaves every term list unread, so a test can watch the row ask. `observations`
    /// are the Person's saved rows: the graph shows the Person cited with them.
    init(
        projectDir: String, graphID: String, personID: String, warmsTerms: Bool = true,
        observations: [CatalogObservation] = []
    ) async {
        store = observationEntryStore(projectDir: projectDir, graphID: graphID)
        store.propertiesByProject[projectDir, default: []].append(contentsOf: [entryAge, entryBirthDate])
        store.subjectTypePropertiesByType["type-person", default: []]
            .append(CatalogSubjectTypeProperty(property: entryAge, sortOrder: 3, locked: false))
        store.subjectTypePropertiesByType["type-person", default: []]
            .append(CatalogSubjectTypeProperty(property: entryBirthDate, sortOrder: 4, locked: false))
        store.observationsByGraph[graphID] = observations
        for id in ["cit-1", "cit-2"] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: id.uppercased(), artifactID: "art-0", locatorJSON: "{}", transcription: "",
                description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        model = ObservationEntryModel(store: store, session: session, userID: "user-1", graphID: graphID)
        let person = CatalogSubject(
            id: personID, ref: "CPR-1", sourceID: "src-1", subjectTypeID: "type-person", label: "John Hale", description: ""
        )
        snapshot = EvidenceGraphSnapshot(graphId: graphID, subjects: [
            EvidenceGraphPlacedSubject(
                subject: person, kind: .person, typeLabel: "Person", gridX: 0, gridY: 0,
                isCited: !observations.isEmpty, observations: observations
            ),
        ])
        session.setQueryValue(
            CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: graphID),
            value: EvidenceGraphRows(
                graphId: graphID, subjects: [person],
                positions: [CatalogSubjectPosition(subjectID: personID, gridX: 0, gridY: 0)],
                observations: observations, memberships: []
            )
        )
        if warmsTerms {
            await model.warmTerms()
        } else {
            let fieldsKey = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
            let _: QueryHandle<PropertiesSnapshot> = session.query(fieldsKey)
            _ = await session.readyValue(fieldsKey) as PropertiesSnapshot?
        }
        let holder = EvidenceCardEntryHolder()
        controller = EvidenceCardEntryController(
            entry: model,
            snapshot: {
                holder.harness?.snapshotReads += 1
                return holder.harness?.snapshot
            },
            selectedCitationID: { holder.harness?.citationID },
            announce: { text, _ in holder.harness?.announced.append(text) }
        )
        holder.harness = self
        self.holder = holder
    }

    private var holder: EvidenceCardEntryHolder?
}

extension EvidenceCardEntryHarness {
    /// A second Person on the graph, one cell to the right of the first.
    func addPerson(id: String, label: String) {
        let person = CatalogSubject(
            id: id, ref: "CPR-\(id)", sourceID: "src-1", subjectTypeID: "type-person", label: label, description: ""
        )
        snapshot.subjects.append(
            EvidenceGraphPlacedSubject(
                subject: person, kind: .person, typeLabel: "Person", gridX: 1, gridY: 0, isCited: false
            )
        )
    }
}

/// A saved text, whole-number or term Observation of `property` on `subjectID`, on Citation `citationID`.
func entryObservation(
    id: String, citationID: String, subjectID: String, property: CatalogProperty,
    valueText: String = "", valueInteger: Int64? = nil, valueBoolean: Bool? = nil, valueTermID: String = "",
    polarity: String = "positive"
) -> CatalogObservation {
    CatalogObservation(
        id: id, ref: "OBS-\(id)", citationID: citationID, subjectID: subjectID, propertyID: property.id,
        polarity: polarity, valueText: valueText, valueInteger: valueInteger, valueBoolean: valueBoolean,
        valueDateID: "", valueNameID: "",
        valueSubjectID: "", valueTermID: valueTermID, propertyKey: property.key, propertyLabel: property.label,
        propertyValueType: property.valueType
    )
}
