import Observation

/// One menu command that leaves where the researcher is (Sign Out, Close Project). The Scene's
/// `.commands` build the menu bar outside the view hierarchy that owns `OnboardingModel`, so it
/// cannot call the model directly: `OnboardingView` publishes the bare `step` here instead, and
/// the menu and the footer's Sign out both call `run()`.
///
/// `run()` asks the window's leave check first, so unsaved work is never dropped by a leave.
@MainActor
@Observable
final class LeaveCommand {
    /// Whether the command can run now, i.e. whether its menu item is enabled.
    var isAvailable = false
    /// The leave itself, run once the leave check lets it go.
    var step: () -> Void = {}
    /// The window's leave check, asked before `step` runs.
    let leaveCheck: WorkspaceLeaveCheck

    init(leaveCheck: WorkspaceLeaveCheck) {
        self.leaveCheck = leaveCheck
    }

    /// Asks the leave check, then runs `step` unless the researcher keeps editing (or a sheet
    /// is open and the leave is refused).
    func run() {
        let step = step
        if leaveCheck.leave(step: step) == .leaves {
            step()
        }
    }
}

/// The window's leave commands, owned once by `WindowCoordinators`. Deliberately shaped for one
/// project window, matching the app's current `.windowResizability(.contentMinSize)` scope; a
/// future multi-window spike makes this per-window state. A later leave is one more `let`.
@MainActor
@Observable
final class LeaveCommands {
    /// Forgets who this Mac is (after a confirm); the projects stay.
    let signOut: LeaveCommand
    /// Returns to choose-file with the identity kept.
    let closeProject: LeaveCommand

    init(leaveCheck: WorkspaceLeaveCheck) {
        signOut = LeaveCommand(leaveCheck: leaveCheck)
        closeProject = LeaveCommand(leaveCheck: leaveCheck)
    }
}
