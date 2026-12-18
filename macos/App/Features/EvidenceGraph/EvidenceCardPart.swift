import Foundation

/// One part of a card that a click, Tab and Return each reach: the Edit button, a saved row, Add
/// property, Delete, a footer button, a connection's sentence.
///
/// A card kind declares its parts once, in Tab order (``EvidenceSubjectCard/parts(for:availability:)``,
/// ``EvidenceBridgeCard/parts(for:availability:)``). A part holds no frame: the card's layout gives
/// the region for `id`, so the hit targets and the focus ring follow the paint.
/// What a part is called, so VoiceOver can speak it without parsing its id: ``EvidenceGraphText/spoken(_:cardID:observations:availability:)``
/// turns the name into words.
enum EvidenceCardPartName: Equatable {
    /// The Edit button: label and description.
    case edit
    case addProperty
    case delete
    /// The footer's button: Promote on an unfiled card, the open handle on a filed one.
    case footer
    case unpromote
    /// A saved row.
    case row(observationID: String)
    /// A connection's sentence.
    case sentence
}

struct EvidenceCardPart: Equatable {
    /// Which of the layout's rects a part is: ``EvidenceCardLayout/hit(_:origin:)`` or ``EvidenceCardLayout/band(_:origin:)``.
    enum Frame: Equatable { case hit, band }

    /// The part's region, hit target and focus id.
    var id: String
    /// The card action a click or Return runs (``EvidenceGraphModel/performCardAction(subjectID:actionID:)``).
    var action: String
    var name: EvidenceCardPartName
    var frame: Frame
    /// The press that runs it with a pointer.
    var trigger: GraphCanvasActionTrigger = .click
    /// Tool-tip text for the part's hit target.
    var help: String? = nil
    /// Whether Tab visits it. A part that is a click target only is not a stop.
    var isStop = true
    /// Whether VoiceOver reads it as a child of the card. A connection's sentence with no rows of its
    /// own is a target for the right-click only.
    var isSpoken = true

    /// Whether the card's own VoiceOver actions list it: every spoken part but a saved row and the
    /// sentence, whose actions are their menu's.
    var isItemAction: Bool {
        switch name {
        case .row, .sentence: false
        case .edit, .addProperty, .delete, .footer, .unpromote: isSpoken
        }
    }
}

extension EvidenceCardLayout {
    /// Grid-space frame of `part` for a card whose top-leading corner is at `origin`; nil when the
    /// layout has no region for it.
    func frame(of part: EvidenceCardPart, origin: CGPoint) -> CGRect? {
        switch part.frame {
        case .hit: hit(part.id, origin: origin)
        case .band: band(part.id, origin: origin)
        }
    }

    /// A click target for each of `parts` that has a region, in the parts' order. `spoken` gives a
    /// spoken part's VoiceOver name (nil: no child); a card that wants none passes the default.
    func actionTargets(
        for parts: [EvidenceCardPart],
        origin: CGPoint,
        spoken: (EvidenceCardPart) -> String? = { _ in nil }
    ) -> [GraphCanvasActionTarget] {
        parts.compactMap { part in
            frame(of: part, origin: origin).map {
                GraphCanvasActionTarget(
                    id: part.id, frame: $0, help: part.help, trigger: part.trigger,
                    accessibilityLabel: part.isSpoken ? spoken(part) : nil,
                    isItemAction: part.isItemAction,
                    isStop: part.isStop
                )
            }
        }
    }
}
