import AppKit
import SwiftUI

/// Subordinate bridge / relationship card on the Evidence graph (S6-04 / S7-09).
///
/// Geometry, action ids and VoiceOver copy for a bridge card.
/// ``EvidenceCardView`` paints the card; hit targets and edges read these.
/// Layout follows the Evidence graph board: provisional cards stack working
/// label over type with an honesty body; durable (cited) cards put type·ref
/// on the chrome row and the full edge-summary sentence as the title below.
@MainActor
enum EvidenceBridgeCard {
    nonisolated static let width: CGFloat = 232
    nonisolated static let approximateHalfHeight: CGFloat = 36

    static let deleteActionID = "delete"
    /// The cited card's sentence: a right-click on it opens the sentence's menu. A click, a
    /// double-click and the hover pass over it (`GraphCanvasActionTrigger.secondaryClick`).
    static let sentenceActionID = "sentence"
    /// The sentence menu's Move to Citation…. No hit target carries it: the menu runs it.
    static let moveSentenceActionID = "moveSentence"
    /// The sentence menu's Edit, which changes the connection's term. No hit target carries it: the menu runs it.
    static let editTermActionID = "editTerm"

    static func contentCenter(gridX: Int64, gridY: Int64) -> CGPoint {
        GraphCanvasGridMapping.gridPoint(gridX: gridX, gridY: gridY)
    }

    static func topLeadingOffset(gridX: Int64, gridY: Int64) -> CGSize {
        let center = contentCenter(gridX: gridX, gridY: gridY)
        return CGSize(
            width: center.x - width / 2,
            height: center.y - approximateHalfHeight
        )
    }

    /// Grid-space top-leading corner of the painted card.
    static func origin(for placed: EvidenceGraphPlacedBridge, dragOffset: CGSize = .zero) -> CGPoint {
        let offset = topLeadingOffset(gridX: placed.gridX, gridY: placed.gridY)
        return CGPoint(x: offset.width + dragOffset.width, y: offset.height + dragOffset.height)
    }

    /// Grid-space frame used for edge attachment and AppKit hit targets: the
    /// card's laid-out size at its origin.
    static func contentFrame(
        for placed: EvidenceGraphPlacedBridge,
        dragOffset: CGSize = .zero,
        layout: EvidenceCardLayout
    ) -> CGRect {
        layout.cardFrame(origin: origin(for: placed, dragOffset: dragOffset))
    }

    static func extraObservations(for placed: EvidenceGraphPlacedBridge) -> [CatalogObservation] {
        EvidenceCitedPropertyMarks.extraObservations(of: placed)
    }

    /// Whether the connection has rows of its own sentence.
    static func hasSentence(_ placed: EvidenceGraphPlacedBridge) -> Bool {
        !EvidenceCitedPropertyMarks.sentenceObservations(of: placed).isEmpty
    }

    /// Whether the connection's rule has a term its sentence's Edit changes.
    static func editsTerm(_ placed: EvidenceGraphPlacedBridge) -> Bool {
        placed.rule?.termPropertyKey != nil
    }

    /// Whether the sentence is something to edit: it has rows and its rule a term. Return on the
    /// selected card and the sentence's Tab stop read this.
    static func editsSentence(_ placed: EvidenceGraphPlacedBridge) -> Bool {
        hasSentence(placed) && editsTerm(placed)
    }

    /// The card's parts in Tab order: the cited sentence (a stop when ``editsSentence(_:)``; else a
    /// target for the right-click menu only), the extra rows, Add property unless the graph links no
    /// Artifact, then Delete.
    static func parts(
        for placed: EvidenceGraphPlacedBridge,
        availability: EvidenceCiteAvailability
    ) -> [EvidenceCardPart] {
        var parts: [EvidenceCardPart] = []
        if placed.isCited {
            parts.append(EvidenceCardPart(
                id: sentenceActionID, action: editTermActionID, name: .sentence, frame: .hit,
                trigger: .secondaryClick, isStop: editsSentence(placed), isSpoken: hasSentence(placed)
            ))
            for observation in extraObservations(for: placed) {
                let id = EvidenceSubjectCard.editPropertyActionID(observationID: observation.id)
                parts.append(EvidenceCardPart(
                    id: id, action: id, name: .row(observationID: observation.id), frame: .band, trigger: .doubleClick
                ))
            }
        }
        if availability != .unavailable {
            parts.append(EvidenceCardPart(
                id: EvidenceSubjectCard.addPropertyActionID, action: EvidenceSubjectCard.addPropertyActionID,
                name: .addProperty, frame: .band
            ))
        }
        parts.append(EvidenceCardPart(id: deleteActionID, action: deleteActionID, name: .delete, frame: .hit))
        return parts
    }

    /// Nested action frames in grid space (same coordinate as ``contentFrame``).
    /// The sentence, rows and Add property are their painted bands; Delete is its header icon.
    static func actionTargets(
        for placed: EvidenceGraphPlacedBridge,
        availability: EvidenceCiteAvailability,
        dragOffset: CGSize = .zero,
        layout: EvidenceCardLayout,
        spoken: (EvidenceCardPart) -> String? = { _ in nil }
    ) -> [GraphCanvasActionTarget] {
        layout.actionTargets(
            for: parts(for: placed, availability: availability),
            origin: origin(for: placed, dragOffset: dragOffset),
            spoken: spoken
        )
    }

    static func accessibilityLabel(
        for placed: EvidenceGraphPlacedBridge,
        in snapshot: EvidenceGraphSnapshot
    ) -> String {
        let ref = placed.subject.ref.trimmingCharacters(in: .whitespacesAndNewlines)
        if placed.isCited {
            let summary = EvidenceBridgeEdgeSummary.sentence(for: placed, in: snapshot)
            if ref.isEmpty {
                return "\(placed.typeLabel), \(summary)"
            }
            return "\(placed.typeLabel), \(ref), \(summary)"
        }
        let name = placed.titleOrTypeLabel
        let honesty = L10n.string(L10n.EvidenceGraph.bridgeHonestyAccessibility)
        if ref.isEmpty {
            return "\(placed.typeLabel), \(name), \(honesty)"
        }
        return "\(placed.typeLabel), \(ref), \(name), \(honesty)"
    }
}
