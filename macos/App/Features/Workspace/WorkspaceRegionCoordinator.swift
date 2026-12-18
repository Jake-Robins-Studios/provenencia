import Observation

/// Bridges the View menu's Next Region and Previous Region (⌃`, ⌃⇧`) to the workspace.
/// `ProvenenciaApp.commands` lives outside the view that reads the keyboard, so the menu
/// writes a request here and `WorkspaceRegion`'s navigator on `WorkspaceView` observes it.
@MainActor
@Observable
final class WorkspaceRegionCoordinator {
    /// One request to move the keyboard to another region.
    struct Request: Equatable {
        let step: WorkspaceRegion.Step
        /// Counts the requests, so the same step twice is a new request.
        let generation: Int
    }

    /// The latest request; never cleared, so a request is seen once by its generation.
    private(set) var request: Request?

    func move(_ step: WorkspaceRegion.Step) {
        request = Request(step: step, generation: (request?.generation ?? 0) + 1)
    }
}
