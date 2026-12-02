import Foundation

/// Binds Connect endpoints to a rule's ordered edges and names a pending sentence.
enum ConnectEndpointBinding {
    struct Bound: Equatable {
        var propertyKey: String
        var endpointTypeKey: String
        var subjectID: String
        var label: String
    }

    /// Pair each rule edge with one of the two endpoints.
    static func bind(
        rule: CatalogConnectRule,
        fromID: String,
        fromTypeKey: String,
        fromLabel: String,
        toID: String,
        toTypeKey: String,
        toLabel: String
    ) -> [Bound]? {
        guard !rule.refuse, rule.edges.count >= 2 else { return nil }
        let distinctTypes = rule.edges[0].endpointTypeKey != rule.edges[1].endpointTypeKey
        var bound: [Bound] = []
        for (index, edge) in rule.edges.enumerated() {
            let useFrom: Bool
            if distinctTypes {
                if edge.endpointTypeKey == fromTypeKey, fromTypeKey != toTypeKey {
                    useFrom = true
                } else if edge.endpointTypeKey == toTypeKey, fromTypeKey != toTypeKey {
                    useFrom = false
                } else if edge.endpointTypeKey == fromTypeKey {
                    useFrom = true
                } else if edge.endpointTypeKey == toTypeKey {
                    useFrom = false
                } else {
                    return nil
                }
            } else {
                useFrom = index == 0
            }
            bound.append(
                Bound(
                    propertyKey: edge.propertyKey,
                    endpointTypeKey: edge.endpointTypeKey,
                    subjectID: useFrom ? fromID : toID,
                    label: useFrom ? fromLabel : toLabel
                )
            )
        }
        return bound
    }

    /// The two ends in the order a bridge reads them: `bind`'s order for a rule whose bridge type
    /// has an `EvidenceBridgeKind`, pick order for one that has none, nil when `bind` cannot
    /// orient the rule. The one home for that exception.
    static func readingOrder(
        rule: CatalogConnectRule,
        fromID: String,
        fromTypeKey: String,
        fromLabel: String,
        toID: String,
        toTypeKey: String,
        toLabel: String
    ) -> (first: End, second: End)? {
        guard let bound = bind(
            rule: rule,
            fromID: fromID,
            fromTypeKey: fromTypeKey,
            fromLabel: fromLabel,
            toID: toID,
            toTypeKey: toTypeKey,
            toLabel: toLabel
        ) else { return nil }
        if EvidenceBridgeKind(rawValue: rule.bridgeTypeKey) == nil {
            return (End(id: fromID, label: fromLabel), End(id: toID, label: toLabel))
        }
        return (
            End(id: bound[0].subjectID, label: bound[0].label),
            End(id: bound[1].subjectID, label: bound[1].label)
        )
    }

    struct End: Equatable {
        var id: String
        var label: String
    }

    /// Pending Connect sentence from the rule and both endpoints (no term yet).
    static func pendingSentence(
        rule: CatalogConnectRule,
        fromID: String,
        fromTypeKey: String,
        fromLabel: String,
        toID: String,
        toTypeKey: String,
        toLabel: String
    ) -> String {
        let kind = EvidenceBridgeKind(rawValue: rule.bridgeTypeKey)
        let ends = readingOrder(
            rule: rule,
            fromID: fromID,
            fromTypeKey: fromTypeKey,
            fromLabel: fromLabel,
            toID: toID,
            toTypeKey: toTypeKey,
            toLabel: toLabel
        )
        return ConnectionSentenceRegistry.sentence(
            kind: kind,
            endpointA: ends?.first.label,
            endpointB: ends?.second.label,
            term: nil
        )
    }
}
