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
        ]
        func keys(_ copy: L10n.BridgeKindCopy) -> [String?] {
            [copy.editTitle.key, copy.composerKind.key, copy.composerPairHint?.key, copy.composerTermPlaceholder.key]
        }
        for kind in EvidenceBridgeKind.allCases {
            #expect(keys(kind.descriptor.copy) == expected[kind]?.map { $0?.key }, "\(kind)")
        }
    }
}
