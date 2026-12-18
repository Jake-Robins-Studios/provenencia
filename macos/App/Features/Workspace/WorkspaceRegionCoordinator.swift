import Observation

/// Bridges the View menu's keyboard moves (Next Region and Previous Region, ⌃` and ⌃⇧`, and Focus
/// Search, ⌘K) to the workspace. `ProvenenciaApp.commands` lives outside the view that reads the
/// keyboard, so the menu writes a request here and `WorkspaceRegion`'s navigator on `WorkspaceView`
/// observes it.
@MainActor
@Observable
final class WorkspaceRegionCoordinator {
    /// What a request asks for.
    enum Move: Equatable {
        /// The next or previous region, landing on its first marked entry stop that takes the keyboard.
        case step(WorkspaceRegion.Step)
        /// One marked stop, written once (Focus Search).
        case entry(PVRegionEntry)
    }

    /// One request to move the keyboard.
    struct Request: Equatable {
        let move: Move
        /// Counts the requests, so the same move twice is a new request.
        let generation: Int
    }

    /// The latest request; never cleared, so a request is seen once by its generation.
    private(set) var request: Request?

    func move(_ step: WorkspaceRegion.Step) {
        send(.step(step))
    }

    func focus(_ entry: PVRegionEntry) {
        send(.entry(entry))
    }

    private func send(_ move: Move) {
        request = Request(move: move, generation: (request?.generation ?? 0) + 1)
    }
}
