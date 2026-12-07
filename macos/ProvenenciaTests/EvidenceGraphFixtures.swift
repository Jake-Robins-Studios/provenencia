import Foundation
@testable import Provenencia

/// An Evidence graph row for tests. `ref` defaults to `GPH-` plus the uppercased `id`.
func evidenceGraph(
    _ id: String,
    ref: String? = nil,
    sourceID: String = "src-1",
    name: String = "Default",
    description: String = "",
    artifactIDs: [String] = []
) -> CatalogEvidenceGraph {
    CatalogEvidenceGraph(
        id: id, ref: ref ?? "GPH-\(id.uppercased())", sourceID: sourceID, name: name,
        description: description, artifactIDs: artifactIDs
    )
}

/// An unlink block for tests: `artifactID` is refused in `graphID` for `reason`.
/// For `.artifactInUse` it counts `citations` Citations; `.lastArtifact` counts none,
/// what `GoStore` maps from an unset `citation_count`.
func unlinkBlock(
    _ artifactID: String,
    graphID: String,
    citations: Int,
    reason: EvidenceGraphUnlinkReason = .artifactInUse
) -> CatalogEvidenceGraphUnlinkBlock {
    CatalogEvidenceGraphUnlinkBlock(
        graphID: graphID,
        artifactID: artifactID,
        reason: reason,
        citationCount: reason == .lastArtifact ? 0 : citations
    )
}

/// A text observation on Subject `s`: id `o<i>`, key `k<i>`, label `Prop <i>`, value `<value> <i>`.
func observation(_ i: Int, value: String = "Value") -> CatalogObservation {
    CatalogObservation(
        id: "o\(i)", ref: "OBS-\(i)", citationID: "c", subjectID: "s", propertyID: "p\(i)",
        polarity: "positive", valueText: "\(value) \(i)", valueInteger: nil, valueDateID: "", valueNameID: "",
        valueSubjectID: "", valueTermID: "", propertyKey: "k\(i)", propertyLabel: "Prop \(i)", propertyValueType: "text"
    )
}

/// A placed Subject at cell (2, 3) with `rows` observations; cited when `rows > 0`. `promoted` files it
/// under a canonical entity whose handle reads `handleName` (the ref when nil).
@MainActor
func placedSubject(
    rows: Int = 0,
    label: String = "James Robins",
    description: String = "",
    value: String = "Value",
    promoted: Bool = false,
    handleName: String? = nil,
    kind: EvidencePrimaryKind = .person
) -> EvidenceGraphPlacedSubject {
    EvidenceGraphPlacedSubject(
        subject: CatalogSubject(id: "s", ref: "CPR-2AB91", sourceID: "x", subjectTypeID: "t", label: label, description: description),
        kind: kind,
        typeLabel: "Person",
        gridX: 2,
        gridY: 3,
        isCited: rows > 0,
        observations: (0..<rows).map { observation($0, value: value) },
        membership: promoted ? CatalogSubjectMembership(
            subjectID: "s", claimID: "c",
            entity: CatalogCanonicalEntity(id: "e", ref: "PER-7KD45", subjectTypeID: "t", label: ""),
            kind: "person",
            summary: handleName.map { name in
                .person(CatalogPersonSummary(
                    entity: CatalogCanonicalEntity(id: "e", ref: "PER-7KD45", subjectTypeID: "t", label: ""),
                    name: CatalogNameValue(form: name), nameValueCount: 1, titleSource: .name
                ))
            }
        ) : nil
    )
}

/// A placed participation bridge at cell (4, 4). Cited, it holds `extraRows` observations.
@MainActor
func placedBridge(extraRows: Int = 2, cited: Bool = true) -> EvidenceGraphPlacedBridge {
    EvidenceGraphPlacedBridge(
        subject: CatalogSubject(id: "b", ref: "CPA-3RN7K", sourceID: "x", subjectTypeID: "t", label: "", description: ""),
        kind: .participation,
        typeLabel: "Participation",
        gridX: 4,
        gridY: 4,
        isCited: cited,
        observations: cited ? (0..<extraRows).map { observation($0) } : [],
        rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
    )
}

/// The hit map of `placed` as a resting card with default name orders.
@MainActor
func restingHitMap(_ placed: EvidenceGraphPlacedSubject) -> EvidenceCardLayout {
    EvidenceCardShape(card: EvidenceCanvasCard(placed: .subject(placed), text: EvidenceCardText(subject: placed), state: .resting)).hitMap
}

/// The hit map of `placed` as a resting card in `snapshot`, with default name orders.
@MainActor
func restingHitMap(_ placed: EvidenceGraphPlacedBridge, in snapshot: EvidenceGraphSnapshot) -> EvidenceCardLayout {
    EvidenceCardShape(
        card: EvidenceCanvasCard(placed: .bridge(placed), text: EvidenceCardText(bridge: placed, in: snapshot), state: .resting)
    ).hitMap
}
