import Foundation

/// What the app holds about one bridge kind: its copy, its connect sentence and its Citation
/// composer wording. Per-kind wiring reads it through `EvidenceBridgeKind.descriptor`, so a new
/// kind is an `EvidenceBridgeKind` case, a `L10n.BridgeKindCopy` static, a static here, and its
/// arm in `descriptor`. What the engine decides per bridge (its edges, its term and sentence
/// Properties) is read from its `CatalogConnectRule`, never restated here.
struct BridgeKindDescriptor: Sendable {
    let copy: L10n.BridgeKindCopy
    let sentence: ConnectionSentenceRegistry.KindEntry
    let composer: BridgeComposerWording

    private typealias Text = L10n.EvidenceGraph

    static let relationship = BridgeKindDescriptor(
        copy: .relationship,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: {
                Text.bridgeSummaryRelationship(person: $0.a, type: $0.termLabel ?? "", related: $0.b)
            },
            noTerm: { Text.bridgeSummaryRelationshipFallback(person: $0.a, related: $0.b) },
            phrase: { term in
                guard let term else { return L10n.string(Text.bridgeSummaryRelationshipBare) }
                return Text.bridgeSummaryRelationshipTypeOnly(type: term)
            }
        ),
        composer: .relationship
    )

    static let participation = BridgeKindDescriptor(
        copy: .participation,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: {
                Text.bridgeSummaryParticipation(person: $0.a, role: $0.termLabel ?? "", event: $0.b)
            },
            noTerm: { Text.bridgeSummaryParticipationFallback(person: $0.a, event: $0.b) },
            phrase: { term in
                guard let term else { return L10n.string(Text.bridgeSummaryParticipationBare) }
                return Text.bridgeSummaryParticipationRoleOnly(role: term)
            }
        ),
        composer: .participation
    )

    static let location = BridgeKindDescriptor(
        copy: .location,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: { Text.bridgeSummaryLocation(event: $0.a, place: $0.b) },
            phrase: { _ in L10n.string(Text.bridgeSummaryLocationBare) }
        ),
        composer: .location
    )

    static let placeRelationship = BridgeKindDescriptor(
        copy: .placeRelationship,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: {
                Text.bridgeSummaryPlaceRelationship(from: $0.a, type: $0.termLabel ?? "", to: $0.b)
            },
            noTerm: { Text.bridgeSummaryPlaceRelationshipFallback(from: $0.a, to: $0.b) },
            phrase: { term in
                guard let term else { return L10n.string(Text.bridgeSummaryPlaceRelationshipBare) }
                return Text.bridgeSummaryPlaceRelationshipTypeOnly(type: term)
            }
        ),
        composer: .placeRelationship
    )

    static let organizationMembership = BridgeKindDescriptor(
        copy: .organizationMembership,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: {
                Text.bridgeSummaryOrganizationMembership(person: $0.a, role: $0.termLabel ?? "", organization: $0.b)
            },
            noTerm: { Text.bridgeSummaryOrganizationMembershipFallback(person: $0.a, organization: $0.b) },
            phrase: { term in
                guard let term else { return L10n.string(Text.bridgeSummaryOrganizationMembershipBare) }
                return Text.bridgeSummaryOrganizationMembershipRoleOnly(role: term)
            }
        ),
        composer: .organizationMembership
    )

    static let organizationParticipation = BridgeKindDescriptor(
        copy: .organizationParticipation,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: { Text.bridgeSummaryOrganizationParticipation(organization: $0.a, event: $0.b) },
            phrase: { _ in L10n.string(Text.bridgeSummaryOrganizationParticipationBare) }
        ),
        composer: .organizationParticipation
    )

    /// A bridge type with no `EvidenceBridgeKind` (a plugin's): the two names, in pick order.
    static let generic = BridgeKindDescriptor(
        copy: .generic,
        sentence: ConnectionSentenceRegistry.KindEntry(
            sentence: { L10n.CitationComposer.bridgeEndsReading(endA: $0.a, endB: $0.b) },
            phrase: { _ in L10n.string(L10n.CitationComposer.bridgeKindOther) }
        ),
        composer: .generic
    )

    /// The descriptor of the kind a bridge type key names, or `.generic` for a type with none.
    static func of(bridgeTypeKey: String) -> BridgeKindDescriptor {
        EvidenceBridgeKind(rawValue: bridgeTypeKey)?.descriptor ?? .generic
    }
}

extension EvidenceBridgeKind {
    /// One arm per kind: a new case does not compile without its descriptor.
    var descriptor: BridgeKindDescriptor {
        switch self {
        case .relationship: .relationship
        case .participation: .participation
        case .location: .location
        case .placeRelationship: .placeRelationship
        case .organizationMembership: .organizationMembership
        case .organizationParticipation: .organizationParticipation
        }
    }
}
