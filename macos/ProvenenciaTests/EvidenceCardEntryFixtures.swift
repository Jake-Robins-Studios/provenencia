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
    /// What the selected Citation's file takes, which lists a picture Property.
    var capabilities: ArtifactLocatorCapabilities = .none
    /// The picture sheet's drawing, when a test holds one.
    var drawing: DepictionDrawing?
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
        bindEntryPersonProperties(store, projectDir: projectDir)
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
            await model.warmEveryTerm()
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
            selectedCapabilities: { holder.harness?.capabilities ?? .none },
            pictureDrawing: { holder.harness?.drawing },
            announce: { text, _ in holder.harness?.announced.append(text) }
        )
        holder.harness = self
        self.holder = holder
    }

    private var holder: EvidenceCardEntryHolder?
}

/// Age, Birth date and Likeness, bound to the Person beside the store's Name, Occupation and Can read.
@MainActor
func bindEntryPersonProperties(_ store: FakeStore, projectDir: String) {
    let extra = [entryAge, entryBirthDate, entryLikeness]
    store.propertiesByProject[projectDir, default: []].append(contentsOf: extra)
    for (offset, property) in extra.enumerated() {
        store.subjectTypePropertiesByType["type-person", default: []]
            .append(CatalogSubjectTypeProperty(property: property, sortOrder: 3 + offset, locked: false))
    }
}

