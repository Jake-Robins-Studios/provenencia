import Foundation

/// Selecting cards, and the keyboard policy that reads the selection.
extension EvidenceGraphModel {
    /// Replaces the selection with one card (a bridge is allowed), or empties it.
    /// Leaves the Select tool as it was.
    func selectSubject(id: String?) {
        selection.select(id)
    }

    /// Replaces the selection with the cards among `ids` that are on this graph,
    /// including relationship bridges.
    func replacePrimarySelection(_ ids: Set<String>) {
        selection.replace(ids, within: cardIDs)
    }

    /// The ids of every card on the graph, bridges included.
    private var cardIDs: Set<String> {
        let snapshot = currentSnapshot()
        return Set((snapshot?.subjects ?? []).map(\.id) + (snapshot?.bridges ?? []).map(\.id))
    }

    func setShiftSelectHeld(_ held: Bool) {
        shiftSelectHeld = held
    }

    /// Shift-click: adds a card (a bridge is allowed) to the selection, or removes it.
    func toggleSubjectInSelection(id: String) {
        selection.toggle(id, within: cardIDs)
        cardFocus.follow(id, order: cardFocusOrder)
    }

    /// A rectangle was released: replaces the selection with its cards, or adds
    /// them when Shift was down. One rectangle per arm, even one that caught nothing.
    func finishRectangleSelection(_ ids: Set<String>, additive: Bool) {
        selection.finishMarquee(ids, additive: additive, within: cardIDs)
        if tool == .select { tool = nil }
    }

    func activateSubject(id: String) {
        selection.activate(id)
    }

    func deactivateSubject() {
        selection.deactivate()
    }

    struct KeyEffect: Equatable {
        var handled = false
        /// The palette's SwiftUI focus is to be cleared (Escape stepping out of it).
        var clearPaletteFocus = false
        /// Cells to move, in snapshot subject order. Empty when nothing moves.
        var moves: [EvidenceGraphPositionWriter.Move] = []
        /// A place the key's action leads to (Promote on the focused part), for the view to go to.
        var location: WorkspaceLocation?
    }

    /// Keyboard policy for the graph. The canvas reports a key it has as first responder; the view applies the
    /// effect. Three focuses meet here: the palette's (SwiftUI, `paletteHasFocus`), the card focus
    /// (``cardFocus``, which Tab moves and Return, Space and Escape read), and the selection, which
    /// the arrows move and the card focus never changes by itself.
    func handleKey(_ key: GraphCanvasKey, paletteHasFocus: Bool) -> KeyEffect {
        switch key {
        case .tab, .backTab:
            return KeyEffect(handled: stepCardFocus(key == .tab ? .next : .previous))
        case .controlTab, .controlBackTab:
            moveSection(from: .cards, key == .controlTab ? .next : .previous)
            return KeyEffect(handled: true)
        case .escape:
            if tool?.isCiteTool == true {
                disarm()
                return KeyEffect(handled: true)
            }
            if tool == .select {
                tool = nil
                return KeyEffect(handled: true)
            }
            // Leaving a card: the card stays focused and selected.
            if selection.activated != nil {
                deactivateSubject()
                focusRevealRequest += 1
                return KeyEffect(handled: true)
            }
            if !selection.ids.isEmpty || paletteHasFocus {
                selectSubject(id: nil)
                return KeyEffect(handled: true, clearPaletteFocus: true)
            }
            return KeyEffect()
        case .return, .space:
            guard inputMode == .idle else { return KeyEffect() }
            let focus = resolvedCardFocus
            if let item = focus.item {
                return pressFocus(key, item: item, part: focus.part)
            }
            guard let selectedID = selection.single else { return KeyEffect() }
            if key == .return {
                if let bridge = currentSnapshot()?.bridge(id: selectedID) {
                    // A connection's Return is its sentence's Edit, offered only with a term and a sentence.
                    guard EvidenceBridgeCard.editsSentence(bridge) else { return KeyEffect() }
                    Task { await beginEditConnection(subjectID: selectedID) }
                } else {
                    beginEdit(subjectID: selectedID)
                }
            } else {
                activateSubject(id: selectedID)
            }
            return KeyEffect(handled: true)
        case .arrow(let dx, let dy):
            guard allowsCardMoves, let snapshot = currentSnapshot() else { return KeyEffect() }
            // Subjects first, then bridges, in snapshot order.
            let selected = selection.ids
            func move(_ id: String, _ gridX: Int64, _ gridY: Int64) -> EvidenceGraphPositionWriter.Move {
                EvidenceGraphPositionWriter.Move(
                    subjectID: id,
                    from: CatalogGridCell(gridX: gridX, gridY: gridY),
                    to: CatalogGridCell(
                        gridX: EvidenceGraphPlacement.offsetCell(gridX, by: Int64(dx)),
                        gridY: EvidenceGraphPlacement.offsetCell(gridY, by: Int64(dy))
                    )
                )
            }
            var moves = snapshot.subjects
                .filter { selected.contains($0.id) }
                .map { move($0.id, $0.gridX, $0.gridY) }
            moves += snapshot.bridges
                .filter { selected.contains($0.id) }
                .map { move($0.id, $0.gridX, $0.gridY) }
            guard !moves.isEmpty else { return KeyEffect() }
            return KeyEffect(handled: true, moves: moves)
        }
    }

    /// Return or Space with a card focused. On a part, either runs the part's action. On the card,
    /// Space selects it and Return opens it for its parts.
    private func pressFocus(_ key: GraphCanvasKey, item: String, part: String?) -> KeyEffect {
        if let part {
            guard let action = cardParts(id: item).first(where: { $0.id == part })?.action else { return KeyEffect() }
            return KeyEffect(handled: true, location: performCardAction(subjectID: item, actionID: action))
        }
        if key == .space {
            selectSubject(id: item)
        } else {
            enterFocusedCard(id: item)
        }
        return KeyEffect(handled: true)
    }
}
