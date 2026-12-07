import Foundation

/// Writes the cells cards move to. Each move patches the session's positions at
/// once, so a card lands where it was dropped, then one task persists the moves in
/// order. A failed write puts the card back where the store last confirmed it,
/// unless a newer move of the same card has started.
@MainActor
final class EvidenceGraphPositionWriter {
    /// One card's move from the cell it stood on to the cell it lands on.
    struct Move: Equatable {
        var subjectID: String
        var from: CatalogGridCell
        var to: CatalogGridCell
    }

    private let session: WorkspaceSession
    private let store: any GenealogyStore
    private let positionsKey: CatalogQueryKey
    private var generation: [String: Int] = [:]
    private var confirmed: [String: CatalogGridCell] = [:]

    /// Store write started by the latest ``patchAndPersist(_:)``; tests await it instead of sleeping.
    private(set) var lastWrite: Task<Void, Never>?

    init(session: WorkspaceSession, store: any GenealogyStore, positionsKey: CatalogQueryKey) {
        self.session = session
        self.store = store
        self.positionsKey = positionsKey
    }

    /// Patches the session cache **synchronously** for every move, so `@GestureState` can
    /// clear onto the new cell, then writes the store in `moves` order.
    func patchAndPersist(_ moves: [Move]) {
        var writes: [(move: Move, generation: Int)] = []
        for move in moves {
            let generation = bumpGeneration(of: move)
            applyPatch(subjectID: move.subjectID, cell: move.to)
            writes.append((move, generation))
        }
        lastWrite = Task {
            for write in writes {
                await persistOrRevert(write.move, generation: write.generation)
            }
        }
    }

    private func bumpGeneration(of move: Move) -> Int {
        if confirmed[move.subjectID] == nil {
            confirmed[move.subjectID] = move.from
        }
        let next = (generation[move.subjectID] ?? 0) + 1
        generation[move.subjectID] = next
        return next
    }

    /// Puts one card's cell in the positions key; a cell it already holds bumps nothing.
    private func applyPatch(subjectID: String, cell: CatalogGridCell) {
        _ = session.patchCached(positionsKey, as: [String: CatalogGridCell].self) { cells in
            guard cells[subjectID] != cell else { return false }
            cells[subjectID] = cell
            return true
        }
    }

    private func persistOrRevert(_ move: Move, generation current: Int) async {
        do {
            _ = try await store.setSubjectPosition(
                projectDir: session.projectKey.projectDir,
                subjectID: move.subjectID,
                gridX: move.to.gridX,
                gridY: move.to.gridY
            )
            confirmed[move.subjectID] = move.to
            if generation[move.subjectID] == current {
                applyPatch(subjectID: move.subjectID, cell: move.to)
            }
        } catch {
            if generation[move.subjectID] == current, let cell = confirmed[move.subjectID] {
                applyPatch(subjectID: move.subjectID, cell: cell)
                session.toasts.add(
                    tone: .danger,
                    title: L10n.string(L10n.EvidenceGraph.positionPersistFailedTitle),
                    message: L10n.Errors.message(for: error)
                )
            }
        }
    }
}
