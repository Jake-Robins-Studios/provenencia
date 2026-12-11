import Foundation
import Testing
@testable import Provenencia

@Suite(.serialized, .tempFolders)
@MainActor
struct CitationComposerModelTests {
    private let projectDir = "/tmp/citation-composer-model.provenencia"
    private let sourceID = "src-1"
    private let graphID = "g-1"
    private let subjectID = "sub-person-1"
    private let eventID = "sub-event-1"
    private let placeID = "sub-place-1"
    private let personTypeID = "type-person"
    private let eventTypeID = "type-event"
    private let placeTypeID = "type-place"
    private let participationTypeID = "type-participation"
    private let relationshipTypeID = "type-relationship"
    private let locationTypeID = "type-location"
    private let namePropertyID = "prop-name"
    private let occupationPropertyID = "prop-occupation"
    private let personEdgePropertyID = "prop-person-edge"
    private let eventEdgePropertyID = "prop-event-edge"
    private let placeEdgePropertyID = "prop-place-edge"
    private let relatedToPropertyID = "prop-related-to"
    private let rolePropertyID = "prop-role"
    private let relationshipTypePropertyID = "prop-relationship-type"
    private let canReadPropertyID = "prop-can-read"

    private func makeStore() -> FakeStore {
        let store = FakeStore()
        store.subjectTypesByProject[projectDir] = [
            type(id: personTypeID, key: "person", label: "Person", prefix: "PER"),
            type(id: eventTypeID, key: "event", label: "Event", prefix: "EVT"),
            type(id: placeTypeID, key: "place", label: "Place", prefix: "PLC"),
            type(id: participationTypeID, key: "participation", label: "Participation", prefix: "PTN"),
            type(id: relationshipTypeID, key: "relationship", label: "Relationship", prefix: "REL"),
            type(id: locationTypeID, key: "location", label: "Location", prefix: "LOC"),
        ]
        store.propertiesByProject[projectDir] = [
            property(id: namePropertyID, key: "name", label: "Name", valueType: "name"),
            property(id: occupationPropertyID, key: "occupation", label: "Occupation", valueType: "text"),
            property(id: personEdgePropertyID, key: "person", label: "Person", valueType: "subject"),
            property(id: eventEdgePropertyID, key: "event", label: "Event", valueType: "subject"),
            property(id: placeEdgePropertyID, key: "place", label: "Place", valueType: "subject"),
            property(id: relatedToPropertyID, key: "related_to", label: "Related to", valueType: "subject"),
            property(id: rolePropertyID, key: "role", label: "Role", valueType: "term"),
            property(
                id: relationshipTypePropertyID,
                key: "relationship_type",
                label: "Relationship type",
                valueType: "term"
            ),
            property(id: canReadPropertyID, key: "can_read", label: "Can read", valueType: "boolean"),
        ]
        store.valueTypeRules = [
            CatalogPropertyValueTypeRule(
                valueType: "text", researcherCreatable: true, singleOnly: false, negatable: true
            ),
            CatalogPropertyValueTypeRule(
                valueType: "boolean", researcherCreatable: true, singleOnly: true, negatable: false
            ),
        ]
        store.subjectTypePropertiesByType[personTypeID] = [
            field(store.propertiesByProject[projectDir]![0], 0),
            field(store.propertiesByProject[projectDir]![1], 1),
            field(store.propertiesByProject[projectDir]![8], 2),
        ]
        store.subjectTypePropertiesByType[eventTypeID] = [
            field(store.propertiesByProject[projectDir]![3], 0),
        ]
        store.subjectTypePropertiesByType[placeTypeID] = [
            field(store.propertiesByProject[projectDir]![4], 0),
        ]
        store.subjectTypePropertiesByType[participationTypeID] = [
            field(store.propertiesByProject[projectDir]![2], 0),
            field(store.propertiesByProject[projectDir]![3], 1),
            field(store.propertiesByProject[projectDir]![6], 2),
        ]
        store.subjectTypePropertiesByType[relationshipTypeID] = [
            field(store.propertiesByProject[projectDir]![2], 0),
            field(store.propertiesByProject[projectDir]![5], 1),
            field(store.propertiesByProject[projectDir]![7], 2),
        ]
        store.subjectTypePropertiesByType[locationTypeID] = [
            field(store.propertiesByProject[projectDir]![3], 0),
            field(store.propertiesByProject[projectDir]![4], 1),
        ]
        store.connectRules = CatalogConnectRule.productMatrix
        store.propertyTermsByProperty[rolePropertyID] = [
            CatalogPropertyTerm(
                id: "term-witness",
                propertyID: rolePropertyID,
                key: "witness",
                origin: "provenencia",
                label: "Witness",
                description: ""
            ),
        ]
        store.propertyTermsByProperty[relationshipTypePropertyID] = [
            CatalogPropertyTerm(
                id: "term-spouse",
                propertyID: relationshipTypePropertyID,
                key: "spouse",
                origin: "provenencia",
                label: "Spouse",
                description: ""
            ),
        ]
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID, ref: "SRC-1", sourceTypeID: "stype", title: "Census", description: ""
            ),
        ]
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: ["art-0", "art-1"]
            ),
        ]
        store.subjectsByGraph[graphID] = [
            subject(id: subjectID, typeID: personTypeID, ref: "CPR-1", label: "Margt."),
            subject(id: eventID, typeID: eventTypeID, ref: "CEV-1", label: "Birth"),
            subject(id: placeID, typeID: placeTypeID, ref: "CPL-1", label: "Boston"),
        ]
        store.subjectPositionsBySubject[subjectID] = CatalogSubjectPosition(
            subjectID: subjectID, gridX: 0, gridY: 0
        )
        store.subjectPositionsBySubject[eventID] = CatalogSubjectPosition(
            subjectID: eventID, gridX: 8, gridY: 0
        )
        store.subjectPositionsBySubject[placeID] = CatalogSubjectPosition(
            subjectID: placeID, gridX: 16, gridY: 0
        )
        store.nextWriteEffects = CatalogWriteEffects(
            evidenceGraphs: [graphID], reads: [CatalogWriteEffectsRead(read: .citations, ids: [graphID])],
            lists: [.propertyUsage]
        )
        return store
    }

    /// `art-0` – `art-<count - 1>` on the Source, each with a one-page PDF.
    private func scans(_ count: Int) -> [CatalogArtifact] {
        (0..<count).map { n in
            catalogArtifact(
                "art-\(n)", ref: "ART-\(n)", sourceID: sourceID, label: "Scan \(n + 1)", fileID: "file-\(n)",
                file: CatalogFileRef(
                    id: "file-\(n)", relPath: "objects/file-\(n).pdf", originalFilename: "scan.pdf",
                    mediaType: "application/pdf", byteSize: 10
                )
            )
        }
    }

    private func seedArtifact(_ store: FakeStore) {
        store.artifactsBySource[sourceID] = scans(1)
    }

    /// Replaces the fixture graph's links.
    private func link(_ store: FakeStore, _ artifactIDs: [String]) {
        store.evidenceGraphsByProject[projectDir]?[0].artifactIDs = artifactIDs
    }

    /// A second graph of the Source, Smith, linking art-0, with one person.
    private func seedSecondGraph(_ store: FakeStore) {
        store.evidenceGraphsByProject[projectDir]?.append(
            CatalogEvidenceGraph(
                id: "g-2", ref: "GPH-2", sourceID: sourceID, name: "Smith", description: "", artifactIDs: ["art-0"]
            )
        )
        store.subjectsByGraph["g-2"] = [
            subject(id: "sub-person-2", typeID: personTypeID, ref: "CPR-2", label: "Clara"),
        ]
        store.subjectPositionsBySubject["sub-person-2"] = CatalogSubjectPosition(
            subjectID: "sub-person-2", gridX: 0, gridY: 0
        )
    }

    private func seedCitation(
        _ store: FakeStore,
        id: String = "cit-1",
        locatorJSON: String = #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
        observations: [CatalogObservation] = []
    ) {
        store.citationsByID[id] = CatalogCitation(
            id: id,
            ref: "CIT-1",
            artifactID: "art-0",
            locatorJSON: locatorJSON,
            transcription: "saved text",
            description: "",
            transcriptionUncertain: false,
            transcriptionNote: ""
        )
        store.observationsByGraph[graphID] = observations
    }

    private func makeModel(
        store: FakeStore,
        graphID: String? = nil,
        subjectID: String? = nil,
        citationID: String? = nil,
        observationID: String? = nil,
        connectFrom: String? = nil,
        connectTo: String? = nil,
        bridge: String? = nil,
        addPropertyOn addPropertyCitationID: String? = nil
    ) -> CitationComposerModel {
        let graphID = graphID ?? self.graphID
        let entry: CitationComposerEntry
        if let connectFrom, let connectTo, let bridge {
            entry = .connect(
                sourceID: sourceID,
                graphID: graphID,
                fromSubjectID: connectFrom,
                toSubjectID: connectTo,
                bridgeTypeKey: bridge
            )
        } else if let citationID {
            entry = .edit(
                sourceID: sourceID,
                graphID: graphID,
                subjectID: subjectID ?? self.subjectID,
                citationID: citationID,
                artifactID: "art-0",
                observationID: observationID
            )
        } else {
            entry = .addProperty(
                sourceID: sourceID,
                graphID: graphID,
                subjectID: subjectID ?? self.subjectID,
                artifactID: "art-0",
                citationID: addPropertyCitationID
            )
        }
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        // The composer is on screen, so its graph key reloads on a write instead of going stale.
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        return CitationComposerModel(
            entry: entry,
            session: session,
            store: store,
            userID: "user-1"
        )
    }

    @Test func addPropertyEntryOpensTheObservationWithThatSubject() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        guard case .property(let draft) = model.authoring else {
            Issue.record("expected the observation dialog")
            return
        }
        #expect(draft.values.subjectID == subjectID)
        #expect(CitationAuthoringNavigation.initialPropertyFocus(subjectID: draft.values.subjectID) == .property)
        #expect(model.presented == .authoring)
        #expect(model.subjectLabel == "Margt.")
    }

    /// T-9 (AC-3.1): the graph's Add property on a selected Citation loads it and opens the
    /// dialog for the card's Subject, and does not make a new Citation.
    @Test func addPropertyEntryOnACitationLoadsItAndOpensTheDialog() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, addPropertyOn: "cit-1")
        await model.prepare()
        #expect(model.activeCitationID == "cit-1")
        guard case .property(let draft) = model.authoring else {
            Issue.record("expected the observation dialog")
            return
        }
        #expect(draft.values.subjectID == subjectID)
        #expect(model.phase == .compose)
    }

    /// F-6: Add property on a Citation that is gone shows the citation-missing gate.
    @Test func addPropertyEntryOnAMissingCitationShowsTheMissingGate() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store, addPropertyOn: "gone")
        await model.prepare()
        #expect(model.phase == .loadFailed)
        #expect(model.loadFailureIsMissingCitation == true)
    }

    @Test func editPropertyEntryOpensThatObservation() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1", observationID: "obs-1")
        await model.prepare()
        guard case .property(let values, let persistedID, _) = model.editSession?.kind else {
            Issue.record("expected the edit dialog")
            return
        }
        #expect(persistedID == "obs-1")
        #expect(values.subjectID == subjectID)
        #expect(values.propertyID == occupationPropertyID)
        #expect(values.valueFields.valueText == "miller")
        #expect(model.activeCitationID == "cit-1")
        #expect(model.editSession?.isDirty == false)
    }

    @Test func firstRowSaveOnNewCreatesCitationAndExposesRef() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        await model.saveAuthoring()
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations graph=\(graphID) observations=0") })
        #expect(store.recordedCalls.contains { $0.hasPrefix("addObservationsToCitation") })
        #expect(model.activeCitationID != nil)
        #expect(model.observations.contains { $0.persistedRef == "OBS-FAKE1" && $0.state == .saved })
    }

    @Test func draftHasNoRefLoadedHasStoredRef() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.observations[0].persistedRef == "OBS-ABC")
        model.beginPropertyDraft(subjectID: subjectID)
        #expect(model.observations.count == 1)
        if case .property(let draft) = model.authoring {
            #expect(draft.values.propertyID.isEmpty)
        } else {
            Issue.record("expected a property draft")
        }
    }

    @Test func secondRowSaveCallsAdd() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "weaver"
        }
        store.recordedCalls = []
        await model.saveAuthoring()
        #expect(store.recordedCalls.contains { $0.hasPrefix("addObservationsToCitation") })
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations") } == false)
    }

    @Test func editedRowSaveCallsUpdateOnly() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let rowID = model.observations[0].id
        var changed = model.observations[0].values
        changed.valueFields.valueText = "changed"
        model.observationRows.replaceValues(rowID: rowID, values: changed)
        #expect(model.observations[0].state == .edited)
        store.recordedCalls = []
        store.script.resetCalls()
        await model.observationRows.commit(rowID: rowID, citation: model.fields.values)
        #expect(store.recordedCalls.isEmpty)
        #expect(store.script.allCalls.map(\.method) == [CoreMethod.updateObservation])
        #expect(store.script.calls(CoreMethod.updateObservation).map { $0.arguments(as: FakeUpdateObservationCall.self).observation.id } == ["obs-1"])
    }

    @Test func revertDraftRemovesAndRevertEditedRestores() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.discardAuthoring()
        #expect(model.observations.count == 1)
        let rowID = model.observations[0].id
        var changed = model.observations[0].values
        changed.valueFields.valueText = "changed"
        model.observationRows.replaceValues(rowID: rowID, values: changed)
        model.observationRows.revert(rowID: rowID)
        #expect(model.observations[0].values.valueFields.valueText == "miller")
        #expect(model.observations[0].state == .saved)
    }

    @Test func deleteAsksThenDeletesAndKeepsCitation() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        await model.askDeleteObservation(rowID: model.observations[0].id)
        #expect(model.pendingImpact?.report.allowed == true)
        #expect(model.pendingImpact?.target.kind == "observation")
        await model.confirmPendingImpact()
        #expect(store.recordedCalls.contains { $0 == "deleteObservation id=obs-1" })
        #expect(model.observations.isEmpty)
        #expect(model.activeCitationID == "cit-1")
        #expect(store.citationsByID["cit-1"] != nil)
    }

    @Test func emptyCitationDeleteConfirmsAndBecomesNew() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        await model.askDeleteCitation()
        #expect(model.pendingImpact?.report.allowed == true)
        #expect(model.pendingImpact?.target.kind == "citation")
        #expect(model.pendingImpact?.target.ref == "CIT-1")
        await model.confirmPendingImpact()
        #expect(store.recordedCalls.contains { $0 == "deleteCitation id=cit-1" })
        #expect(model.activeCitationID == nil)
        #expect(store.citationsByID["cit-1"] == nil)
    }

    @Test func citationWithRowsNoticesAndDoesNotDelete() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(
            store,
            observations: [
                occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1"),
                occupationObservation(id: "obs-2", ref: "OBS-DEF", citationID: "cit-1"),
            ]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        await model.askDeleteCitation()
        #expect(model.pendingImpact?.report.allowed == false)
        #expect(model.pendingImpact?.report.groups.first?.via == "observations.citation_id")
        #expect(model.pendingImpact?.report.groups.first?.total == 2)
        store.recordedCalls = []
        await model.confirmPendingImpact()
        #expect(store.recordedCalls.contains { $0.hasPrefix("deleteCitation") } == false)
        #expect(store.citationsByID["cit-1"] != nil)
    }

    @Test func connectionOnlyCitationNoticesEdges() async {
        let store = makeStore()
        seedArtifact(store)
        let bridge = subject(id: "bridge-1", typeID: participationTypeID, ref: "PTN-1", label: "")
        store.subjectsByGraph[graphID]?.append(bridge)
        store.subjectPositionsBySubject[bridge.id] = CatalogSubjectPosition(
            subjectID: bridge.id, gridX: 4, gridY: 0
        )
        seedCitation(
            store,
            observations: [
                edgeObservation(id: "e1", ref: "OBS-E1", subjectID: bridge.id, propertyID: personEdgePropertyID),
                edgeObservation(id: "e2", ref: "OBS-E2", subjectID: bridge.id, propertyID: eventEdgePropertyID),
                roleObservation(id: "r1", ref: "OBS-R1", subjectID: bridge.id, termID: "term-witness"),
            ]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        await model.askDeleteCitation()
        #expect(model.pendingImpact?.report.allowed == false)
        #expect(model.pendingImpact?.report.groups.first?.via == "observations.citation_id")
        #expect(model.pendingImpact?.report.groups.first?.total == 3)
        store.recordedCalls = []
        await model.confirmPendingImpact()
        #expect(store.recordedCalls.contains { $0.hasPrefix("deleteCitation") } == false)
    }

    @Test func lastRowThenDeleteCitation() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        await model.askDeleteObservation(rowID: model.observations[0].id)
        await model.confirmPendingImpact()
        #expect(model.activeCitationID == "cit-1")
        await model.askDeleteCitation()
        #expect(model.pendingImpact?.report.allowed == true)
        await model.confirmPendingImpact()
        #expect(store.recordedCalls.contains { $0 == "deleteCitation id=cit-1" })
        #expect(model.activeCitationID == nil)
    }

    @Test func savedConnectionRowHasNoDeletePath() async {
        let store = makeStore()
        seedArtifact(store)
        let bridge = subject(id: "bridge-1", typeID: participationTypeID, ref: "PTN-1", label: "")
        store.subjectsByGraph[graphID]?.append(bridge)
        store.subjectPositionsBySubject[bridge.id] = CatalogSubjectPosition(
            subjectID: bridge.id, gridX: 4, gridY: 0
        )
        seedCitation(
            store,
            observations: [
                edgeObservation(id: "e1", ref: "OBS-E1", subjectID: bridge.id, propertyID: personEdgePropertyID),
                edgeObservation(id: "e2", ref: "OBS-E2", subjectID: bridge.id, propertyID: eventEdgePropertyID),
                roleObservation(id: "r1", ref: "OBS-R1", subjectID: bridge.id, termID: "term-witness"),
            ]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.connections.rows.count == 1)
        #expect(model.observations.isEmpty)
        await model.askDeleteObservation(rowID: UUID())
        #expect(model.pendingImpact == nil)
    }

    @Test func ghostArtifactResetsToANewCitation() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        if var citation = store.citationsByID["cit-1"] {
            citation.artifactID = "art-gone"
            store.citationsByID["cit-1"] = citation
        }
        let ghostArt = makeModel(store: store, citationID: "cit-1")
        await ghostArt.prepare()
        #expect(ghostArt.phase == .compose)
        #expect(ghostArt.activeCitationID == nil)
        store.recordedCalls = []
        await ghostArt.fields.saveCitation()
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations") })
        #expect(store.recordedCalls.contains { $0.hasPrefix("updateCitation") } == false)
    }

    // MARK: - New, Edit and the Citations control (S19-07)

    private func blankLocation(artifactID: String = "art-0") -> WorkspaceLocation {
        .citationComposer(sourceId: sourceID, graphId: graphID, artifactId: artifactID)
    }

    /// A navigation with its own history, standing on `location`, wired to `model`.
    private func attach(_ model: CitationComposerModel, at location: WorkspaceLocation) throws -> WorkspaceNavigation {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: UUID().uuidString)
        navigation.go(to: .evidenceGraph(sourceId: sourceID, graphId: graphID))
        navigation.go(to: location)
        model.navigation = navigation
        return navigation
    }

    private func makeNewCitationModel(store: FakeStore, artifactID: String = "art-0") -> CitationComposerModel {
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        return CitationComposerModel(
            entry: .newCitation(sourceID: sourceID, graphID: graphID, artifactID: artifactID),
            session: session,
            store: store,
            userID: "user-1"
        )
    }

    /// T-5 (D-1, D-6).
    @Test func artifactOnlyLocationIsANewCitation() {
        let blank = CitationComposerEntry(location: blankLocation(artifactID: "art-1"))
        #expect(blank == .newCitation(sourceID: sourceID, graphID: graphID, artifactID: "art-1"))
        #expect(blank?.isNewCitation == true)
        #expect(blank?.savesBackToGraph == true)
        #expect(blank?.subjectID == "")
        #expect(blank?.citationID == nil)
        #expect(blank?.artifactID == "art-1")

        let edit = CitationComposerEntry(location: .citationComposer(
            sourceId: sourceID, graphId: graphID, citationId: "c1", artifactId: "art-1"
        ))
        #expect(edit == .edit(
            sourceID: sourceID, graphID: graphID, subjectID: "", citationID: "c1", artifactID: "art-1", observationID: nil
        ))
        #expect(edit?.savesBackToGraph == true)

        let pencil = CitationComposerEntry(location: .citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, citationId: "c1", artifactId: "art-1"
        ))
        #expect(pencil?.savesBackToGraph == false)
        let add = CitationComposerEntry(location: .citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, artifactId: "art-1", composerEntry: .addProperty
        ))
        #expect(add?.savesBackToGraph == false)
        let connect = CitationComposerEntry(location: .citationComposer(
            sourceId: sourceID, graphId: graphID, connectFromSubjectId: subjectID, connectToSubjectId: eventID,
            connectBridgeTypeKey: "participation"
        ))
        #expect(connect?.isConnect == true)
        #expect(connect?.savesBackToGraph == false)

        // No Artifact, no Subject, no Citation: nothing to open.
        #expect(CitationComposerEntry(location: .citationComposer(sourceId: sourceID, graphId: graphID)) == nil)
    }

    /// T-6 (D-5): the location the composer writes in place does not remount it.
    @Test func editAndNewShareOneIdentity() {
        func key(_ location: WorkspaceLocation) -> String? {
            CitationComposerEntry(location: location)?.identityKey
        }
        var location = blankLocation()
        let blank = key(location)
        #expect(blank != nil)
        location.citationId = "y"
        #expect(key(location) == blank)
        location.observationId = "o"
        #expect(key(location) == blank)

        // Connect keeps its parse and its own key with a Citation written.
        var connect = WorkspaceLocation.citationComposer(
            sourceId: sourceID, graphId: graphID, connectFromSubjectId: subjectID, connectToSubjectId: eventID,
            connectBridgeTypeKey: "participation"
        )
        let connectKey = key(connect)
        connect.citationId = "y"
        #expect(CitationComposerEntry(location: connect)?.isConnect == true)
        #expect(key(connect) == connectKey)
        #expect(connectKey != blank)

        // The pencil's Edit and the fallback Add property for one Subject are one place.
        var pencil = WorkspaceLocation.citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, citationId: "c", artifactId: "art-0"
        )
        let pencilKey = key(pencil)
        pencil.citationId = nil
        #expect(key(pencil) == pencilKey)
        var add = WorkspaceLocation.citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, artifactId: "art-0", composerEntry: .addProperty
        )
        let addKey = key(add)
        add.citationId = "c"
        #expect(key(add) == addKey)
        #expect(addKey == pencilKey)
        // Another Subject is another place.
        var other = pencil
        other.subjectId = eventID
        #expect(key(other) != pencilKey)
    }

    /// T-8 (AC-1.1).
    @Test func newCitationOpensBlankOnItsArtifact() async {
        let store = makeStore()
        store.artifactsBySource[sourceID] = scans(2)
        let model = makeNewCitationModel(store: store, artifactID: "art-1")
        await model.prepare()
        #expect(model.phase == .compose)
        #expect(model.selectedArtifactID == "art-1")
        #expect(model.activeCitationID == nil)
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitation") } == false)
    }

    /// T-9 (D-2, AC-1.2): creating the Citation writes it into the entry without a push.
    @Test func creatingACitationWritesItIntoTheEntry() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeNewCitationModel(store: store)
        let navigation = try attach(model, at: blankLocation())
        let count = navigation.entryCount
        await model.prepare()
        model.transcription = "note"
        await model.fields.saveCitation()
        let created = model.activeCitationID
        #expect(created != nil)
        #expect(navigation.currentLocation.citationId == created)
        #expect(navigation.currentLocation.artifactId == "art-0")
        #expect(navigation.entryCount == count)
    }

    /// T-10 (D-2, AC-2.4).
    @Test func pickerSwitchWritesTheEntry() async throws {
        let store = makeStore()
        seedArtifact(store)
        for (id, ref) in [("cit-a", "CIT-A"), ("cit-b", "CIT-B")] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-0",
                locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
                transcription: id, description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        let model = makeModel(store: store, citationID: "cit-a", observationID: "obs-1")
        let navigation = try attach(model, at: .citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, citationId: "cit-a",
            artifactId: "art-0", observationId: "obs-1"
        ))
        await model.prepare()
        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-b")
        #expect(navigation.currentLocation.citationId == "cit-b")
        #expect(navigation.currentLocation.observationId == nil)
    }

    /// T-11 (D-6, AC-1.2): a save returns to the graph from the control's entries only.
    @Test func saveReturnsToTheGraphOnlyFromTheControlsEntries() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeNewCitationModel(store: store)
        let navigation = try attach(model, at: blankLocation())
        await model.prepare()
        model.transcription = "note"
        await model.saveCitation()
        let created = model.activeCitationID
        #expect(created != nil)
        #expect(navigation.currentLocation.sourceSurface == .graph)
        navigation.goBack()
        #expect(navigation.currentLocation.sourceSurface == .citationComposer)
        #expect(navigation.currentLocation.citationId == created)

        // The way back says so: one success toast naming the saved Citation's ref (F-8).
        let toast = model.session.toasts.entries
        #expect(toast.count == 1)
        #expect(toast.first?.tone == .success)
        #expect(!model.activeCitationRef.isEmpty)
        #expect(toast.first?.title == L10n.CitationComposer.savedToast(ref: model.activeCitationRef))

        // A save that fails (no Artifact to create on) shows its error and stays.
        let failing = makeStore()
        seedArtifact(failing)
        let stays = makeNewCitationModel(store: failing)
        let stayNav = try attach(stays, at: blankLocation())
        await stays.prepare()
        stays.transcription = "note"
        stays.context.artifactID = nil
        await stays.saveCitation()
        #expect(stayNav.currentLocation.sourceSurface == .citationComposer)
        #expect(stays.fields.error != nil)

        // Add property keeps the composer.
        let addStore = makeStore()
        seedArtifact(addStore)
        let add = makeModel(store: addStore)
        let addNav = try attach(add, at: .citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, artifactId: "art-0", composerEntry: .addProperty
        ))
        await add.prepare()
        add.transcription = "note"
        await add.saveCitation()
        #expect(addNav.currentLocation.sourceSurface == .citationComposer)
        #expect(add.session.toasts.entries.isEmpty)
    }

    /// AC-2.3: Save of an existing Citation from the control's Edit returns to the graph, and Back
    /// lands on the composer with that Citation.
    @Test func saveOfAnEditedCitationReturnsToTheGraph() async throws {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, id: "cit-a")
        let model = makeModel(store: store, subjectID: "", citationID: "cit-a")
        let navigation = try attach(model, at: .citationComposer(
            sourceId: sourceID, graphId: graphID, citationId: "cit-a", artifactId: "art-0"
        ))
        await model.prepare()
        model.fields.description = "changed"
        store.recordedCalls = []
        await model.saveCitation()
        #expect(store.recordedCalls.contains { $0.hasPrefix("updateCitation") })
        #expect(navigation.currentLocation.sourceSurface == .graph)
        navigation.goBack()
        #expect(navigation.currentLocation.sourceSurface == .citationComposer)
        #expect(navigation.currentLocation.citationId == "cit-a")
    }

    /// F-8: with an Observation draft open the Save writes the Citation and stays: no leave dialog,
    /// the draft kept, no toast.
    @Test func saveStaysWhileAnObservationDraftIsOpen() async throws {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, id: "cit-a")
        let model = makeModel(store: store, subjectID: "", citationID: "cit-a")
        let navigation = try attach(model, at: .citationComposer(
            sourceId: sourceID, graphId: graphID, citationId: "cit-a", artifactId: "art-0"
        ))
        await model.prepare()
        model.authoring = .property(CitationPropertyDraft(isDuplicate: true))
        model.fields.description = "changed"
        store.recordedCalls = []
        await model.saveCitation()
        #expect(store.recordedCalls.contains { $0.hasPrefix("updateCitation") })
        #expect(navigation.currentLocation.sourceSurface == .citationComposer)
        #expect(navigation.leaveCheck.ask == nil)
        #expect(!navigation.leaveCheck.isHolding)
        #expect(model.authoring.holdsLeave)
        #expect(model.session.toasts.entries.isEmpty)
    }

    // MARK: - Evidence graph scope (S12-10)

    @Test func composerListsOnlyTheGraphsLinkedArtifacts() async {
        let store = makeStore()
        store.artifactsBySource[sourceID] = scans(2)
        link(store, ["art-1"])
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.artifacts.map(\.id) == ["art-1"])
        #expect(model.selectedArtifactID == "art-1")
    }

    @Test func composerKeepsPageOrderForLinkedArtifacts() async {
        let store = makeStore()
        store.artifactsBySource[sourceID] = scans(2)
        link(store, ["art-1", "art-0"])
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.artifacts.map(\.id) == ["art-0", "art-1"])
    }

    @Test func graphWithNoLinksShowsTheNoArtifactGate() async {
        let store = makeStore()
        seedArtifact(store)
        link(store, [])
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.phase == .compose)
        #expect(model.hasNoArtifacts)
    }

    @Test func unlinkedEntryArtifactOpensANewCitation() async {
        let store = makeStore()
        store.artifactsBySource[sourceID] = scans(2)
        link(store, ["art-1"])
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.selectedArtifactID == "art-1")
        #expect(model.activeCitationID == nil)
    }

    @Test func graphListFailureFailsTheLoad() async {
        enum Boom: Error { case boom }
        let store = makeStore()
        seedArtifact(store)
        store.listEvidenceGraphsError = Boom.boom
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.phase == .loadFailed)
    }

    @Test func stepperListsOnlyThisGraphsCitations() async {
        let store = makeStore()
        seedArtifact(store)
        seedSecondGraph(store)
        for (id, ref) in [("cit-a", "CIT-A"), ("cit-b", "CIT-B"), ("cit-c", "CIT-C")] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-0", locatorJSON: "{}", transcription: "",
                description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        store.observationsByGraph[graphID] = [occupationObservation(id: "obs-a", ref: "OBS-A", citationID: "cit-a")]
        var other = occupationObservation(id: "obs-b", ref: "OBS-B", citationID: "cit-b")
        other.subjectID = "sub-person-2"
        store.observationsByGraph["g-2"] = [other]

        let jones = makeModel(store: store)
        await jones.prepare()
        #expect(jones.listedCitations.map(\.citation.ref).sorted() == ["CIT-A", "CIT-B", "CIT-C"])
        #expect(jones.listedCount(for: "art-0") == 3)
        #expect(jones.citationsMeta == "3 citations")

        let smith = makeModel(store: store, graphID: "g-2", subjectID: "sub-person-2")
        await smith.prepare()
        #expect(smith.listedCitations.map(\.citation.ref).sorted() == ["CIT-A", "CIT-B", "CIT-C"])
    }

    @Test func emptyComposerHeadersShowNoCount() async {
        let model = makeModel(store: makeStore())
        await model.prepare()
        #expect(model.listedCitations.isEmpty)
        #expect(model.citationsMeta == nil)
        #expect(model.savedLineCount == 0)
        #expect(model.observationsMeta == nil)
    }

    @Test func firstObservationMovesANewCitationIntoTheGraph() async {
        let store = makeStore()
        seedArtifact(store)
        seedSecondGraph(store)
        let jones = makeModel(store: store)
        await jones.prepare()
        jones.beginPropertyDraft(subjectID: subjectID)
        jones.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        store.nextWriteEffects = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .citations, ids: [graphID])], lists: [.propertyUsage]
        )
        await jones.saveAuthoring()
        let created = jones.activeCitationID
        #expect(created != nil)
        #expect(jones.listedCitations.contains { $0.citation.id == created })

        let smith = makeModel(store: store, graphID: "g-2", subjectID: "sub-person-2")
        await smith.prepare()
        #expect(smith.listedCitations.contains { $0.id == created })
    }

    @Test func incompatibleSubjectClearsPropertyAndDisablesSave() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        store.recordedCalls = []
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        model.selectAuthoringSubject(eventID, field: .propertySubject)
        guard case .property(let draft) = model.authoring else {
            Issue.record("expected a property draft")
            return
        }
        #expect(draft.values.subjectID == eventID)
        #expect(draft.values.propertyID.isEmpty)
        #expect(draft.values.valueFields.valueText.isEmpty)
        #expect(model.authoringCanConfirm == false)
    }

    @Test func saveCitationOnNewAndSaved() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.transcription = "note"
        await model.fields.saveCitation()
        #expect(store.recordedCalls.contains { $0 == "createCitationWithObservations graph=\(graphID) observations=0" })
        #expect(model.activeCitationID != nil)
        store.recordedCalls = []
        model.transcription = "changed"
        await model.fields.saveCitation()
        #expect(store.recordedCalls.contains { $0.hasPrefix("updateCitation") })
        #expect(store.recordedCalls.contains { $0.hasPrefix("addObservations") } == false)
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitation") } == false)
    }

    @Test func concurrentFirstWritesShareOneCitation() async {
        let store = makeStore()
        store.createCitationDelayNanoseconds = 20_000_000
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        await model.saveAuthoring()
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "weaver"
        }
        await model.saveAuthoring()
        let creates = store.recordedCalls.filter { $0.hasPrefix("createCitationWithObservations") }
        #expect(creates.count == 1)
        #expect(creates.first == "createCitationWithObservations graph=\(graphID) observations=0")
        let adds = store.recordedCalls.filter { $0.hasPrefix("addObservationsToCitation") }
        #expect(adds.count == 2)
        #expect(model.activeCitationID != nil)
        #expect(model.observations.filter { $0.state == .saved }.count == 2)
    }

    @Test func menusDisabledWithUnsavedWorkEnabledWithPendingConnection() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.hasUnsavedDocumentWork == false)
        model.transcription = "dirty"
        #expect(model.hasUnsavedDocumentWork)
        let connect = makeModel(
            store: store,
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await connect.prepare()
        if case .bridge(let draft) = connect.authoring {
            #expect(draft.termID.isEmpty)
            #expect(draft.holdsLeave)
        } else {
            Issue.record("Connect opens a bridge draft")
        }
        #expect(connect.hasUnsavedDocumentWork)
        connect.mutateBridge { $0.termID = "term-witness" }
        #expect(connect.hasUnsavedDocumentWork)
        #expect(connect.shouldHoldLeave)
        #expect(connect.shouldHoldNavigation(.back))
    }

    @Test func leaveGuardHoldsDirtyEditedAndTouchedNotUntouchedOrEmpty() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.shouldHoldNavigation(.back) == false)
        model.transcription = "dirty"
        #expect(model.shouldHoldNavigation(.back))
        model.keepEditingAfterLeave()
        model.fields.resetBlank()
        model.beginAddObservation()
        #expect(model.shouldHoldNavigation(.back) == false)
        let connect = makeModel(
            store: store,
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await connect.prepare()
        #expect(connect.shouldHoldNavigation(.back))
        connect.discardAuthoring()
        #expect(connect.shouldHoldNavigation(.back) == false)
    }

    @Test func editPrepareKeepsRegionLocatorAndIsNotDirty() async {
        let store = makeStore()
        seedArtifact(store)
        let locatorJSON = RegionFixtures.locatorJSON(points: RegionFixtures.smallSquare)
        seedCitation(
            store,
            locatorJSON: locatorJSON,
            observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.fields.locator.hasRegion)
        #expect(model.fields.locator.region?.points.count == 4)
        #expect(model.fields.isDirty == false)
        #expect(model.hasUnsavedDocumentWork == false)
        #expect(model.shouldHoldNavigation(.back) == false)
    }

    @Test func editSavedCitationRegionMarksDirty() async {
        let store = makeStore()
        seedArtifact(store)
        let locatorJSON = RegionFixtures.locatorJSON(points: RegionFixtures.smallSquare, page: 1)
        seedCitation(store, locatorJSON: locatorJSON)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.fields.isDirty == false)

        let moved = ArtifactRegionDraft(
            kind: .freeform,
            points: [
                CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.45, y: 0.1),
                CGPoint(x: 0.4, y: 0.4), CGPoint(x: 0.1, y: 0.4),
            ]
        )
        #expect(model.commitViewerRegion(moved))
        #expect(model.fields.locator.page == 1)
        #expect(model.fields.locator.region?.points[1] == CGPoint(x: 0.45, y: 0.1))
        #expect(model.fields.isDirty)
        #expect(model.canSaveCitation)
    }

    @Test func newCitationClearsThePreviousLocator() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, locatorJSON: RegionFixtures.locatorJSON(points: RegionFixtures.smallSquare))
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.fields.locator.hasRegion)
        model.selectCitation(nil)
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == nil)
        #expect(model.fields.locator.isArtifactOnly)
        #expect(model.fields.isDirty == false)
    }

    @Test func formLayoutFollowsWidthClassAndTabOrder() {
        #expect(CitationComposerColumnLayout(.regular) == .panel)
        #expect(CitationComposerColumnLayout(.wide) == .side)
        #expect(CitationFormFocus.order(.side) == [.label, .transcription])
        #expect(CitationFormFocus.order(.panel) == [.transcription, .label])
    }

    @Test func menuRowReadsOwnPage() {
        func text(pageLabel: String, _ json: String) -> String {
            CitationStepMenuRow.locatorText(pageLabel: pageLabel, locator: CitationLocatorDraft.decode(json))
        }
        let region = L10n.string(L10n.CitationComposer.menuRegion)
        func joined(_ parts: String...) -> String { parts.joined(separator: " · ") }
        let page2 = #"{"version":1,"selectors":[{"type":"page","artifact_page":2}]}"#
        let page40 = #"{"version":1,"selectors":[{"type":"page","artifact_page":40}]}"#
        #expect(text(pageLabel: "2", page2) == joined(CitationLineDisplay.printedPage("2"), CitationLineDisplay.filePage(2)))
        #expect(text(pageLabel: "", page40) == CitationLineDisplay.filePage(40))
        #expect(
            text(pageLabel: "23", RegionFixtures.locatorJSON(points: RegionFixtures.smallSquare, page: 37))
                == joined(CitationLineDisplay.printedPage("23"), CitationLineDisplay.filePage(37), region)
        )
        #expect(text(pageLabel: "", #"{"version":1,"selectors":[{"type":"artifact"}]}"#) == "")
        // The locator's own page_label is not read: the Citation's Page value is the printed page.
        #expect(text(pageLabel: "", #"{"version":1,"selectors":[{"type":"page","page_label":"15"}]}"#) == "")
    }

    // MARK: Citation metadata (S15-56)

    private let pageField = catalogMetadataField("f-page", label: "Page", key: "page")
    private let columnField = catalogMetadataField("f-column", label: "Column", key: "column")
    private let publishedIn = catalogMetadataField("f-published", label: "Published in", key: "published_in")
    private let provider = catalogMetadataField("f-provider", label: "Provider", key: "provider")
    private var citationOwner: MetadataOwner { MetadataOwner(level: .citation, id: "cit-1") }

    /// A store whose Citation cit-1 holds no own values, inherits Published in and Provider from its
    /// Source and Page and Column from its graph, listed with that board.
    private func metadataStore() -> FakeStore {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        store.fieldsByProject[projectDir] = [pageField, columnField, publishedIn, provider]
        store.metadataByOwner[citationOwner] = inheritedBoard()
        return store
    }

    /// Puts the composer place on screen, so its Citation list reloads on a write instead of going
    /// stale: a test that settles writes then sees what the write's own reads did.
    private func showComposerPlace(_ model: CitationComposerModel) {
        model.session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, subjectId: subjectID,
            artifactId: "art-0", sourceSurface: .citationComposer
        ))
    }

    private func inheritedBoard(own: [String: String] = [:]) -> [CatalogMetadataEntry] {
        let fromGraph = CatalogInheritedMetadataValue(displayText: "2", mark: nil, level: .graph)
        let fromSource = CatalogInheritedMetadataValue(displayText: "Calder Gazette", mark: nil, level: .source)
        return [pageField, columnField, publishedIn, provider].enumerated().map { index, field in
            catalogMetadataEntry(
                field, own[field.id] ?? "", suggested: true, order: Int32(index),
                inherited: [pageField, columnField].contains(field) ? fromGraph : fromSource,
                staysWithoutValue: true
            )
        }
    }

    /// AC-1.1, AC-1.2: the sheet saves on its own with the Citation's stored columns, never the form's.
    @Test func metadataSheetSavesOnItsOwn() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        showComposerPlace(model)
        await model.prepare()
        #expect(model.metadataCount == L10n.CitationComposer.metadataCountInherited(4))

        model.citationDescription = "typed, not saved"
        model.requestEditMetadata()
        let sheet = try #require(model.metadataSheet)
        #expect(model.presented == .metadata(sheet))
        let board = sheet.board
        _ = await board.add(fieldID: pageField.id, valueText: "2")
        _ = await board.add(fieldID: columnField.id, valueText: "4")
        #expect(sheet.host.isChanged)
        #expect(model.hasUnsavedDocumentWork)

        // The engine's rows after the write: two own values, the Source's two still inherited.
        let fromSource = CatalogInheritedMetadataValue(displayText: "Calder Gazette", mark: nil, level: .source)
        store.metadataWriteResults[citationOwner] = [
            catalogMetadataEntry(pageField, "2"), catalogMetadataEntry(columnField, "4"),
            catalogMetadataEntry(publishedIn, suggested: true, inherited: fromSource, staysWithoutValue: true),
            catalogMetadataEntry(provider, suggested: true, inherited: fromSource, staysWithoutValue: true),
        ]
        store.nextWriteEffects = CatalogWriteEffects(
            evidenceGraphs: [graphID],
            reads: [CatalogWriteEffectsRead(read: .citationBoards, ids: [graphID])]
        )
        #expect(await sheet.save())
        #expect(model.presented == nil)
        let draft = try #require(store.updateCitationMetadata.last ?? nil)
        #expect(Set(draft.values.map(\.fieldID)) == [pageField.id, columnField.id])
        #expect(store.recordedCalls.contains { $0.hasPrefix("updateCitation citationID=cit-1") })
        // The saved columns, not the form's typed Label.
        #expect(store.citationsByID["cit-1"]?.description == "")
        #expect(model.citationDescription == "typed, not saved")
        #expect(model.fields.isDirty)

        // The write's own citation_boards read reloads the list: no reload is asked for here.
        await model.session.settleWrites()
        #expect(model.metadataCount == L10n.CitationComposer.metadataCount(own: 2, inherited: 2))
        #expect(model.hasUnsavedDocumentWork)  // the Label is still unsaved
    }

    /// T-7: each row Save in the Citation metadata sheet re-reads the board against its draft.
    @Test func citationMetadataSheetReReadsRequirementsWithTheDraft() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.requestEditMetadata()
        let sheet = try #require(model.metadataSheet)
        let before = store.draftMetadataBoardCalls.count
        _ = await sheet.board.add(fieldID: pageField.id, valueText: "2")
        #expect(store.draftMetadataBoardCalls.count == before + 1)
        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.level == .citation)
        #expect(call.owner == citationOwner)
        #expect(call.parents.isEmpty)
        #expect(call.metadata == sheet.host.draft)
        #expect(call.metadata != nil)
    }

    /// AC-1.5: a leave confirm over the changed sheet returns to it.
    @Test func leaveConfirmOverTheSheetReturnsToIt() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.requestEditMetadata()
        let sheet = try #require(model.metadataSheet)
        #expect(!model.hasUnsavedDocumentWork)
        _ = await sheet.board.add(fieldID: pageField.id, valueText: "2")
        #expect(model.shouldHoldLeave)

        model.pendingLeave = CitationComposerModel.PendingLeave()
        #expect(model.metadataSheet == nil)
        #expect(model.hasUnsavedDocumentWork)
        model.pendingLeave = nil
        #expect(model.metadataSheet === sheet)
        #expect(sheet.host.isChanged)
    }

    /// AC-1.3: a new Citation's line says what it inherits and its button is off until the first save.
    @Test func newCitationMetadataLine() async throws {
        let store = makeStore()
        seedArtifact(store)
        store.fieldsByProject[projectDir] = [pageField, columnField, publishedIn, provider]
        store.draftMetadataBoardEntries["art-0,\(graphID)/citation"] = inheritedBoard()
        let model = makeModel(store: store)
        await model.prepare()
        #expect(await waitUntil { model.draftMetadataRows != nil })
        #expect(model.activeCitationID == nil)
        #expect(model.metadataCount == L10n.CitationComposer.metadataInheritsNew(count: 4))
        #expect(model.metadataLineError == nil)
        #expect(!model.canEditMetadata)
        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.level == .citation)
        #expect(Set(call.parents) == [MetadataOwner(level: .graph, id: graphID), MetadataOwner(level: .artifact, id: "art-0")])
        #expect(call.owner == nil)
        #expect(call.metadata == nil)

        // During the first save the list does not hold the Citation yet: no error, no button.
        seedCitation(store, id: "cit-new")
        model.activeCitationID = "cit-new"
        #expect(model.metadataRows == nil)
        #expect(!model.canEditMetadata)
    }

    /// AC-1.3 after the first save, and D-12: while the first save runs the line has no error and no
    /// button; once it ends the line counts what the new Citation inherits and the button is on.
    @Test func newCitationLineAfterFirstSave() async throws {
        let store = makeStore()
        seedArtifact(store)
        store.fieldsByProject[projectDir] = [pageField, columnField, publishedIn, provider]
        store.draftMetadataBoardEntries["art-0,\(graphID)/citation"] = inheritedBoard()
        store.nextWriteEffects = CatalogWriteEffects(
            evidenceGraphs: [graphID],
            reads: [
                CatalogWriteEffectsRead(read: .citations, ids: [graphID]),
                CatalogWriteEffectsRead(read: .citationBoards, ids: [graphID]),
            ]
        )
        let model = makeModel(store: store)
        showComposerPlace(model)
        await model.prepare()
        model.transcription = "note"

        store.createCitationHold.isOn = true
        let saving = Task { @MainActor in await model.fields.saveCitation() }
        await store.createCitationHold.untilSuspended(1)
        #expect(model.context.isCreatingCitation)
        #expect(model.metadataLineError == nil)
        #expect(!model.canEditMetadata)

        // The Citation exists and is open, its list reload still running: the list lacks it, and the
        // line shows no error and no button.
        store.listCitationsHold.isOn = true
        store.createCitationHold.isOn = false
        store.createCitationHold.release()
        await store.listCitationsHold.untilSuspended(1)
        #expect(model.activeCitationID != nil)
        #expect(model.listedCitation(model.activeCitationID ?? "") == nil)
        #expect(model.metadataLineError == nil)
        #expect(!model.canEditMetadata)

        store.listCitationsHold.isOn = false
        store.listCitationsHold.release()
        _ = await saving.value
        await model.session.settleWrites()
        #expect(model.activeCitationID != nil)
        #expect(model.metadataLineError == nil)
        #expect(model.metadataCount == L10n.CitationComposer.metadataCountInherited(4))
        #expect(model.canEditMetadata)
    }

    /// A failed read of the Artifact's Citation list is the line's error, not a silent missing button.
    @Test func metadataLineListFailure() async throws {
        enum ListFailure: Error { case boom }
        let store = metadataStore()
        store.listCitationsByArtifactError = ListFailure.boom
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.metadataLineError == L10n.Errors.message(for: ListFailure.boom))
        #expect(!model.canEditMetadata)
    }

    /// A failed load of the new Artifact's first Citation leaves nothing open, so the line reads that
    /// Artifact's draft board, not the previous Artifact's.
    @Test func selectArtifactDraftReadAfterFailedLoad() async throws {
        enum LoadFailure: Error { case boom }
        let store = metadataStore()
        store.artifactsBySource[sourceID] = scans(2)
        store.draftMetadataBoardEntries["art-1,\(graphID)/citation"] = inheritedBoard()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let before = store.draftMetadataBoardCalls.count
        store.citationsByID["cit-2"] = CatalogCitation(
            id: "cit-2", ref: "CIT-2", artifactID: "art-1", locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        store.script.fail(CoreMethod.getCitation, with: LoadFailure.boom)
        // The graph's cache cannot answer for it, so the load reaches the store.
        store.listSubjectsError = LoadFailure.boom
        let graphHandle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(model.graphKey)
        graphHandle?.resetForInvalidation()
        model.requestSelectArtifact("art-1")
        await model.awaitIdentitySwitch()
        #expect(model.selectedArtifactID == "art-1")
        #expect(model.activeCitationID == nil)
        #expect(model.citationLoadError != nil)
        #expect(await waitUntil { model.draftMetadataRows != nil })
        #expect(store.draftMetadataBoardCalls.count == before + 1)
        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(Set(call.parents) == [MetadataOwner(level: .graph, id: graphID), MetadataOwner(level: .artifact, id: "art-1")])
        #expect(model.metadataCount == L10n.CitationComposer.metadataInheritsNew(count: 4))
    }

    /// Switching to an Artifact whose Citation opens reads no draft board: nothing would show it.
    @Test func selectArtifactSkipsDraftReadWhenACitationOpens() async throws {
        let store = metadataStore()
        store.artifactsBySource[sourceID] = scans(2)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let before = store.draftMetadataBoardCalls.count
        store.citationsByID["cit-2"] = CatalogCitation(
            id: "cit-2", ref: "CIT-2", artifactID: "art-1", locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        model.requestSelectArtifact("art-1")
        await model.awaitIdentitySwitch()
        #expect(model.selectedArtifactID == "art-1")
        #expect(model.activeCitationID == "cit-2")
        #expect(store.draftMetadataBoardCalls.count == before)
    }

    /// AC-1.6: a board that cannot be read is one error in place of the line.
    @Test func metadataLineFailure() async throws {
        let refusing = makeStore()
        seedArtifact(refusing)
        refusing.draftMetadataBoardError = catalogMetadataRefusal()
        let newModel = makeModel(store: refusing)
        await newModel.prepare()
        #expect(await waitUntil { newModel.draftMetadataFailure != nil })
        #expect(newModel.metadataLineError == L10n.string(L10n.CitationComposer.metadataBoardUnavailable))
        #expect(!newModel.canEditMetadata)

        // A Citation the Artifact's loaded list lacks.
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.metadataLineError == nil)
        store.citationsByID["cit-gone"] = store.citationsByID["cit-1"]
        model.activeCitationID = "cit-gone"
        #expect(model.metadataLineError == L10n.string(L10n.CitationComposer.metadataBoardUnavailable))
        #expect(!model.canEditMetadata)
    }

    /// The sheet's Cancel with nothing typed keeps the host unchanged; typing marks it changed.
    @Test func metadataSheetTracksChange() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.requestEditMetadata()
        let sheet = try #require(model.metadataSheet)
        #expect(!sheet.host.isChanged)
        #expect(!sheet.canSave)
        _ = await sheet.board.add(fieldID: pageField.id, valueText: "3")
        #expect(sheet.host.isChanged)
        #expect(sheet.canSave)
    }

    /// AC-1.5: text typed in a board row and not confirmed counts as a change: the sheet asks before
    /// it closes, Save is on, and Save stops with the unconfirmed-input message at the top.
    @Test func metadataSheetUnconfirmedInput() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.requestEditMetadata()
        let sheet = try #require(model.metadataSheet)
        #expect(!sheet.isDirty)
        sheet.board.setTyped(true, fieldID: pageField.id)
        #expect(!sheet.host.isChanged)
        #expect(sheet.isDirty)
        #expect(sheet.canSave)
        #expect(model.metadataSheetIsChanged)

        let opened = sheet.scroll.request
        #expect(!(await sheet.save()))
        #expect(sheet.saveError == sheet.board.unconfirmedInputMessage)
        #expect(sheet.scroll.request != opened)
        #expect(store.updateCitationMetadata.isEmpty)
    }

    @Test func newCitationFromTheObservationDialogClearsTheLocator() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, locatorJSON: RegionFixtures.locatorJSON(points: RegionFixtures.smallSquare))
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.selectCitation(nil)
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == nil)
        #expect(model.fields.locator.isArtifactOnly)
        guard case .property = model.authoring else {
            Issue.record("the observation dialog stays open")
            return
        }
    }

    @Test func pendingConnectionOnNewAndExisting() async {
        let store = makeStore()
        seedArtifact(store)
        let fresh = makeModel(
            store: store,
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await fresh.prepare()
        fresh.mutateBridge { $0.termID = "term-witness" }
        store.recordedCalls = []
        await fresh.saveAuthoring()
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations graph=\(graphID) observations=0") })
        #expect(store.recordedCalls.contains { call in
            call.hasPrefix("createCitedBridge citationID=") && call.contains("observations=3")
                && !call.contains("citationID=nil")
        })
        #expect(fresh.activeCitationID != nil)
    }

    @Test func savingABridgeAddsItsToastToTheWindowList() async {
        let store = makeStore()
        seedArtifact(store)
        let fresh = makeModel(
            store: store,
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await fresh.prepare()
        fresh.mutateBridge { $0.termID = "term-witness" }
        await fresh.saveAuthoring()
        let cards = fresh.session.toasts.cards
        #expect(cards == [ToastCard(
            .success, L10n.string(L10n.CitationComposer.bridgeSavedTitle), cards.first?.message
        )])
    }

    @Test func switchingCitationKeepsPendingConnection() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(
            store: store,
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await model.prepare()
        if case .bridge = model.authoring {} else {
            Issue.record("Connect opens one bridge draft")
        }
        model.selectCitation("cit-1")
        await model.awaitIdentitySwitch()
        #expect(model.pendingLeave == nil)
        #expect(model.activeCitationID == "cit-1")
        guard case .bridge(let draft) = model.authoring else {
            Issue.record("the bridge draft stays open")
            return
        }
        #expect(draft.endA == subjectID)
        #expect(draft.endB == eventID)
    }

    @Test func pendingLocationCanSaveWithoutTermAndIsNeverTouched() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(
            store: store,
            connectFrom: eventID,
            connectTo: placeID,
            bridge: "location"
        )
        await model.prepare()
        guard case .bridge(let draft) = model.authoring else {
            Issue.record("location connect opens a bridge draft")
            return
        }
        let pair = CitationComposerAuthoring.resolvePair(
            endA: draft.endA, endB: draft.endB, termID: "", vocabulary: model.vocabulary
        )
        guard case .ready(let ready) = pair else {
            Issue.record("event and place should be ready")
            return
        }
        #expect(ready.termProperty == nil)
        #expect(model.shouldHoldNavigation(.back))
        model.transcription = "dirty"
        #expect(model.shouldHoldNavigation(.back))
        store.recordedCalls = []
        await model.saveAuthoring()
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations graph=\(graphID) observations=0") })
        #expect(store.recordedCalls.contains { call in
            call.hasPrefix("createCitedBridge citationID=") && call.contains("observations=2")
                && !call.contains("citationID=nil")
        })
    }

    @Test func savedLocationExposesNoRoleCommands() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.connections.replaceSaved([
            ConnectionRow(
                id: UUID(),
                isPending: false,
                fromSubjectID: eventID,
                toSubjectID: placeID,
                fromLabel: "Birth",
                toLabel: "Boston",
                bridgeTypeKey: "location",
                bridgeID: "bridge-loc",
                bridgeRef: "CLO-1",
                sentence: "Birth in Boston",
                termProperty: nil,
                rolePersistedID: nil,
                rolePersistedRef: nil,
                roleTermID: "",
                roleBaselineTermID: nil,
                termTouched: false,
                isSaving: false,
                error: nil
            ),
        ])
        #expect(model.connections.rows[0].canCommitRole == false)
    }

    private func savedObservation(
        id: String, valueType: String, valueText: String = ""
    ) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: "OBS-\(id)", citationID: "cit-1", subjectID: subjectID,
            propertyID: "prop-\(valueType)", polarity: ObservationPolarity.positive.rawValue,
            valueText: valueText, valueInteger: nil, valueDateID: "", valueNameID: "", valueSubjectID: "",
            valueTermID: "", propertyKey: valueType, propertyLabel: valueType.capitalized,
            propertyValueType: valueType
        )
    }

    private func lineTexts(_ observations: [CatalogObservation], vocabulary: ObservationVocabulary) -> [String] {
        CitationComposerAuthoring.groups(
            observations: observations.map(ObservationRow.loaded(from:)),
            connections: [],
            vocabulary: vocabulary
        ).flatMap(\.lines).map(\.valueText)
    }

    @Test func savedLinesReadTheObservationValueDisplay() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        let vocabulary = model.vocabulary
        #expect(lineTexts([savedObservation(id: "d", valueType: "date")], vocabulary: vocabulary) == [""])
        #expect(lineTexts([savedObservation(id: "s", valueType: "subject")], vocabulary: vocabulary) == [""])
        #expect(
            lineTexts(
                [savedObservation(id: "p", valueType: "depiction", valueText: "Portrait")],
                vocabulary: vocabulary
            ) == ["Portrait"]
        )
        func canRead(_ value: Bool) -> CatalogObservation {
            canReadObservation(id: "cr", ref: "OBS-CR", citationID: "cit-1", value: value)
        }
        let yes = CitationComposerAuthoring.groups(
            observations: [ObservationRow.loaded(from: canRead(true))], connections: [], vocabulary: vocabulary
        ).flatMap(\.lines)
        let no = CitationComposerAuthoring.groups(
            observations: [ObservationRow.loaded(from: canRead(false))], connections: [], vocabulary: vocabulary
        ).flatMap(\.lines)
        #expect(yes.map(\.valueText) == [L10n.string(L10n.Properties.valueBooleanYes)])
        #expect(no.map(\.valueText) == [L10n.string(L10n.Properties.valueBooleanNo)])
        #expect(!yes[0].mono && !no[0].mono)
    }

    private func chooseProperty(_ model: CitationComposerModel, _ propertyID: String) {
        model.mutateProperty { model.applyObservationProperty(propertyID, values: &$0.values) }
    }

    private func draftValues(_ model: CitationComposerModel) -> ObservationRowValues? {
        guard case .property(let draft) = model.authoring else { return nil }
        return draft.values
    }

    @Test func booleanAnswerSavesOnlyOnceChosen() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        let offered = model.vocabulary.propertyOptions(
            forSubjectID: subjectID, capabilities: model.depictionCapabilities
        )
        #expect(offered.contains { $0.id == canReadPropertyID })
        chooseProperty(model, canReadPropertyID)
        #expect(draftValues(model)?.valueFields.valueBoolean == nil)
        #expect(!model.authoringCanConfirm)
        model.mutateProperty { $0.values.valueFields.valueBoolean = false }
        #expect(model.authoringCanConfirm)
        await model.saveAuthoring()
        #expect(store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations") || $0.hasPrefix("addObservationsToCitation") })
        let stored = store.observationsByGraph[graphID]?.filter { $0.propertyID == canReadPropertyID } ?? []
        #expect(stored.count == 1)
        #expect(stored.first?.valueBoolean == false)
        let line = model.subjectGroups.flatMap(\.lines).first { $0.label == "Can read" }
        #expect(line?.valueText == L10n.string(L10n.Properties.valueBooleanNo))
    }

    @Test func propertyChangeResetsOnlyWhenThePropertyChanges() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        chooseProperty(model, occupationPropertyID)
        model.mutateProperty { $0.values.polarity = ObservationPolarity.negative.rawValue }
        chooseProperty(model, canReadPropertyID)
        #expect(draftValues(model)?.valueFields.valueBoolean == nil)
        model.mutateProperty { $0.values.valueFields.valueBoolean = true }
        await model.saveAuthoring()
        let stored = store.observationsByGraph[graphID]?.filter { $0.propertyID == canReadPropertyID } ?? []
        #expect(stored.first?.polarity == ObservationPolarity.positive.rawValue)

        model.beginPropertyDraft(subjectID: subjectID)
        chooseProperty(model, canReadPropertyID)
        model.mutateProperty { $0.values.valueFields.valueBoolean = true }
        chooseProperty(model, occupationPropertyID)
        #expect(draftValues(model)?.valueFields.valueBoolean == nil)
        #expect(draftValues(model)?.valueFields.valueText == "")

        chooseProperty(model, canReadPropertyID)
        model.mutateProperty { $0.values.valueFields.valueBoolean = true }
        chooseProperty(model, canReadPropertyID)
        #expect(draftValues(model)?.valueFields.valueBoolean == true)
    }

    @Test func editingABooleanOpensOnItsAnswer() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [canReadObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1", value: true)])
        let model = makeModel(store: store, citationID: "cit-1", observationID: "obs-1")
        await model.prepare()
        guard case .property(let values, _, _) = model.editSession?.kind else {
            Issue.record("expected the edit dialog")
            return
        }
        #expect(values.valueFields.valueBoolean == true)
        #expect(model.observations[0].state == .saved)
        store.script.resetCalls()
        await model.saveEdit()
        #expect(store.script.calls(CoreMethod.updateObservation).isEmpty)
    }

    @Test func negativeIsOfferedByGoRule() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        let vocabulary = model.vocabulary
        #expect(!vocabulary.offersNegative(propertyID: canReadPropertyID))
        #expect(vocabulary.offersNegative(propertyID: occupationPropertyID))
        var bare = vocabulary
        bare.fields.valueTypeRules = []
        #expect(bare.offersNegative(propertyID: canReadPropertyID))

        let property = property(id: canReadPropertyID, key: "can_read", label: "Can read", valueType: "boolean")
        var row = ObservationRow.loaded(
            from: canReadObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1", value: true)
        )
        row.values.polarity = ObservationPolarity.negative.rawValue
        #expect(
            (try? row.values.observation(property: property, vocabulary: vocabulary).get())?.polarity
                == ObservationPolarity.positive.rawValue
        )
        #expect(
            (try? row.values.observation(property: property, vocabulary: bare).get())?.polarity
                == ObservationPolarity.negative.rawValue
        )
    }

    @Test func loadingBridgeEdgesYieldsOneConnectionAndKeepsExtraRole() async {
        let store = makeStore()
        seedArtifact(store)
        let bridge = subject(id: "bridge-1", typeID: participationTypeID, ref: "PTN-1", label: "")
        store.subjectsByGraph[graphID]?.append(bridge)
        store.subjectPositionsBySubject[bridge.id] = CatalogSubjectPosition(
            subjectID: bridge.id, gridX: 4, gridY: 0
        )
        seedCitation(
            store,
            observations: [
                edgeObservation(id: "e1", ref: "OBS-E1", subjectID: bridge.id, propertyID: personEdgePropertyID),
                edgeObservation(id: "e2", ref: "OBS-E2", subjectID: bridge.id, propertyID: eventEdgePropertyID),
                roleObservation(id: "r1", ref: "OBS-R1", subjectID: bridge.id, termID: "term-witness"),
                roleObservation(id: "r2", ref: "OBS-R2", subjectID: bridge.id, termID: "term-witness"),
            ]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.connections.rows.count == 1)
        #expect(model.connections.rows[0].bridgeRef == "PTN-1")
        #expect(model.observations.count == 1)
        #expect(model.observations[0].persistedRef == "OBS-R2")
        #expect(model.observations.contains { $0.propertyID == personEdgePropertyID } == false)
    }

    @Test func saveConnectionDoesNotAppendObservationRows() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(
            store: store,
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await model.prepare()
        model.mutateBridge { $0.termID = "term-witness" }
        let before = model.observations.count
        await model.saveAuthoring()
        #expect(model.observations.filter { $0.persistedID != nil }.count >= before)
        #expect(model.observations.count == before)
        #expect(model.vocabulary.graphSubjects.contains { $0.typeKey == "participation" })
    }

    @Test func roleChangeCallsUpdateOrAddAndHasNoDelete() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let connectionID = UUID()
        model.connections.replaceSaved([
            ConnectionRow(
                id: connectionID,
                isPending: false,
                fromSubjectID: subjectID,
                toSubjectID: eventID,
                fromLabel: "Margt.",
                toLabel: "Birth",
                bridgeTypeKey: "participation",
                bridgeID: "bridge-1",
                bridgeRef: "PTN-1",
                sentence: "sentence",
                termProperty: store.propertiesByProject[projectDir]!.first { $0.id == rolePropertyID },
                rolePersistedID: "role-1",
                rolePersistedRef: "OBS-ROLE",
                roleTermID: "term-witness",
                roleBaselineTermID: "term-witness",
                termTouched: false,
                isSaving: false,
                error: nil
            ),
        ])
        store.subjectsByGraph[graphID]?.append(
            subject(id: "bridge-1", typeID: participationTypeID, ref: "PTN-1", label: "")
        )
        store.observationsByGraph[graphID, default: []].append(
            roleObservation(id: "role-1", ref: "OBS-ROLE", subjectID: "bridge-1", termID: "term-witness")
        )
        model.connections.applyTerm(connectionID: connectionID, termID: "term-witness")
        #expect(model.connections.rows[0].canCommitRole == false)
        model.connections.applyTerm(connectionID: connectionID, termID: "term-other")
        store.script.resetCalls()
        await model.connections.commitRole(connectionID: connectionID)
        #expect(!store.script.calls(CoreMethod.updateObservation).isEmpty)
    }

    @Test func newPersonUsesComposerSlotAndReusesLandingColumn() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: "")
        model.beginNewSubject(typeKey: "person", field: .propertySubject)
        model.newSubjectDraft?.label = "Ada"
        store.recordedCalls = []
        await model.confirmNewSubject()
        #expect(model.landingColumn != nil)
        #expect(store.recordedCalls.contains { $0.hasPrefix("createSubject") && $0.contains("placement=") })
        let firstColumn = model.landingColumn
        model.beginPropertyDraft(subjectID: "")
        model.beginNewSubject(typeKey: "person", field: .propertySubject)
        model.newSubjectDraft?.label = "Ben"
        await model.confirmNewSubject()
        #expect(model.landingColumn == firstColumn)
    }

    @Test func newSubjectDisabledWhileGraphReloading() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.session.apply(CatalogWriteEffects(evidenceGraphs: [graphID]))
        #expect(model.isGraphReloading)
        model.beginAddObservation()
        model.beginNewSubject(typeKey: "person", field: .propertySubject)
        #expect(model.newSubjectDraft == nil)
    }

    @Test func twoQuickCitationSwitchesApplyOnlyLast() async {
        let store = makeStore()
        seedArtifact(store)
        store.citationsByID["cit-a"] = CatalogCitation(
            id: "cit-a", ref: "CIT-A", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "A", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        store.citationsByID["cit-b"] = CatalogCitation(
            id: "cit-b", ref: "CIT-B", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "B", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let model = makeModel(store: store)
        await model.prepare()
        model.selectCitation("cit-a")
        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-b")
        #expect(model.transcription == "B")
    }

    @Test func modalCitationSwitchUpdatesTheOpenCitationAndKeepsTheDraft() async {
        let store = makeStore()
        seedArtifact(store)
        store.citationsByID["cit-a"] = CatalogCitation(
            id: "cit-a", ref: "CIT-A", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "A", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        store.citationsByID["cit-b"] = CatalogCitation(
            id: "cit-b", ref: "CIT-B", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "B", description: "Schedule B", transcriptionUncertain: false, transcriptionNote: ""
        )
        let model = makeModel(store: store)
        await model.prepare()
        model.mutateProperty { $0.values.propertyID = occupationPropertyID }
        model.setAuthoringCitation("cit-b")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-b")
        #expect(model.authoringCitationID == "cit-b")
        #expect(model.transcription == "B")
        #expect(model.citationDescription == "Schedule B")
        guard case .property(let draft) = model.authoring else {
            Issue.record("the observation dialog stays open")
            return
        }
        #expect(draft.values.subjectID == subjectID)
        #expect(draft.values.propertyID == occupationPropertyID)
        model.selectCitation("cit-a")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-a")
        #expect(model.authoringCitationID == "cit-a")
        #expect(model.transcription == "A")
        guard case .property(let still) = model.authoring else {
            Issue.record("the page citation menu keeps the dialog open")
            return
        }
        #expect(still.values.subjectID == subjectID)
        #expect(store.script.calls(CoreMethod.getCitation).isEmpty)
    }

    @Test func dirtyCitationSwitchAsksAndKeepsTheDraft() async {
        let store = makeStore()
        seedArtifact(store)
        store.citationsByID["cit-a"] = CatalogCitation(
            id: "cit-a", ref: "CIT-A", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "A", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        store.citationsByID["cit-b"] = CatalogCitation(
            id: "cit-b", ref: "CIT-B", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "B", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty { $0.values.propertyID = occupationPropertyID }
        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        model.transcription = "unsaved note"
        model.selectCitation("cit-a")
        #expect(model.pendingLeave?.keepDraft == true)
        #expect(model.activeCitationID == "cit-b")
        #expect(model.transcription == "unsaved note")
        model.keepEditingAfterLeave()
        #expect(model.pendingLeave == nil)
        #expect(model.activeCitationID == "cit-b")
        #expect(model.transcription == "unsaved note")
        model.selectCitation("cit-a")
        model.discardLeaveChanges()
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-a")
        #expect(model.transcription == "A")
        #expect(model.fields.isDirty == false)
        guard case .property(let draft) = model.authoring else {
            Issue.record("discarding the citation edit keeps the observation draft")
            return
        }
        #expect(draft.values.subjectID == subjectID)
        #expect(draft.values.propertyID == occupationPropertyID)
    }

    @Test func savePropertyKeepsDirtyTranscription() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1", observationID: "")
        await model.prepare()
        #expect(model.editSession == nil)
        model.transcription = "edited before save"
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        await model.saveAuthoring()
        #expect(model.transcription == "edited before save")
        #expect(model.fields.isDirty)
        #expect(model.citationDescription == "")
    }

    /// T-18: the composer entry needs the location's graph, and an existing
    /// Citation read straight from the store names that graph.
    @Test func entryNeedsTheGraph() async {
        let location = WorkspaceLocation.citationComposer(
            sourceId: sourceID, graphId: graphID, subjectId: subjectID, artifactId: "art-0"
        )
        #expect(CitationComposerEntry(location: location)?.graphID == graphID)
        #expect(CitationComposerEntry(location: location)?.sourceID == sourceID)
        // Without a graph the location is the Source page, which is no entry.
        let bare = WorkspaceLocation(
            section: .sources, sourceId: sourceID, subjectId: subjectID, sourceSurface: .citationComposer
        )
        #expect(bare.sourceSurface == .page)
        #expect(CitationComposerEntry(location: bare) == nil)

        // A Citation on a file the Source no longer has is not in the cached
        // lists, so the composer reads it from the store, on its graph.
        let store = makeStore()
        seedArtifact(store)
        store.citationsByID["cit-gone"] = CatalogCitation(
            id: "cit-gone", ref: "CIT-9", artifactID: "art-gone",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let model = makeModel(store: store, citationID: "cit-gone")
        await model.prepare()
        #expect(store.script.calls(CoreMethod.getCitation).map { $0.arguments(as: String.self) } == ["cit-gone"])
    }

    @Test func connectEntryIgnoresLegacyTermAndGrid() throws {
        let json = """
        {
          "section":"sources",
          "sourceId":"\(sourceID)",
          "graphId":"\(graphID)",
          "connectFromSubjectId":"\(subjectID)",
          "connectToSubjectId":"\(eventID)",
          "connectBridgeTypeKey":"participation",
          "connectDisambiguationTermId":"term-witness",
          "connectGridX":2,
          "connectGridY":3,
          "sourceSurface":"citationComposer"
        }
        """
        let location = try JSONDecoder().decode(WorkspaceLocation.self, from: Data(json.utf8))
        let entry = CitationComposerEntry(location: location)
        #expect(entry == .connect(
            sourceID: sourceID,
            graphID: graphID,
            fromSubjectID: subjectID,
            toSubjectID: eventID,
            bridgeTypeKey: "participation"
        ))
    }

    @Test func missingCitationShowsNeutralLoadFailed() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store, citationID: "cit-gone")
        await model.prepare()
        #expect(model.phase == .loadFailed)
        #expect(model.loadFailureIsMissingCitation)
        #expect(model.loadError == L10n.string(L10n.CitationComposer.citationMissing))
    }

    @Test func missingSubjectFallsBackWithoutCompose() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store, subjectID: "sub-gone")
        await model.prepare()
        #expect(model.phase == .subjectMissing)
    }

    @Test func newSubjectOptionsComeFromPlaceableTypes() async throws {
        let store = makeStore()
        store.subjectTypePresentations = try goSubjectTypePresentations()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        let values = Set(model.subjectOptions.map(\.value))
        #expect(values.contains(CitationComposerModel.newSubjectPrefix + "person"))
        #expect(values.contains(CitationComposerModel.newSubjectPrefix + "event"))
        #expect(values.contains(CitationComposerModel.newSubjectPrefix + "place"))
        #expect(!values.contains(where: { $0.hasSuffix("participation") }))
        #expect(!values.contains(where: { $0.hasSuffix("relationship") }))
    }

    @Test func confirmCustomTermWritesTheTermAndClosesTheModal() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty { $0.values.propertyID = occupationPropertyID }
        model.beginAddCustomTerm(propertyID: occupationPropertyID)
        model.customTermDraft?.term.label = "Weaver"
        await model.confirmCustomTerm()
        #expect(model.customTermDraft == nil)
        if case .property(let draft) = model.authoring {
            #expect(draft.values.valueFields.valueTermID.isEmpty == false)
        } else {
            Issue.record("the term should land on the draft")
        }
        #expect(store.propertyTermsByProperty[occupationPropertyID]?.contains { $0.label == "Weaver" } == true)
    }

    /// AC-2.5: a term added to a term-valued Property rebuilds the vocabulary
    /// once and offers it; a write to an unrelated key rebuilds nothing.
    @Test func aTermWriteRebuildsTheVocabularyOnce() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        let session = model.session
        let termsKey = CatalogQueryKey.propertyTerms(project: session.projectKey, propertyId: rolePropertyID)
        let _: QueryHandle<[CatalogPropertyTerm]> = session.query(termsKey)
        _ = await session.readyValue(termsKey) as [CatalogPropertyTerm]?
        let id = DerivedValueID.observationVocabulary(graphID: graphID)
        _ = model.vocabulary
        _ = model.vocabulary
        let before = session.derivedBuildCount(id)
        #expect(before == 2)
        _ = model.vocabulary
        #expect(session.derivedBuildCount(id) == before)

        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty { $0.values.propertyID = rolePropertyID }
        model.beginAddCustomTerm(propertyID: rolePropertyID)
        model.customTermDraft?.term.label = "Weaver"
        store.nextWriteEffects = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .propertyTerms, ids: [rolePropertyID])]
        )
        await model.confirmCustomTerm()
        await session.settleWrites()
        let rebuilt = model.vocabulary
        #expect(session.derivedBuildCount(id) == before + 1)
        #expect(rebuilt.termsByPropertyID[rolePropertyID]?.contains { $0.label == "Weaver" } == true)
        _ = model.vocabulary
        #expect(session.derivedBuildCount(id) == before + 1)

        session.apply(CatalogWriteEffects(handles: ["unrelated"]))
        await session.settleWrites()
        _ = model.vocabulary
        #expect(session.derivedBuildCount(id) == before + 1)
    }

    /// T-10 (AC-1.4): a custom term reports `property_vocabulary` and its
    /// Property's `property_terms` read. That Property's term list reloads; no
    /// other term list, Source page or canvas does, and the draft keeps the term.
    @Test func customTermReloadsTermsAndKeepsTheDraft() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        let project = model.session.projectKey
        let ownKey = CatalogQueryKey.propertyTerms(project: project, propertyId: occupationPropertyID)
        let otherKey = CatalogQueryKey.propertyTerms(project: project, propertyId: rolePropertyID)
        let pageKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: sourceID)
        let canvasKey = CatalogQueryKey.evidenceGraph(project: project, graphId: graphID)
        let propertiesKey = CatalogQueryKey.propertiesWorkspace(project: project)
        model.session.setQueryValue(ownKey, value: [CatalogPropertyTerm]())
        model.session.setQueryValue(otherKey, value: [CatalogPropertyTerm]())
        model.session.setQueryValue(pageKey, value: CatalogSourceWorkspace(
            source: CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
            notes: [], metadata: [], artifacts: [], credibility: nil
        ))
        model.session.setQueryValue(canvasKey, value: EvidenceGraphRows(graphId: graphID))
        model.session.setQueryValue(propertiesKey, value: PropertiesSnapshot.empty)
        let propertiesBefore = store.script.calls(CoreMethod.getPropertiesWorkspace).count

        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty { $0.values.propertyID = occupationPropertyID }
        model.beginAddCustomTerm(propertyID: occupationPropertyID)
        model.customTermDraft?.term.label = "Cooper"
        store.nextWriteEffects = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .propertyTerms, ids: [occupationPropertyID])],
            lists: [.propertyVocabulary]
        )
        await model.confirmCustomTerm()
        await model.session.settleWrites()

        let own: QueryHandle<[CatalogPropertyTerm]> = try #require(model.session.queryHandle(ownKey))
        #expect(own.value?.contains { $0.label == "Cooper" } == true)
        let other: QueryHandle<[CatalogPropertyTerm]> = try #require(model.session.queryHandle(otherKey))
        #expect(!other.isStale)
        let page: QueryHandle<CatalogSourceWorkspace> = try #require(model.session.queryHandle(pageKey))
        #expect(!page.isStale)
        let canvas: QueryHandle<EvidenceGraphRows> = try #require(model.session.queryHandle(canvasKey))
        #expect(!canvas.isStale)
        let properties: QueryHandle<PropertiesSnapshot> = try #require(model.session.queryHandle(propertiesKey))
        #expect(properties.isStale || store.script.calls(CoreMethod.getPropertiesWorkspace).count > propertiesBefore)
        #expect(model.customTermDraft == nil)
        if case .property(let draft) = model.authoring {
            #expect(draft.values.valueFields.valueTermID.isEmpty == false)
        } else {
            Issue.record("the term should land on the draft")
        }
    }

    private func type(id: String, key: String, label: String, prefix: String) -> CatalogSubjectType {
        CatalogSubjectType(
            id: id, key: key, origin: "provenencia", label: label, description: "",
            refPrefix: prefix, candidateRefPrefix: "C" + prefix
        )
    }

    private func property(id: String, key: String, label: String, valueType: String) -> CatalogProperty {
        CatalogProperty(
            id: id, key: key, origin: "provenencia", label: label, description: "", valueType: valueType
        )
    }

    private func field(_ property: CatalogProperty, _ order: Int) -> CatalogSubjectTypeProperty {
        CatalogSubjectTypeProperty(property: property, sortOrder: order, locked: false)
    }

    private func subject(id: String, typeID: String, ref: String, label: String) -> CatalogSubject {
        CatalogSubject(
            id: id, ref: ref, sourceID: sourceID, subjectTypeID: typeID, label: label, description: ""
        )
    }

    private func occupationObservation(id: String, ref: String, citationID: String) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: ref, citationID: citationID, subjectID: subjectID,
            propertyID: occupationPropertyID, polarity: ObservationPolarity.positive.rawValue,
            valueText: "miller", valueInteger: nil, valueDateID: "", valueNameID: "", valueSubjectID: "",
            valueTermID: "", propertyKey: "occupation", propertyLabel: "Occupation",
            propertyValueType: "text"
        )
    }

    private func canReadObservation(
        id: String, ref: String, citationID: String, value: Bool
    ) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: ref, citationID: citationID, subjectID: subjectID,
            propertyID: canReadPropertyID, polarity: ObservationPolarity.positive.rawValue,
            valueText: "", valueInteger: nil, valueBoolean: value, valueDateID: "", valueNameID: "",
            valueSubjectID: "", valueTermID: "", propertyKey: "can_read", propertyLabel: "Can read",
            propertyValueType: "boolean"
        )
    }

    private func edgeObservation(
        id: String, ref: String, subjectID: String, propertyID: String
    ) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: ref, citationID: "cit-1", subjectID: subjectID, propertyID: propertyID,
            polarity: ObservationPolarity.positive.rawValue, valueText: "", valueInteger: nil,
            valueDateID: "", valueNameID: "", valueSubjectID: self.subjectID, valueTermID: "",
            propertyKey: storeKey(propertyID), propertyLabel: "edge", propertyValueType: "subject"
        )
    }

    private func roleObservation(id: String, ref: String, subjectID: String, termID: String) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: ref, citationID: "cit-1", subjectID: subjectID, propertyID: rolePropertyID,
            polarity: ObservationPolarity.positive.rawValue, valueText: "Witness", valueInteger: nil,
            valueDateID: "", valueNameID: "", valueSubjectID: "", valueTermID: termID, propertyKey: "role",
            propertyLabel: "Role", propertyValueType: "term"
        )
    }

    @Test func propertyAndBridgeShareTheAuthoringBox() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        if case .property = model.authoring {} else {
            Issue.record("expected a property draft")
        }
        model.beginBridgeDraft(endA: subjectID, endB: eventID, termID: "", origin: .blank)
        if case .bridge(let draft) = model.authoring {
            #expect(draft.endA == subjectID)
            #expect(draft.termID.isEmpty)
        } else {
            Issue.record("expected a bridge draft")
        }
        if case .property = model.authoring {
            Issue.record("property draft should have been replaced")
        }
    }

    @Test func savedBridgeIsListedUnderBothEnds() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let bridgeID = "018f0000-0000-7000-8000-000000000001"
        model.connections.replaceSaved([
            ConnectionRow(
                id: UUID(),
                isPending: false,
                fromSubjectID: subjectID,
                toSubjectID: eventID,
                fromLabel: "Margt.",
                toLabel: "Birth",
                bridgeTypeKey: "participation",
                bridgeID: bridgeID,
                bridgeRef: "CPT-1",
                sentence: "",
                termProperty: store.propertiesByProject[projectDir]!.first { $0.id == rolePropertyID },
                rolePersistedID: "obs-role",
                rolePersistedRef: "OBS-R",
                roleTermID: "term-witness",
                roleBaselineTermID: "term-witness",
                termTouched: false,
                isSaving: false
            ),
        ])
        let groups = model.subjectGroups
        let person = groups.first { $0.subjectID == subjectID }
        let event = groups.first { $0.subjectID == eventID }
        #expect(person?.lines.contains { $0.bridgeID == bridgeID } == true)
        #expect(event?.lines.contains { $0.bridgeID == bridgeID } == true)
        #expect(person?.lines.first?.body.contains("Birth") == true)
        model.beginEdit(line: person!.lines[0])
        if case .bridge(_, _, let termID, let editedID, _, _) = model.editSession?.kind {
            #expect(editedID == bridgeID)
            #expect(termID == "term-witness")
        } else {
            Issue.record("edit should open the one bridge")
        }
    }

    @Test func duplicateDoesNotWriteAndConfirmsADirtyDraft() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(
            store,
            observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let line = model.subjectGroups.flatMap(\.lines).first { $0.observationID == "obs-1" }
        #expect(line != nil)
        store.recordedCalls = []
        store.script.resetCalls()
        model.duplicate(line: line!)
        #expect(store.recordedCalls.isEmpty && store.script.allCalls.isEmpty)
        if case .property(let draft) = model.authoring {
            #expect(draft.isDuplicate)
            #expect(draft.values.valueFields.valueText == "miller")
        } else {
            Issue.record("duplicate should open a property draft")
        }
        model.mutateProperty { $0.values.valueFields.valueText = "changed" }
        model.duplicate(line: line!)
        #expect(model.pendingLeave != nil)
        if case .property(let draft) = model.authoring {
            #expect(draft.values.valueFields.valueText == "changed")
        }
        model.discardLeaveChanges()
        if case .property(let draft) = model.authoring {
            #expect(draft.values.valueFields.valueText == "miller")
        } else {
            Issue.record("confirm should replace the dirty draft")
        }
    }

    @Test func connectSeedsAnEmptyRole() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(
            store: store,
            citationID: "cit-1",
            connectFrom: subjectID,
            connectTo: eventID,
            bridge: "participation"
        )
        await model.prepare()
        if case .bridge(let draft) = model.authoring {
            #expect(draft.endA == subjectID)
            #expect(draft.endB == eventID)
            #expect(draft.termID.isEmpty)
            #expect(draft.origin == .graph)
            #expect(
                CitationAuthoringNavigation.initialBridgeFocus(
                    endA: draft.endA,
                    endB: draft.endB,
                    hasTermField: true,
                    termID: draft.termID
                ) == .term
            )
        } else {
            Issue.record("Connect should open a bridge draft")
        }
    }

    @Test func personAndPlaceCannotSave() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        let pair = CitationComposerAuthoring.resolvePair(
            endA: subjectID,
            endB: placeID,
            termID: "",
            vocabulary: model.vocabulary
        )
        guard case .refused = pair else {
            Issue.record("person and place should be refused, got \(pair)")
            return
        }
    }

    @Test func saveKeepsTheSubject() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        await model.saveAuthoring()
        if case .property(let draft) = model.authoring {
            #expect(draft.values.subjectID == subjectID)
            #expect(draft.values.propertyID.isEmpty)
            #expect(draft.values.valueFields.valueText.isEmpty)
            #expect(draft.holdsLeave == false)
        } else {
            Issue.record("the box should stay open on the subject")
        }
    }

    // MARK: term keys honour the term's origin

    private func termVocabulary(
        propertyKey: String, terms: [(key: String, label: String, origin: String)], endTypeKey: String,
        endLabels: (a: String, b: String) = ("a", "b")
    ) -> ObservationVocabulary {
        let property = CatalogProperty(
            id: "p-\(propertyKey)", key: propertyKey, origin: CatalogOrigin.provenencia, label: propertyKey,
            description: "", valueType: "term"
        )
        func end(_ id: String, _ label: String) -> ObservationVocabulary.Subject {
            .init(id: id, label: label, ref: id, typeID: "t", typeKey: endTypeKey)
        }
        var vocabulary = ObservationVocabulary.empty
        vocabulary.propertiesByID = [property.id: property]
        vocabulary.subjectsByID = ["a": end("a", endLabels.a), "b": end("b", endLabels.b)]
        vocabulary.connectRules = CatalogConnectRule.productMatrix
        vocabulary.termsByPropertyID[property.id] = terms.map {
            CatalogPropertyTerm(
                id: "term-\($0.origin)-\($0.key)", propertyID: property.id, key: $0.key,
                origin: $0.origin, label: $0.label, description: ""
            )
        }
        return vocabulary
    }

    private func savedRow(
        termProperty: CatalogProperty?, termID: String, bridgeTypeKey: String
    ) -> ConnectionRow {
        ConnectionRow(
            id: UUID(), isPending: false, fromSubjectID: "a", toSubjectID: "b", fromLabel: "", toLabel: "",
            bridgeTypeKey: bridgeTypeKey, bridgeID: "bridge-1", sentence: "", termProperty: termProperty,
            roleTermID: termID, termTouched: false, isSaving: false
        )
    }

    private func placeLines(
        key: String, label: String, ends: (a: String, b: String), termID: String? = nil
    ) -> (a: CitationSavedLine?, b: CitationSavedLine?) {
        let vocabulary = termVocabulary(
            propertyKey: "place_relationship_type",
            terms: [(key: key, label: label, origin: CatalogOrigin.provenencia)],
            endTypeKey: "place", endLabels: ends
        )
        let row = savedRow(
            termProperty: vocabulary.propertiesByID["p-place_relationship_type"],
            termID: termID ?? "term-provenencia-\(key)",
            bridgeTypeKey: EvidenceBridgeKind.placeRelationship.rawValue
        )
        let groups = CitationComposerAuthoring.groups(observations: [], connections: [row], vocabulary: vocabulary)
        func line(_ id: String) -> CitationSavedLine? { groups.first { $0.subjectID == id }?.lines.first }
        return (line("a"), line("b"))
    }

    @Test func placeRelationshipRowsReadFromEachEnd() {
        let partOf = placeLines(key: "part_of", label: "Part of", ends: ("Calgary", "Alberta"))
        #expect(partOf.a?.label == L10n.string(L10n.PropertyTerm.placeRelationshipPartOf))
        #expect(partOf.a?.valueText == "Alberta")
        #expect(partOf.b?.label == L10n.string(L10n.CitationComposer.containsWord))
        #expect(partOf.b?.valueText == "Calgary")
        let succeeded = placeLines(key: "succeeded_by", label: "Succeeded by", ends: ("Old Town", "New Town"))
        #expect(succeeded.a?.label == L10n.string(L10n.PropertyTerm.placeRelationshipSucceededBy))
        #expect(succeeded.a?.valueText == "New Town")
        #expect(succeeded.b?.label == L10n.string(L10n.CitationComposer.succeededWord))
        #expect(succeeded.b?.valueText == "Old Town")
        let bare = placeLines(key: "part_of", label: "Part of", ends: ("Calgary", "Alberta"), termID: "")
        #expect(bare.a?.label == L10n.string(L10n.CitationComposer.bridgeKindPlace))
        #expect(bare.b?.label == L10n.string(L10n.CitationComposer.bridgeKindPlace))
    }

    @Test func placeTermWordingKeepsTheBoxWording() {
        func ready(_ key: String, _ label: String) -> CitationReadyBridge? {
            readyBridge(
                termVocabulary(
                    propertyKey: "place_relationship_type",
                    terms: [(key: key, label: label, origin: CatalogOrigin.provenencia)],
                    endTypeKey: "place"
                ),
                termID: "term-provenencia-\(key)"
            )
        }
        let partOf = ready("part_of", "Part of")
        #expect(partOf?.endATitle == L10n.string(L10n.CitationComposer.partEnd))
        #expect(partOf?.endBTitle == L10n.string(L10n.CitationComposer.wholeEnd))
        #expect(partOf?.reading == L10n.EvidenceGraph.bridgeSentencePlacePartOf(part: "a", whole: "b"))
        let succeeded = ready("succeeded_by", "Succeeded by")
        #expect(succeeded?.endATitle == L10n.string(L10n.CitationComposer.earlierPlace))
        #expect(succeeded?.endBTitle == L10n.string(L10n.CitationComposer.laterPlace))
        #expect(succeeded?.reading == L10n.EvidenceGraph.bridgeSentencePlaceSucceededBy(earlier: "a", later: "b"))
        func term(_ key: String, _ label: String) -> CatalogPropertyTerm {
            CatalogPropertyTerm(
                id: "t", propertyID: "p", key: key, origin: CatalogOrigin.provenencia, label: label, description: ""
            )
        }
        let place = CatalogProperty(
            id: "p", key: "place_relationship_type", origin: CatalogOrigin.provenencia, label: "", description: "",
            valueType: "term"
        )
        let role = CatalogProperty(
            id: "p", key: "role", origin: CatalogOrigin.provenencia, label: "", description: "", valueType: "term"
        )
        #expect(CitationBridgeSentence.displayLabel(term("part_of", "Part of"), property: place)
            == L10n.string(L10n.CitationComposer.placeTermPartOf))
        #expect(CitationBridgeSentence.displayLabel(term("succeeded_by", "Succeeded by"), property: place)
            == L10n.string(L10n.CitationComposer.placeTermSucceededBy))
        #expect(CitationBridgeSentence.displayLabel(term("child", "Child"), property: role) == "child")
    }

    private func readyBridge(_ vocabulary: ObservationVocabulary, termID: String) -> CitationReadyBridge? {
        guard case .ready(let ready) = CitationComposerAuthoring.resolvePair(
            endA: "a", endB: "b", termID: termID, vocabulary: vocabulary
        ) else { return nil }
        return ready
    }

    @Test func aProductTermsInverseIsNeverAResearchersTerm() {
        let vocabulary = termVocabulary(
            propertyKey: "relationship_type",
            terms: [
                (key: "parent", label: "Parent", origin: CatalogOrigin.provenencia),
                (key: "child", label: "Kid", origin: CatalogOrigin.user),
            ],
            endTypeKey: "person"
        )
        let ready = readyBridge(vocabulary, termID: "term-provenencia-parent")
        #expect(ready?.endBTitle == "Parent")
        let theirs = termVocabulary(
            propertyKey: "relationship_type",
            terms: [
                (key: "parent", label: "Mine", origin: CatalogOrigin.user),
                (key: "child", label: "Child", origin: CatalogOrigin.provenencia),
            ],
            endTypeKey: "person"
        )
        #expect(readyBridge(theirs, termID: "term-user-parent")?.endBTitle == "Mine")
        let product = termVocabulary(
            propertyKey: "relationship_type",
            terms: [
                (key: "parent", label: "Parent", origin: CatalogOrigin.provenencia),
                (key: "child", label: "Child", origin: CatalogOrigin.provenencia),
            ],
            endTypeKey: "person"
        )
        #expect(readyBridge(product, termID: "term-provenencia-parent")?.endBTitle == "Child")
    }

    @Test func relationshipReadingMatchesTheCard() {
        func reading(_ key: String, _ origin: String, _ label: String) -> String? {
            let vocabulary = termVocabulary(
                propertyKey: "relationship_type",
                terms: [(key: key, label: label, origin: origin)],
                endTypeKey: "person"
            )
            return readyBridge(vocabulary, termID: "term-\(origin)-\(key)")?.reading
        }
        func card(_ key: String, _ term: String) -> String {
            ConnectionSentenceRegistry.sentence(
                kind: .relationship, endpointA: "a", endpointB: "b", term: term, termKey: key
            )
        }
        let spouse = L10n.string(L10n.PropertyTerm.relationshipSpouse)
        #expect(reading("spouse", CatalogOrigin.provenencia, "Spouse") == card("spouse", spouse))
        let parent = L10n.string(L10n.PropertyTerm.relationshipParent)
        #expect(reading("parent", CatalogOrigin.provenencia, "Parent") == card("parent", parent))
        #expect(reading("spouse", CatalogOrigin.user, "Partner") == L10n.EvidenceGraph.bridgeSummaryRelationship(
            person: "a", type: "partner", related: "b"
        ))
    }

    @Test func productTermsReadTheirLocalizedNameOnEveryRow() {
        let parentName = L10n.string(L10n.PropertyTerm.relationshipParent)
        let childName = L10n.string(L10n.PropertyTerm.relationshipChild)
        let witnessName = L10n.string(L10n.PropertyTerm.roleWitness)
        func vocabulary(
            _ propertyKey: String, _ terms: [(key: String, label: String, origin: String)], b: String
        ) -> ObservationVocabulary {
            var vocabulary = termVocabulary(propertyKey: propertyKey, terms: terms, endTypeKey: "person")
            vocabulary.subjectsByID["b"] = .init(id: "b", label: "b", ref: "b", typeID: "t", typeKey: b)
            return vocabulary
        }
        let relationship = vocabulary(
            "relationship_type",
            [(key: "parent", label: "Catalog words", origin: CatalogOrigin.provenencia),
             (key: "child", label: "Kid words", origin: CatalogOrigin.provenencia)],
            b: "person"
        )
        let ready = readyBridge(relationship, termID: "term-provenencia-parent")
        #expect(ready?.endATitle == parentName && ready?.endBTitle == childName)
        let row = savedRow(
            termProperty: relationship.propertiesByID["p-relationship_type"],
            termID: "term-provenencia-parent", bridgeTypeKey: EvidenceBridgeKind.relationship.rawValue
        )
        let groups = CitationComposerAuthoring.groups(observations: [], connections: [row], vocabulary: relationship)
        func line(_ id: String) -> CitationSavedLine? { groups.first { $0.subjectID == id }?.lines.first }
        #expect(line("a")?.label == L10n.CitationComposer.termOf(parentName))
        #expect(line("b")?.label == L10n.CitationComposer.termOf(childName))
        let participation = vocabulary(
            "role", [(key: "witness", label: "Catalog words", origin: CatalogOrigin.provenencia)], b: "event"
        )
        let role = savedRow(
            termProperty: participation.propertiesByID["p-role"],
            termID: "term-provenencia-witness", bridgeTypeKey: EvidenceBridgeKind.participation.rawValue
        )
        let roleGroups = CitationComposerAuthoring.groups(observations: [], connections: [role], vocabulary: participation)
        func roleLine(_ id: String) -> CitationSavedLine? { roleGroups.first { $0.subjectID == id }?.lines.first }
        #expect(roleLine("a")?.label == L10n.CitationComposer.roleIn(witnessName))
        #expect(roleLine("b")?.label == witnessName)
        let reading = readyBridge(participation, termID: "term-provenencia-witness")?.reading
        #expect(reading?.localizedCaseInsensitiveContains(witnessName) == true)
        #expect(reading?.contains("Catalog words") == false)
        let witness = CatalogPropertyTerm(
            id: "t", propertyID: "p-role", key: "witness", origin: CatalogOrigin.provenencia,
            label: "Catalog words", description: ""
        )
        #expect(
            CitationBridgeSentence.displayLabel(witness, property: participation.propertiesByID["p-role"])
                == witnessName.localizedLowercase
        )
        let theirs = vocabulary(
            "relationship_type",
            [(key: "parent", label: "Mine", origin: CatalogOrigin.user)],
            b: "person"
        )
        #expect(readyBridge(theirs, termID: "term-user-parent")?.endATitle == "Mine")
    }

    @Test func theBoxSaysIsTheBeforeARelationshipTerm() throws {
        let vocabulary = termVocabulary(
            propertyKey: "relationship_type",
            terms: [(key: "parent", label: "Parent", origin: CatalogOrigin.provenencia)],
            endTypeKey: "person"
        )
        let ready = try #require(readyBridge(vocabulary, termID: "term-provenencia-parent"))
        let box = CitationBridgeSentence(
            ready: ready,
            terms: [],
            termID: .constant(""),
            canSwap: false,
            onSwap: {},
            onAddTerm: {}
        )
        let words = box.pieces.compactMap { piece -> String? in
            if case .word(let text, _, _) = piece { return text }
            return nil
        }
        #expect(words.contains("is the"))
    }

    @Test func stepperOrderMatchesPosition() {
        func listed(_ ref: String, page: Int?, top: Double?) -> CatalogListedCitation {
            let points = top.map {
                [CGPoint(x: 0.1, y: $0), CGPoint(x: 0.4, y: $0), CGPoint(x: 0.4, y: $0 + 0.2), CGPoint(x: 0.1, y: $0 + 0.2)]
            }
            let json = points.map { RegionFixtures.locatorJSON(points: $0, page: page) }
                ?? (page.map { _ in RegionFixtures.locatorJSON(points: [], page: page) } ?? "")
            return CatalogListedCitation(
                citation: CatalogCitation(
                    id: "id-\(ref)", ref: ref, artifactID: "art", locatorJSON: json, transcription: "",
                    description: "", transcriptionUncertain: false, transcriptionNote: ""
                ),
                observationCount: 0
            )
        }
        let input = [
            listed("CIT-10", page: 2, top: 0.5),
            listed("CIT-2", page: 2, top: 0.5),
            listed("CIT-3", page: 2, top: 0.1),
            listed("CIT-4", page: 1, top: 0.9),
            listed("CIT-5", page: nil, top: nil),
            listed("CIT-1", page: nil, top: nil),
            listed("CIT-6", page: 2, top: nil),
        ]
        let refs = CitationComposerAuthoring.stepperOrder(input).map(\.citation.ref)
        #expect(refs == ["CIT-1", "CIT-5", "CIT-4", "CIT-6", "CIT-3", "CIT-2", "CIT-10"])
    }

    @Test func everyReadingMatchesTheCard() {
        var participation = termVocabulary(
            propertyKey: "role", terms: [(key: "witness", label: "Witness", origin: CatalogOrigin.provenencia)],
            endTypeKey: "person", endLabels: (a: "Alice", b: "The wedding")
        )
        participation.subjectsByID["b"] = .init(
            id: "b", label: "The wedding", ref: "b", typeID: "t", typeKey: "event", eventTypeKey: "marriage"
        )
        #expect(
            readyBridge(participation, termID: "term-provenencia-witness")?.reading
                == ConnectionSentenceRegistry.sentence(
                    kind: .participation,
                    endpointA: "Alice",
                    endpointB: "The wedding",
                    term: L10n.string(L10n.PropertyTerm.roleWitness),
                    termKey: "witness",
                    eventType: "marriage"
                )
        )
        var location = termVocabulary(
            propertyKey: "role", terms: [], endTypeKey: "event", endLabels: (a: "The wedding", b: "Leeds")
        )
        location.subjectsByID["b"] = .init(id: "b", label: "Leeds", ref: "b", typeID: "t", typeKey: "place")
        #expect(
            readyBridge(location, termID: "")?.reading
                == ConnectionSentenceRegistry.sentence(
                    kind: .location, endpointA: "The wedding", endpointB: "Leeds", term: nil
                )
        )
    }

    @Test func aResearchersPlaceTermKeyedPartOfKeepsItsOwnLabel() {
        let theirs = CatalogPropertyTerm(
            id: "t", propertyID: "p", key: "part_of", origin: CatalogOrigin.user, label: "Inside of", description: ""
        )
        let vocabulary = termVocabulary(
            propertyKey: "place_relationship_type",
            terms: [(key: "part_of", label: "Inside of", origin: CatalogOrigin.user)],
            endTypeKey: "place"
        )
        let property = vocabulary.propertiesByID["p-place_relationship_type"]
        #expect(CitationBridgeSentence.displayLabel(theirs, property: nil) == "inside of")
        #expect(CitationBridgeSentence.displayLabel(theirs, property: property) == "inside of")
        var product = theirs
        product.origin = CatalogOrigin.provenencia
        #expect(
            CitationBridgeSentence.displayLabel(product, property: property)
                == L10n.string(L10n.CitationComposer.placeTermPartOf)
        )
        let ready = readyBridge(vocabulary, termID: "term-user-part_of")
        #expect(ready?.endATitle == "Inside of" && ready?.reading == nil)
        let row = savedRow(
            termProperty: property, termID: "term-user-part_of",
            bridgeTypeKey: EvidenceBridgeKind.placeRelationship.rawValue
        )
        let groups = CitationComposerAuthoring.groups(observations: [], connections: [row], vocabulary: vocabulary)
        #expect(groups.count == 2)
        for group in groups { #expect(group.lines.first?.label == "Inside of") }
    }

    @Test func steppingWithDirtyCitationFieldsAsks() async {
        let store = makeStore()
        seedArtifact(store)
        store.artifactsBySource[sourceID]?.append(
            CatalogArtifact(
                id: "art-1",
                ref: "ART-1",
                sourceID: sourceID,
                fileID: "file-1",
                label: "Scan 2",
                description: "",
                file: CatalogFileRef(
                    id: "file-1",
                    relPath: "objects/file-1.pdf",
                    originalFilename: "scan-2.pdf",
                    mediaType: "application/pdf",
                    byteSize: 10
                )
            )
        )
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.transcription = "unsaved"
        model.requestSelectArtifact("art-1")
        #expect(model.pendingLeave != nil)
        #expect(model.activeCitationID == "cit-1")
        model.keepEditingAfterLeave()
        #expect(model.pendingLeave == nil)
        #expect(model.transcription == "unsaved")
    }

    @Test func artifactSwitchShowsAFailedCitationLoad() async {
        let store = makeStore()
        seedArtifact(store)
        store.artifactsBySource[sourceID]?.append(
            CatalogArtifact(
                id: "art-1",
                ref: "ART-1",
                sourceID: sourceID,
                fileID: "file-1",
                label: "Scan 2",
                description: "",
                file: CatalogFileRef(
                    id: "file-1",
                    relPath: "objects/file-1.pdf",
                    originalFilename: "scan-2.pdf",
                    mediaType: "application/pdf",
                    byteSize: 10
                )
            )
        )
        seedCitation(store)
        store.citationsByID["cit-2"] = CatalogCitation(
            id: "cit-2",
            ref: "CIT-2",
            artifactID: "art-1",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "other",
            description: "",
            transcriptionUncertain: false,
            transcriptionNote: ""
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let listKey = CatalogQueryKey.citationsByArtifact(
            project: model.session.projectKey, graphId: graphID, artifactId: "art-1"
        )
        let _: QueryHandle<[CatalogListedCitation]> = model.session.query(listKey)
        _ = await model.session.readyValue(listKey) as [CatalogListedCitation]?

        // The Citation can no longer be fetched, and the graph's cache cannot answer for it.
        store.citationsByID["cit-2"] = nil
        store.listSubjectsError = ComposerLoadFailure()
        let graphHandle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(model.graphKey)
        graphHandle?.resetForInvalidation()

        model.requestSelectArtifact("art-1")
        let switched = await waitUntil { !model.isSwitchingCitation && model.selectedArtifactID == "art-1" }
        #expect(switched)
        #expect(model.citationLoadError != nil)
        #expect(model.fields.error == nil)
        #expect(model.activeCitationID == nil)
    }

    /// D-8: selecting an Artifact rewrites the current location's Artifact in
    /// place and keeps every other id and display field; nothing is pushed.
    @Test func selectingAnArtifactRewritesTheLocationInPlace() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store, citationID: "cit-1")
        let navigation = WorkspaceNavigation()
        let location = WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, subjectId: subjectID,
            citationId: "cit-1", artifactId: "art-0", observationId: "obs-1",
            sourceSurface: .citationComposer, ref: "CIT-1", title: "Ada", sourceTitle: "Census"
        )
        navigation.replaceCurrent(with: location)
        model.navigation = navigation

        model.activeCitationID = "cit-1"
        model.selectedArtifactID = "art-1"

        var expected = location
        expected.artifactId = "art-1"
        #expect(navigation.currentLocation == expected)
        #expect(navigation.currentLocation.observationId == "obs-1")
        #expect(navigation.currentLocation.title == "Ada")
        #expect(navigation.currentLocation.sourceTitle == "Census")
        #expect(CitationComposerEntry(location: expected)?.identityKey
            == CitationComposerEntry(location: location)?.identityKey)

        model.selectedArtifactID = nil
        #expect(navigation.currentLocation.artifactId == nil)
    }

    /// F-1: an Add property entry's remount key leaves out the Citation, so an Artifact switch
    /// (which clears the Citation from the location) keeps the composer mounted.
    @Test func switchingArtifactsFromAnAddPropertyOnACitationKeepsTheComposerMounted() async throws {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [])
        let model = makeModel(store: store, addPropertyOn: "cit-1")
        let navigation = WorkspaceNavigation()
        let location = WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, subjectId: subjectID,
            citationId: "cit-1", artifactId: "art-0", composerEntry: .addProperty,
            sourceSurface: .citationComposer
        )
        navigation.replaceCurrent(with: location)
        model.navigation = navigation

        model.activeCitationID = nil
        model.selectedArtifactID = "art-1"

        let after = try #require(CitationComposerEntry(location: navigation.currentLocation))
        #expect(after.identityKey == CitationComposerEntry(location: location)?.identityKey)
    }

    /// An Artifact switch that drops the open Citation (as selectArtifactAndLoad
    /// does before it sets the Artifact) clears the Citation's ids from the
    /// location; the display fields stay.
    @Test func switchingArtifactsAwayFromAnEditedCitationClearsItsIds() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store, citationID: "cit-1")
        let navigation = WorkspaceNavigation()
        let location = WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, subjectId: subjectID,
            citationId: "cit-1", artifactId: "art-0", observationId: "obs-1",
            sourceSurface: .citationComposer, ref: "CIT-1", title: "Ada", sourceTitle: "Census"
        )
        navigation.replaceCurrent(with: location)
        model.navigation = navigation

        model.activeCitationID = nil
        model.selectedArtifactID = "art-1"

        #expect(navigation.currentLocation.artifactId == "art-1")
        #expect(navigation.currentLocation.citationId == nil)
        #expect(navigation.currentLocation.observationId == nil)
        #expect(navigation.currentLocation.title == "Ada")
        #expect(navigation.currentLocation.ref == "CIT-1")
        #expect(navigation.currentLocation.sourceTitle == "Census")
    }

    @Test func lineRefreshShowsAFailedCitationLoad() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(
            store,
            observations: [occupationObservation(id: "obs-1", ref: "OBS-1", citationID: "cit-1")]
        )
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let rowCount = model.observationRows.rows.count
        #expect(rowCount == 1)

        let kept = store.citationsByID["cit-1"]
        store.citationsByID["cit-1"] = nil
        model.session.invalidate(
            .citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "art-0")
        )
        await model.refreshCitationLines()
        #expect(model.citationLoadError?.hasPrefix("Couldn't open CIT-1.") == true)
        #expect(model.fields.error == nil)
        #expect(model.observationRows.rows.count == rowCount)

        store.citationsByID["cit-1"] = kept
        model.session.invalidate(
            .citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "art-0")
        )
        await model.refreshCitationLines()
        #expect(model.citationLoadError == nil)
    }

    /// A Citation the composer never listed or loaded has no ref to name.
    @Test func loadFailureUnlistedIsUnnamed() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.selectCitation("cit-missing")
        await model.awaitIdentitySwitch()
        #expect(model.citationLoadError?.hasPrefix("Couldn't open this citation.") == true)
    }

    @Test func loadFailureLeavesFieldError() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.fields.error = "Couldn't save."
        store.citationsByID["cit-1"] = nil
        model.session.invalidate(
            .citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "art-0")
        )
        await model.refreshCitationLines()
        #expect(model.citationLoadError != nil)
        #expect(model.fields.error == "Couldn't save.")
    }

    @Test func newCitationClearsLoadFailure() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        store.citationsByID["cit-1"] = nil
        model.session.invalidate(
            .citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "art-0")
        )
        await model.refreshCitationLines()
        #expect(model.citationLoadError != nil)
        model.beginNewCitation()
        await model.awaitIdentitySwitch()
        #expect(model.citationLoadError == nil)
    }

    @Test func customTermReturnsToTheNewObservationDialog() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.beginAddCustomTerm(propertyID: occupationPropertyID)
        guard case .customTerm(_, let over) = model.presented else {
            Issue.record("custom term should open over the new observation")
            return
        }
        #expect(over == .authoring)
        model.customTermDraft?.term.label = "Weaver"
        model.cancelCustomTermDialog()
        #expect(model.presented == .authoring)
        #expect(model.customTermDraft == nil)
        if case .property = model.authoring {} else {
            Issue.record("the new observation draft should still be open")
        }
    }

    @Test func keepEditingRestoresACustomTermDraft() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty {
            $0.values.propertyID = occupationPropertyID
            $0.values.valueFields.valueText = "miller"
        }
        model.beginAddCustomTerm(propertyID: occupationPropertyID)
        model.customTermDraft?.term.label = "Weaver"
        #expect(model.shouldHoldNavigation(.back))
        guard case .leave(_, let returnTo) = model.presented,
              case .customTerm(let draft, .authoring) = returnTo
        else {
            Issue.record("leave should return to the custom term, got \(String(describing: model.presented))")
            return
        }
        #expect(draft.term.label == "Weaver")
        model.keepEditingAfterLeave()
        guard case .customTerm(let restored, .authoring) = model.presented else {
            Issue.record("keep editing should reopen the custom term")
            return
        }
        #expect(restored.term.label == "Weaver")
    }

    @Test func discardingLeaveDropsTheChildDialog() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.beginPropertyDraft(subjectID: subjectID)
        model.mutateProperty { $0.values.valueFields.valueText = "miller" }
        model.beginAddCustomTerm(propertyID: occupationPropertyID)
        model.customTermDraft?.term.label = "Weaver"
        #expect(model.shouldHoldNavigation(.back))
        model.discardLeaveChanges()
        #expect(model.presented == nil)
        #expect(model.customTermDraft == nil)
        #expect(model.authoring == .rest)
    }

    @Test func keepEditingRestoresTheEditDialog() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        model.mutateEdit { session in
            guard case .property(var values, let id, let ref) = session.kind else { return }
            values.valueFields.valueText = "changed"
            session.kind = .property(values: values, persistedID: id, persistedRef: ref)
        }
        #expect(model.shouldHoldNavigation(.back))
        guard case .leave(_, let returnTo) = model.presented else {
            Issue.record("leave should be showing")
            return
        }
        #expect(returnTo == .edit)
        model.keepEditingAfterLeave()
        #expect(model.presented == .edit)
        if case .property(let values, _, _) = model.editSession?.kind {
            #expect(values.valueFields.valueText == "changed")
        } else {
            Issue.record("the edit session should still hold the draft")
        }
    }

    @Test func newSubjectFromTheEditDialogSelectsIt() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        model.beginNewSubject(typeKey: "person", field: .propertySubject)
        guard case .newSubject(_, let over) = model.presented else {
            Issue.record("new subject should open over the edit dialog")
            return
        }
        #expect(over == .edit)
        model.newSubjectDraft?.label = "Ada"
        await model.confirmNewSubject()
        #expect(model.presented == .edit)
        #expect(model.authoring == .rest)
        guard case .property(let values, _, _) = model.editSession?.kind else {
            Issue.record("the edit dialog should still be a property observation")
            return
        }
        let created = store.subjectsByGraph[graphID]?.last
        #expect(values.subjectID == created?.id)
        #expect(values.subjectID != subjectID)
    }

    @Test func saveEditClosesTheDialog() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        model.mutateEdit { session in
            guard case .property(var values, let id, let ref) = session.kind else { return }
            values.valueFields.valueText = "changed"
            session.kind = .property(values: values, persistedID: id, persistedRef: ref)
        }
        store.script.resetCalls()
        await model.saveEdit()
        #expect(model.presented == nil)
        #expect(model.editSession == nil)
        #expect(store.script.calls(CoreMethod.updateObservation).map { $0.arguments(as: FakeUpdateObservationCall.self).observation.id } == ["obs-1"])
    }

    @Test func failedEditThenDiscardKeepsTheStoredLine() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        func line() -> CitationSavedLine? {
            CitationComposerAuthoring.groups(
                observations: model.observations, connections: [], vocabulary: model.vocabulary
            ).flatMap(\.lines).first
        }
        let before = line()
        #expect(before?.negative == false)
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        model.mutateEdit { session in
            guard case .property(var values, let id, let ref) = session.kind else { return }
            values.polarity = ObservationPolarity.negative.rawValue
            values.valueFields.valueText = "changed"
            session.kind = .property(values: values, persistedID: id, persistedRef: ref)
        }
        store.script.fail(CoreMethod.updateObservation, with: ComposerLoadFailure())
        await model.saveEdit()
        #expect(model.editSession?.error != nil)
        model.discardEdit()
        #expect(line()?.negative == false)
        #expect(line()?.valueText == before?.valueText)
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        guard case .property(let values, _, _) = model.editSession?.kind else {
            Issue.record("expected the edit dialog")
            return
        }
        #expect(values.polarity == ObservationPolarity.positive.rawValue)
        #expect(values.valueFields.valueText == "miller")
    }

    @Test func editingABooleanSavesTheNewAnswerPositive() async {
        let store = makeStore()
        seedArtifact(store)
        var seeded = canReadObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1", value: true)
        seeded.polarity = ObservationPolarity.negative.rawValue
        seedCitation(store, observations: [seeded])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        model.mutateEdit { session in
            guard case .property(var values, let id, let ref) = session.kind else { return }
            values.valueFields.valueBoolean = false
            session.kind = .property(values: values, persistedID: id, persistedRef: ref)
        }
        await model.saveEdit()
        let stored = store.observationsByGraph.values.flatMap { $0 }.first { $0.id == "obs-1" }
        #expect(stored?.valueBoolean == false)
        #expect(stored?.polarity == ObservationPolarity.positive.rawValue)
    }

    @Test func saveEditKeepsTheDialogWhenThePropertyIsMissing() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, observations: [occupationObservation(id: "obs-1", ref: "OBS-ABC", citationID: "cit-1")])
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.beginEdit(observationID: "obs-1", subjectID: subjectID))
        model.mutateEdit { session in
            guard case .property(var values, let id, let ref) = session.kind else { return }
            values.propertyID = "missing"
            session.kind = .property(values: values, persistedID: id, persistedRef: ref)
        }
        await model.saveEdit()
        #expect(model.presented == .edit)
        #expect(model.editSession?.error != nil)
        #expect(model.editSession?.isSaving == false)
    }

    private func storeKey(_ propertyID: String) -> String {
        switch propertyID {
        case personEdgePropertyID: return "person"
        case eventEdgePropertyID: return "event"
        case placeEdgePropertyID: return "place"
        default: return ""
        }
    }
}

