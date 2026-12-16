import Foundation
import Testing
@testable import Provenencia

@Suite
struct BridgeKindDescriptorTests {
    /// Each kind's copy is the resources it read before the descriptor, so no string moved ends.
    @Test func copyKeepsTodaysResources() {
        typealias Composer = L10n.CitationComposer
        let expected: [EvidenceBridgeKind: [LocalizedStringResource?]] = [
            .relationship: [
                Composer.bridgeKindRelationship,
                Composer.pairPersonPerson, Composer.termPlaceholderRelationship,
            ],
            .participation: [
                Composer.bridgeKindParticipation,
                Composer.pairPersonEvent, Composer.termPlaceholderRole,
            ],
            .location: [
                Composer.bridgeKindLocation,
                Composer.pairEventPlace, Composer.termPlaceholderRelationship,
            ],
            .placeRelationship: [
                Composer.bridgeKindPlace,
                Composer.pairPlacePlace, Composer.termPlaceholderRelation,
            ],
            .organizationMembership: [
                Composer.bridgeKindOrganizationMembership,
                Composer.pairPersonOrganization, Composer.termPlaceholderRole,
            ],
            .organizationParticipation: [
                Composer.bridgeKindOrganizationParticipation,
                Composer.pairOrganizationEvent, Composer.termPlaceholderRelationship,
            ],
        ]
        func keys(_ copy: L10n.BridgeKindCopy) -> [String?] {
            [copy.composerKind.key, copy.composerPairHint?.key, copy.composerTermPlaceholder.key]
        }
        for kind in EvidenceBridgeKind.allCases {
            #expect(keys(kind.descriptor.copy) == expected[kind]?.map { $0?.key }, "\(kind)")
        }
    }

    /// A bridge type with no `EvidenceBridgeKind` reads its copy and sentence as a plain pair.
    @Test func unknownBridgeReadsGeneric() {
        typealias Text = L10n.CitationComposer
        let descriptor = BridgeKindDescriptor.of(bridgeTypeKey: "plugin_link")
        #expect(descriptor.copy.composerKind.key == Text.bridgeKindOther.key)
        #expect(descriptor.copy.composerPairHint == nil)
        #expect(ConnectionSentenceRegistry.sentence(kind: nil, endpointA: "A", endpointB: "B", term: nil) == "A, B")
    }

    /// A refused pair keeps the copy it read before the table, in either pick order.
    @Test func refusalsKeepTodaysCopy() {
        typealias Text = L10n.CitationComposer
        let person = vocabularySubject("p1", "Ada Byron", "person")
        let place = vocabularySubject("pl1", "Leeds", "place")
        let one = vocabularySubject("e1", "Birth", "event")
        let two = vocabularySubject("e2", "Death", "event")
        let other = vocabularySubject("p2", "Bo", "person")
        let household = vocabularySubject("o1", "Smith household", "organization")
        var vocabulary = observationVocabulary(subjects: [person, place, one, two, other, household])
        vocabulary.connectRules.removeAll { $0.bridgeTypeKey == "relationship" }
        vocabulary.connectRules.append(CatalogConnectRule(
            fromTypeKey: "person", toTypeKey: "person", bridgeTypeKey: "", edgePropertyKeys: [],
            disambiguation: "", refuse: true
        ))
        func refusal(_ endA: String, _ endB: String) -> (title: String, message: String)? {
            guard case .refused(let refusal) = ObservationBridgePair.resolve(
                endA: endA, endB: endB, vocabulary: vocabulary
            ) else { return nil }
            return ConnectRefusalCopy.copy(for: refusal, fallbackMessage: Text.refusedPairBody)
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
