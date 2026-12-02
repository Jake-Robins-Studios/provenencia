import Foundation
import Testing
@testable import Provenencia

@Suite
struct BridgeKindDescriptorTests {
    /// Each kind's copy is the resources it read before the descriptor, so no string moved ends.
    @Test func copyKeepsTodaysResources() {
        typealias Graph = L10n.EvidenceGraph
        typealias Composer = L10n.CitationComposer
        let expected: [EvidenceBridgeKind: [LocalizedStringResource?]] = [
            .relationship: [
                Graph.editRelationshipTitle, Composer.bridgeKindRelationship,
                Composer.pairPersonPerson, Composer.termPlaceholderRelationship,
            ],
            .participation: [
                Graph.editParticipationTitle, Composer.bridgeKindParticipation,
                Composer.pairPersonEvent, Composer.termPlaceholderRole,
            ],
            .location: [
                Graph.editLocationTitle, Composer.bridgeKindLocation,
                Composer.pairEventPlace, Composer.termPlaceholderRelationship,
            ],
            .placeRelationship: [
                Graph.editPlaceRelationshipTitle, Composer.bridgeKindPlace,
                Composer.pairPlacePlace, Composer.termPlaceholderRelation,
            ],
            .organizationMembership: [
                Graph.editOrganizationMembershipTitle, Composer.bridgeKindOrganizationMembership,
                Composer.pairPersonOrganization, Composer.termPlaceholderRole,
            ],
            .organizationParticipation: [
                Graph.editOrganizationParticipationTitle, Composer.bridgeKindOrganizationParticipation,
                Composer.pairOrganizationEvent, Composer.termPlaceholderRelationship,
            ],
        ]
        func keys(_ copy: L10n.BridgeKindCopy) -> [String?] {
            [copy.editTitle.key, copy.composerKind.key, copy.composerPairHint?.key, copy.composerTermPlaceholder.key]
        }
        for kind in EvidenceBridgeKind.allCases {
            #expect(keys(kind.descriptor.copy) == expected[kind]?.map { $0?.key }, "\(kind)")
        }
    }

    private func subject(_ id: String, _ label: String, _ typeKey: String) -> CitationComposerModel.GraphSubjectOption {
        CitationComposerModel.GraphSubjectOption(
            id: id, label: label, ref: "REF-\(id)", typeID: "type-\(typeKey)", typeKey: typeKey, eventTypeKey: nil
        )
    }

    private func vocabulary(_ subjects: [CitationComposerModel.GraphSubjectOption]) -> CitationComposerVocabulary {
        var vocabulary = CitationComposerVocabulary.empty
        vocabulary.graphSubjects = subjects
        vocabulary.subjectsByID = Dictionary(uniqueKeysWithValues: subjects.map { ($0.id, $0) })
        vocabulary.connectRules = CatalogConnectRule.productMatrix
        return vocabulary
    }

    private func texts(_ pieces: [CitationBridgeSentence.Piece]) -> [String] {
        pieces.map {
            switch $0 {
            case .word(let text, _, _): text
            case .term: "<term>"
            }
        }
    }

    private func ready(_ pair: CitationPair) throws -> CitationReadyBridge {
        guard case .ready(let ready) = pair else {
            Issue.record("expected a ready bridge, got \(pair)")
            throw CancellationError()
        }
        return ready
    }

