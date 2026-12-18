import Foundation
import SwiftUI

/// The window's app-wide objects, held in one place. `ProvenenciaAppDelegate` owns one, so
/// both AppKit's Quit (the delegate) and the Scene (its environment and menu commands) reach the
/// same leave check and coordinators. They live outside the views that fill them: the window's
/// `OnboardingModel` is built here and the leave commands read it directly, `WorkspaceView`
/// publishes navigation, and the menu bar's commands read both.
///
/// Held per app today (one workspace window); ideas item 4 (`docs/ideas/multiple-windows-and-sync.md`)
/// moves the set per window.
@MainActor
final class WindowCoordinators {
    /// The window's one leave check; Quit, the window's close, Sign out and Close project ask it through `leave`.
    let leaveCheck: WorkspaceLeaveCheck
    /// The window's onboarding model; `OnboardingView` shows it and the leave commands read it.
    let model: OnboardingModel
    let leaveCommands: LeaveCommands
    let navigation = NavigationCoordinator()
    let omnibarFocus = OmnibarFocusCoordinator()
    let regionFocus = WorkspaceRegionCoordinator()

    init(
        store: any GenealogyStore = GoStore(),
        folders: OnboardingFolders? = nil,
        leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck()
    ) {
        self.leaveCheck = leaveCheck
        let model = OnboardingModel(store: store, folders: folders)
        self.model = model
        leaveCommands = LeaveCommands(
            signOut: LeaveCommand(
                leaveCheck: leaveCheck,
                isAvailable: { model.canAskSignOut },
                step: { model.askSignOut() }
            ),
            closeProject: LeaveCommand(
                leaveCheck: leaveCheck,
                isAvailable: { model.canCloseProject },
                step: { Task { await model.closeProject() } }
            )
        )
    }
}

extension View {
    /// Injects the window's coordinators and leave check into the environment, so a view, the
    /// Scene and each preview get the same five objects from one set.
    func environment(_ coordinators: WindowCoordinators) -> some View {
        environment(coordinators.leaveCommands)
            .environment(coordinators.navigation)
            .environment(coordinators.omnibarFocus)
            .environment(coordinators.regionFocus)
            .environment(coordinators.leaveCheck)
    }
}
