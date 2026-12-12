import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct EvidenceGraphSnapshotTests {
    private let personType = CatalogSubjectType(
        id: "type-person",
        key: "person",
        origin: "provenencia",
        label: "Person",
        description: "",
        refPrefix: "PER",
        candidateRefPrefix: "CPR"
    )
    private let eventType = CatalogSubjectType(
        id: "type-event",
        key: "event",
        origin: "provenencia",
        label: "Event",
        description: "",
        refPrefix: "EVT",
        candidateRefPrefix: "CEV"
    )
    private let locationType = CatalogSubjectType(
        id: "type-location",
        key: "location",
        origin: "provenencia",
        label: "Location",
        description: "",
        refPrefix: "LOC",
        candidateRefPrefix: "CLO"
    )

    @Test func aGraphWriteEditsItsRows() {
        func row(_ id: String, _ text: String) -> CatalogObservation {
            CatalogObservation(
                id: id, ref: "OBS-\(id)", citationID: "cit-1", subjectID: "s-alice", propertyID: "prop-1",
                polarity: "positive", valueText: text, valueInteger: nil, valueDateID: "", valueNameID: "",
                valueSubjectID: "", valueTermID: "", propertyKey: "occupation", propertyLabel: "Occupation",
                propertyValueType: "text"
            )
        }
        var rows = EvidenceGraphRows(graphId: "g-1", observations: [row("o1", "Farmer")])

        let replaced = rows.write(.observation(row("o1", "Miller")))
        #expect(replaced)
        #expect(rows.observations.map(\.valueText) == ["Miller"])
        let appended = rows.write(.observation(row("o2", "Cook")))
        #expect(appended)
        #expect(rows.observations.map(\.id) == ["o1", "o2"])
        let equal = rows.write(.observation(row("o2", "Cook")))
        #expect(!equal)
        let removed = rows.removeRows(of: .observation, ids: ["o1"])
        #expect(removed)
        #expect(rows.observations.map(\.id) == ["o2"])
        let missing = rows.removeRows(of: .observation, ids: ["o1"])
        #expect(!missing)
        let otherEntity = rows.removeRows(of: .artifact, ids: ["o2"])
        #expect(!otherEntity)
        #expect(rows.observations.map(\.id) == ["o2"])
    }

    @Test func buildMarksCitedFromObservations() {
        let alice = CatalogSubject(
            id: "s-alice",
            ref: "CPR-A",
            sourceID: "src-1",
            subjectTypeID: personType.id,
            label: "Alice",
            description: ""
        )
        let observation = CatalogObservation(
            id: "obs-1",
            ref: "OBS-1",
            citationID: "cit-1",
            subjectID: alice.id,
            propertyID: "prop-1",
            polarity: "positive",
            valueText: "Boston",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "",
            valueTermID: "",
            propertyKey: "toponym",
            propertyLabel: "Toponym",
            propertyValueType: "text"
        )
        let snapshot = EvidenceGraphSnapshot.build(
            graphId: "g-1",
            subjects: [alice],
            positions: [CatalogSubjectPosition(subjectID: alice.id, gridX: 0, gridY: 0)],
            types: [personType],
            observations: [observation],
            rules: CatalogConnectRule.productMatrix
        )
        #expect(snapshot.subjects.count == 1)
        #expect(snapshot.subjects[0].isCited)
        #expect(snapshot.subjects[0].observations.count == 1)
        #expect(snapshot.subjects[0].observations[0].valueText == "Boston")
    }

    @Test func buildSortsObservationsByPropertyLabel() {
        let alice = CatalogSubject(
            id: "s-alice",
            ref: "CPR-A",
            sourceID: "src-1",
            subjectTypeID: personType.id,
            label: "Alice",
            description: ""
        )
        let sex = CatalogObservation(
            id: "obs-sex",
            ref: "OBS-Z",
            citationID: "cit-1",
            subjectID: alice.id,
            propertyID: "prop-sex",
            polarity: "positive",
            valueText: "Female",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "",
            valueTermID: "",
            propertyKey: "sex_at_birth",
            propertyLabel: "Sex at Birth",
            propertyValueType: "term"
        )
        let name = CatalogObservation(
            id: "obs-name",
            ref: "OBS-A",
            citationID: "cit-1",
            subjectID: alice.id,
            propertyID: "prop-name",
            polarity: "positive",
            valueText: "Ada",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "",
            valueTermID: "",
            propertyKey: "name",
            propertyLabel: "Name",
            propertyValueType: "name"
        )
        let snapshot = EvidenceGraphSnapshot.build(
            graphId: "g-1",
            subjects: [alice],
            positions: [CatalogSubjectPosition(subjectID: alice.id, gridX: 0, gridY: 0)],
            types: [personType],
            observations: [sex, name],
            rules: CatalogConnectRule.productMatrix
        )
        #expect(snapshot.subjects[0].observations.map(\.propertyLabel) == ["Name", "Sex at Birth"])
    }

    @Test func buildKeepsPlacedPrimariesAndBridgesWithLinks() {
        let alice = CatalogSubject(
            id: "s-alice",
            ref: "CPR-A",
            sourceID: "src-1",
            subjectTypeID: personType.id,
            label: "Alice",
            description: ""
        )
        let birth = CatalogSubject(
            id: "s-birth",
            ref: "CEV-B",
            sourceID: "src-1",
            subjectTypeID: eventType.id,
            label: "Birth",
            description: ""
        )
        let bridge = CatalogSubject(
            id: "s-loc",
            ref: "CLO-L",
            sourceID: "src-1",
            subjectTypeID: locationType.id,
            label: "At home",
            description: ""
        )
        let unplaced = CatalogSubject(
            id: "s-bob",
            ref: "CPR-B",
            sourceID: "src-1",
            subjectTypeID: personType.id,
            label: "Bob",
            description: ""
        )

        let snapshot = EvidenceGraphSnapshot.build(
            graphId: "g-1",
            subjects: [birth, alice, bridge, unplaced],
            positions: [
                CatalogSubjectPosition(subjectID: alice.id, gridX: 1, gridY: 2),
                CatalogSubjectPosition(subjectID: birth.id, gridX: 3, gridY: 4),
                CatalogSubjectPosition(subjectID: bridge.id, gridX: 5, gridY: 6),
            ],
            types: [personType, eventType, locationType],
            observations: [
                CatalogObservation(
                    id: "obs-event",
                    ref: "OBS-E",
                    citationID: "cit-1",
                    subjectID: bridge.id,
                    propertyID: "prop-event",
                    polarity: "positive",
                    valueText: "Birth",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: birth.id,
                    valueTermID: "",
                    propertyKey: "event",
                    propertyLabel: "Event",
                    propertyValueType: "subject"
                ),
                CatalogObservation(
                    id: "obs-place",
                    ref: "OBS-P",
                    citationID: "cit-1",
                    subjectID: bridge.id,
                    propertyID: "prop-place",
                    polarity: "positive",
                    valueText: "Alice",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: alice.id,
                    valueTermID: "",
                    propertyKey: "place",
                    propertyLabel: "Place",
                    propertyValueType: "subject"
                ),
            ],
            rules: CatalogConnectRule.productMatrix
        )

        #expect(snapshot.graphId == "g-1")
        #expect(snapshot.subjects.map(\.id) == [alice.id, birth.id])
        #expect(snapshot.subjects[0].kind == .person)
        #expect(snapshot.subjects[0].gridX == 1)
        #expect(snapshot.subjects[0].isCited == false)
        #expect(snapshot.subjects[1].kind == .event)
        #expect(snapshot.bridges.count == 1)
        #expect(snapshot.bridges[0].id == bridge.id)
        #expect(snapshot.bridges[0].kind == .location)
        #expect(snapshot.bridges[0].endpointAID == birth.id)
        #expect(snapshot.bridges[0].endpointBID == alice.id)
    }

    @Test func citedEndpointsComeFromRuleEdges() {
        let custom = CatalogConnectRule(
            fromTypeKey: "event",
            toTypeKey: "place",
            bridgeTypeKey: "location",
            edgePropertyKeys: ["place", "event"],
            disambiguation: "none",
            refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "place", endpointTypeKey: "place"),
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
            ]
        )
        let ends = EvidenceGraphSnapshot.citedEndpoints(
            rule: custom,
            observations: [
                CatalogObservation(
                    id: "obs-event",
                    ref: "OBS-E",
                    citationID: "cit-1",
                    subjectID: "s-loc",
                    propertyID: "prop-event",
                    polarity: ObservationPolarity.positive.rawValue,
                    valueText: "",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s-birth",
                    valueTermID: "",
                    propertyKey: "event",
                    propertyLabel: "Event",
                    propertyValueType: PropertyValueType.subject.rawValue
                ),
                CatalogObservation(
                    id: "obs-place",
                    ref: "OBS-P",
                    citationID: "cit-1",
                    subjectID: "s-loc",
                    propertyID: "prop-place",
                    polarity: ObservationPolarity.positive.rawValue,
                    valueText: "",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s-alice",
                    valueTermID: "",
                    propertyKey: "place",
                    propertyLabel: "Place",
                    propertyValueType: PropertyValueType.subject.rawValue
                ),
            ]
        )
        #expect(ends.a == "s-alice")
        #expect(ends.b == "s-birth")
    }

    /// T-14 (D-12): a card's saved row is a primary's row or a bridge's extra row, never a sentence row.
    @Test func savedRowFindsPrimaryAndBridgeExtraRows() {
        func observation(_ id: String, _ key: String, subjectID: String) -> CatalogObservation {
            CatalogObservation(
                id: id, ref: "OBS-\(id)", citationID: "cit-1", subjectID: subjectID, propertyID: "prop-\(key)",
                polarity: ObservationPolarity.positive.rawValue, valueText: "x", valueInteger: nil, valueDateID: "",
                valueNameID: "", valueSubjectID: "", valueTermID: "", propertyKey: key, propertyLabel: key,
                propertyValueType: "text"
            )
        }
        let alice = CatalogSubject(
            id: "s-alice", ref: "CPR-1", sourceID: "src-1", subjectTypeID: personType.id, label: "Alice", description: ""
        )
        let place = CatalogSubject(
            id: "b-loc", ref: "LOC-1", sourceID: "src-1", subjectTypeID: locationType.id, label: "b-loc", description: ""
        )
        let snapshot = EvidenceGraphSnapshot.build(
            graphId: "g-1",
            subjects: [alice, place],
            positions: [
                CatalogSubjectPosition(subjectID: alice.id, gridX: 0, gridY: 0),
                CatalogSubjectPosition(subjectID: place.id, gridX: 1, gridY: 0),
            ],
            types: [personType, locationType],
            observations: [
                observation("o-job", "occupation", subjectID: alice.id),
                observation("o-note", "note", subjectID: place.id),
                observation("o-event", "event", subjectID: place.id),
            ],
            rules: CatalogConnectRule.productMatrix
        )
        #expect(snapshot.savedRow("o-job", onCard: "s-alice")?.id == "o-job")
        #expect(snapshot.savedRow("o-note", onCard: "b-loc")?.id == "o-note")
        #expect(snapshot.savedRow("o-event", onCard: "b-loc") == nil)
        #expect(snapshot.savedRow("o-job", onCard: "b-loc") == nil)
        #expect(snapshot.savedRow("o-note", onCard: "s-alice") == nil)
        #expect(snapshot.savedRow("o-job", onCard: "gone") == nil)
    }

    @Test func bridgesReadTheirRule() {
        let participationType = CatalogSubjectType(
            id: "type-participation", key: "participation", origin: "provenencia", label: "Participation",
            description: "", refPrefix: "PTN", candidateRefPrefix: "CPA"
        )
        func bridge(id: String, typeID: String) -> CatalogSubject {
            CatalogSubject(id: id, ref: "REF-\(id)", sourceID: "src-1", subjectTypeID: typeID, label: id, description: "")
        }
        func observation(_ key: String, subjectID: String, suffix: String = "") -> CatalogObservation {
            CatalogObservation(
                id: "obs-\(subjectID)-\(key)\(suffix)", ref: "OBS-\(key)", citationID: "cit-1", subjectID: subjectID,
                propertyID: "prop-\(key)", polarity: ObservationPolarity.positive.rawValue, valueText: "x",
                valueInteger: nil, valueDateID: "", valueNameID: "", valueSubjectID: "", valueTermID: "",
                propertyKey: key, propertyLabel: key, propertyValueType: "text"
            )
        }
        let participation = bridge(id: "b-part", typeID: participationType.id)
        let location = bridge(id: "b-loc", typeID: locationType.id)
        let observations = [
            observation("role", subjectID: participation.id),
            observation("role", subjectID: location.id),
            observation("event", subjectID: location.id),
        ]
        func build(rules: [CatalogConnectRule], observations: [CatalogObservation] = observations) -> EvidenceGraphSnapshot {
            EvidenceGraphSnapshot.build(
                graphId: "g-1",
                subjects: [participation, location],
                positions: [
                    CatalogSubjectPosition(subjectID: participation.id, gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: location.id, gridX: 1, gridY: 0),
                ],
                types: [participationType, locationType],
                observations: observations,
                rules: rules
            )
        }

        let loaded = build(rules: CatalogConnectRule.productMatrix)
        let part = loaded.bridges.first { $0.kind == .participation }
        let loc = loaded.bridges.first { $0.kind == .location }
        #expect(part?.rule?.termPropertyKey == SeededPropertyKey.role)
        #expect(part?.rule?.sentencePropertyKeys == ["person", "event", SeededPropertyKey.role])
        #expect(loc?.rule?.termPropertyKey == nil)
        // A location has no term: a researcher's `role` Observation is an extra row.
        #expect(loc.map { EvidenceCitedPropertyMarks.extraObservations(of: $0).map(\.propertyKey) } == ["role"])

        let cold = build(rules: [])
        #expect(cold.bridges.allSatisfy { $0.rule == nil })
        #expect(cold.bridges.allSatisfy { EvidenceCitedPropertyMarks.extraObservations(of: $0).isEmpty })
        #expect(!EvidenceCitedPropertyMarks.graphHasConflict(subjects: [], bridges: cold.bridges))

        // Two disagreeing extra rows on a location are a conflict once its rule has loaded, and not before.
        let conflicting = observations + [
            observation("note", subjectID: location.id, suffix: "-1"),
            observation("note", subjectID: location.id, suffix: "-2"),
        ]
        let warm = build(rules: CatalogConnectRule.productMatrix, observations: conflicting)
        let coldConflicting = build(rules: [], observations: conflicting)
        #expect(EvidenceCitedPropertyMarks.graphHasConflict(subjects: [], bridges: warm.bridges))
        #expect(!EvidenceCitedPropertyMarks.graphHasConflict(subjects: [], bridges: coldConflicting.bridges))
    }

    @Test func legacyConnectKeysDecodeAndAreIgnored() throws {
        let json = """
        {
          "section":"sources",
          "sourceId":"s1",
          "graphId":"g1",
          "connectFromSubjectId":"p1",
          "connectToSubjectId":"e1",
          "connectBridgeTypeKey":"participation",
          "connectDisambiguationTermId":"term-witness",
          "connectGridX":2,
          "connectGridY":3,
          "sourceSurface":"citationComposer"
        }
        """
        let decoded = try JSONDecoder().decode(WorkspaceLocation.self, from: Data(json.utf8))
        #expect(decoded.connectFromSubjectId == "p1")
        #expect(decoded.connectToSubjectId == "e1")
        #expect(decoded.connectBridgeTypeKey == "participation")
        #expect(decoded.isConnectPrefill)
        #expect(decoded.sourceSurface == .citationComposer)
    }

    @Test func connectRulesRefusePersonPlace() {
        let rules = CatalogConnectRule.productMatrix
        #expect(CatalogConnectRule.match(from: "person", to: "event", in: rules).bridgeTypeKey == "participation")
        #expect(CatalogConnectRule.match(from: "event", to: "person", in: rules).bridgeTypeKey == "participation")
        #expect(CatalogConnectRule.match(from: "person", to: "place", in: rules).refuse)
        #expect(CatalogConnectRule.match(from: "place", to: "person", in: rules).refuse)
        #expect(CatalogConnectRule.match(from: "event", to: "place", in: rules).bridgeTypeKey == "location")
        #expect(CatalogConnectRule.match(from: "person", to: "person", in: rules).bridgeTypeKey == "relationship")
        #expect(CatalogConnectRule.match(from: "event", to: "event", in: rules).refuse)
        #expect(CatalogConnectRule.match(from: "place", to: "place", in: rules).bridgeTypeKey == "place_relationship")
        #expect(!CatalogConnectRule.match(from: "place", to: "place", in: rules).refuse)
    }

    @Test func accessibilityLabelIncludesUncited() {
        let placed = EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "s1",
                ref: "CPR-1",
                sourceID: "src",
                subjectTypeID: personType.id,
                label: "Wm Robins",
                description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: 0,
            gridY: 0,
            isCited: false
        )
        let label = EvidenceSubjectCard.accessibilityLabel(for: placed)
        #expect(label.contains("Person"))
        #expect(label.contains("Wm Robins"))
        #expect(label.contains(L10n.string(L10n.EvidenceGraph.uncitedAccessibility)))
    }

    @Test func accessibilityLabelIncludesCited() {
        let placed = EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "s1",
                ref: "CPR-1",
                sourceID: "src",
                subjectTypeID: personType.id,
                label: "Wm Robins",
                description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: 0,
            gridY: 0,
            isCited: true
        )
        let label = EvidenceSubjectCard.accessibilityLabel(for: placed)
        #expect(label.contains(L10n.string(L10n.EvidenceGraph.citedAccessibility)))
    }

    @Test func buildAttachesMembershipToPrimariesAndBridges() {
        let alice = CatalogSubject(
            id: "s-alice", ref: "CPR-A", sourceID: "src-1", subjectTypeID: personType.id, label: "Alice", description: ""
        )
        let bob = CatalogSubject(
            id: "s-bob", ref: "CPR-B", sourceID: "src-1", subjectTypeID: personType.id, label: "Bob", description: ""
        )
        let bridge = CatalogSubject(
            id: "s-loc", ref: "CLO-A", sourceID: "src-1", subjectTypeID: locationType.id, label: "There", description: ""
        )
        let handle = CatalogCanonicalEntity(id: "e-1", ref: "PER-7KD45", subjectTypeID: personType.id, label: "")
        let association = CatalogCanonicalEntity(id: "e-2", ref: "LOC-3TX9Q", subjectTypeID: locationType.id, label: "")
        let snapshot = EvidenceGraphSnapshot.build(
            graphId: "g-1",
            subjects: [alice, bob, bridge],
            positions: [
                CatalogSubjectPosition(subjectID: alice.id, gridX: 0, gridY: 0),
                CatalogSubjectPosition(subjectID: bob.id, gridX: 4, gridY: 0),
                CatalogSubjectPosition(subjectID: bridge.id, gridX: 2, gridY: 2),
            ],
            types: [personType, locationType],
            memberships: [
                CatalogSubjectMembership(subjectID: alice.id, claimID: "c-1", entity: handle, kind: "person"),
                CatalogSubjectMembership(subjectID: bridge.id, claimID: "c-2", entity: association, kind: "location"),
            ]
        )
        #expect(snapshot.subjects.first { $0.id == alice.id }?.membership?.entity.ref == "PER-7KD45")
        #expect(snapshot.subjects.first { $0.id == bob.id }?.membership == nil)
        #expect(snapshot.bridges.first?.membership?.entity.ref == "LOC-3TX9Q")
    }

    // MARK: Display name (Promote)

    private func placed(
        _ kind: EvidencePrimaryKind,
        label: String,
        _ observations: [CatalogObservation] = []
    ) -> EvidenceGraphPlacedSubject {
        EvidenceGraphPlacedSubject(
            subject: CatalogSubject(id: "s1", ref: "CXX-1", sourceID: "src", subjectTypeID: "t", label: label, description: ""),
            kind: kind, typeLabel: "", gridX: 0, gridY: 0, isCited: !observations.isEmpty,
            observations: observations
        )
    }

    private func observation(
        _ key: String,
        text: String = "",
        nameForm: String = "",
        polarity: String = "positive",
        termKey: String = "",
        date: CatalogDateValueInput? = nil
    ) -> CatalogObservation {
        CatalogObservation(
            id: key, ref: "OBS-1", citationID: "c1", subjectID: "s1", propertyID: "p-\(key)",
            polarity: polarity, valueText: text, valueInteger: nil, valueDateID: "", date: date,
            valueNameID: "", nameForm: nameForm, valueSubjectID: "", valueTermID: "",
            propertyKey: key, propertyLabel: key, propertyValueType: "text",
            valueTermKey: termKey
        )
    }

    @Test func anEventsDateLineFormatsTheEnginesDating() {
        let en = Locale(identifier: "en_US")
        let first = CatalogDateValueInput(kind: "point", startYear: 1990, startMonth: 1, startDay: 10)
        let last = CatalogDateValueInput(kind: "point", startYear: 2015, startMonth: 2, startDay: 10)
        var event = placed(.event, label: "m")
        // No date Observations on the card: the line is the dating's, never Observations read in Swift.
        event.eventDating = CatalogEventDating(kind: .asOf, low: first, high: last, openLow: true, openHigh: true)
        #expect(event.dateLine == DateRowDisplay.line(dating: event.eventDating!, includesPhrase: false, locale: en))
        #expect(event.dateLine.contains("as of"))
        var spring = CatalogDateValueInput(kind: "point", startYear: 1842)
        spring.phrase = "in the spring"
        event.eventDating = CatalogEventDating(kind: .occurrence, low: spring)
        #expect(event.dateLine == "1842")
        event.eventDating = CatalogEventDating(
            kind: .span, low: CatalogDateValueInput(kind: "point", startYear: 1849), openHigh: true
        )
        #expect(event.dateLine == "from 1849")
        event.eventDating = nil
        #expect(event.dateLine == "")
        var person = placed(.person, label: "p")
        person.eventDating = CatalogEventDating(kind: .occurrence, low: first)
        #expect(person.dateLine == "")
    }

    @Test func displayNameUsesEachKindsNamingProperty() {
        #expect(placed(.person, label: "James", [observation("name", nameForm: "James Robins")]).displayName == "James Robins")
        var structured = observation("name", text: "Jeremiah Arthurt Gumtree", nameForm: "Jeremiah Arthurt Gumtree")
        structured.propertyValueType = PropertyValueType.name.rawValue
        structured.nameParts = [
            CatalogNameValuePart(value: "Jeremiah", type: "given"),
            CatalogNameValuePart(value: "Arthur", type: "given"),
            CatalogNameValuePart(value: "Gumtree", type: "surname"),
        ]
        #expect(placed(.person, label: "Jerry", [structured]).displayName == "Jeremiah Arthur Gumtree")
        #expect(placed(.place, label: "the town", [observation("toponym", text: "York")]).displayName == "York")
        // A toponym doesn't name a Person, nor a name a Place.
        #expect(placed(.person, label: "James", [observation("toponym", text: "York")]).displayName == "James")
        #expect(placed(.place, label: "the town", [observation("name", nameForm: "York")]).displayName == "the town")
        // An Event is titled by Go (grapheventtitles); until it is, its label.
        #expect(placed(.event, label: "Baptism", [observation("name", nameForm: "James")]).displayName == "Baptism")
        var titled = placed(.event, label: "Grandpa's fire", [observation("event_name", text: "The Great Fire")])
        titled.eventTitle = CatalogEventTitle(rule: .recordedName, recordedName: "The Great Fire", label: "Grandpa's fire")
        #expect(titled.displayName == "The Great Fire")
    }

    @Test func eventCardsTakeGosTitleForTheirSubject() {
        let james = CatalogSubject(
            id: "s-james", ref: "CPR-J", sourceID: "src-1", subjectTypeID: personType.id,
            label: "James", description: ""
        )
        let baptism = CatalogSubject(
            id: "s-baptism", ref: "CEV-B", sourceID: "src-1", subjectTypeID: eventType.id,
            label: "Baptism", description: ""
        )
        let baptismTitle = CatalogEventTitle(
            rule: .one, label: "Baptism", ref: "CEV-B", typeKey: "baptism", typeOrigin: CatalogOrigin.provenencia, typeLabel: "Baptism",
            subjects: [.init(name: CatalogNameValue(form: "James Robins"))]
        )
        let rows = EvidenceGraphRows(
            graphId: "g-1",
            subjects: [james, baptism],
            positions: [james, baptism].map { CatalogSubjectPosition(subjectID: $0.id, gridX: 0, gridY: 0) },
            eventTitles: [baptism.id: CatalogSourceEventTitle(title: baptismTitle), james.id: CatalogSourceEventTitle(title: baptismTitle)]
        )
        let snapshot = EvidenceGraphSnapshot.build(rows: rows, types: [personType, eventType], rules: CatalogConnectRule.productMatrix)
        let card = snapshot.subjects.first { $0.id == baptism.id }
        #expect(card?.eventTitle == baptismTitle)
        #expect(card?.displayName == L10n.EventTitle.ofOne(type: "Baptism", subject: "James Robins"))
        // A Person is never titled as an Event.
        let person = snapshot.subjects.first { $0.id == james.id }
        #expect(person?.eventTitle == nil && person?.displayName == "James")
    }

    @Test func organizationCardIsNamedByItsName() {
        let royalAirForce = observation("organization_name", text: "Royal Air Force")
        #expect(placed(.organization, label: "RAF", [royalAirForce]).displayName == "Royal Air Force")
        #expect(placed(.organization, label: "Smith household").displayName == "Smith household")
        // With two names, the first in card row order names it.
        let twoNames = [
            observation("organization_name", text: "Royal Air Force"),
            observation("organization_name", text: "RAF"),
        ]
        #expect(placed(.organization, label: "Smith household", twoNames).displayName == "Royal Air Force")
        // A toponym does not name an Organization.
        #expect(placed(.organization, label: "Smith household", [observation("toponym", text: "York")]).displayName == "Smith household")
    }

    @Test func displayNameSkipsDeniedAndBlankValues() {
        let denied = observation("toponym", text: "Leeds", polarity: "negative")
        #expect(placed(.place, label: "the town", [denied, observation("toponym", text: "York")]).displayName == "York")
        #expect(placed(.place, label: "the town", [observation("toponym", text: "  ")]).displayName == "the town")
        #expect(placed(.place, label: "  ").displayName == "CXX-1")
    }
}