    /// The composer words a bridge for the ends as the save orients them, whichever was picked first.
    @Test func composerOrientsLikeTheSave() throws {
        let event = subject("e1", "Birth", "event")
        let place = subject("pl1", "Leeds", "place")
        let person = subject("p1", "Ada", "person")
        let other = subject("p2", "Bo", "person")
        let vocabulary = vocabulary([event, place, person, other])
        typealias Text = L10n.CitationComposer

        // A location picked place first: the saved order is still event, place.
        let locationRule = try #require(CatalogConnectRule.bridge("location", in: CatalogConnectRule.productMatrix))
        let ends = BridgeEnds(from: place, to: event, rule: locationRule)
        #expect(ends.a.id == event.id && ends.b.id == place.id)
        #expect(texts(BridgeKindDescriptor.location.composer.pieces(ends)) == [
            L10n.string(Text.bridgeTheWord), "Birth", L10n.string(Text.bridgeTookPlaceAtWords), "Leeds",
        ])
        let location = try ready(CitationComposerAuthoring.resolvePair(
            endA: place.id, endB: event.id, termID: "", vocabulary: vocabulary
        ))
        #expect(location.endATitle == L10n.string(Text.placeEnd))
        #expect(location.endBTitle == L10n.string(Text.eventEnd))
        #expect(!location.canSwap)

        // A participation picked event first.
        let participation = try ready(CitationComposerAuthoring.resolvePair(
            endA: event.id, endB: person.id, termID: "", vocabulary: vocabulary
        ))
        #expect(participation.endATitle == L10n.string(Text.eventEnd))
        #expect(participation.endBTitle == L10n.string(Text.participantEnd))
        #expect(!participation.canSwap)

        // Two ends of one type are worded in pick order.
        let relationship = try ready(CitationComposerAuthoring.resolvePair(
            endA: other.id, endB: person.id, termID: "", vocabulary: vocabulary
        ))
        #expect(relationship.endATitle == L10n.string(Text.firstPerson))
        #expect(relationship.endBTitle == L10n.string(Text.secondPerson))
        #expect(relationship.canSwap)
        let relationshipRule = try #require(CatalogConnectRule.bridge("relationship", in: CatalogConnectRule.productMatrix))
        #expect(BridgeEnds(from: other, to: person, rule: relationshipRule).a.id == other.id)
    }

    /// The organization bridges are worded for the ends as the save orients them.
    @Test func organizationBridgesOrientAndWord() throws {
        typealias Text = L10n.CitationComposer
        let household = subject("o1", "Smith household", "organization")
        let person = subject("p1", "Ellen Smith", "person")
        let event = subject("e1", "Residence, 1901", "event")
        let vocabulary = vocabulary([household, person, event])

        // A membership picked organization first: the ends are titled in pick order, saved as person, organization.
        let membership = try ready(CitationComposerAuthoring.resolvePair(
            endA: household.id, endB: person.id, termID: "", vocabulary: vocabulary
        ))
        #expect(membership.endATitle == L10n.string(Text.organizationEnd))
        #expect(membership.endBTitle == L10n.string(Text.memberEnd))
        #expect(!membership.canSwap)
        let membershipRule = try #require(
            CatalogConnectRule.bridge("organization_membership", in: CatalogConnectRule.productMatrix)
        )
        let membershipEnds = BridgeEnds(from: household, to: person, rule: membershipRule)
        #expect(membershipEnds.a.id == person.id && membershipEnds.b.id == household.id)
        let wording = BridgeKindDescriptor.organizationMembership.composer
        #expect(texts(wording.pieces(membershipEnds)) == [
            "Ellen Smith", L10n.string(Text.bridgeBelongedTo), "Smith household",
            L10n.string(Text.bridgeAs), "<term>",
        ])
        let context = BridgeTermContext(term: nil, property: nil, vocabulary: vocabulary)
        #expect(wording.readingSentence(membershipEnds, context) == nil)
        let fromPerson = wording.listedLine(membershipEnds, context, true)
        #expect(fromPerson.label == L10n.string(Text.belongs) && fromPerson.value == "Smith household")
        let fromOrganization = wording.listedLine(membershipEnds, context, false)
        #expect(fromOrganization.label == L10n.string(Text.belongs) && fromOrganization.value == "Ellen Smith")

        // A membership role term reads against the Property the rule supplies.
        let roleProperty = CatalogProperty(
            id: "p-membership-role", key: SeededPropertyKey.membershipRole, origin: CatalogOrigin.provenencia,
            label: "membership role", description: "", valueType: "term"
        )
        let member = CatalogPropertyTerm(
            id: "term-member", propertyID: roleProperty.id, key: SeededMembershipRoleTerm.member,
            origin: CatalogOrigin.provenencia, label: "Member", description: ""
        )
        let roleContext = BridgeTermContext(term: member, property: roleProperty, vocabulary: vocabulary)
        #expect(wording.listedLine(membershipEnds, roleContext, true).label == Text.roleIn("Member"))
        #expect(wording.listedLine(membershipEnds, roleContext, false).label == "Member")
        #expect(wording.readingSentence(membershipEnds, roleContext) == "Ellen Smith was a member of Smith household")

        // An organization participation picked event first: the saved order is organization, event.
        let participation = try ready(CitationComposerAuthoring.resolvePair(
            endA: event.id, endB: household.id, termID: "", vocabulary: vocabulary
        ))
        #expect(participation.endATitle == L10n.string(Text.eventEnd))
        #expect(participation.endBTitle == L10n.string(Text.organizationEnd))
        #expect(!participation.canSwap)
        let participationRule = try #require(
            CatalogConnectRule.bridge("organization_participation", in: CatalogConnectRule.productMatrix)
        )
        let participationEnds = BridgeEnds(from: event, to: household, rule: participationRule)
        #expect(participationEnds.a.id == household.id)
        let participationWording = BridgeKindDescriptor.organizationParticipation.composer
        #expect(participationWording.readingSentence(participationEnds, context)
            == "Smith household took part in Residence, 1901")
        let takesPart = participationWording.listedLine(participationEnds, context, false)
        #expect(takesPart.label == L10n.string(Text.takesPart) && takesPart.value == "Smith household")
    }

    /// A reversed pick reads and lists the way `main` did: the event first for a location, the
    /// person first for a participation.
    @Test func reversedPicksReadAndListLikeMain() throws {
        typealias Text = L10n.CitationComposer
        let event = subject("e1", "Birth", "event")
        let place = subject("pl1", "Leeds", "place")
        let person = subject("p1", "Ada", "person")
        let property = CatalogProperty(
            id: "p-role", key: SeededPropertyKey.role, origin: CatalogOrigin.provenencia, label: "role",
            description: "", valueType: "term"
        )
        let term = CatalogPropertyTerm(
            id: "term-user-godfather", propertyID: property.id, key: "godfather",
            origin: CatalogOrigin.user, label: "Godfather", description: ""
        )
        var vocabulary = vocabulary([event, place, person])
        vocabulary.propertiesByID = [property.id: property]
        vocabulary.termsByPropertyID[property.id] = [term]
        let context = BridgeTermContext(term: nil, property: nil, vocabulary: vocabulary)

        // Location picked place first.
        let locationRule = try #require(CatalogConnectRule.bridge("location", in: CatalogConnectRule.productMatrix))
        let locationEnds = BridgeEnds(from: place, to: event, rule: locationRule)
        let location = BridgeKindDescriptor.location.composer
        #expect(location.readingSentence(locationEnds, context) == ConnectionSentenceRegistry.sentence(
            kind: .location, endpointA: "Birth", endpointB: "Leeds", term: nil
        ))
        let atEvent = location.listedLine(locationEnds, context, true)
        #expect(atEvent.label == L10n.string(Text.atWord) && atEvent.value == "Leeds")
        let siteOf = location.listedLine(locationEnds, context, false)
        #expect(siteOf.label == L10n.string(Text.siteOfWord) && siteOf.value == "Birth")

        // Participation picked event first, with a role term.
        let participationRule = try #require(
            CatalogConnectRule.bridge("participation", in: CatalogConnectRule.productMatrix)
        )
        let roleContext = BridgeTermContext(term: term, property: property, vocabulary: vocabulary)
        let ends = BridgeEnds(from: event, to: person, rule: participationRule)
        #expect(ends.a.id == person.id)
        let reading = BridgeKindDescriptor.participation.composer.readingSentence(ends, roleContext)
        #expect(reading == ConnectionSentenceRegistry.sentence(
            kind: .participation, endpointA: "Ada", endpointB: "Birth",
            term: "Godfather", termKey: nil, eventType: nil
        ))
        let row = ConnectionRow(
            id: UUID(), isPending: false, fromSubjectID: event.id, toSubjectID: person.id, fromLabel: "",
            toLabel: "", bridgeTypeKey: "participation", bridgeID: "bridge-1", sentence: "",
            termProperty: property, roleTermID: term.id, termTouched: false, isSaving: false
        )
        let groups = CitationComposerAuthoring.groups(observations: [], connections: [row], vocabulary: vocabulary)
        func line(_ id: String) -> CitationSavedLine? { groups.first { $0.subjectID == id }?.lines.first }
        #expect(line(person.id)?.label == Text.roleIn("Godfather"))
        #expect(line(person.id)?.valueText == "Birth")
        #expect(line(event.id)?.label == "Godfather")
        #expect(line(event.id)?.valueText == "Ada")
    }

    /// A bridge type with no `EvidenceBridgeKind` reads as a plain pair, in pick order.
    @Test func unknownBridgeReadsGeneric() throws {
        typealias Text = L10n.CitationComposer
        let descriptor = BridgeKindDescriptor.of(bridgeTypeKey: "plugin_link")
        #expect(descriptor.copy.composerKind.key == Text.bridgeKindOther.key)
        #expect(descriptor.copy.composerPairHint == nil)

        let event = subject("e1", "A", "event")
        let person = subject("p1", "B", "person")
        // Even a rule that would orient person first leaves a plugin's ends in pick order.
        let rule = CatalogConnectRule(
            fromTypeKey: "event", toTypeKey: "person", bridgeTypeKey: "plugin_link",
            edgePropertyKeys: ["person", "event"], disambiguation: "none", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "person", endpointTypeKey: "person"),
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
            ]
        )
        let ends = BridgeEnds(from: event, to: person, rule: rule)
        #expect(ends.a.id == event.id)
        let context = BridgeTermContext(term: nil, property: nil, vocabulary: .empty)
        let titles = descriptor.composer.endTitles(ends, context)
        #expect(titles.a == L10n.string(Text.endA) && titles.b == L10n.string(Text.endB) && !titles.canSwap)
        #expect(texts(descriptor.composer.pieces(ends)) == ["A", "B"])
        #expect(descriptor.composer.readingSentence(ends, context) == nil)
        #expect(ConnectionSentenceRegistry.sentence(kind: nil, endpointA: "A", endpointB: "B", term: nil) == "A, B")
        #expect(ConnectEndpointBinding.pendingSentence(
            rule: rule, fromID: event.id, fromTypeKey: "event", fromLabel: "A",
            toID: person.id, toTypeKey: "person", toLabel: "B"
        ) == "A, B")
    }

    /// A refused pair keeps the copy it read before the table, in either pick order.
    @Test func refusalsKeepTodaysCopy() {
        typealias Text = L10n.CitationComposer
        let person = subject("p1", "Ada Byron", "person")
        let place = subject("pl1", "Leeds", "place")
        let one = subject("e1", "Birth", "event")
        let two = subject("e2", "Death", "event")
        let other = subject("p2", "Bo", "person")
        let household = subject("o1", "Smith household", "organization")
        var vocabulary = vocabulary([person, place, one, two, other, household])
        vocabulary.connectRules.removeAll { $0.bridgeTypeKey == "relationship" }
        vocabulary.connectRules.append(CatalogConnectRule(
            fromTypeKey: "person", toTypeKey: "person", bridgeTypeKey: "", edgePropertyKeys: [],
            disambiguation: "", refuse: true
        ))
        func refusal(_ endA: String, _ endB: String) -> (title: String, message: String)? {
            guard case .refused(let title, let message) = CitationComposerAuthoring.resolvePair(
                endA: endA, endB: endB, termID: "", vocabulary: vocabulary
            ) else { return nil }
            return (title, message)
        }
        let personPlace = refusal(person.id, place.id)
        #expect(personPlace?.title == L10n.string(Text.personPlaceTitle))
        #expect(personPlace?.message == Text.personPlaceBody(person: "Ada Byron", place: "Leeds"))
        // The same pair the other way round names the person first all the same.
        #expect(refusal(place.id, person.id)?.message == personPlace?.message)
        // An organization and a place read their own row, in either pick order.
        let organizationPlace = refusal(household.id, place.id)
        #expect(organizationPlace?.title == L10n.string(Text.organizationPlaceTitle))
        #expect(organizationPlace?.message == "Bridge Smith household to an event held at Leeds.")
        #expect(refusal(place.id, household.id)?.message == organizationPlace?.message)
        let twoEvents = refusal(one.id, two.id)
        #expect(twoEvents?.title == L10n.string(Text.twoEventsTitle))
        #expect(twoEvents?.message == L10n.string(Text.twoEventsBody))
        let personPerson = refusal(person.id, other.id)
        #expect(personPerson?.title == L10n.string(Text.refusedPairTitle))
        #expect(personPerson?.message == L10n.string(Text.refusedPairBody))

        // With no rules loaded a pair reads the copy of its own kinds.
        vocabulary.connectRules = []
        let unloaded = refusal(person.id, one.id)
        #expect(unloaded?.title == L10n.string(Text.refusedPairTitle))
        #expect(unloaded?.message == L10n.string(Text.refusedPairBody))
        #expect(refusal(person.id, place.id)?.title == L10n.string(Text.personPlaceTitle))
        #expect(refusal(person.id, place.id)?.message == personPlace?.message)
        #expect(refusal(one.id, two.id)?.title == L10n.string(Text.twoEventsTitle))
        #expect(refusal(one.id, two.id)?.message == L10n.string(Text.twoEventsBody))
    }
}
