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

/// Builds a card's view and its VoiceOver actions. Holds references only (the
/// model, navigation, and layout store).
@MainActor
struct EvidenceCanvasCardContent {
    let model: EvidenceGraphModel
    let navigation: WorkspaceNavigation
    let layouts: EvidenceCardLayoutStore

    /// The subject or bridge card's view. It records its hit map, now and each time it adopts a
    /// new model while live, so edges and pointer targets follow it.
    func cardView(for card: EvidenceCanvasCard) -> EvidenceCardView {
        let layouts = layouts
        return EvidenceCardView(
            card: card,
            actions: { accessibilityActions(for: $0) },
            record: { layouts.record($0, for: $1) }
        )
    }

    private func accessibilityActions(for card: EvidenceCanvasCard) -> [NSAccessibilityCustomAction] {
        namedActions(for: card).map { name, run in
            NSAccessibilityCustomAction(name: name) {
                run()
                return true
            }
        }
    }

    /// The card's VoiceOver actions, in order. Each runs the model's one card action table
    /// (``EvidenceGraphModel/performCardAction(subjectID:actionID:)``) and goes where it says; the
    /// live card maps these to custom actions, tests read them here.
    func namedActions(for card: EvidenceCanvasCard) -> [(name: String, run: () -> Void)] {
        let model = model
        let navigation = navigation
        func run(_ id: String, _ actionID: String) {
            if let location = model.performCardAction(subjectID: id, actionID: actionID) {
                navigation.go(to: location)
            }
        }
        var named: [(name: String, run: () -> Void)] = []
        switch card.placed {
        case .subject(let placed):
            named.append((L10n.string(L10n.EvidenceGraph.editAccessibility), {
                run(placed.id, EvidenceSubjectCard.editActionID)
            }))
            named.append((L10n.string(Self.addPropertyActionName(card.state.availability)), {
                run(placed.id, EvidenceSubjectCard.addPropertyActionID)
            }))
            if let name = card.text.footerActionName {
                named.append((name, {
                    run(placed.id, placed.membership == nil
                        ? EvidenceSubjectCard.promoteActionID
                        : EvidenceSubjectCard.openHandleActionID)
                }))
            }
            if placed.membership != nil {
                named.append((L10n.string(L10n.Unpromote.button), {
                    run(placed.id, EvidenceSubjectCard.unpromoteActionID)
                }))
            }
            named.append((card.text.deleteActionName, {
                run(placed.id, EvidenceSubjectCard.deleteActionID)
            }))
            named.append((L10n.string(L10n.EvidenceGraph.editPropertyAccessibility), {
                if let observation = placed.observations.first {
                    run(placed.id, EvidenceSubjectCard.editPropertyActionID(observationID: observation.id))
                }
            }))
        case .bridge(let placed):
            named.append((L10n.string(Self.addPropertyActionName(card.state.availability)), {
                run(placed.id, EvidenceSubjectCard.addPropertyActionID)
            }))
            named.append((card.text.deleteActionName, {
                run(placed.id, EvidenceBridgeCard.deleteActionID)
            }))
        }
        return named
    }

    private static func addPropertyActionName(_ availability: EvidenceCiteAvailability) -> LocalizedStringResource {
        switch availability {
        case .ready: L10n.EvidenceGraph.addProperty
        case .needsCitation: L10n.EvidenceGraph.addPropertyNeedsCitation
        case .unavailable: L10n.EvidenceGraph.addPropertyUnavailable
        }
    }
}
