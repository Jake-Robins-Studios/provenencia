import Foundation

/// What the app holds about one primary kind: its copy, the Property that names its card, its
/// workspace section and the sections its record page offers. Per-kind copy and wiring read it
/// through `EvidencePrimaryKind.descriptor`; a new kind's steps are the "A primary kind in Swift"
/// row of "Adding a primary kind" in `add-seeded-vocabulary`. What the engine decides per
/// kind (a handle's page, a title) is sent, or pinned to Go by `TestSwiftVocabularyMatchesGo`.
struct PrimaryKindDescriptor: Sendable {
    let copy: L10n.PrimaryKindCopy
    /// The Property whose Observation names a card of the kind; nil when Go titles the card (event).
    /// Pinned to `vocabkey.TitleProperty`.
    let namingPropertyKey: String?
    /// The workspace section that lists the kind and opens its records.
    let section: WorkspaceSection
    /// The sections a record page of the kind offers, in order; `[]` for a page with one.
    let pageSections: [ConclusionPageSection]

    static let person = PrimaryKindDescriptor(copy: .person, namingPropertyKey: SeededPropertyKey.name, section: .persons, pageSections: ConclusionPageSection.allCases)
    static let event = PrimaryKindDescriptor(copy: .event, namingPropertyKey: nil, section: .events, pageSections: [])
    static let place = PrimaryKindDescriptor(copy: .place, namingPropertyKey: SeededPropertyKey.toponym, section: .places, pageSections: [])
    static let organization = PrimaryKindDescriptor(copy: .organization, namingPropertyKey: SeededPropertyKey.organizationName, section: .organizations, pageSections: [])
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