@Suite
struct CitationAuthoringNavigationTests {
    @Test func propertyDraftWalksSubjectThenPropertyThenValue() {
        #expect(CitationAuthoringNavigation.next(after: .subject) == .property)
        #expect(CitationAuthoringNavigation.next(after: .property) == .value)
        #expect(CitationAuthoringNavigation.next(after: .value) == nil)
    }

    @Test func bridgeDraftWalksTheEndsAndStopsWhenThereIsNoTerm() {
        #expect(CitationAuthoringNavigation.next(after: .endA) == .endB)
        #expect(CitationAuthoringNavigation.next(after: .endB) == nil)
        #expect(CitationAuthoringNavigation.next(
            after: .endB,
            draftAfterCommit: CitationAuthoringDraftAfterCommit(bridgeHasTerm: true)
        ) == .term)
        #expect(CitationAuthoringNavigation.next(
            after: .term,
            draftAfterCommit: CitationAuthoringDraftAfterCommit(bridgeHasTerm: true)
        ) == nil)
    }

    @Test func creatingASubjectDoesNotAdvance() {
        #expect(CitationAuthoringNavigation.shouldAdvance("sub-1"))
        #expect(!CitationAuthoringNavigation.shouldAdvance(""))
        #expect(!CitationAuthoringNavigation.shouldAdvance("  "))
        #expect(!CitationAuthoringNavigation.shouldAdvance(CitationComposerModel.newSubjectPrefix + "person"))
    }

    @Test func tabAlwaysMovesToTheFieldAfterTheCommit() {
        let withTerm = CitationAuthoringDraftAfterCommit(bridgeHasTerm: true)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .subject, committed: "sub-1", via: .tab, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == .property)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .subject, committed: "sub-2", via: .tab, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == .property)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .property, committed: "prop-1", via: .tab, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == .value)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .property, committed: "prop-1", via: .click, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == nil)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .property, committed: "prop-1", via: .return, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == nil)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .endB, committed: "end-b", via: .tab, draftAfterCommit: withTerm
        ) == .term)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .endB, committed: "end-b", via: .tab, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == nil)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .value, committed: "kept", via: .tab, draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == nil)
        #expect(CitationAuthoringNavigation.tabDestination(
            from: .subject,
            committed: CitationComposerModel.newSubjectPrefix + "person",
            via: .tab,
            draftAfterCommit: CitationAuthoringDraftAfterCommit()
        ) == nil)
    }

    @Test func noArtifactsCalloutNamesTheGraphLinks() {
        #expect(L10n.string(L10n.CitationComposer.noArtifactsCallout)
            == "Every citation needs an artifact linked to this evidence graph. Add one on the Source page, or link an existing one from its card, then return here.")
    }
}

private struct ComposerLoadFailure: Error {}
