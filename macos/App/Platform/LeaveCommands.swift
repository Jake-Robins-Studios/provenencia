import Observation

/// One menu command that leaves where the researcher is (Sign Out, Close Project). The Scene's
/// `.commands` build the menu bar outside the view hierarchy, so the command reads the window's
/// `OnboardingModel` through the closures it is given: `isAvailable` is computed from the model
/// (so `@Observable` tracking reaches it with no view in between), and the menu and the footer's
/// Sign out both call `run()`.
///
/// `run()` asks the window's leave check first, so unsaved work is never dropped by a leave.
@MainActor
@Observable
final class LeaveCommand {
    /// The window's leave check, asked before `step` runs.
    let leaveCheck: WorkspaceLeaveCheck
    private let availability: () -> Bool
    /// The leave itself, run once the leave check lets it go.
    private let step: () -> Void

    init(leaveCheck: WorkspaceLeaveCheck, isAvailable: @escaping () -> Bool, step: @escaping () -> Void) {
        self.leaveCheck = leaveCheck
        availability = isAvailable
        self.step = step
    }

    /// Whether the command can run now, i.e. whether its menu item is enabled.
    var isAvailable: Bool { availability() }

    /// Asks the leave check, then runs `step` unless the researcher keeps editing (or a sheet
    /// is open and the leave is refused).
    func run() {
        let step = step
        if leaveCheck.leave(step: step) == .leaves {
            step()
        }
    }
}

/// The window's leave commands, owned once by `WindowCoordinators`, which builds them over the
/// window's `OnboardingModel`. Deliberately shaped for one project window, matching the app's
/// current `.windowResizability(.contentMinSize)` scope; a future multi-window spike makes this
/// per-window state. A later leave is one more `let`.
@MainActor
@Observable
final class LeaveCommands {
    /// Forgets who this Mac is (after a confirm); the projects stay.
    let signOut: LeaveCommand
    /// Returns to choose-file with the identity kept.
    let closeProject: LeaveCommand

    init(model: OnboardingModel, leaveCheck: WorkspaceLeaveCheck) {
        signOut = LeaveCommand(
            leaveCheck: leaveCheck,
            isAvailable: { model.canAskSignOut },
            step: { model.askSignOut() }
        )
        closeProject = LeaveCommand(
            leaveCheck: leaveCheck,
            isAvailable: { model.canCloseProject },
            step: { Task { await model.closeProject() } }
        )
    }
}
