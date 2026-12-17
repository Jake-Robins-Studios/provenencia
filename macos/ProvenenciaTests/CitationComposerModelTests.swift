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

    /// Opens a new Citation on art-0, or the Citation `citationID`.
    private func makeModel(
        store: FakeStore,
        graphID: String? = nil,
        citationID: String? = nil,
        defaults: UserDefaults = .standard
    ) -> CitationComposerModel {
        let graphID = graphID ?? self.graphID
        let opening = WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID)
            .showingComposer(citationID: citationID, artifactID: "art-0")
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        // The composer is on screen, so its graph key reloads on a write instead of going stale.
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        return CitationComposerModel(
            sourceID: sourceID,
            graphID: graphID,
            opening: opening,
            session: session,
            store: store,
            userID: "user-1",
            defaults: defaults
        )
    }

    private func freshDefaults() -> UserDefaults {
        let name = "pv-composer-\(UUID().uuidString)"
        let suite = UserDefaults(suiteName: name)!
        suite.removePersistentDomain(forName: name)
        return suite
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

    private func opening(citationID: String?, artifactID: String = "art-0") -> WorkspaceLocation {
        WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID)
            .showingComposer(citationID: citationID, artifactID: artifactID)
    }

    private func blankLocation(artifactID: String = "art-0") -> WorkspaceLocation {
        WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: nil, artifactID: artifactID)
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
            sourceID: sourceID,
            graphID: graphID,
            opening: blankLocation(artifactID: artifactID),
            session: session,
            store: store,
            userID: "user-1"
        )
    }

    /// A location saved before the composer was a page of the graph opens as the same composer page.
    @Test func oldHistoryOpensWithoutLegacyCode() throws {
        let json = """
        {
          "section":"sources", "sourceId":"\(sourceID)", "graphId":"\(graphID)",
          "composerEntry":"addProperty", "connectFromSubjectId":"\(subjectID)",
          "connectToSubjectId":"\(eventID)", "connectBridgeTypeKey":"participation",
          "citationId":"c1", "artifactId":"art-1", "sourceSurface":"citationComposer"
        }
        """
        let location = try JSONDecoder().decode(WorkspaceLocation.self, from: Data(json.utf8))
        #expect(location.sourceSurface == .citationComposer)
        #expect(location.citationId == "c1")
        #expect(location.artifactId == "art-1")
        #expect(location.showingCards().sourceSurface == .graph)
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
        let model = makeModel(store: store, citationID: "cit-a")
        let navigation = try attach(model, at: WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: "cit-a", artifactID: "art-0"))
        await model.prepare()
        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-b")
        #expect(navigation.currentLocation.citationId == "cit-b")
    }

    /// T-5 (D-3, AC-2.1 - AC-2.4): a save returns to the graph from every entry; a failed save stays.
    @Test func saveReturnsToTheGraphFromEveryEntry() async throws {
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

        // The way back says so: one success toast naming the saved Citation's ref.
        let toast = model.session.toasts.entries
        #expect(toast.count == 1)
        #expect(toast.first?.tone == .success)
        #expect(!model.activeCitationRef.isEmpty)
        #expect(toast.first?.title == L10n.CitationComposer.savedToast(ref: model.activeCitationRef))

        // A provenance Citation link opens the Citation and saves back the same way.
        let linked = makeStore()
        seedArtifact(linked)
        seedCitation(linked, id: "cit-a")
        let edit = makeModel(store: linked, citationID: "cit-a")
        let editNav = try attach(edit, at: WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: "cit-a", artifactID: "art-0"))
        await edit.prepare()
        edit.fields.description = "changed"
        linked.recordedCalls = []
        await edit.saveCitation()
        #expect(linked.recordedCalls.contains { $0.hasPrefix("updateCitation") })
        #expect(editNav.currentLocation.sourceSurface == .graph)
        editNav.goBack()
        #expect(editNav.currentLocation.sourceSurface == .citationComposer)
        #expect(editNav.currentLocation.citationId == "cit-a")
        #expect(edit.session.toasts.entries.count == 1)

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
    }

    /// T-7 (D-10): `follow` is the only loader of a location the composer did not write.
    @Test func followIsTheOnlyLoader() async throws {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, id: "cit-1")
        seedCitation(store, id: "cit-2")
        let model = makeModel(store: store, citationID: "cit-1")
        let navigation = try attach(model, at: opening(citationID: "cit-1"))
        await model.prepare()
        #expect(model.activeCitationID == "cit-1")
        let entries = navigation.entryCount

        // The composer's own location names what is open: nothing loads, nothing is written.
        let reads = store.script.calls(CoreMethod.getCitation).count
        model.follow(location: navigation.currentLocation)
        await model.awaitIdentitySwitch()
        #expect(store.script.calls(CoreMethod.getCitation).count == reads)
        #expect(navigation.entryCount == entries)

        // Another Citation loads, and the entry then names it, in place.
        model.follow(location: opening(citationID: "cit-2"))
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-2")
        #expect(navigation.currentLocation.citationId == "cit-2")
        #expect(navigation.entryCount == entries)

        // An Artifact alone is a new Citation on it.
        model.follow(location: opening(citationID: nil))
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == nil)
        #expect(model.phase == .compose)

        // A Citation that is gone is the load-failed gate.
        model.follow(location: opening(citationID: "cit-missing"))
        await model.awaitIdentitySwitch()
        #expect(model.phase == .loadFailed)
        #expect(model.loadFailureIsMissingCitation)
    }

    /// T-8 (D-12, AC-1.3, AC-1.4): Done pushes the cards, keeping the entry; Back returns to the composer.
    @Test func doneGoesToTheCardsKeepingTheEntry() async throws {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store, id: "cit-1")
        let model = makeModel(store: store, citationID: "cit-1")
        let start = WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID, sourceTitle: "Census")
            .showingComposer(citationID: "cit-1", artifactID: "art-0")
        let navigation = try attach(model, at: start)
        await model.prepare()
        model.goToCards()
        let cards = navigation.currentLocation
        #expect(cards.sourceSurface == .graph)
        #expect(cards.sourceTitle == "Census")
        #expect(cards.artifactId == "art-0")
        navigation.goBack()
        #expect(navigation.currentLocation.sourceSurface == .citationComposer)
        #expect(navigation.currentLocation.citationId == "cit-1")
    }

    /// T-9 (D-11, AC-1.2, AC-1.6): each identity change writes the entry once, after it has resolved.
    @Test func switchAndCreateWriteOnceResolved() async throws {
        let store = makeStore()
        store.artifactsBySource[sourceID] = scans(2)
        for (id, artifact) in [("cit-1", "art-0"), ("cit-2", "art-0"), ("cit-5", "art-1")] {
            seedCitation(store, id: id)
            store.citationsByID[id]?.artifactID = artifact
        }
        let model = makeModel(store: store, citationID: "cit-1")
        let navigation = try attach(model, at: opening(citationID: "cit-1"))
        await model.prepare()
        let entries = navigation.entryCount

        model.selectCitation("cit-2")
        await model.awaitIdentitySwitch()
        #expect(navigation.currentLocation.citationId == "cit-2")

        model.session.setGraphCitations(
            EvidenceGraphCitationMemory().selecting(citationID: "cit-5", artifactID: "art-1"), for: graphID
        )
        model.requestSelectArtifact("art-1")
        await model.awaitIdentitySwitch()
        #expect(navigation.currentLocation.artifactId == "art-1")
        #expect(navigation.currentLocation.citationId == "cit-5")

        // Deleting the open Citation leaves its Artifact alone in the entry.
        await model.askDeleteCitation()
        await model.confirmPendingImpact()
        #expect(model.activeCitationID == nil)
        #expect(navigation.currentLocation.artifactId == "art-1")
        #expect(navigation.currentLocation.citationId == nil)
        #expect(navigation.entryCount == entries)

        // A new Citation, saved, names itself in the entry and then pushes the cards.
        model.transcription = "note"
        await model.saveCitation()
        let created = model.activeCitationID
        #expect(created != nil)
        #expect(navigation.currentLocation.sourceSurface == .graph)
        #expect(navigation.entryCount == entries + 1)
        navigation.goBack()
        #expect(navigation.currentLocation.citationId == created)
        #expect(navigation.currentLocation.artifactId == "art-1")
    }

    /// T-9 (D-11): a switch overtaken by a newer one writes nothing.
    @Test func anOvertakenSwitchWritesNothing() async throws {
        let store = makeStore()
        seedArtifact(store)
        for id in ["cit-1", "cit-2", "cit-3"] { seedCitation(store, id: id) }
        let model = makeModel(store: store, citationID: "cit-1")
        let navigation = try attach(model, at: opening(citationID: "cit-1"))
        await model.prepare()
        model.follow(location: opening(citationID: "cit-2"))
        model.follow(location: opening(citationID: "cit-3"))
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-3")
        #expect(navigation.currentLocation.citationId == "cit-3")
    }

    /// T-17 (D-9, AC-1.4): an Artifact switch opens the Citation remembered for it, else the first listed.
    @Test func pickersListOldestFirst() async {
        let store = makeStore()
        store.artifactsBySource[sourceID] = scans(2)
        for (id, ref, page) in [("cit-a", "CIT-Z", 3), ("cit-b", "CIT-B", 1)] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-1",
                locatorJSON: entryLocatorJSON(page: page),
                transcription: id, description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        // `cit-a` was made first but sits on locator page 3 with the later ref, `cit-b` on page 1: the list follows creation, not page or ref.
        store.listedPageLabels["cit-a"] = "3"
        store.listedPageLabels["cit-b"] = "1"
        let model = makeModel(store: store)
        await model.prepare()
        model.requestSelectArtifact("art-1")
        await model.awaitIdentitySwitch()
        #expect(model.listedCitations.map(\.citation.id) == ["cit-a", "cit-b"])
        #expect(model.activeCitationID == "cit-a")

        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        model.session.setGraphCitations(
            EvidenceGraphCitationMemory().selecting(citationID: "cit-b", artifactID: "art-1"), for: graphID
        )
        model.requestSelectArtifact("art-0")
        await model.awaitIdentitySwitch()
        model.requestSelectArtifact("art-1")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-b")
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
        // Locator pages run against creation order, so a page sort would reverse the list.
        for (id, ref, page) in [("cit-a", "CIT-A", 3), ("cit-b", "CIT-B", 2), ("cit-c", "CIT-C", 1)] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-0", locatorJSON: entryLocatorJSON(page: page), transcription: "",
                description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        store.observationsByGraph[graphID] = [occupationObservation(id: "obs-a", ref: "OBS-A", citationID: "cit-a")]
        var other = occupationObservation(id: "obs-b", ref: "OBS-B", citationID: "cit-b")
        other.subjectID = "sub-person-2"
        store.observationsByGraph["g-2"] = [other]

        let jones = makeModel(store: store)
        await jones.prepare()
        #expect(jones.listedCitations.map(\.citation.ref) == ["CIT-A", "CIT-B", "CIT-C"])
        #expect(jones.listedCount(for: "art-0") == 3)
        #expect(jones.citationsMeta == "3 citations")

        let smith = makeModel(store: store, graphID: "g-2")
        await smith.prepare()
        #expect(smith.listedCitations.map(\.citation.ref) == ["CIT-A", "CIT-B", "CIT-C"])
    }

    @Test func emptyComposerHeadersShowNoCount() async {
        let model = makeModel(store: makeStore())
        await model.prepare()
        #expect(model.listedCitations.isEmpty)
        #expect(model.citationsMeta == nil)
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

    /// T-7 (AC-1.7): the entry reports nothing for untouched or blank fields, and dirty for typing.
    @Test func entryIsDirtyOnlyWithChanges() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.unsavedEntry.state() == nil)
        model.transcription = "dirty"
        #expect(model.unsavedEntry.state() == .dirty)
        model.fields.resetBlank()
        #expect(model.unsavedEntry.state() == nil)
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
        #expect(model.unsavedEntry.state() == nil)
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
        #expect(model.setRegion(moved))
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

    private func liveHost(_ model: CitationComposerModel) -> LiveMetadataBoardHost? {
        if case .live(let host, _)? = model.metadataPanelBoard { host } else { nil }
    }

    /// T-5 (AC-1.2, D-2, D-3): the Metadata column saves each confirmed value on the Citation, and the
    /// count follows before any reload.
    @Test func metadataColumnSavesEachValue() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        showComposerPlace(model)
        await model.prepare()
        #expect(model.metadataCount == L10n.CitationComposer.metadataCountInherited(4))
        let board = try #require(model.metadataBoard)
        #expect(liveHost(model)?.owner == citationOwner)

        model.citationDescription = "typed, not saved"
        // The engine's rows after the write: Page is own, the rest still inherited.
        let fromGraph = CatalogInheritedMetadataValue(displayText: "2", mark: nil, level: .graph)
        let fromSource = CatalogInheritedMetadataValue(displayText: "Calder Gazette", mark: nil, level: .source)
        store.metadataWriteResults[citationOwner] = [
            catalogMetadataEntry(pageField, "14"),
            catalogMetadataEntry(columnField, suggested: true, inherited: fromGraph, staysWithoutValue: true),
            catalogMetadataEntry(publishedIn, suggested: true, inherited: fromSource, staysWithoutValue: true),
            catalogMetadataEntry(provider, suggested: true, inherited: fromSource, staysWithoutValue: true),
        ]
        _ = await board.add(fieldID: pageField.id, valueText: "14")
        #expect(store.setMetadataCalls.count == 1)
        #expect(store.setMetadataCalls.last?.owner == citationOwner)
        #expect(store.setMetadataCalls.last?.fieldID == pageField.id)
        // No reload has run: the write's rows are what the list holds.
        #expect(model.metadataCount == L10n.CitationComposer.metadataCount(own: 1, inherited: 3))
        #expect(model.listedCitation("cit-1")?.metadata.first?.valueText == "14")
        // The form's own text is not saved by it.
        #expect(store.citationsByID["cit-1"]?.description == "")
        #expect(model.fields.isDirty)

        // A reload that carries the rows the board showed keeps an edit begun since; other rows reset it.
        board.beginEdit(fieldID: pageField.id)
        #expect(board.editingFieldID == pageField.id)
        model.syncMetadataBoard()
        #expect(board.editingFieldID == pageField.id)
        let others = [catalogMetadataEntry(pageField, "15")]
        model.context.applyWrite(.empty, board: ("cit-1", others))
        model.syncMetadataBoard()
        #expect(board.editingFieldID == nil)

        // A reorder moves the cached rows before its reply settles.
        store.metadataWriteResults[citationOwner] = nil
        model.context.applyWrite(
            .empty,
            board: ("cit-1", [catalogMetadataEntry(pageField, "14", order: 0), catalogMetadataEntry(columnField, "4", order: 1)])
        )
        model.syncMetadataBoard()
        store.metadataByOwner[citationOwner] = model.metadataRows
        await board.moveSaved(from: IndexSet(integer: 1), to: 0)
        #expect(model.metadataRows?.map(\.field.id) == [columnField.id, pageField.id])
    }

    /// T-6 (AC-1.4, AC-1.6, D-4): the board follows the open Citation; a new Citation's is a draft that
    /// Save citation writes with it, and the new Citation's board is live with nothing left to ask.
    @Test func metadataBoardFollowsTheOpenCitation() async throws {
        let store = metadataStore()
        seedCitation(store, id: "cit-2")
        store.metadataByOwner[MetadataOwner(level: .citation, id: "cit-2")] = inheritedBoard()
        store.draftMetadataBoardEntries["art-0,\(graphID)/citation"] = inheritedBoard()
        let model = makeModel(store: store, citationID: "cit-1")
        let navigation = try attach(model, at: opening(citationID: "cit-1"))
        navigation.leaveCheck.work.add(.asked(model.unsavedEntry))
        navigation.leaveCheck.work.add(.asked(model.metadataUnsavedEntry))
        await model.prepare()
        #expect(liveHost(model)?.owner == citationOwner)

        model.selectCitation("cit-2")
        await model.awaitIdentitySwitch()
        #expect(liveHost(model)?.owner == MetadataOwner(level: .citation, id: "cit-2"))

        model.selectCitation(nil)
        await model.awaitIdentitySwitch()
        #expect(await waitUntil { if case .draft? = model.metadataPanelBoard { true } else { false } })
        let draftBoard = try #require(model.metadataBoard)
        #expect(model.metadataCount == L10n.CitationComposer.metadataCountInherited(4))
        _ = await draftBoard.add(fieldID: pageField.id, valueText: "3")
        #expect(model.metadataCount == L10n.CitationComposer.metadataCount(own: 1, inherited: 3))
        #expect(store.setMetadataCalls.isEmpty)

        model.transcription = "note"
        await model.saveCitation()
        let sent = try #require(store.script.calls(CoreMethod.createCitationWithObservations).last)
        let sentDraft = sent.arguments(as: (graphID: String, metadata: CatalogMetadataDraft?).self).metadata
        let draft = try #require(sentDraft)
        #expect(draft.values.map(\.fieldID) == [pageField.id])
        #expect(draft.values.first?.valueText == "3")
        let created = try #require(model.activeCitationID)
        #expect(liveHost(model)?.owner == MetadataOwner(level: .citation, id: created))
        #expect(model.metadataUnsavedEntry.state() == nil)
        // The leave asked nothing: the save went back to the cards.
        #expect(navigation.currentLocation.sourceSurface == .graph)
    }

    /// T-7 (AC-2.4, AC-2.5, D-8): the board joins the leave check. Discard builds it again; Show opens
    /// the Metadata panel at Regular; with no board there is nothing to ask.
    @Test func metadataBoardJoinsTheLeaveCheck() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1", defaults: freshDefaults())
        await model.prepare()
        let entry = model.metadataUnsavedEntry
        #expect(entry.state() == nil)
        #expect(entry.label() == L10n.string(L10n.CitationComposer.unsavedMetadata))

        let board = try #require(model.metadataBoard)
        board.setTyped(true, fieldID: pageField.id)
        #expect(entry.state() == .dirty)
        entry.discard()
        let rebuilt = try #require(model.metadataBoard)
        #expect(rebuilt !== board)
        #expect(entry.state() == nil)
        #expect(!rebuilt.hasUnconfirmedInput)

        #expect(model.regularPanel == .citation)
        let requested = model.metadataShowRequest
        entry.show()
        #expect(model.regularPanel == .metadata)
        #expect(model.metadataShowRequest == requested + 1)

        // The open Citation left the list: no board, nothing to ask.
        model.activeCitationID = "cit-gone"
        model.syncMetadataBoard()
        #expect(model.metadataBoard == nil)
        #expect(entry.state() == nil)
    }

    /// T-8 (AC-2.6): a new Citation stops its save on typing the board has not confirmed.
    @Test func newCitationStopsOnUnconfirmedMetadata() async throws {
        let store = makeStore()
        seedArtifact(store)
        store.fieldsByProject[projectDir] = [pageField, columnField, publishedIn, provider]
        store.draftMetadataBoardEntries["art-0,\(graphID)/citation"] = inheritedBoard()
        let model = makeModel(store: store)
        await model.prepare()
        #expect(await waitUntil { model.metadataBoard != nil })
        let board = try #require(model.metadataBoard)
        board.setTyped(true, fieldID: pageField.id)
        model.transcription = "note"
        await model.saveCitation()
        #expect(!store.recordedCalls.contains { $0.hasPrefix("createCitationWithObservations") })
        #expect(model.activeCitationID == nil)
        #expect(model.fields.error == board.unconfirmedInputMessage)
        #expect(model.fields.error != nil)
    }

    /// The panel that holds what stops a save or a leave is the one shown: a new Citation's unconfirmed
    /// metadata opens Metadata, and Keep editing on dirty fields opens the Citation panel.
    @Test func theStopShowsThePanelThatHoldsTheUnsavedWork() async throws {
        let store = makeStore()
        seedArtifact(store)
        store.fieldsByProject[projectDir] = [pageField, columnField, publishedIn, provider]
        store.draftMetadataBoardEntries["art-0,\(graphID)/citation"] = inheritedBoard()
        let model = makeModel(store: store, defaults: freshDefaults())
        await model.prepare()
        #expect(await waitUntil { model.metadataBoard != nil })
        #expect(model.regularPanel == .citation)
        let requested = model.metadataShowRequest
        try #require(model.metadataBoard).setTyped(true, fieldID: pageField.id)
        model.transcription = "note"
        await model.saveCitation()
        #expect(model.regularPanel == .metadata)
        #expect(model.metadataShowRequest == requested + 1)

        model.unsavedEntry.show()
        #expect(model.regularPanel == .citation)
    }

    /// T-10 (AC-2.1, AC-2.7, D-5): Regular opens the Citation panel first and remembers the open one.
    @Test func regularPanelIsRemembered() async throws {
        let store = metadataStore()
        let defaults = freshDefaults()
        let model = makeModel(store: store, citationID: "cit-1", defaults: defaults)
        #expect(model.regularPanel == .citation)
        model.openPanel(.metadata)
        #expect(model.regularPanel == .metadata)
        let again = makeModel(store: store, citationID: "cit-1", defaults: defaults)
        #expect(again.regularPanel == .metadata)
        again.openPanel(.citation)
        #expect(makeModel(store: store, citationID: "cit-1", defaults: defaults).regularPanel == .citation)
    }

    /// T-11 (AC-2.3, D-14): each rail's dot follows the closed panel's unconfirmed typing.
    @Test func railDotsFollowUnconfirmedTyping() async throws {
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        let board = try #require(model.metadataBoard)
        #expect(!model.metadataRailShowsDot)
        board.setTyped(true, fieldID: pageField.id)
        #expect(model.metadataRailShowsDot)
        board.setTyped(false, fieldID: pageField.id)
        #expect(!model.metadataRailShowsDot)

        #expect(!model.citationRailShowsDot)
        model.citationDescription = "typed"
        #expect(model.citationRailShowsDot)

        // A value confirmed into a new Citation's draft is not typing.
        let fresh = makeStore()
        seedArtifact(fresh)
        fresh.fieldsByProject[projectDir] = [pageField, columnField, publishedIn, provider]
        fresh.draftMetadataBoardEntries["art-0,\(graphID)/citation"] = inheritedBoard()
        let newModel = makeModel(store: fresh)
        await newModel.prepare()
        #expect(await waitUntil { newModel.metadataBoard != nil })
        _ = await newModel.metadataBoard?.add(fieldID: pageField.id, valueText: "3")
        #expect(!newModel.metadataRailShowsDot)
    }

    /// D-12: while the first save runs the panel has no error; once it ends the Citation's live board
    /// counts what the new Citation inherits.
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

        let createHold = store.script.hold(CoreMethod.createCitationWithObservations)
        createHold.isOn = true
        let saving = Task { @MainActor in await model.saveCitation() }
        await createHold.untilSuspended(1)
        #expect(model.context.isCreatingCitation)
        #expect(model.metadataColumnError == nil)

        // The Citation exists and is open, its list reload still running: the list lacks it, and the
        // line shows no error and no button.
        store.listCitationsHold.isOn = true
        createHold.isOn = false
        createHold.release()
        await store.listCitationsHold.untilSuspended(1)
        #expect(model.activeCitationID != nil)
        #expect(model.listedCitation(model.activeCitationID ?? "") == nil)
        #expect(model.metadataColumnError == nil)

        store.listCitationsHold.isOn = false
        store.listCitationsHold.release()
        _ = await saving.value
        await model.session.settleWrites()
        #expect(model.activeCitationID != nil)
        #expect(model.metadataColumnError == nil)
        #expect(model.metadataCount == L10n.CitationComposer.metadataCountInherited(4))
        #expect(liveHost(model)?.owner.id == model.activeCitationID)
    }

    /// A failed read of the Artifact's Citation list is the panel's error, not a silent missing button.
    @Test func metadataColumnListFailure() async throws {
        enum ListFailure: Error { case boom }
        let store = metadataStore()
        store.listCitationsByArtifactError = ListFailure.boom
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.metadataColumnError == L10n.Errors.message(for: ListFailure.boom))
    }

    /// A failed load of the new Artifact's first Citation leaves nothing open, so the panel reads that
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
        let listKey = CatalogQueryKey.citationsByArtifact(
            project: model.session.projectKey, graphId: graphID, artifactId: "art-1"
        )
        let _: QueryHandle<[CatalogListedCitation]> = model.session.query(listKey)
        _ = await model.session.readyValue(listKey) as [CatalogListedCitation]?
        // The Artifact's list cannot answer for it, so the load reaches the store.
        store.listCitationsByArtifactError = LoadFailure.boom
        model.session.invalidate(listKey)
        model.session.setGraphCitations(
            EvidenceGraphCitationMemory().selecting(citationID: "cit-2", artifactID: "art-1"), for: graphID
        )
        model.requestSelectArtifact("art-1")
        await model.awaitIdentitySwitch()
        #expect(model.selectedArtifactID == "art-1")
        #expect(model.activeCitationID == nil)
        #expect(model.citationLoadError != nil)
        #expect(await waitUntil { model.draftMetadataRows != nil })
        #expect(store.draftMetadataBoardCalls.count == before + 1)
        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(Set(call.parents) == [MetadataOwner(level: .graph, id: graphID), MetadataOwner(level: .artifact, id: "art-1")])
        #expect(model.metadataCount == L10n.CitationComposer.metadataCountInherited(4))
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

    /// AC-1.6: a board that cannot be read is one error in place of the board.
    @Test func metadataColumnFailure() async throws {
        let refusing = makeStore()
        seedArtifact(refusing)
        refusing.draftMetadataBoardError = catalogMetadataRefusal()
        let newModel = makeModel(store: refusing)
        await newModel.prepare()
        #expect(await waitUntil { newModel.draftMetadataFailure != nil })
        #expect(newModel.metadataColumnError == L10n.string(L10n.CitationComposer.metadataBoardUnavailable))

        // A Citation the Artifact's loaded list lacks.
        let store = metadataStore()
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        #expect(model.metadataColumnError == nil)
        store.citationsByID["cit-gone"] = store.citationsByID["cit-1"]
        model.activeCitationID = "cit-gone"
        #expect(model.metadataColumnError == L10n.string(L10n.CitationComposer.metadataBoardUnavailable))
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

    @Test func citationSwitchUpdatesTheOpenCitation() async {
        let store = makeStore()
        seedArtifact(store)
        for (id, ref, text, label) in [("cit-a", "CIT-A", "A", ""), ("cit-b", "CIT-B", "B", "Schedule B")] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-0",
                locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
                transcription: text, description: label, transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        let model = makeModel(store: store)
        await model.prepare()
        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-b")
        #expect(model.transcription == "B")
        #expect(model.citationDescription == "Schedule B")
        model.selectCitation("cit-a")
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-a")
        #expect(model.transcription == "A")
        #expect(store.script.calls(CoreMethod.getCitation).isEmpty)
    }

    /// Two Citations on art-0, `cit-a` and `cit-b`, for the tests of a stray write.
    private func seedTwoCitations(_ store: FakeStore) {
        seedArtifact(store)
        for (id, ref) in [("cit-a", "CIT-A"), ("cit-b", "CIT-B")] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-0",
                locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
                transcription: ref, description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
    }

    /// A location that changes while the first load runs is followed once it ends, not overwritten.
    @Test func aFollowDuringTheFirstLoadWins() async throws {
        let store = makeStore()
        seedTwoCitations(store)
        let model = makeModel(store: store, citationID: "cit-a")
        let navigation = try attach(
            model,
            at: WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: "cit-a", artifactID: "art-0")
        )
        let hold = store.listCitationsHold
        hold.isOn = true
        let preparing = Task { await model.prepare() }
        await hold.untilSuspended(1)
        let other = WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: "cit-b", artifactID: "art-0")
        navigation.go(to: other)
        model.follow(location: other)
        hold.isOn = false
        hold.release()
        await preparing.value
        await model.awaitIdentitySwitch()
        #expect(navigation.currentLocation.citationId == "cit-b")
        #expect(model.activeCitationID == "cit-b")
    }

    /// A switch cancelled as the page goes away writes nothing into the entry that is current then.
    @Test func aCancelledSwitchWritesNothing() async throws {
        let store = makeStore()
        seedTwoCitations(store)
        let model = makeModel(store: store)
        let navigation = try attach(
            model,
            at: WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: "cit-a", artifactID: "art-0")
        )
        await model.prepare()
        let before = navigation.currentLocation
        // The shown list is owed a reload, so the switch waits on the store before it writes.
        model.session.invalidate(.citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "art-0"))
        store.listCitationsHold.isOn = true
        model.selectCitation("cit-b")
        await store.listCitationsHold.untilSuspended(1)
        model.cancelIdentitySwitch()
        store.listCitationsHold.isOn = false
        store.listCitationsHold.release()
        for _ in 0..<50 { await Task.yield() }
        #expect(navigation.currentLocation == before)
    }

    /// T-2 (AC-1.1, AC-1.2, AC-1.4, AC-1.5): a dirty switch of Citation asks the window's check, which
    /// holds an in-place move; the entry names the open Citation until the switch runs.
    @Test func dirtyCitationSwitchAsks() async throws {
        let store = makeStore()
        seedArtifact(store)
        for (id, ref, text) in [("cit-a", "CIT-A", "A"), ("cit-b", "CIT-B", "B")] {
            store.citationsByID[id] = CatalogCitation(
                id: id, ref: ref, artifactID: "art-0",
                locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
                transcription: text, description: "", transcriptionUncertain: false, transcriptionNote: ""
            )
        }
        let model = makeModel(store: store)
        let navigation = try attach(model, at: blankLocation())
        navigation.leaveCheck.work.add(.asked(model.unsavedEntry))
        await model.prepare()
        model.selectCitation("cit-b")
        await model.awaitIdentitySwitch()
        #expect(navigation.currentLocation.citationId == "cit-b")
        let canGoBack = navigation.canGoBack
        model.transcription = "unsaved note"

        model.selectCitation("cit-a")
        #expect(navigation.leaveCheck.ask?.labels == [L10n.string(L10n.CitationComposer.unsavedChanges)])
        #expect(navigation.leaveCheck.held == .inPlace)
        #expect(model.activeCitationID == "cit-b")
        #expect(model.transcription == "unsaved note")
        #expect(navigation.currentLocation.citationId == "cit-b")
        navigation.leaveCheck.keepEditing(showing: true)
        #expect(navigation.leaveCheck.ask == nil)
        #expect(model.activeCitationID == "cit-b")
        #expect(model.transcription == "unsaved note")

        model.selectCitation("cit-a")
        navigation.leaveCheck.discard()
        await model.awaitIdentitySwitch()
        #expect(model.activeCitationID == "cit-a")
        #expect(model.transcription == "A")
        #expect(model.fields.isDirty == false)
        #expect(navigation.currentLocation.citationId == "cit-a")
        #expect(navigation.canGoBack == canGoBack)
    }

    /// T-4 (AC-2.1, D-1): a save in flight reports saving, so a leave waits for it with no question.
    @Test func aSaveInFlightHoldsTheLeave() async throws {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        showComposerPlace(model)
        await model.prepare()
        model.transcription = "note"
        let check = WorkspaceLeaveCheck.testing()
        check.work.add(.asked(model.unsavedEntry))
        #expect(model.unsavedEntry.state() == .dirty)

        let createHold = store.script.hold(CoreMethod.createCitationWithObservations)
        createHold.isOn = true
        let saving = Task { @MainActor in await model.saveCitation() }
        await createHold.untilSuspended(1)
        #expect(model.unsavedEntry.state() == .saving)
        var steps = 0
        #expect(check.hold(.back, step: { steps += 1 }))
        #expect(check.ask == nil)
        #expect(steps == 0)

        createHold.isOn = false
        createHold.release()
        _ = await saving.value
        #expect(model.unsavedEntry.state() == nil)
        #expect(await waitUntil { steps == 1 })
    }

    /// T-5 (AC-2.3, D-2): only a failed save reports a failed save; a delete error does not.
    @Test func entryReportsOnlyAFailedSave() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store)
        await model.prepare()
        model.selectedArtifactID = nil
        model.transcription = "note"
        #expect(!model.unsavedEntry.saveFailed())
        await model.fields.saveCitation()
        #expect(model.fields.saveFailed)
        #expect(model.unsavedEntry.saveFailed())
        model.fields.revert()
        #expect(!model.unsavedEntry.saveFailed())

        model.transcription = "again"
        model.fields.error = "x"
        #expect(!model.unsavedEntry.saveFailed())
        model.fields.revert()
        model.fields.error = "x"
        #expect(!model.unsavedEntry.saveFailed())
    }

    @Test func unlistedCitationReadsFromTheStore() async {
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

    @Test func missingCitationShowsNeutralLoadFailed() async {
        let store = makeStore()
        seedArtifact(store)
        let model = makeModel(store: store, citationID: "cit-gone")
        await model.prepare()
        #expect(model.phase == .loadFailed)
        #expect(model.loadFailureIsMissingCitation)
        #expect(model.loadError == L10n.string(L10n.CitationComposer.citationMissing))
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

    // MARK: term keys honour the term's origin

    /// T-3 (AC-1.6): a dirty switch of Artifact asks the window's check and keeps the page on Keep editing.
    @Test func steppingWithDirtyCitationFieldsAsks() async throws {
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
        let navigation = try attach(
            model, at: WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID).showingComposer(citationID: "cit-1", artifactID: "art-0")
        )
        navigation.leaveCheck.work.add(.asked(model.unsavedEntry))
        await model.prepare()
        model.transcription = "unsaved"
        model.requestSelectArtifact("art-1")
        #expect(navigation.leaveCheck.ask?.labels == [L10n.string(L10n.CitationComposer.unsavedChanges)])
        #expect(model.activeCitationID == "cit-1")
        navigation.leaveCheck.keepEditing(showing: true)
        #expect(navigation.leaveCheck.ask == nil)
        #expect(model.activeCitationID == "cit-1")
        #expect(model.selectedArtifactID == "art-0")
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

        // The Citation can no longer be fetched, and the Artifact's list cannot answer for it.
        store.citationsByID["cit-2"] = nil
        store.listCitationsByArtifactError = ComposerLoadFailure()
        model.session.invalidate(listKey)
        model.session.setGraphCitations(
            EvidenceGraphCitationMemory().selecting(citationID: "cit-2", artifactID: "art-1"), for: graphID
        )
        model.requestSelectArtifact("art-1")
        let switched = await waitUntil { !model.isSwitchingCitation && model.selectedArtifactID == "art-1" }
        #expect(switched)
        #expect(model.citationLoadError != nil)
        #expect(model.fields.error == nil)
        #expect(model.activeCitationID == nil)
    }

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
        model.selectCitation("cit-missing")
        await model.awaitIdentitySwitch()
        #expect(model.citationLoadError != nil)
        #expect(model.fields.error == "Couldn't save.")
    }

    @Test func newCitationClearsLoadFailure() async {
        let store = makeStore()
        seedArtifact(store)
        seedCitation(store)
        let model = makeModel(store: store, citationID: "cit-1")
        await model.prepare()
        model.selectCitation("cit-missing")
        await model.awaitIdentitySwitch()
        #expect(model.citationLoadError != nil)
        model.beginNewCitation()
        await model.awaitIdentitySwitch()
        #expect(model.citationLoadError == nil)
    }

    private func storeKey(_ propertyID: String) -> String {
        switch propertyID {
        case personEdgePropertyID: return "person"
        case eventEdgePropertyID: return "event"
        case placeEdgePropertyID: return "place"
        default: return ""
        }
    }

    @Test func formTabOrder() {
        #expect(CitationFormFocus.order == [.label, .transcription])
    }

    @Test func noArtifactsCalloutNamesTheGraphLinks() {
        #expect(L10n.string(L10n.CitationComposer.noArtifactsCallout)
            == "Every citation needs an artifact linked to this evidence graph. Add one on the Source page, or link an existing one from its card, then return here.")
    }
}

private struct ComposerLoadFailure: Error {}
