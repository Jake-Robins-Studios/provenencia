import AppKit
import Foundation

/// The keyboard's place among the cards: Tab order, the parts inside an opened card, and the focus
/// read at the moment it is needed (the ring, a key, the reveal) against the graph as it stands.
extension EvidenceGraphModel {
    /// The ids of the cards in Tab order, bridges included.
    var cardFocusOrder: [String] {
        guard let snapshot = currentSnapshot() else { return [] }
        let subjects = snapshot.subjects.map {
            GraphCanvasFocus.Item(id: $0.id, origin: EvidenceSubjectCard.origin(for: $0))
        }
        let bridges = snapshot.bridges.map {
            GraphCanvasFocus.Item(id: $0.id, origin: EvidenceBridgeCard.origin(for: $0))
        }
        return GraphCanvasFocus.order(subjects + bridges)
    }

    /// The parts of card `id` in Tab order, stops and others.
    func cardParts(id: String) -> [EvidenceCardPart] {
        guard let snapshot = currentSnapshot() else { return [] }
        if let placed = snapshot.primary(id: id) {
            return EvidenceSubjectCard.parts(for: placed, availability: citeAvailability)
        }
        if let placed = snapshot.bridge(id: id) {
            return EvidenceBridgeCard.parts(for: placed, availability: citeAvailability)
        }
        return []
    }

    /// The ids of the parts Tab visits on card `id`.
    func cardFocusParts(id: String) -> [String] {
        cardParts(id: id).filter(\.isStop).map(\.id)
    }

    /// The focused card and part now: a card or part that has gone is replaced by the one at its place.
    var resolvedCardFocus: GraphCanvasFocus.Resolved {
        cardFocus.resolved(
            order: cardFocusOrder, parts: { [self] in cardFocusParts(id: $0) }, activated: selection.activated
        )
    }

    /// How card `id` shows the focus in `resolved`: the card when it is focused and not opened, a part
    /// when one is; nothing unless the canvas has the keys.
    func focusMark(for id: String, resolved: GraphCanvasFocus.Resolved) -> EvidenceCardFocusMark? {
        guard canvasHasKeys, resolved.item == id else { return nil }
        return resolved.part.map(EvidenceCardFocusMark.part) ?? .card
    }

    /// Moves the focus one stop; false when there is no card to visit.
    func stepCardFocus(_ step: GraphCanvasFocus.Step) -> Bool {
        let moved = cardFocus.step(
            step, order: cardFocusOrder, parts: { [self] in cardFocusParts(id: $0) }, activated: selection.activated
        )
        if moved { focusRevealRequest += 1 }
        return moved
    }

    /// A focused card that has gone gives its focus to the one at its place; the camera follows it.
    func settleCardFocus() {
        if cardFocus.settle(order: cardFocusOrder) { focusRevealRequest += 1 }
    }

    /// The canvas took or gave up the keys. A keyboard arrival focuses the first card (the last for
    /// Shift-Tab) when nothing is focused. With keyboard navigation off the keys carry no focus.
    func keysChanged(_ change: GraphCanvasKeysChange) {
        switch change {
        case .gained(let arrival, let navigation):
            canvasHasKeys = true
            guard navigation else {
                cardFocus = GraphCanvasFocus()
                return
            }
            if let arrival {
                let before = cardFocus.itemID
                cardFocus.arrive(arrival, order: cardFocusOrder)
                if cardFocus.itemID != before { focusRevealRequest += 1 }
            }
        case .lost:
            canvasHasKeys = false
        }
    }

    /// A click or a rotor pick on a card: it is the selection, and an existing focus follows it.
    func pickCard(id: String) {
        selectSubject(id: id)
        cardFocus.follow(id, order: cardFocusOrder)
    }

    /// Return on the focused card: opens it for its inner controls, the focus on its first part.
    func enterFocusedCard(id: String) {
        activateSubject(id: id)
        cardFocus.resetPart()
        focusRevealRequest += 1
    }
}

/// Moving between the page's sections.
extension EvidenceGraphModel {
    /// Asks for the keyboard to move one section on from `section`; the view carries it out. The
    /// model never reports the arrival itself: the canvas does, once it holds the keys.
    func moveSection(from section: EvidenceGraphPageSection, _ step: GraphCanvasFocus.Step) {
        let target = EvidenceGraphPageSection.stepped(
            from: section, step, hasCitations: !citations.artifactRows.isEmpty
        )
        sectionRequest = EvidenceGraphSectionRequest(
            section: target, arrival: step, generation: (sectionRequest?.generation ?? 0) + 1
        )
    }
}

extension EvidenceGraphModel {
    /// The section that holds the keyboard: the cards while the canvas has the keys, else the float
    /// that published itself as focused, else the cards.
    func currentSection(floatSection: EvidenceGraphPageSection?) -> EvidenceGraphPageSection {
        canvasHasKeys ? .cards : (floatSection ?? .cards)
    }

    /// Next Section / Previous Section from the Graph menu. The section move happens only with
    /// keyboard navigation on, no sheet up, and the page holding the keyboard. Otherwise it is what
    /// Control-Tab does anywhere else, a step of the window's key view loop (`leaveByKeyLoop`), so
    /// the page's sections stay a keyboard-navigation feature (AC-1.7) and a sheet or another region
    /// keeps the window's own meaning. The caller supplies the AppKit facts; the model reads none.
    func moveSectionFromMenu(
        _ step: GraphCanvasFocus.Step,
        floatSection: EvidenceGraphPageSection?,
        keyboardNavigation: Bool,
        sheetUp: Bool,
        pageHoldsKeys: Bool,
        leaveByKeyLoop: (GraphCanvasFocus.Step) -> Void
    ) {
        guard keyboardNavigation, !sheetUp, pageHoldsKeys else { return leaveByKeyLoop(step) }
        moveSection(from: currentSection(floatSection: floatSection), step)
    }
}
