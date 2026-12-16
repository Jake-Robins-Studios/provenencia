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
        var clearFocus = false
        /// Cells to move, in snapshot subject order. Empty when nothing moves.
        var moves: [EvidenceGraphPositionWriter.Move] = []
    }

    /// Keyboard policy for the graph. The canvas reports a key it has as first responder; the view applies focus.
    func handleKey(_ key: GraphCanvasKey, hasFocus: Bool) -> KeyEffect {
        switch key {
        case .escape:
            if tool?.isCiteTool == true {
                disarm()
                return KeyEffect(handled: true)
            }
            if tool == .select {
                tool = nil
                return KeyEffect(handled: true)
            }
            if selection.activated != nil {
                deactivateSubject()
                return KeyEffect(handled: true)
            }
            if !selection.ids.isEmpty || hasFocus {
                selectSubject(id: nil)
                return KeyEffect(handled: true, clearFocus: true)
            }
            return KeyEffect()
        case .return, .space:
            guard inputMode == .idle, let selectedID = selection.single else {
                return KeyEffect()
            }
            if key == .return {
                if currentSnapshot()?.bridge(id: selectedID) != nil {
                    // A connection's Return is its sentence's Edit, offered only with a term and a sentence.
                    guard hasSentence(subjectID: selectedID), editsTerm(subjectID: selectedID) else { return KeyEffect() }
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
}
