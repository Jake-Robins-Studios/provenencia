import Foundation

/// Durable bridge copy: relational **phrase** on cards (S7-D3 §3.1) and full
/// **sentence** wherever a bridge is named (S8-D8 §2.4).
enum EvidenceBridgeEdgeSummary {
    /// Relational phrase only — “is the father of”, “participated as witness”.
    static func phrase(for placed: EvidenceGraphPlacedBridge) -> String {
        ConnectionSentenceRegistry.phrase(
            kind: placed.kind,
            term: termDisplay(key: placed.rule?.termPropertyKey, in: placed.observations),
            termKey: termKey(key: placed.rule?.termPropertyKey, in: placed.observations)
        )
    }

    /// The bridge's term as a reason names it: "spouse", "subject". nil when
    /// the bridge has none.
    static func reasonRole(for placed: EvidenceGraphPlacedBridge) -> String? {
        ConnectionSentenceRegistry.reasonRole(
            term: termDisplay(key: placed.rule?.termPropertyKey, in: placed.observations)
        )
    }

    /// The snapshot's placed Subjects by id: build once, then pass to every lookup of one pass.
    static func subjects(of snapshot: EvidenceGraphSnapshot) -> [String: EvidenceGraphPlacedSubject] {
        Dictionary(snapshot.subjects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The snapshot's placed bridges by id: build once to resolve many bridges in one pass.
    static func bridges(of snapshot: EvidenceGraphSnapshot) -> [String: EvidenceGraphPlacedBridge] {
        Dictionary(snapshot.bridges.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Snapshot-aware sentence. Nouns come from cited endpoints; unreadable
    /// edges fall back to the stored label or kind phrase · ref. Never empty.
    /// A bridge that lacks an endpoint is completed from the snapshot's copy of it: found in
    /// `bridges` when a caller that sentences many bridges passes the index (an empty one skips the
    /// completion, for bridges that come from the snapshot itself), else by one scan of the
    /// snapshot, made only when an endpoint is missing.
    static func sentence(
        for bridge: EvidenceGraphPlacedBridge,
        in snapshot: EvidenceGraphSnapshot,
        orders: NameFormatOrders = NameFormatOrders(),
        subjects: [String: EvidenceGraphPlacedSubject]? = nil,
        bridges: [String: EvidenceGraphPlacedBridge]? = nil
    ) -> String {
        let subjects = subjects ?? Self.subjects(of: snapshot)
        var endpointAID = bridge.endpointAID
        var endpointBID = bridge.endpointBID
        if endpointAID == nil || endpointBID == nil,
           let resolved = bridges.map({ $0[bridge.id] }) ?? snapshot.bridge(id: bridge.id) {
            endpointAID = endpointAID ?? resolved.endpointAID
            endpointBID = endpointBID ?? resolved.endpointBID
        }
        let term = termDisplay(key: bridge.rule?.termPropertyKey, in: bridge.observations)
        let productTermKey = termKey(key: bridge.rule?.termPropertyKey, in: bridge.observations)
        guard let words = registrySentence(
            kind: bridge.kind, endpointAID: endpointAID, endpointBID: endpointBID,
            term: term, termKey: productTermKey, subjects: subjects, orders: orders
        ) else { return nonEmpty(wholeNameFallback(for: bridge)) }
        return nonEmpty(words, fallback: wholeNameFallback(for: bridge))
    }

    /// The label of the card `id` for a spoken name or a sheet's subtitle: a Subject's label, a connection's
    /// sentence; empty for a card the snapshot does not hold.
    static func cardLabel(id: String, in snapshot: EvidenceGraphSnapshot, orders: NameFormatOrders) -> String {
        if let primary = snapshot.primary(id: id) { return primary.subject.label }
        return snapshot.bridge(id: id).map { sentence(for: $0, in: snapshot, orders: orders) } ?? ""
    }

    /// The sentence a bridge of `kind` between the two ends would read with `term` (its display) and
    /// `termKey` (a product term's key, else nil): the card's words before any bridge is saved. The ends'
    /// nouns and the event type are read from `snapshot`. "—" when an end is not on it.
    static func sentence(
        kind: EvidenceBridgeKind,
        endpointAID: String?,
        endpointBID: String?,
        term: String?,
        termKey: String?,
        in snapshot: EvidenceGraphSnapshot,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> String {
        nonEmpty(
            registrySentence(
                kind: kind, endpointAID: endpointAID, endpointBID: endpointBID, term: term, termKey: termKey,
                subjects: subjects(of: snapshot), orders: orders
            ) ?? ""
        )
    }

    /// The registry's sentence; nil when an end has no noun.
    private static func registrySentence(
        kind: EvidenceBridgeKind,
        endpointAID: String?,
        endpointBID: String?,
        term: String?,
        termKey: String?,
        subjects: [String: EvidenceGraphPlacedSubject],
        orders: NameFormatOrders
    ) -> String? {
        let endpointA = noun(subjectID: endpointAID, subjects: subjects, orders: orders)
        let endpointB = noun(subjectID: endpointBID, subjects: subjects, orders: orders)
        guard endpointA != nil, endpointB != nil else { return nil }
        return ConnectionSentenceRegistry.sentence(
            kind: kind,
            endpointA: endpointA,
            endpointB: endpointB,
            term: term,
            termKey: termKey,
            eventType: productKey(of: eventTypeObservation(
                endpointAID: endpointAID, endpointBID: endpointBID, subjects: subjects
            ))
        )
    }

    private static func noun(
        subjectID: String?,
        subjects: [String: EvidenceGraphPlacedSubject],
        orders: NameFormatOrders
    ) -> String? {
        guard let subjectID, let placed = subjects[subjectID] else { return nil }
        var identityKey = placed.kind.descriptor.namingPropertyKey
        if placed.kind == .event {
            if let title = placed.eventTitle {
                let text = EventTitleDisplay.title(title, orders: orders)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { return text }
            }
            // Go titles an event; with no title the edge names it by its event type.
            identityKey = SeededPropertyKey.eventType
        }
        if let identityKey, let identity = identityNoun(on: placed, key: identityKey, orders: orders) {
            return identity
        }
        if let label = placed.subject.trimmedLabel { return label }
        let typed = L10n.EvidenceGraph.bridgeNounTypeAndRef(
            type: placed.typeLabel,
            ref: placed.subject.ref
        )
        return typed.isEmpty ? nil : typed
    }

    /// First positive identity Observation, else first, else nil (GV-17).
    private static func identityNoun(
        on placed: EvidenceGraphPlacedSubject,
        key: String,
        orders: NameFormatOrders
    ) -> String? {
        guard let chosen = identityObservation(on: placed, key: key) else { return nil }
        let display = ObservationValueDisplay.string(for: chosen, orders: orders)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return display.isEmpty ? nil : display
    }

    private static func identityObservation(on placed: EvidenceGraphPlacedSubject, key: String) -> CatalogObservation? {
        let matches = placed.observations.filter { $0.propertyKey == key }
        return matches.first(where: isPositive) ?? matches.first
    }

    /// The `event_type` Observation of the event a bridge reaches: the A end's, else the B end's.
    /// The one choice of endpoint behind an event type's key and its label.
    private static func eventTypeObservation(
        endpointAID: String?,
        endpointBID: String?,
        subjects: [String: EvidenceGraphPlacedSubject]
    ) -> CatalogObservation? {
        eventTypeObservation(subjectID: endpointAID, subjects: subjects)
            ?? eventTypeObservation(subjectID: endpointBID, subjects: subjects)
    }

    /// An event Subject's event type as a product key; nil for any other kind or a researcher's type.
    static func eventTypeKey(of placed: EvidenceGraphPlacedSubject) -> String? {
        guard placed.kind == .event else { return nil }
        return productKey(of: identityObservation(on: placed, key: SeededPropertyKey.eventType))
    }

    private static func eventTypeObservation(
        subjectID: String?,
        subjects: [String: EvidenceGraphPlacedSubject]
    ) -> CatalogObservation? {
        guard let subjectID, let placed = subjects[subjectID], placed.kind == .event else { return nil }
        return identityObservation(on: placed, key: SeededPropertyKey.eventType)
    }

    private static func isPositive(_ observation: CatalogObservation) -> Bool {
        let polarity = observation.polarity
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return polarity.isEmpty || polarity == ObservationPolarity.positive.rawValue
    }

    private static func wholeNameFallback(for bridge: EvidenceGraphPlacedBridge) -> String {
        if let stored = bridge.subject.trimmedLabel { return stored }
        return L10n.EvidenceGraph.bridgeNameKindAndRef(
            phrase: phrase(for: bridge),
            ref: bridge.subject.ref
        )
    }

    private static func nonEmpty(_ value: String, fallback: String = "") -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let next = fallback.trimmingCharacters(in: .whitespacesAndNewlines)
        if !next.isEmpty { return next }
        return "—"
    }

    /// The Observation the bridge's sentence reads its term from; nil when the rule has no term or none is saved.
    static func termObservation(for placed: EvidenceGraphPlacedBridge) -> CatalogObservation? {
        termObservation(key: placed.rule?.termPropertyKey, in: placed.observations)
    }

    private static func termObservation(
        key: String?,
        in observations: [CatalogObservation]
    ) -> CatalogObservation? {
        guard let key else { return nil }
        return observations.first(where: { $0.propertyKey == key })
    }

    /// The bridge's term key, only when it is a product term: the sentence
    /// registry matches product keys, never a researcher's.
    private static func termKey(key: String?, in observations: [CatalogObservation]) -> String? {
        productKey(of: termObservation(key: key, in: observations))
    }

    private static func productKey(of observation: CatalogObservation?) -> String? {
        guard let observation, CatalogOrigin.isProduct(observation.valueTermOrigin),
              !observation.valueTermKey.isEmpty
        else { return nil }
        return observation.valueTermKey
    }

    private static func termDisplay(
        key: String?,
        in observations: [CatalogObservation]
    ) -> String? {
        guard let observation = termObservation(key: key, in: observations) else {
            return nil
        }
        let text = ObservationValueDisplay.string(for: observation)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
