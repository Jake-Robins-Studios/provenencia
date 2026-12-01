import Foundation
import SwiftUI

/// The window's four app-wide objects, held in one place. `ProvenenciaAppDelegate` owns one, so
/// both AppKit's Quit (the delegate) and the Scene (its environment and menu commands) reach the
/// same leave check and coordinators. They live outside the views that fill them: the open
/// workspace publishes into the coordinators, and the menu bar's commands read them.
///
/// Held per app today (one workspace window); ideas item 4 (`docs/ideas/multiple-windows-and-sync.md`)
/// moves the set per window.
@MainActor
final class WindowCoordinators {
    /// The window's one leave check; Quit, the window's close and Sign out ask it through `leave`.
    let leaveCheck: WorkspaceLeaveCheck
    let signOut: SignOutCoordinator
    let navigation = NavigationCoordinator()
    let omnibarFocus = OmnibarFocusCoordinator()

    init(leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck()) {
        self.leaveCheck = leaveCheck
        signOut = SignOutCoordinator(leaveCheck: leaveCheck)
    }
}

extension View {
    /// Injects the window's coordinators and leave check into the environment, so a view, the
    /// Scene and each preview get the same four objects from one set.
    func environment(_ coordinators: WindowCoordinators) -> some View {
        environment(coordinators.signOut)
            .environment(coordinators.navigation)
            .environment(coordinators.omnibarFocus)
            .environment(coordinators.leaveCheck)
    }
}
