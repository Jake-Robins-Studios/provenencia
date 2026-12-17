import Foundation
import Observation

/// Workspace chrome that is not navigation history: sidebar collapse only.
/// Place / Back / Forward live on `WorkspaceNavigation` (environment).
@MainActor
@Observable
final class WorkspaceModel {
    /// W-5: the researcher chooses this; it's never derived from window
    /// width. Persisted per install via `UserDefaults`, as the design brief
    /// suggests.
    private let sidebarCollapsed: RememberedFlag

    var isSidebarCollapsed: Bool { sidebarCollapsed.value }

    init(defaults: UserDefaults = .standard) {
        sidebarCollapsed = RememberedFlag(key: "pv.sidebarCollapsed", defaults: defaults)
    }

    func toggleSidebarCollapsed() {
        sidebarCollapsed.value.toggle()
    }
}
