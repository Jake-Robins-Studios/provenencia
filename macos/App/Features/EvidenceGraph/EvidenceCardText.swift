import Foundation

/// Display and VoiceOver copy for one graph card, formatted once per graph
/// snapshot rather than in view bodies.
///
/// The graph's document body runs again on every drag frame. Formatting card
/// sentences and accessibility names there repeated the same work for every
/// card on every frame; building it with the snapshot (see
/// ``EvidenceGraphModel/displayText``) keeps formatting out of
/// the per-frame path. Views read these strings and format nothing.
///
/// Built on the main actor: the formatters live on the card view types.
struct EvidenceCardText: Equatable, Sendable {
    /// VoiceOver label for the card and its rotor entry.
    var accessibilityLabel: String
    /// Name of the card's delete accessibility action.
    var deleteActionName: String
    /// Primary cards: the footer action ("Promote …" / "Open person …").
    var footerActionName: String?
    /// Bridge cards: the edge sentence shown when the bridge is cited.
    var summary: String?

    @MainActor
    init(subject placed: EvidenceGraphPlacedSubject, orders: NameFormatOrders = NameFormatOrders()) {
        accessibilityLabel = EvidenceSubjectCard.accessibilityLabel(for: placed)
        deleteActionName = L10n.EvidenceGraph.deleteAccessibility(
            kind: placed.kind.rawValue,
            label: placed.subject.label.isEmpty ? placed.subject.ref : placed.subject.label,
            ref: placed.subject.ref
        )
        footerActionName = EvidenceSubjectCard.footerAccessibilityActionName(for: placed, orders: orders)
        summary = nil
    }

    @MainActor
    init(
        bridge placed: EvidenceGraphPlacedBridge,
        in snapshot: EvidenceGraphSnapshot,
        orders: NameFormatOrders = NameFormatOrders()
    ) {
        let sentence = EvidenceBridgeEdgeSummary.sentence(for: placed, in: snapshot, orders: orders)
        accessibilityLabel = EvidenceBridgeCard.accessibilityLabel(for: placed, in: snapshot)
        deleteActionName = L10n.EvidenceGraph.deleteAccessibility(
            kind: placed.kind.rawValue,
            label: sentence,
            ref: placed.subject.ref
        )
        footerActionName = nil
        summary = sentence
    }
}

/// One card's saved rows as VoiceOver reads them: found by id, with how many compete for each Property.
struct EvidenceCardSpokenRows {
    fileprivate var byID: [String: CatalogObservation]
    fileprivate var conflictCounts: [String: Int]

    /// `observations` are the rows the card lays out, in the order it lays them out.
    init(_ observations: [CatalogObservation], cardinalityByKey: [String: PropertyCardinality] = [:]) {
        EvidenceGraphRenderCounts.bump(.spokenRowsBuilt)
        byID = Dictionary(observations.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        conflictCounts = EvidenceCitedPropertyMarks.conflictCounts(in: observations, cardinalityByKey: cardinalityByKey)
    }
}

/// ``EvidenceCardText`` for every card in one graph snapshot, keyed by card id.
struct EvidenceGraphText: Equatable, Sendable {
    private var cards: [String: EvidenceCardText]
    private var orders: NameFormatOrders

    @MainActor
    init(snapshot: EvidenceGraphSnapshot, orders: NameFormatOrders = NameFormatOrders()) {
        var cards: [String: EvidenceCardText] = [:]
        cards.reserveCapacity(snapshot.subjects.count + snapshot.bridges.count)
        for placed in snapshot.subjects {
            cards[placed.id] = EvidenceCardText(subject: placed, orders: orders)
        }
        for placed in snapshot.bridges {
            cards[placed.id] = EvidenceCardText(bridge: placed, in: snapshot, orders: orders)
        }
        self.cards = cards
        self.orders = orders
    }

    /// What VoiceOver says for `part` of card `cardID`: the one place a part's name becomes words.
    /// `rows` are the card's saved rows and `availability` says what its Add property reads.
    /// Nil when the card has no text here, or the part has no words (a footer a card does not have).
    @MainActor
    func spoken(
        _ part: EvidenceCardPart,
        cardID: String,
        rows: EvidenceCardSpokenRows,
        availability: EvidenceCiteAvailability = .ready
    ) -> String? {
        guard let text = cards[cardID] else { return nil }
        EvidenceGraphRenderCounts.bump(.spokenName)
        switch part.name {
        case .edit: return L10n.string(L10n.EvidenceGraph.editAccessibility)
        case .addProperty: return L10n.string(availability.addPropertyName)
        case .delete: return text.deleteActionName
        case .footer: return text.footerActionName
        case .unpromote: return L10n.string(L10n.Unpromote.button)
        case .row(let observationID):
            return rows.byID[observationID].map {
                EvidenceCardRowLayout.spoken(for: $0, orders: orders, conflictCount: rows.conflictCounts[$0.propertyKey])
            }
        case .sentence: return text.accessibilityLabel
        }
    }

    /// Text for a placed subject; built on the spot only if the snapshot lacked it.
    @MainActor
    subscript(subject placed: EvidenceGraphPlacedSubject) -> EvidenceCardText {
        cards[placed.id] ?? EvidenceCardText(subject: placed, orders: orders)
    }

    /// Text for a placed bridge; built on the spot only if the snapshot lacked it.
    @MainActor
    subscript(bridge placed: EvidenceGraphPlacedBridge, in snapshot: EvidenceGraphSnapshot) -> EvidenceCardText {
        cards[placed.id] ?? EvidenceCardText(bridge: placed, in: snapshot, orders: orders)
    }
}

extension EvidenceGraphPlacedSubject {
    /// The trimmed label, or the type label when the Subject has none yet.
    var titleOrTypeLabel: String {
        subject.trimmedLabel ?? typeLabel
    }
}

extension EvidenceGraphPlacedBridge {
    /// The trimmed label, or the type label when the Subject has none yet.
    var titleOrTypeLabel: String {
        subject.trimmedLabel ?? typeLabel
    }
}
