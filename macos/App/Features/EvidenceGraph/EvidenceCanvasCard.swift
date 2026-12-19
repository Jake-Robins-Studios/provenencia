import AppKit
import SwiftUI

/// Whether a write that cites the selected Citation can run: a card's Add property row, and Connect.
enum EvidenceCiteAvailability: Equatable, Sendable {
    /// Writes onto the selected Citation.
    case ready
    /// The shown Artifact has no Citation: the row reads "Add a Citation to add properties" and runs New Citation.
    case needsCitation
    /// The graph has no Artifact: the row is there but does nothing.
    case unavailable
}

/// The keyboard's place on a card, as the card paints it.
enum EvidenceCardFocusMark: Equatable {
    /// The card is focused and not opened: a ring around the card.
    case card
    /// A part (by ``EvidenceCardPart/id``) of the opened card is focused: a ring around the part.
    case part(String)
}

/// Everything one graph card draws, as a value.
///
/// The graph pushes cards to ``GraphCanvasItemLayer`` as ``GraphCanvasItem``s
/// with this as their model, and AppKit rebuilds a card's view only when
/// its model changes. Drag position is not part of it: AppKit moves the view.
struct EvidenceCanvasCard: Equatable {
    enum Placed: Equatable {
        case subject(EvidenceGraphPlacedSubject)
        case bridge(EvidenceGraphPlacedBridge)
    }

    /// Interaction state that changes the card's paint.
    struct State: Equatable {
        var isSelected: Bool
        var isActivated: Bool
        var isConnectingFrom: Bool
        var isDragging: Bool
        /// Whether Add property can open a row, needs a Citation first, or is unavailable.
        var availability: EvidenceCiteAvailability
        /// The card's open row while a researcher types into it; nil at rest. A card with one is live.
        var openRow: EvidenceCardOpenRow?
        var hoveredActionID: String?
        var pressedActionID: String?
        /// The action id of the saved row whose menu is open on this card; paints the row as targeted.
        var targetedActionID: String? = nil
        /// Where the keyboard is on this card: the card itself, or one of its parts; nil when it
        /// holds none or the canvas does not have the keys.
        var focus: EvidenceCardFocusMark? = nil

        /// The card is live: its open row holds the live controls.
        var isLive: Bool { openRow != nil }

        /// A card nobody is touching.
        static let resting = State(
            isSelected: false, isActivated: false, isConnectingFrom: false, isDragging: false,
            availability: .ready, openRow: nil, hoveredActionID: nil, pressedActionID: nil
        )
    }

    /// The placement ghost's card: an unfiled, resting subject card.
    @MainActor
    static func ghost(_ placed: EvidenceGraphPlacedSubject) -> EvidenceCanvasCard {
        EvidenceCanvasCard(
            placed: .subject(placed),
            text: EvidenceCardText(subject: placed),
            state: .resting
        )
    }

    var placed: Placed
    var text: EvidenceCardText
    var state: State
    /// Default profile orders. Empty keeps stored part order.
    var nameOrders: NameFormatOrders = NameFormatOrders()
    /// The open project's folder, where a likeness row's image lives. Empty
    /// paints the placeholder (the ghost).
    var projectDir: String = ""
    /// Holds rule per Property key for conflict bracket paint.
    var cardinalityByKey: [String: PropertyCardinality] = [:]

    var id: String {
        switch placed {
        case .subject(let subject): subject.id
        case .bridge(let bridge): bridge.id
        }
    }

    var isBridge: Bool {
        if case .bridge = placed { return true }
        return false
    }

    /// Grid-space top-leading corner of the card at its grid cell.
    @MainActor
    var origin: CGPoint {
        let offset = switch placed {
        case .subject(let subject):
            EvidenceSubjectCard.topLeadingOffset(gridX: subject.gridX, gridY: subject.gridY)
        case .bridge(let bridge):
            EvidenceBridgeCard.topLeadingOffset(gridX: bridge.gridX, gridY: bridge.gridY)
        }
        return CGPoint(x: offset.width, y: offset.height)
    }
}

/// Builds a card's view. Holds references only (the layout store).
@MainActor
struct EvidenceCanvasCardContent {
    let layouts: EvidenceCardLayoutStore

    /// The subject or bridge card's view. It records its hit map, now and each time it adopts a
    /// new model while live, so edges and pointer targets follow it. Its VoiceOver children and
    /// actions come from the hit targets (``GraphCanvasItemLayer``).
    func cardView(for card: EvidenceCanvasCard) -> EvidenceCardView {
        let layouts = layouts
        return EvidenceCardView(card: card, record: { layouts.record($0, for: $1) })
    }
}

extension EvidenceCiteAvailability {
    /// What the card's Add property reads and VoiceOver calls it.
    var addPropertyName: LocalizedStringResource {
        switch self {
        case .ready: L10n.EvidenceGraph.addProperty
        case .needsCitation: L10n.EvidenceGraph.addPropertyNeedsCitation
        case .unavailable: L10n.EvidenceGraph.addPropertyUnavailable
        }
    }
}
