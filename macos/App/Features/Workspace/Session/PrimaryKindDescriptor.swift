import Foundation

/// What the app holds about one primary kind: its copy and the Property that names its card.
/// Per-kind copy and wiring read it through `EvidencePrimaryKind.descriptor`, so a new kind
/// is an `EvidencePrimaryKind` case, a `L10n.PrimaryKindCopy` static, a descriptor arm here,
/// and a `PVKindColorSet` case. What the engine decides per
/// kind (a handle's page, a title) is sent, or pinned to Go by `TestSwiftVocabularyMatchesGo`.
struct PrimaryKindDescriptor: Sendable {
    let copy: L10n.PrimaryKindCopy
    /// The Property whose Observation names a card of the kind; nil when Go titles the card (event).
    /// Pinned to `vocabkey.TitleProperty`.
    let namingPropertyKey: String?

    static let person = PrimaryKindDescriptor(copy: .person, namingPropertyKey: SeededPropertyKey.name)
    static let event = PrimaryKindDescriptor(copy: .event, namingPropertyKey: nil)
    static let place = PrimaryKindDescriptor(copy: .place, namingPropertyKey: SeededPropertyKey.toponym)
    static let organization = PrimaryKindDescriptor(copy: .organization, namingPropertyKey: SeededPropertyKey.organizationName)
}

extension EvidencePrimaryKind {
    /// One arm per kind: a new case does not compile without its descriptor.
    var descriptor: PrimaryKindDescriptor {
        switch self {
        case .person: .person
        case .event: .event
        case .place: .place
        case .organization: .organization
        }
    }
}
