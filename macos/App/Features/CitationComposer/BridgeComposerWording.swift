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
        let first = rule.flatMap {
            ConnectEndpointBinding.readingOrder(
                rule: $0,
                fromID: from.id, fromTypeKey: from.typeKey, fromLabel: from.label,
                toID: to.id, toTypeKey: to.typeKey, toLabel: to.label
            )?.first.id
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

extension BridgeComposerWording {
    private typealias Text = L10n.CitationComposer

    static let relationship = BridgeComposerWording(
        endTitles: { _, context in
            if let term = context.term {
                let name = context.relationshipName(term)
                let inverseName = context.inverseTerm().map(context.relationshipName)
                return (name, inverseName ?? name, true)
            }
            return (L10n.string(Text.firstPerson), L10n.string(Text.secondPerson), true)
        },
        pieces: { ends in
            [
                .word(text: ends.a.label, strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeIsThe), strong: false, slot: 0),
                .term,
                .word(text: L10n.string(Text.bridgeOf), strong: false, slot: 0),
                .word(text: ends.b.label, strong: true, slot: 0),
            ]
        },
        listedLine: { ends, context, viewingA in
            let spoken = viewingA ? context.term : context.inverseTerm() ?? context.term
            let label = spoken.map { Text.termOf(context.relationshipName($0)) }
                ?? L10n.string(Text.bridgeKindRelationship)
            return (label, (viewingA ? ends.b : ends.a).label)
        },
        readingSentence: { ends, context in
            guard let term = context.term else { return nil }
            return ConnectionSentenceRegistry.sentence(
                kind: .relationship,
                endpointA: ends.a.label,
                endpointB: ends.b.label,
                term: context.relationshipName(term),
                termKey: term.productKey
            )
        }
    )

    static let participation = BridgeComposerWording(
        endTitles: { _, _ in
            (L10n.string(Text.participantEnd), L10n.string(Text.eventEnd), false)
        },
        pieces: { ends in
            [
                .word(text: ends.a.label, strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeTookPartIn), strong: false, slot: 0),
                .word(text: Text.bridgeTheEvent(ends.b.label), strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeAs), strong: false, slot: 0),
                .term,
            ]
        },
        listedLine: { ends, context, viewingA in
            let roleName = context.term.map {
                PropertyTermDisplay.name(term: $0, propertyKey: SeededPropertyKey.role)
            }
            if viewingA {
                let label = roleName.map { Text.roleIn($0) } ?? L10n.string(Text.takesPart)
                return (label, ends.b.label)
            }
            return (roleName ?? L10n.string(Text.takesPart), ends.a.label)
        },
        readingSentence: { ends, context in
            guard let term = context.term else { return nil }
            return ConnectionSentenceRegistry.sentence(
                kind: .participation,
                endpointA: ends.a.label,
                endpointB: ends.b.label,
                term: PropertyTermDisplay.name(term: term, propertyKey: SeededPropertyKey.role),
                termKey: term.productKey,
                eventType: ends.b.eventTypeKey
            )
        }
    )

    static let location = BridgeComposerWording(
        endTitles: { _, _ in
            (L10n.string(Text.eventEnd), L10n.string(Text.placeEnd), false)
        },
        pieces: { ends in
            [
                .word(text: L10n.string(Text.bridgeTheWord), strong: false, slot: 0),
                .word(text: ends.a.label, strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeTookPlaceAtWords), strong: false, slot: 0),
                .word(text: ends.b.label, strong: true, slot: 0),
            ]
        },
        listedLine: { ends, _, viewingA in
            viewingA
                ? (L10n.string(Text.atWord), ends.b.label)
                : (L10n.string(Text.siteOfWord), ends.a.label)
        },
        readingSentence: { ends, _ in
            ConnectionSentenceRegistry.sentence(
                kind: .location, endpointA: ends.a.label, endpointB: ends.b.label, term: nil
            )
        }
    )

    static let placeRelationship = BridgeComposerWording(
        endTitles: { _, context in
            if let wording = CitationComposerAuthoring.termWording(context.term, property: context.property) {
                return (L10n.string(wording.fromEnd), L10n.string(wording.toEnd), true)
            }
            if let term = context.term { return (term.label, term.label, true) }
            return (L10n.string(Text.firstPlace), L10n.string(Text.secondPlace), true)
        },
        pieces: { ends in
            [
                .word(text: ends.a.label, strong: true, slot: 0),
                .term,
                .word(text: ends.b.label, strong: true, slot: 0),
            ]
        },
        listedLine: { ends, context, viewingA in
            let other = (viewingA ? ends.b : ends.a).label
            if !viewingA, let wording = CitationComposerAuthoring.termWording(context.term, property: context.property) {
                return (L10n.string(wording.farEnd), other)
            }
            let label = context.term.map {
                PropertyTermDisplay.name(term: $0, propertyKey: SeededPropertyKey.placeRelationshipType)
            } ?? L10n.string(Text.bridgeKindPlace)
            return (label, other)
        },
        readingSentence: { ends, context in
            guard let term = context.term, let key = term.productKey,
                  ConnectionSentenceRegistry.lookup(kind: .placeRelationship, term: key, eventType: nil) != nil
            else { return nil }
            return ConnectionSentenceRegistry.sentence(
                kind: .placeRelationship,
                endpointA: ends.a.label,
                endpointB: ends.b.label,
                term: PropertyTermDisplay.name(term: term, propertyKey: SeededPropertyKey.placeRelationshipType),
                termKey: key
            )
        }
    )

    static let organizationMembership = BridgeComposerWording(
        endTitles: { _, _ in
            (L10n.string(Text.memberEnd), L10n.string(Text.organizationEnd), false)
        },
        pieces: { ends in
            [
                .word(text: ends.a.label, strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeBelongedTo), strong: false, slot: 0),
                .word(text: ends.b.label, strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeAs), strong: false, slot: 0),
                .term,
            ]
        },
        listedLine: { ends, context, viewingA in
            let roleName = context.term.map {
                PropertyTermDisplay.name(term: $0, propertyKey: SeededPropertyKey.membershipRole)
            }
            if viewingA {
                let label = roleName.map { Text.roleIn($0) } ?? L10n.string(Text.belongs)
                return (label, ends.b.label)
            }
            return (roleName ?? L10n.string(Text.belongs), ends.a.label)
        },
        readingSentence: { ends, context in
            guard let term = context.term else { return nil }
            return ConnectionSentenceRegistry.sentence(
                kind: .organizationMembership,
                endpointA: ends.a.label,
                endpointB: ends.b.label,
                term: PropertyTermDisplay.name(term: term, propertyKey: SeededPropertyKey.membershipRole),
                termKey: term.productKey
            )
        }
    )

    static let organizationParticipation = BridgeComposerWording(
        endTitles: { _, _ in
            (L10n.string(Text.organizationEnd), L10n.string(Text.eventEnd), false)
        },
        pieces: { ends in
            [
                .word(text: ends.a.label, strong: true, slot: 0),
                .word(text: L10n.string(Text.bridgeTookPartIn), strong: false, slot: 0),
                .word(text: Text.bridgeTheEvent(ends.b.label), strong: true, slot: 0),
            ]
        },
        listedLine: { ends, _, viewingA in
            (L10n.string(Text.takesPart), (viewingA ? ends.b : ends.a).label)
        },
        readingSentence: { ends, _ in
            ConnectionSentenceRegistry.sentence(
                kind: .organizationParticipation,
                endpointA: ends.a.label,
                endpointB: ends.b.label,
                term: nil
            )
        }
    )
}
