import Foundation

/// Every connection sentence, as data. Each kind has one `KindEntry`, held by its
/// `BridgeKindDescriptor` (its default wording); a `Sentence` words one role /
/// type term key, and for a participation one event type, more specifically.
/// Adding wording for another event or role is one `Sentence` here.
enum ConnectionSentenceRegistry {
    /// The two endpoint nouns in the kind's A/B order (participation A = person,
    /// B = event; location A = event, B = place; relationship and place
    /// relationship A = from, B = to; organization membership A = person, B =
    /// organization; organization participation A = organization, B = event) and the term's display label.
    struct Slots: Sendable {
        var a: String
        var b: String
        var termLabel: String?
    }

    /// What a kind always has: its default wording. The term it names comes from the bridge's
    /// engine rule (`CatalogConnectRule.termPropertyKey`), not from here.
    struct KindEntry: Sendable {
        /// The sentence when both endpoints and a term label are known.
        var sentence: @Sendable (Slots) -> String
        /// The sentence when both endpoints are known but there is no term
        /// (the kind's `sentence` when nil).
        var noTerm: (@Sendable (Slots) -> String)?
        /// The relational phrase on a card, given the term label.
        var phrase: @Sendable (String?) -> String
    }

    /// Wording for one term key (and optionally one event type) of a kind.
    struct Sentence: Sendable {
        var kind: EvidenceBridgeKind
        /// Role / relationship type term key.
        var term: String
        /// Event type term key (participation only); nil matches any event.
        var eventType: String?
        var sentence: @Sendable (Slots) -> String
        /// The card phrase; the kind's when nil.
        var phrase: (@Sendable (String?) -> String)?
    }

    private typealias Text = L10n.EvidenceGraph

    /// The term label as every sentence reads it mid-line ("spouse"):
    /// lowercased for the current locale; blank is nil. The one place a term
    /// is lowercased.
    private static func termInLowercase(_ term: String?) -> String? {
        guard let term = term?.trimmingCharacters(in: .whitespacesAndNewlines), !term.isEmpty else { return nil }
        return term.lowercased(with: .autoupdatingCurrent)
    }

    static let sentences: [Sentence] = [
        subjectSentence(SeededEventTypeTerm.birth) { Text.bridgeSentenceBirthSubject(person: $0.a) },
        subjectSentence(SeededEventTypeTerm.death) { Text.bridgeSentenceDeathSubject(person: $0.a) },
        subjectSentence(SeededEventTypeTerm.baptism) { Text.bridgeSentenceBaptismSubject(person: $0.a) },
        subjectSentence(SeededEventTypeTerm.marriage) {
            Text.bridgeSentenceMarriageSubject(person: $0.a, event: $0.b)
        },
        subjectSentence(SeededEventTypeTerm.funeral) {
            Text.bridgeSentenceFuneralSubject(person: $0.a, event: $0.b)
        },
        subjectSentence(SeededEventTypeTerm.burial) { Text.bridgeSentenceBurialSubject(person: $0.a) },
        namedTermSentence(
            .placeRelationship,
            SeededPlaceRelationshipTypeTerm.partOf,
            name: L10n.PropertyTerm.placeRelationshipPartOf
        ) { Text.bridgeSentencePlacePartOf(part: $0.a, whole: $0.b) },
        namedTermSentence(
            .placeRelationship,
            SeededPlaceRelationshipTypeTerm.succeededBy,
            name: L10n.PropertyTerm.placeRelationshipSucceededBy
        ) { Text.bridgeSentencePlaceSucceededBy(earlier: $0.a, later: $0.b) },
        Sentence(
            kind: .organizationMembership,
            term: SeededMembershipRoleTerm.member,
            eventType: nil,
            sentence: { Text.bridgeSentenceOrganizationMembershipMember(person: $0.a, organization: $0.b) },
            phrase: { _ in L10n.string(Text.bridgeSentenceOrganizationMembershipMemberPhrase) }
        ),
        Sentence(kind: .relationship, term: SeededRelationshipTypeTerm.spouse, eventType: nil, sentence: {
            Text.bridgeSentenceSpouse(a: $0.a, b: $0.b)
        }),
        Sentence(kind: .relationship, term: SeededRelationshipTypeTerm.sibling, eventType: nil, sentence: {
            Text.bridgeSentenceSibling(a: $0.a, b: $0.b)
        }),
    ]

