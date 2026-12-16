import Foundation

/// The copy for a pair of Subject kinds the engine refuses to connect (`CatalogConnectRule.refuse`):
/// one row per refused pair, keyed by the kinds. A pair with no row reads the generic refusal.
/// The Citation composer and the graph's refusal toast read it.
enum ConnectRefusalCopy {
    struct Row: Sendable {
        /// The kind each label of `body` belongs to, in order.
        let order: [EvidencePrimaryKind]
        let title: LocalizedStringResource
        /// The body from the two subjects' labels, in `order`.
        let body: @Sendable ((String, String)) -> String

        /// The kinds of the refused pair (one kind for a pair of the same).
        var kinds: Set<EvidencePrimaryKind> { Set(order) }
    }

    static let rows: [Row] = [
        Row(
            order: [.person, .place],
            title: L10n.CitationComposer.personPlaceTitle,
            body: { L10n.CitationComposer.personPlaceBody(person: $0.0, place: $0.1) }
        ),
        Row(
            order: [.organization, .place],
            title: L10n.CitationComposer.organizationPlaceTitle,
            body: { L10n.CitationComposer.organizationPlaceBody(organization: $0.0, place: $0.1) }
        ),
        // Two events: the body names neither.
        Row(
            order: [.event, .event],
            title: L10n.CitationComposer.twoEventsTitle,
            body: { _ in L10n.string(L10n.CitationComposer.twoEventsBody) }
        ),
    ]

    /// The refusal's title and body for a refused pair, from either end's type key and label.
    /// A pair with no row reads the generic title and `fallbackMessage`.
    static func copy(
        fromTypeKey: String,
        fromLabel: String,
        toTypeKey: String,
        toLabel: String,
        fallbackMessage: LocalizedStringResource = L10n.CitationComposer.refusedPairBody
    ) -> (title: String, message: String) {
        if let from = EvidencePrimaryKind(rawValue: fromTypeKey),
           let to = EvidencePrimaryKind(rawValue: toTypeKey),
           let row = rows.first(where: { $0.kinds == [from, to] }) {
            // The same kinds keep the pick order.
            let labels = row.order[0] == from ? (fromLabel, toLabel) : (toLabel, fromLabel)
            return (L10n.string(row.title), row.body(labels))
        }
        return (
            L10n.string(L10n.CitationComposer.refusedPairTitle),
            L10n.string(fallbackMessage)
        )
    }

    /// The words for a refusal the shared bridge rules gave: the same Subject twice, or a refused
    /// pair of types. Both hosts word it here.
    static func copy(
        for refusal: ObservationBridgeRefusal,
        fallbackMessage: LocalizedStringResource = L10n.CitationComposer.refusedPairBody
    ) -> (title: String, message: String) {
        switch refusal {
        case .sameSubject:
            return (
                L10n.string(L10n.CitationComposer.sameSubjectTitle),
                L10n.string(L10n.CitationComposer.sameSubjectBody)
            )
        case .typePair(let subjectA, let subjectB):
            return copy(
                fromTypeKey: subjectA.typeKey, fromLabel: subjectA.label,
                toTypeKey: subjectB.typeKey, toLabel: subjectB.label,
                fallbackMessage: fallbackMessage
            )
        }
    }
}
