import Foundation

/// Card moves: the drag set, a drop, and an arrow-key step.
extension EvidenceGraphModel {
    func gridCell(for subjectID: String) -> CatalogGridCell? {
        let snapshot = currentSnapshot()
        if let placed = snapshot?.subjects.first(where: { $0.id == subjectID }) {
            return CatalogGridCell(gridX: placed.gridX, gridY: placed.gridY)
        }
        if let bridge = snapshot?.bridges.first(where: { $0.id == subjectID }) {
            return CatalogGridCell(gridX: bridge.gridX, gridY: bridge.gridY)
        }
        return nil
    }

    /// Cards move (drag, arrow keys) while no sheet is up, no Place or
    /// Connect tool is armed, and the graph's positions have loaded. Select
    /// armed still moves them.
    var allowsCardMoves: Bool {
        (inputMode == .idle || inputMode == .selecting)
            && (session.queryHandle(positionsKey) as QueryHandle<[String: CatalogGridCell]>?)?.hasValue == true
    }

    /// Starts a card drag. Keeps the selection when the anchor is a selected
    /// card (a person, event, place, or bridge), otherwise the anchor alone
    /// becomes the selection. Returns the cards that move, anchor included.
    @discardableResult
    func beginGroupDrag(anchor: String) -> Set<String> {
        let handle: QueryHandle<EvidenceGraphRows>? = session.queryHandle(graphKey)
        guard handle?.value != nil, let snapshot = currentSnapshot() else {
            selectSubject(id: anchor)
            groupDragIDs = [anchor]
            return [anchor]
        }
        groupDragIDs = selection.dragSet(
            anchor: anchor,
            order: snapshot.subjects.map(\.id) + snapshot.bridges.map(\.id)
        )
        return Set(groupDragIDs)
    }

    /// Snaps a completed drag of the anchor and every card that moved with it,
    /// each from its own cell by the same document delta. One write task
    /// persists them in ``groupDragIDs`` order.
    @discardableResult
    func commitGroupDrag(
        anchor: String,
        delta: CGSize
    ) -> [EvidenceGraphPositionWriter.Move] {
        let ids = groupDragIDs.isEmpty ? [anchor] : groupDragIDs
        groupDragIDs = []
        guard allowsCardMoves else { return [] }
        var moves: [EvidenceGraphPositionWriter.Move] = []
        for id in ids {
            guard let from = gridCell(for: id) else { continue }
            // Drops the card at `from + delta`, snapped to the grid.
            let origin = GraphCanvasGridMapping.gridPoint(gridX: from.gridX, gridY: from.gridY)
            let snapped = EvidenceGraphPlacement.cell(
                at: CGPoint(x: origin.x + delta.width, y: origin.y + delta.height)
            )
            moves.append(
                EvidenceGraphPositionWriter.Move(
                    subjectID: id,
                    from: from,
                    to: CatalogGridCell(gridX: snapped.gridX, gridY: snapped.gridY)
                )
            )
        }
        positions.patchAndPersist(moves)
        return moves
    }

    /// Arrow-key move of every selected card by one cell step. Patches each
    /// cell synchronously, then one task persists them in order.
    func moveSubjects(_ moves: [EvidenceGraphPositionWriter.Move]) {
        guard allowsCardMoves else { return }
        positions.patchAndPersist(moves)
    }
}
