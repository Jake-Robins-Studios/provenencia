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

    static let editActionID = "edit"
    static let editCitationActionID = "editCitation"
    static let deleteActionID = "delete"
    /// The cited card's sentence: a right-click on it opens the sentence's menu. A click, a
    /// double-click and the hover pass over it (`GraphCanvasActionTrigger.secondaryClick`).
    static let sentenceActionID = "sentence"
    /// The sentence menu's Move to Citation…. No hit target carries it: the menu runs it.
    static let moveSentenceActionID = "moveSentence"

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

    /// Nested action frames in grid space (same coordinate as ``contentFrame``).
    /// The citation pencil is the tagged icon, not the header pencil; rows and
    /// Add property are their painted bands.
    static func actionTargets(
        for placed: EvidenceGraphPlacedBridge,
        availability: EvidenceAddPropertyAvailability,
        dragOffset: CGSize = .zero,
        layout: EvidenceCardLayout
    ) -> [GraphCanvasActionTarget] {
        let origin = origin(for: placed, dragOffset: dragOffset)
        var actions: [GraphCanvasActionTarget] = []
        if let hit = layout.hit(editActionID, origin: origin) {
            actions.append(GraphCanvasActionTarget(id: editActionID, frame: hit))
        }
        // Before the pencil, which stays on top of it where they meet.
        if placed.isCited, let sentence = layout.hit(sentenceActionID, origin: origin) {
            actions.append(GraphCanvasActionTarget(id: sentenceActionID, frame: sentence, trigger: .secondaryClick))
        }
        if availability != .unavailable, let pencil = layout.hit(editCitationActionID, origin: origin) {
            actions.append(GraphCanvasActionTarget(id: editCitationActionID, frame: pencil))
        }
        if placed.isCited {
            for observation in extraObservations(for: placed) {
                let id = EvidenceSubjectCard.editPropertyActionID(observationID: observation.id)
                if let band = layout.band(id, origin: origin) {
                    actions.append(GraphCanvasActionTarget(id: id, frame: band, trigger: .doubleClick))
                }
            }
        }
        if availability != .unavailable, let band = layout.band(EvidenceSubjectCard.addPropertyActionID, origin: origin) {
            actions.append(GraphCanvasActionTarget(id: EvidenceSubjectCard.addPropertyActionID, frame: band))
        }
        if let hit = layout.hit(deleteActionID, origin: origin) {
            actions.append(GraphCanvasActionTarget(id: deleteActionID, frame: hit))
        }
        return actions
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
