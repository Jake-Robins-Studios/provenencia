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

    private var name: CatalogProperty { entryName }
    private var occupation: CatalogProperty { entryOccupation }
    private var canRead: CatalogProperty { entryCanRead }
    private var age: CatalogProperty { entryAge }
    private let person = entryPerson
    private let event = entryEvent

    private func vocabulary(
        personProperties: [CatalogProperty]? = nil,
        connectRules: [CatalogConnectRule] = CatalogConnectRule.productMatrix
    ) -> ObservationVocabulary {
        personEventVocabulary(personProperties: personProperties, connectRules: connectRules)
    }

    private func labels(_ properties: [CatalogProperty]) -> [String] { properties.map(\.label) }

    // MARK: Row editors

    @Test func rowEditorsAndOptions() {
        #expect(ObservationValueEditor(PropertyValueType.text) == .text)
        #expect(ObservationValueEditor(PropertyValueType.integer) == .number)
        #expect(ObservationValueEditor(PropertyValueType.term) == .term)
        #expect(ObservationValueEditor(PropertyValueType.boolean) == .choice)
        #expect(ObservationValueEditor(PropertyValueType.date) == .sheet(.date))
        #expect(ObservationValueEditor(PropertyValueType.name) == .sheet(.name))
        #expect(ObservationValueEditor(PropertyValueType.depiction) == .sheet(.depiction))
        #expect(ObservationValueEditor(PropertyValueType.subject) == nil)

        // A name or a date is listed, after the unused ones; a picture only where the file takes a region.
        let options = vocabulary().propertyOptions(forSubjectID: person.id, capabilities: .none, used: ["prop-name"])
        #expect(labels(options) == ["Can read", "Occupation", "Name"])
        let likeness = property("prop-likeness", "likeness", "Likeness", "depiction")
        let withLikeness = vocabulary(personProperties: [entryName, entryOccupation, likeness])
        #expect(labels(withLikeness.propertyOptions(forSubjectID: person.id, capabilities: .none)) == ["Name", "Occupation"])
        let onPhoto = withLikeness.propertyOptions(
            forSubjectID: person.id, capabilities: ArtifactViewerKind.image.locatorCapabilities
        )
        #expect(labels(onPhoto) == ["Likeness", "Name", "Occupation"])
    }

    @Test func differsAsEditComparesWhatASaveWrites() {
        func values(_ edit: (inout ObservationRowValues) -> Void = { _ in }) -> ObservationRowValues {
            var row = ObservationRowValues(subjectID: person.id, propertyID: age.id)
            row.valueFields.valueText = "42"
            edit(&row)
            return row
        }
        let saved = values()
        #expect(!values { $0.valueFields.valueText = " 42 " }.differsAsEdit(from: saved))
        #expect(values { $0.valueFields.valueBoolean = false }.differsAsEdit(from: values { $0.valueFields.valueBoolean = true }))
        #expect(values { $0.isNegative = true }.differsAsEdit(from: saved))
        #expect(values { $0.valueFields.valueTermID = "b" }.differsAsEdit(from: values { $0.valueFields.valueTermID = "a" }))
        #expect(values { $0.valueFields.dateDraft.startYear = 1838 }.differsAsEdit(from: saved))
        #expect(values { $0.valueFields.nameDraft.form = "Hale" }.differsAsEdit(from: saved))
    }

    /// What counts as a changed value is what a save writes: no ids, no display flags.
    @Test func writtenComparesWhatASaveWrites() {
        let empty = ObservationRowValues(subjectID: person.id, propertyID: name.id)
        #expect(!empty.valueDiffers(from: empty) && !empty.differsAsEdit(from: empty))

        let parts = [
            CatalogNameValuePart(value: "John", type: "given"),
            CatalogNameValuePart(value: "Hale", type: "surname"),
        ]
        for saved in [
            entryObservation(
                id: "o1", citationID: "c1", subjectID: person.id, property: name,
                nameForm: "John Hale", nameParts: parts
            ),
            entryObservation(id: "o2", citationID: "c1", subjectID: person.id, property: name, nameForm: "John Hale"),
        ] {
            // Each read of the same Observation makes new part ids, and the two still read equal.
            let first = ObservationRowValues(saved: saved), second = ObservationRowValues(saved: saved)
            #expect(!first.valueDiffers(from: second) && !first.differsAsEdit(from: second))
            var typed = first
            typed.valueFields.nameDraft.form = "John H. Hale"
            #expect(typed.valueDiffers(from: second) && typed.differsAsEdit(from: second))
        }

        // A point date and a range read back as they were saved.
        let point = CatalogDateValueInput(kind: "point", qualifier: DateQualifier.about, startYear: 1838)
        let range = CatalogDateValueInput(kind: "range", startYear: 1838, startMonth: 3, endYear: 1840)
        for input in [point, range] {
            let saved = entryObservation(
                id: "o3", citationID: "c1", subjectID: person.id, property: entryBirthDate, date: input
            )
            let read = ObservationRowValues(saved: saved)
            #expect(read.valueFields.written.date == input)
            #expect(!read.differsAsEdit(from: ObservationRowValues(saved: saved)))
            var typed = read
            typed.valueFields.dateDraft.showAdvanced.toggle()
            #expect(!typed.differsAsEdit(from: read))
            typed.valueFields.dateDraft.startYear = 1839
            #expect(typed.differsAsEdit(from: read))
        }

        // A saved picture reads the same each time; a redrawn region differs.
        let picture = entryObservation(
            id: "o4", citationID: "c1", subjectID: person.id, property: entryLikeness, valueDepictionID: "dep-1",
            depiction: CatalogDepictionValue(
                regionJSON: entryLocatorJSON(page: 23, region: RegionFixtures.rectangle(0.2, 0.2, 0.6, 0.6)),
                imageRelPath: "objects/a.png"
            )
        )
        let firstRead = ObservationRowValues(saved: picture), secondRead = ObservationRowValues(saved: picture)
        #expect(firstRead.valueFields.written == secondRead.valueFields.written)
        #expect(!firstRead.differsAsEdit(from: secondRead))
        var redrawn = firstRead
        _ = redrawn.valueFields.depictionDraft.locator.setRegion(
            RegionFixtures.rectangle(0.1, 0.1, 0.5, 0.5),
            capabilities: ArtifactViewerKind.pdf.locatorCapabilities, viewerPage: 23
        )
        #expect(redrawn.differsAsEdit(from: secondRead))

        var number = ObservationRowValues(subjectID: person.id, propertyID: age.id)
        number.valueFields.valueIntegerText = " 42 "
        var plain = number
        plain.valueFields.valueIntegerText = "42"
        #expect(!number.valueDiffers(from: plain))
        plain.polarity = ObservationPolarity.negative.rawValue
        #expect(!number.valueDiffers(from: plain) && number.differsAsEdit(from: plain))
    }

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

    @Test func bridgeTermRowUpdatesOrAdds() throws {
        let vocabulary = vocabulary()
        let saved = (id: "obs-role", ref: "OBS-ROLE")
        guard case .success(.update(let updated)) = ObservationBridgeTermRow.make(
            bridgeID: "bridge-1", termProperty: entryRole, termID: "term-witness", citationID: "cit-1",
            saved: saved, vocabulary: vocabulary
        ) else {
            Issue.record("expected an update")
            return
        }
        #expect(updated.id == "obs-role" && updated.ref == "OBS-ROLE" && updated.citationID == "cit-1")
        #expect(updated.subjectID == "bridge-1" && updated.valueTermID == "term-witness")

        guard case .success(.add(let draft)) = ObservationBridgeTermRow.make(
            bridgeID: "bridge-1", termProperty: entryRole, termID: "term-witness", citationID: "cit-1",
            saved: nil, vocabulary: vocabulary
        ) else {
            Issue.record("expected an add")
            return
        }
        let written = try ObservationBridgeValues(endA: person.id, endB: event.id, termID: "term-witness")
            .write(vocabulary: vocabulary).get()
        let expected = try #require(written.observations.last)
        #expect(draft.subjectID == "bridge-1" && expected.subjectID.isEmpty)
        #expect(draft.propertyID == expected.propertyID && draft.polarity == expected.polarity)
        #expect(draft.valueTermID == expected.valueTermID)

        guard case .failure(let refusal) = ObservationBridgeTermRow.make(
            bridgeID: "bridge-1", termProperty: entryRole, termID: "", citationID: "cit-1",
            saved: nil, vocabulary: vocabulary
        ) else {
            Issue.record("expected a refusal")
            return
        }
        #expect(refusal == .termNotChosen)

        // A rule whose term Property is not loaded is incomplete, not a connection with no term.
        let unloaded = observationVocabulary(subjects: [entryPerson, entryEvent], properties: [entryPersonEdge, entryEventEdge])
        #expect(ObservationBridgePair.resolve(endA: person.id, endB: event.id, vocabulary: unloaded) == .incomplete)
    }

    @Test func aBridgeOffersNoSentenceProperty() {
        let relationshipType = property("prop-rel-type", "relationship_type", "Relationship type", "term")
        let related = property("prop-related", "related_to", "Related to", "subject")
        let personEdge = property("prop-person-edge-2", "person", "Person", "subject")
        let marriage = vocabularySubject("sub-rel-1", "Marriage", "relationship")
        let vocabulary = observationVocabulary(
            subjects: [marriage],
            properties: [],
            propertiesByTypeID: ["type-relationship": [relationshipType, personEdge, related, entryBirthDate]]
        )
        let offered = vocabulary.propertyOptions(forSubjectID: marriage.id, capabilities: .none)
        #expect(offered.map(\.key) == ["birth_date"])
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

    // MARK: T-8 to T-10

    private let projectDir = "/tmp/observation-entry-model.provenencia"
    private let graphID = "g-1"

    private func makeModel() -> (ObservationEntryModel, FakeStore) {
        let store = observationEntryStore(projectDir: projectDir, graphID: graphID)
        store.citationsByID["cit-1"] = CatalogCitation(
            id: "cit-1", ref: "CIT-1", artifactID: "art-0",
            locatorJSON: #"{"version":1,"selectors":[{"type":"artifact"}]}"#,
            transcription: "", description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let model = ObservationEntryModel(store: store, session: session, userID: "user-1", graphID: graphID)
        return (model, store)
    }

    @Test func observationWritesGoThroughTheStore() async throws {
        let (model, store) = makeModel()
        let draft = try values(property: occupation, text: "Farmer")
            .observation(property: occupation, vocabulary: vocabulary()).get()
        let written = try await model.addObservations([draft], citationID: "cit-1")
        #expect(store.recordedCalls.contains("addObservationsToCitation citationID=cit-1 observations=1"))
        let saved = try #require(written.first)
        #expect(saved.valueText == "Farmer")

        var changed = saved
        changed.valueText = "Miller"
        let updated = try await model.updateObservation(changed)
        #expect(store.script.calls(CoreMethod.updateObservation).map { $0.arguments(as: FakeUpdateObservationCall.self).observation.id } == [saved.id])
        #expect(updated.valueText == "Miller")

        try await model.deleteObservation(id: saved.id)
        #expect(store.recordedCalls.contains("deleteObservation id=\(saved.id)"))
    }

    /// D-4: the three writes pass their rows, so a graph the engine reports patched takes them
    /// with no read of its lists.
    @Test func writesPatchTheGraph() async throws {
        let (model, store) = makeModel()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows> = model.session.query(key)
        await waitForQuery(handle)
        let loads = store.listSubjectsGraphIDs.count
        store.nextWriteEffects = CatalogWriteEffects(evidenceGraphs: [graphID], patchedEvidenceGraphs: [graphID])

        let draft = try occupationDraft()
        let saved = try #require(try await model.addObservations([draft], citationID: "cit-1").first)
        #expect(handle.value?.observations.contains(saved) == true)

        var changed = saved
        changed.valueText = "Miller"
        let updated = try await model.updateObservation(changed)
        #expect(handle.value?.observations.first { $0.id == saved.id } == updated)

        // The delete's effects name the Observation: the graph drops the row with no read.
        store.nextWriteEffects = CatalogWriteEffects(
            evidenceGraphs: [graphID], patchedEvidenceGraphs: [graphID],
            deleted: [CatalogWriteEffectsDeleted(entity: .observation, ids: [saved.id])]
        )
        try await model.deleteObservation(id: saved.id)
        #expect(handle.value?.observations.contains { $0.id == saved.id } == false)
        await model.session.settleWrites()
        #expect(store.listSubjectsGraphIDs.count == loads)
    }

    /// D-7: a move runs in a saving write and the graph takes the returned rows by id, with no read.
    @Test func moveObservationPatchesTheGraph() async throws {
        let (model, store) = makeModel()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows> = model.session.query(key)
        await waitForQuery(handle)
        let loads = store.listSubjectsGraphIDs.count
        store.nextWriteEffects = CatalogWriteEffects(evidenceGraphs: [graphID], patchedEvidenceGraphs: [graphID])
        let saved = try #require(try await model.addObservations([try occupationDraft()], citationID: "cit-1").first)

        let moved = try await model.moveObservation(id: saved.id, toCitation: "cit-2")
        #expect(moved.map(\.id) == [saved.id] && moved.first?.citationID == "cit-2")
        #expect(store.script.calls(CoreMethod.moveObservation).count == 1)
        #expect(handle.value?.observations.first { $0.id == saved.id }?.citationID == "cit-2")
        await model.session.settleWrites()
        #expect(store.listSubjectsGraphIDs.count == loads)
    }

    @Test func aBridgeWriteCarriesItsCitation() async throws {
        let (model, store) = makeModel()
        let write = try ObservationBridgeValues(endA: person.id, endB: event.id, termID: "term-witness")
            .write(vocabulary: vocabulary()).get()
        let created = try await model.addBridge(write, citationID: "cit-1")
        #expect(store.recordedCalls.contains("createCitedBridge citationID=cit-1 observations=3"))
        #expect(created.observations.count == 3)
        #expect(!created.bridge.id.isEmpty)
    }

    @Test func aNewTermIsInTheVocabularyWhenAddTermReturns() async throws {
        let (model, store) = makeModel()
        let rulesKey = CatalogQueryKey.connectRules(project: model.session.projectKey)
        let _: QueryHandle<[CatalogConnectRule]> = model.session.query(rulesKey)
        _ = await model.session.readyValue(rulesKey) as [CatalogConnectRule]?
        await model.warmEveryTerm()
        #expect(model.vocabulary.termsByPropertyID["prop-role"]?.map(\.id) == ["term-witness"])

        // As the engine reports a new term: the Property's term list reloads.
        store.nextWriteEffects = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .propertyTerms, ids: ["prop-role"])]
        )
        let term = try await model.addTerm(propertyID: "prop-role", label: "Godparent")
        #expect(term.label == "Godparent")
        #expect(model.vocabulary.termsByPropertyID["prop-role"]?.contains { $0.id == term.id } == true)
    }

    /// Warms the terms, runs `prepare`, then has the store report a new term of Role and
    /// runs `write`; the vocabulary must show the term, so the write applied its effects.
    private func expectWriteAppliesEffects(
        prepare: (ObservationEntryModel) async throws -> Void = { _ in },
        write: (ObservationEntryModel) async throws -> Void
    ) async throws {
        let (model, store) = makeModel()
        await model.warmEveryTerm()
        try await prepare(model)
        let added = CatalogPropertyTerm(
            id: "term-godparent", propertyID: "prop-role", key: "godparent", origin: "researcher",
            label: "Godparent", description: ""
        )
        store.propertyTermsByProperty["prop-role"]?.append(added)
        store.nextWriteEffects = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .propertyTerms, ids: ["prop-role"])]
        )
        try await write(model)
        // The reload `apply` starts is awaited here; without the apply the list stays as it was.
        await model.warmTerms(for: "prop-role")
        #expect(model.vocabulary.termsByPropertyID["prop-role"]?.contains { $0.id == added.id } == true)
    }

    private func occupationDraft() throws -> CatalogObservationDraft {
        try values(property: occupation, text: "Farmer").observation(property: occupation, vocabulary: vocabulary()).get()
    }

    @Test func addObservationsAppliesItsEffects() async throws {
        let draft = try occupationDraft()
        try await expectWriteAppliesEffects { model in
            _ = try await model.addObservations([draft], citationID: "cit-1")
        }
    }

    @Test func updateObservationAppliesItsEffects() async throws {
        let draft = try occupationDraft()
        var saved: CatalogObservation?
        try await expectWriteAppliesEffects(
            prepare: { model in saved = try await model.addObservations([draft], citationID: "cit-1").first },
            write: { model in _ = try await model.updateObservation(try #require(saved)) }
        )
    }

    @Test func deleteObservationAppliesItsEffects() async throws {
        let draft = try occupationDraft()
        var saved: CatalogObservation?
        try await expectWriteAppliesEffects(
            prepare: { model in saved = try await model.addObservations([draft], citationID: "cit-1").first },
            write: { model in try await model.deleteObservation(id: try #require(saved).id) }
        )
    }

    @Test func addBridgeAppliesItsEffects() async throws {
        let bridge = try ObservationBridgeValues(endA: person.id, endB: event.id, termID: "term-witness")
            .write(vocabulary: vocabulary()).get()
        try await expectWriteAppliesEffects { model in
            _ = try await model.addBridge(bridge, citationID: "cit-1")
        }
    }
}
