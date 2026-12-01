import AppKit
import SwiftUI

/// The app has one workspace window: closing it quits, and it never becomes a tab.
final class ProvenenciaAppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

struct ProvenenciaApp: App {
    @NSApplicationDelegateAdaptor(ProvenenciaAppDelegate.self) private var appDelegate
    // Owned here (not inside the view hierarchy) because `.commands` builds
    // the app menu at the Scene level, outside the views that hold
    // `OnboardingModel` / `WorkspaceModel` — see `SignOutCoordinator` and
    // `NavigationCoordinator`.
    @State private var signOutCoordinator = SignOutCoordinator()
    @State private var navigationCoordinator = NavigationCoordinator()
    @State private var omnibarFocusCoordinator = OmnibarFocusCoordinator()
    // The window's leave check, held here so the Scene's own entry points (Quit, the window's
    // close, Sign out) can ask it too; the workspace is handed it and the unsaved work lists it.
    @State private var leaveCheck = WorkspaceLeaveCheck()

    init() {
        PVFontRegistration.registerBundledFontsIfNeeded()
        // Must be armed before the first press: chrome controls ask
        // `WindowDrag` whether the press they are handling dragged the window.
        WindowDrag.startTrackingPresses()
    }

    var body: some Scene {
        Window(Text(verbatim: "Provenencia"), id: "workspace") {
            OnboardingView()
                .environment(signOutCoordinator)
                .environment(navigationCoordinator)
                .environment(omnibarFocusCoordinator)
                .environment(leaveCheck)
                // `.hiddenTitleBar` alone still reserves the title bar's
                // height as a top safe area, leaving a blank strip above
                // our content instead of letting the stoplights float over
                // it — ignore that inset so our own header row is the one
                // row the stoplights sit in front of (S2-01 Frame 7).
                .ignoresSafeArea(.container, edges: .top)
                .pvAlignsTrafficLights()
        }
        // `contentMinSize` keeps the hard floor from the root view's
        // min frame, but lets `.defaultSize` open larger than content
        // ideal — unlike `.contentSize`, which hugs the loading-phase
        // minimum and never grows to the workspace default.
        .windowResizability(.contentMinSize)
        .defaultSize(WindowSizing.fittedDefaultSize)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(after: .appInfo) {
                Button {
                    signOutCoordinator.signOut()
                } label: {
                    Text(L10n.Onboarding.signOut)
                }
                .disabled(!signOutCoordinator.isAvailable)
            }
            CommandGroup(after: .sidebar) {
                // Never `.disabled` these: Scene `.commands` often keeps the
                // first enabled state, so ⌘] stayed inert after Back created
                // a forward entry. `goBack` / `goForward` already no-op at ends.
                Button {
                    navigationCoordinator.goBack()
                } label: {
                    Text(L10n.Workspace.goBack)
                }
                .keyboardShortcut("[", modifiers: .command)

                Button {
                    navigationCoordinator.goForward()
                } label: {
                    Text(L10n.Workspace.goForward)
                }
                .keyboardShortcut("]", modifiers: .command)

                Button {
                    omnibarFocusCoordinator.focusOmnibar()
                } label: {
                    Text(L10n.Workspace.focusOmnibar)
                }
                .keyboardShortcut("k", modifiers: .command)
            }
        }
    }
}
