import SwiftUI

/// An action on one saved row. Its id on the wire is the raw value, a dot, then the Observation id.
enum EvidenceRowAction: String {
    case edit = "editProperty"
    case delete = "deleteProperty"
    case move = "moveProperty"

    func actionID(observationID: String) -> String {
        "\(rawValue).\(observationID)"
    }

    /// The action and Observation id an action id names; nil when it names no row action or no id.
    static func parse(_ actionID: String) -> (action: EvidenceRowAction, observationID: String)? {
        for action in [EvidenceRowAction.edit, .delete, .move] {
            let prefix = action.rawValue + "."
            guard actionID.hasPrefix(prefix) else { continue }
            let id = String(actionID.dropFirst(prefix.count))
            return id.isEmpty ? nil : (action, id)
        }
        return nil
    }
}

/// Geometry, action ids and VoiceOver copy for a primary subject card.
/// ``EvidenceCardView`` paints the card; hit targets and edges read these.
@MainActor
enum EvidenceSubjectCard {
    /// Fixed card width — keep in sync with content centering / offset.
    nonisolated static let width: CGFloat = 264
    /// Top of the card sits this far above the grid center (layout + edges share it).
    nonisolated static let approximateHalfHeight: CGFloat = 36

    static let editActionID = "edit"
    static let deleteActionID = "delete"
    static let addPropertyActionID = "addProperty"
    /// Footer on an unpromoted card. v1 opens a Confirm; S9-11 routes it to the flow.
    static let promoteActionID = "promote"
    /// Footer on a promoted card: open the handle's page.
    static let openHandleActionID = "openHandle"
    /// Icon button at the trailing edge of a promoted card's footer: take the filing back.
    static let unpromoteActionID = "unpromote"

    static func editPropertyActionID(observationID: String) -> String {
        EvidenceRowAction.edit.actionID(observationID: observationID)
    }

    /// The action that deletes a saved row. No hit target carries it: the row's menu runs it.
    static func deletePropertyActionID(observationID: String) -> String {
        EvidenceRowAction.delete.actionID(observationID: observationID)
    }

    /// The action that opens a saved row's Move to Citation sheet. No hit target carries it: the row's menu runs it.
    static func movePropertyActionID(observationID: String) -> String {
        EvidenceRowAction.move.actionID(observationID: observationID)
    }

    /// Grid-space top-leading corner of the painted card.
    static func origin(for placed: EvidenceGraphPlacedSubject, dragOffset: CGSize = .zero) -> CGPoint {
        let offset = topLeadingOffset(gridX: placed.gridX, gridY: placed.gridY)
        return CGPoint(x: offset.width + dragOffset.width, y: offset.height + dragOffset.height)
    }

    /// Grid-space frame used for edge attachment and AppKit hit targets: the
    /// card's laid-out size at its origin.
    static func edgeFrame(
        for placed: EvidenceGraphPlacedSubject,
        dragOffset: CGSize = .zero,
        layout: EvidenceCardLayout
    ) -> CGRect {
        layout.cardFrame(origin: origin(for: placed, dragOffset: dragOffset))
    }

    /// The card's parts in Tab order, with the presence rules written once: Edit, a saved row for each
    /// cited row, Add property unless the graph links no Artifact, Delete, then Promote, or the open
    /// handle and Unpromote when the card is filed.
    static func parts(
        for placed: EvidenceGraphPlacedSubject,
        availability: EvidenceCiteAvailability
    ) -> [EvidenceCardPart] {
        var parts = [EvidenceCardPart(id: editActionID, action: editActionID, name: .edit, frame: .hit)]
        if placed.isCited {
            for observation in placed.observations {
                let id = editPropertyActionID(observationID: observation.id)
                parts.append(EvidenceCardPart(
                    id: id, action: id, name: .row(observationID: observation.id), frame: .band, trigger: .doubleClick
                ))
            }
        }
        if availability != .unavailable {
            parts.append(EvidenceCardPart(id: addPropertyActionID, action: addPropertyActionID, name: .addProperty, frame: .band))
        }
        parts.append(EvidenceCardPart(id: deleteActionID, action: deleteActionID, name: .delete, frame: .hit))
        if placed.membership == nil {
            parts.append(EvidenceCardPart(id: promoteActionID, action: promoteActionID, name: .footer, frame: .band))
        } else {
            // The handle row and the Unpromote square are the painted rects, not the full-width band.
            parts.append(EvidenceCardPart(id: openHandleActionID, action: openHandleActionID, name: .footer, frame: .hit))
            parts.append(EvidenceCardPart(
                id: unpromoteActionID, action: unpromoteActionID, name: .unpromote, frame: .hit,
                help: L10n.string(L10n.Unpromote.button)
            ))
        }
        return parts
    }

    /// Nested action frames in grid space (same coordinate as ``edgeFrame``): each part at the
    /// laid-out piece it belongs to, so hits move with the paint. A part the layout has no region
    /// for has no target.
    static func actionTargets(
        for placed: EvidenceGraphPlacedSubject,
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

    /// Grid-space center for a placed (or ghost) card.
    static func contentCenter(gridX: Int64, gridY: Int64) -> CGPoint {
        GraphCanvasGridMapping.gridPoint(gridX: gridX, gridY: gridY)
    }

    /// Top-leading offset so the card keeps a real layout frame.
    static func topLeadingOffset(gridX: Int64, gridY: Int64) -> CGSize {
        let center = contentCenter(gridX: gridX, gridY: gridY)
        return CGSize(
            width: center.x - width / 2,
            height: center.y - approximateHalfHeight
        )
    }

    /// VoiceOver / rotor label for a placed subject.
    static func accessibilityLabel(for placed: EvidenceGraphPlacedSubject) -> String {
        let name = placed.titleOrTypeLabel
        let citation = placed.isCited
            ? L10n.string(L10n.EvidenceGraph.citedAccessibility)
            : L10n.string(L10n.EvidenceGraph.uncitedAccessibility)
        let ref = placed.subject.ref.trimmingCharacters(in: .whitespacesAndNewlines)
        if ref.isEmpty {
            return "\(placed.typeLabel), \(name), \(citation)"
        }
        return "\(placed.typeLabel), \(ref), \(name), \(citation)"
    }

    /// VoiceOver name for the footer action: "Promote James Robins, CPR-…" or "Open person PER-…".
    static func footerAccessibilityActionName(
        for placed: EvidenceGraphPlacedSubject,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> String {
        if let membership = placed.membership {
            let target = ConclusionSummaryDisplay.namedTitle(membership: membership, orders: orders).map { "\($0.text), \(membership.entity.ref)" } ?? membership.entity.ref
            return L10n.EvidenceGraph.openHandleAccessibility(kind: placed.kind, ref: target)
        }
        return L10n.EvidenceGraph.promoteAccessibility(
            label: placed.subject.trimmedLabel ?? placed.subject.ref,
            ref: placed.subject.ref
        )
    }
}
