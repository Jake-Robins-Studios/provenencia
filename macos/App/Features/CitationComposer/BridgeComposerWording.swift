import Foundation

/// The two ends of a bridge, in the order the bridge saves them: `a` is edge 0's Subject
/// (`ConnectEndpointBinding.bind`), the one orientation rule the composer saves with. A bridge
/// kind's wording is written for `a` and `b`, never for which one was picked first.
struct BridgeEnds: Sendable {
    let a: CitationComposerModel.GraphSubjectOption
    let b: CitationComposerModel.GraphSubjectOption

    /// `from` and `to` are the pick order. With no rule, a rule `bind` cannot orient, or a bridge
    /// type with no `EvidenceBridgeKind`, `a` is `from`.
    init(
        from: CitationComposerModel.GraphSubjectOption,
        to: CitationComposerModel.GraphSubjectOption,
        rule: CatalogConnectRule?
    ) {
        let first = rule.flatMap { rule -> String? in
            guard EvidenceBridgeKind(rawValue: rule.bridgeTypeKey) != nil else { return nil }
            return ConnectEndpointBinding.bind(
                rule: rule,
                fromID: from.id, fromTypeKey: from.typeKey, fromLabel: from.label,
                toID: to.id, toTypeKey: to.typeKey, toLabel: to.label
            )?.first?.subjectID
        }
        if first == to.id, to.id != from.id {
            a = to
            b = from
        } else {
            a = from
            b = to
        }
    }
}

/// The term a bridge is saved with and what the composer reads it against.
struct BridgeTermContext: Sendable {
    let term: CatalogPropertyTerm?
    let property: CatalogProperty?
    let vocabulary: CitationComposerVocabulary

    /// A relationship term as a row or a reading names it.
    func relationshipName(_ term: CatalogPropertyTerm) -> String {
        PropertyTermDisplay.name(term: term, propertyKey: SeededPropertyKey.relationshipType)
    }

    /// The term the other end of a relationship reads, when the term has one.
    func inverseTerm() -> CatalogPropertyTerm? {
        guard let term, let property,
              let inverseKey = term.productKey.flatMap({ SeededRelationshipTypeTerm.inverse[$0] })
        else { return nil }
        return vocabulary.termsByPropertyID[property.id]?.first { $0.productKey == inverseKey }
    }
}

/// How the Citation composer words one bridge kind. Every closure reads `ends.a` and `ends.b`.
struct BridgeComposerWording: Sendable {
    /// The two end titles for `ends.a` and `ends.b`, and whether the pair can swap.
    let endTitles: @Sendable (BridgeEnds, BridgeTermContext) -> (a: String, b: String, canSwap: Bool)
    /// The sentence's pieces; `CitationBridgeSentence` numbers the word slots.
    let pieces: @Sendable (BridgeEnds) -> [CitationBridgeSentence.Piece]
    /// A saved bridge's line on one end's group; `viewingA` is whether that end is `ends.a`.
    let listedLine: @Sendable (BridgeEnds, BridgeTermContext, _ viewingA: Bool) -> (label: String, value: String)
    /// The sentence the composer reads back, nil when the kind has none for this pair.
    let readingSentence: @Sendable (BridgeEnds, BridgeTermContext) -> String?

    /// A bridge type with no `EvidenceBridgeKind`: the two names, in pick order.
    static let generic = BridgeComposerWording(
        endTitles: { _, _ in
            (L10n.string(L10n.CitationComposer.endA), L10n.string(L10n.CitationComposer.endB), false)
        },
        pieces: { ends in
            [
                .word(text: ends.a.label, strong: true, slot: 0),
                .word(text: ends.b.label, strong: true, slot: 0),
            ]
        },
        listedLine: { ends, _, viewingA in
            ("", (viewingA ? ends.b : ends.a).label)
        },
        readingSentence: { _, _ in nil }
    )
}
