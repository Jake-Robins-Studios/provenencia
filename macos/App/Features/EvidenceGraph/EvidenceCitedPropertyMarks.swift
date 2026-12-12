import Foundation

/// Conflict / negated marks and extra-row filtering for cited graph cards (S8-06).
///
/// Conflict counts treat a missing `cardinalityByKey` entry and any non-`.multiple`
/// value as conflict-eligible; only `.multiple` suppresses the ochre bracket.
enum EvidenceCitedPropertyMarks {
    /// Reserved leading gutter on every cited property row so values align
    /// whether a bracket is painted or not (board: 13px shell + 11px = 24px).
    static let conflictGutterWidth: CGFloat = 11

    /// Leading inset for a cited row. The gutter is added to the shell, not
    /// substituted for it, and is reserved on every row.
    static func leadingInset(shell: CGFloat) -> CGFloat {
        shell + conflictGutterWidth
    }

    /// How many times each `propertyKey` appears on this card.
    static func conflictCounts(
        in observations: [CatalogObservation],
        cardinalityByKey: [String: PropertyCardinality] = [:]
    ) -> [String: Int] {
        var counts: [String: Int] = [:]
        for observation in observations {
            let key = observation.propertyKey
            guard !key.isEmpty else { continue }
            if cardinalityByKey[key] == .multiple { continue }
            counts[key, default: 0] += 1
        }
        return counts
    }

    static func isConflicted(_ observation: CatalogObservation, counts: [String: Int]) -> Bool {
        counts[observation.propertyKey, default: 0] >= 2
    }

    static func cardHasConflict(
        in observations: [CatalogObservation],
        cardinalityByKey: [String: PropertyCardinality] = [:]
    ) -> Bool {
        conflictCounts(in: observations, cardinalityByKey: cardinalityByKey).values.contains { $0 >= 2 }
    }

    static func isNegated(_ observation: CatalogObservation) -> Bool {
        observation.polarity
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased() == ObservationPolarity.negative.rawValue
    }

    /// Consecutive runs whose `propertyKey` appears ≥ 2 times on the card.
    static func conflictRuns(
        in observations: [CatalogObservation],
        cardinalityByKey: [String: PropertyCardinality] = [:]
    ) -> [Range<Int>] {
        let counts = conflictCounts(in: observations, cardinalityByKey: cardinalityByKey)
        var runs: [Range<Int>] = []
        var index = 0
        while index < observations.count {
            let key = observations[index].propertyKey
            var end = index + 1
            while end < observations.count, observations[end].propertyKey == key {
                end += 1
            }
            if counts[key, default: 0] >= 2 {
                runs.append(index..<end)
            }
            index = end
        }
        return runs
    }

    static func graphHasConflict(
        subjects: [EvidenceGraphPlacedSubject],
        bridges: [EvidenceGraphPlacedBridge],
        cardinalityByKey: [String: PropertyCardinality] = [:]
    ) -> Bool {
        if subjects.contains(where: { cardHasConflict(in: $0.observations, cardinalityByKey: cardinalityByKey) }) {
            return true
        }
        return bridges.contains {
            cardHasConflict(in: extraObservations(of: $0), cardinalityByKey: cardinalityByKey)
        }
    }

    /// A bridge's Observations that are not its connect sentence (edges + role / type), by its own
    /// rule. None until the rule has loaded.
    static func extraObservations(of placed: EvidenceGraphPlacedBridge) -> [CatalogObservation] {
        guard let sentence = placed.rule?.sentencePropertyKeys else { return [] }
        return placed.observations.filter { !sentence.contains($0.propertyKey) }
    }

    /// A bridge's Observations that are its connect sentence (edges + role / type): the complement of
    /// ``extraObservations(of:)``, in snapshot order. None until the rule has loaded.
    static func sentenceObservations(of placed: EvidenceGraphPlacedBridge) -> [CatalogObservation] {
        guard let sentence = placed.rule?.sentencePropertyKeys else { return [] }
        return placed.observations.filter { sentence.contains($0.propertyKey) }
    }

    static func accessibilityLabel(
        propertyLabel: String,
        spokenValue: String,
        conflictCount: Int?,
        isNegated: Bool
    ) -> String {
        var parts = [propertyLabel, spokenValue]
        if let conflictCount, conflictCount >= 2 {
            parts.append(L10n.EvidenceGraph.conflictOneOf(count: conflictCount))
        }
        if isNegated {
            parts.append(L10n.string(L10n.EvidenceGraph.negatedAccessibility))
        }
        return "\(parts.joined(separator: ", ")). \(L10n.string(L10n.EvidenceGraph.citedRowEditHint))"
    }
}