    /// A row whose card phrase is the product term's own name ("Part of"), not
    /// the kind's "Is … of" around a label. Every composer-worded term's row
    /// comes from here, so its phrase never depends on the row's author.
    private static func namedTermSentence(
        _ kind: EvidenceBridgeKind,
        _ term: String,
        name: LocalizedStringResource,
        sentence: @escaping @Sendable (Slots) -> String
    ) -> Sentence {
        Sentence(kind: kind, term: term, eventType: nil, sentence: sentence, phrase: { _ in L10n.string(name) })
    }

    private static func subjectSentence(
        _ eventType: String,
        sentence: @escaping @Sendable (Slots) -> String
    ) -> Sentence {
        Sentence(kind: .participation, term: SeededRoleTerm.subject, eventType: eventType, sentence: sentence)
    }

    /// The wording a kind reads with: its descriptor's, or the generic one for a bridge type
    /// with no `EvidenceBridgeKind`.
    private static func entry(of kind: EvidenceBridgeKind?) -> KindEntry {
        kind?.descriptor.sentence ?? BridgeKindDescriptor.generic.sentence
    }

    /// The most specific wording: kind + term key + event type, then kind +
    /// term key. nil means the kind's entry words it.
    static func lookup(
        kind: EvidenceBridgeKind?,
        term: String?,
        eventType: String?,
        in sentences: [Sentence] = Self.sentences
    ) -> Sentence? {
        guard let kind, let term else { return nil }
        let ofKind = sentences.filter { $0.kind == kind && $0.term == term }
        if let eventType, let found = ofKind.first(where: { $0.eventType == eventType }) {
            return found
        }
        return ofKind.first { $0.eventType == nil }
    }

    /// Relational phrase only; a specific sentence's own phrase wins.
    static func phrase(
        kind: EvidenceBridgeKind?,
        term: String?,
        termKey: String? = nil,
        eventType: String? = nil,
        in sentences: [Sentence] = Self.sentences
    ) -> String {
        phrase(kind: kind, lowercasedTerm: termInLowercase(term), termKey: termKey, eventType: eventType, in: sentences)
    }

    private static func phrase(
        kind: EvidenceBridgeKind?,
        lowercasedTerm: String?,
        termKey: String?,
        eventType: String?,
        in sentences: [Sentence]
    ) -> String {
        let specific = lookup(kind: kind, term: termKey, eventType: eventType, in: sentences)
        return (specific?.phrase ?? entry(of: kind).phrase)(lowercasedTerm)
    }

    /// The term as a reason names the connection: "spouse", "subject". nil
    /// when the bridge has no term to name (a location's rule has none, so it is never given one).
    static func reasonRole(term: String?) -> String? {
        termInLowercase(term)
    }

    /// The sentence for a kind's endpoints (A/B as `Slots` documents). With an
    /// endpoint missing it is the relational phrase.
    static func sentence(
        kind: EvidenceBridgeKind?,
        endpointA: String?,
        endpointB: String?,
        term: String?,
        termKey: String? = nil,
        eventType: String? = nil,
        in sentences: [Sentence] = Self.sentences
    ) -> String {
        let term = termInLowercase(term)
        guard let endpointA, let endpointB else {
            return phrase(kind: kind, lowercasedTerm: term, termKey: termKey, eventType: eventType, in: sentences)
        }
        let slots = Slots(a: endpointA, b: endpointB, termLabel: term)
        if let specific = lookup(kind: kind, term: termKey, eventType: eventType, in: sentences) {
            return specific.sentence(slots)
        }
        let entry = entry(of: kind)
        if term != nil { return entry.sentence(slots) }
        return (entry.noTerm ?? entry.sentence)(slots)
    }
}