/// A graph model over `observationEntryStore`, its Person bound to Age, Birth date and Likeness, its
/// graph showing `observations` and linking Artifact `art-0` (a file of `artifactMediaType`), whose
/// Citations `cit-1` (page 23) and `cit-2` (no page) the Citations control lists (`cit-1` selected).
/// `extraArtifacts` and `extraCitations` are linked and stored beside them: `entryPictureArtifacts` and
/// `entryPictureCitations` give a photo (`art-1`, `cit-5`) and an audio file (`art-2`, `cit-6`).
@MainActor
func entryGraphModel(
    projectDir: String, graphID: String, observations: [CatalogObservation] = [],
    artifactMediaType: String = "image/jpeg",
    extraArtifacts: [CatalogArtifact] = [], extraCitations: [CatalogCitation] = []
) async throws -> (EvidenceGraphModel, FakeStore) {
    let store = observationEntryStore(projectDir: projectDir, graphID: graphID)
    bindEntryPersonProperties(store, projectDir: projectDir)
    store.observationsByGraph[graphID] = observations
    for id in ["cit-1", "cit-2"] {
        store.citationsByID[id] = CatalogCitation(
            id: id, ref: id.uppercased(), artifactID: "art-0",
            locatorJSON: id == "cit-1" ? entryLocatorJSON(page: 23, region: entryCitationRegion) : "{}",
            transcription: "", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
    }
    for citation in extraCitations { store.citationsByID[citation.id] = citation }
    store.artifactsBySource["src-1"] = [
        catalogFileArtifact("art-0", sourceID: "src-1", label: "Page 23", mediaType: artifactMediaType),
    ] + extraArtifacts
    store.evidenceGraphsByProject[projectDir] = store.evidenceGraphsByProject[projectDir]?.map {
        var graph = $0
        graph.artifactIDs = ["art-0"] + extraArtifacts.map(\.id)
        return graph
    }
    let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
    session.apply(location: WorkspaceLocation(
        section: .sources, sourceId: "src-1", graphId: graphID, sourceSurface: .graph
    ))
    let model = EvidenceGraphModel(
        graphID: graphID, sourceID: "src-1", session: session, store: store, userID: "user-1"
    )
    await model.prepare()
    await model.entry.entry.warmEveryTerm()
    await model.citations.ready()
    model.citations.warmShownCitations()
    let listKey = CatalogQueryKey.citationsByArtifact(
        project: session.projectKey, graphId: graphID, artifactId: "art-0"
    )
    _ = await session.readyValue(listKey) as [CatalogListedCitation]?
    model.citations.selectCitation("cit-1")
    return (model, store)
}

/// A photo `art-1` and an audio file `art-2`, for `entryGraphModel`'s `extraArtifacts`.
func entryPictureArtifacts() -> [CatalogArtifact] {
    [
        catalogFileArtifact("art-1", sourceID: "src-1", label: "Photo", mediaType: "image/jpeg"),
        catalogFileArtifact("art-2", sourceID: "src-1", label: "Recording", relPath: "objects/art-2.mp3", mediaType: "audio/mpeg"),
    ]
}

/// `cit-5` on the photo and `cit-6` on the audio file, for `entryGraphModel`'s `extraCitations`.
func entryPictureCitations() -> [CatalogCitation] {
    [("cit-5", "art-1"), ("cit-6", "art-2")].map { id, artifactID in
        CatalogCitation(
            id: id, ref: id.uppercased(), artifactID: artifactID, locatorJSON: "{}", transcription: "",
            description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
    }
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

/// A saved Observation of `property` on `subjectID`, on Citation `citationID`: a text, whole number,
/// term, yes or no, name (`nameForm`, `nameParts`), date or picture value.
func entryObservation(
    id: String, citationID: String, subjectID: String, property: CatalogProperty,
    valueText: String = "", valueInteger: Int64? = nil, valueBoolean: Bool? = nil, valueTermID: String = "",
    polarity: String = "positive", nameForm: String = "", nameParts: [CatalogNameValuePart] = [],
    date: CatalogDateValueInput? = nil, valueDepictionID: String = "", depiction: CatalogDepictionValue? = nil
) -> CatalogObservation {
    CatalogObservation(
        id: id, ref: "OBS-\(id)", citationID: citationID, subjectID: subjectID, propertyID: property.id,
        polarity: polarity, valueText: valueText, valueInteger: valueInteger, valueBoolean: valueBoolean,
        valueDateID: date == nil ? "" : "date-\(id)", date: date, valueNameID: nameForm.isEmpty ? "" : "name-\(id)",
        nameForm: nameForm, nameParts: nameParts,
        valueSubjectID: "", valueTermID: valueTermID, propertyKey: property.key, propertyLabel: property.label,
        propertyValueType: property.valueType, valueDepictionID: valueDepictionID, depiction: depiction
    )
}

/// A write the fake store refuses.
struct WriteFailed: Error {}

/// The `addObservationsToCitation` calls the store recorded.
func writes(_ store: FakeStore) -> [String] {
    store.recordedCalls.filter { $0.hasPrefix("addObservationsToCitation") }
}

/// The `updateObservation` calls the store recorded.
func updates(_ store: FakeStore) -> [FakeUpdateObservationCall] {
    store.script.calls(CoreMethod.updateObservation).map { $0.arguments(as: FakeUpdateObservationCall.self) }
}

/// A Birth date abt. 1838 and a Name "John Hale" (with `nameParts`, if given) on `cit-1` and `cit-2`,
/// and a Likeness on `cit-1`, on `subjectID`.
func entrySavedValueObservations(subjectID: String, nameParts: [CatalogNameValuePart] = []) -> [CatalogObservation] {
    [
        entryObservation(
            id: "obs-birth", citationID: "cit-1", subjectID: subjectID, property: entryBirthDate,
            date: CatalogDateValueInput(kind: "point", qualifier: DateQualifier.about, startYear: 1838)
        ),
        entryObservation(
            id: "obs-name", citationID: "cit-2", subjectID: subjectID, property: entryName,
            nameForm: "John Hale", nameParts: nameParts
        ),
        entryObservation(
            id: "obs-likeness", citationID: "cit-1", subjectID: subjectID, property: entryLikeness,
            valueDepictionID: "dep-1",
            depiction: CatalogDepictionValue(
                regionJSON: entryLocatorJSON(page: 23, region: entryLikenessRegion), imageRelPath: "objects/likeness.png"
            )
        ),
    ]
}

/// The region `cit-1` itself locates, on page 23.
let entryCitationRegion = RegionFixtures.rectangle(0.1, 0.5, 0.4, 0.9)

/// The region `obs-likeness` was drawn with, on page 23.
let entryLikenessRegion = RegionFixtures.rectangle(0.2, 0.2, 0.6, 0.6)

/// A Likeness on the photo's Citation `cit-5`, a negative one (`obs-photo-likeness`), and one on `cit-2`,
/// which has no page (`obs-nopage-likeness`), on `subjectID`.
func entryPictureObservations(subjectID: String) -> [CatalogObservation] {
    [
        entryObservation(
            id: "obs-photo-likeness", citationID: "cit-5", subjectID: subjectID, property: entryLikeness,
            polarity: "negative", valueDepictionID: "dep-2",
            depiction: CatalogDepictionValue(
                regionJSON: entryLocatorJSON(page: nil, region: entryLikenessRegion), imageRelPath: "objects/photo-likeness.png"
            )
        ),
        entryObservation(
            id: "obs-nopage-likeness", citationID: "cit-2", subjectID: subjectID, property: entryLikeness,
            valueDepictionID: "dep-3",
            depiction: CatalogDepictionValue(
                regionJSON: entryLocatorJSON(page: nil, region: entryLikenessRegion), imageRelPath: "objects/nopage-likeness.png"
            )
        ),
    ]
}

/// A Citation's locator JSON as the composer writes it: the artifact floor, then `page` and `region` when given.
func entryLocatorJSON(page: Int?, region: ArtifactRegionDraft? = nil) -> String {
    var locator = CitationLocatorDraft.artifactOnly()
    locator.page = page
    locator.region = region
    return locator.encodeJSON()
}

extension ObservationEntryModel {
    /// Reads the Properties, then loads the term list of every term-valued one, so the vocabulary has them.
    func warmEveryTerm() async {
        let key = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        let _: QueryHandle<PropertiesSnapshot> = session.query(key)
        let fields: PropertiesSnapshot? = await session.readyValue(key)
        for id in Self.termPropertyIDs(in: fields ?? .empty) {
            await warmTerms(for: id)
        }
    }
}
