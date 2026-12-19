import AppKit
import SwiftUI

/// The app has one workspace window: closing it quits, and it never becomes a tab. The delegate
/// owns the window's coordinators and leave check, so Quit (AppKit's, here) and the Scene reach
/// the same ones.
@MainActor
final class ProvenenciaAppDelegate: NSObject, NSApplicationDelegate {
    /// `lazy` because a stored default would run in `NSObject`'s nonisolated `init`.
    lazy var coordinators = WindowCoordinators()
    /// Answers a held Quit; replaced by tests.
    var replyToTerminate: @MainActor (Bool) -> Void = { NSApp.reply(toApplicationShouldTerminate: $0) }

    /// The folder of read-only copies Open hands to other apps; removed at launch and at
    /// quit. Replaced by tests.
    var openedCopies: URL = ProjectFiles.openedCopiesDirectory()

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        removeOpenedCopies()
    }

    func applicationWillTerminate(_ notification: Notification) {
        removeOpenedCopies()
    }

    /// Synchronous, so launch's removal finishes before the first Open can make a copy. A
    /// folder already gone is no error.
    private func removeOpenedCopies() {
        ProjectFiles.removeOpenedCopies(at: openedCopies)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    /// Quit asks the window's leave check. Nothing unsaved quits at once; unsaved work holds the
    /// Quit (`.terminateLater`) until Discard (reply true) or Keep editing (reply false); a sheet
    /// open cancels it.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        switch coordinators.leaveCheck.leave(
            step: { [weak self] in self?.replyToTerminate(true) },
            onKeepEditing: { [weak self] in self?.replyToTerminate(false) }
        ) {
        case .leaves: .terminateNow
        case .held: .terminateLater
        case .refused: .terminateCancel
        }
    }
}

struct ProvenenciaApp: App {
    @NSApplicationDelegateAdaptor(ProvenenciaAppDelegate.self) private var appDelegate
    // The window's coordinators and leave check are owned by the app delegate (`WindowCoordinators`),
    // not inside the view hierarchy: `.commands` builds the app menu at the Scene level and Quit
    // is answered by the delegate, both outside the views that hold `OnboardingModel` /
    // `WorkspaceModel`. The Scene reads them from it.

    init() {
        PVFontRegistration.registerBundledFontsIfNeeded()
        // Must be armed before the first press: chrome controls ask
        // `WindowDrag` whether the press they are handling dragged the window.
        WindowDrag.startTrackingPresses()
    }

    var body: some Scene {
        Window(Text(verbatim: "Provenencia"), id: "workspace") {
            OnboardingView(model: appDelegate.coordinators.model)
                .environment(appDelegate.coordinators)
                // `.hiddenTitleBar` alone still reserves the title bar's
                // height as a top safe area, leaving a blank strip above
                // our content instead of letting the stoplights float over
                // it — ignore that inset so our own header row is the one
                // row the stoplights sit in front of (S2-01 Frame 7).
                .ignoresSafeArea(.container, edges: .top)
                .pvAlignsTrafficLights()
                .pvWindowCloseQuits()
        }
        // `contentMinSize` keeps the hard floor from the root view's
        // min frame, but lets `.defaultSize` open larger than content
        // ideal — unlike `.contentSize`, which hugs the loading-phase
        // minimum and never grows to the workspace default.
        .windowResizability(.contentMinSize)
        .defaultSize(WindowSizing.fittedDefaultSize)
        .windowStyle(.hiddenTitleBar)
        .commands {
            #if DEBUG
            GraphCanvasKitGalleryCommands()
            #endif
            GraphCommands()
            CommandGroup(after: .appInfo) {
                Button {
                    appDelegate.coordinators.leaveCommands.signOut.run()
                } label: {
                    Text(L10n.Onboarding.signOut)
                }
                .disabled(!appDelegate.coordinators.leaveCommands.signOut.isAvailable)
            }
            CommandGroup(after: .saveItem) {
                // Disabled from an `@Observable` read, as Sign Out is: it is only on while a
                // project is open, and no shortcut, so a stray key never leaves the project.
                Button {
                    appDelegate.coordinators.leaveCommands.closeProject.run()
                } label: {
                    Text(L10n.Workspace.closeProject)
                }
                .disabled(!appDelegate.coordinators.leaveCommands.closeProject.isAvailable)
            }
            CommandGroup(after: .sidebar) {
                // Never `.disabled` these: Scene `.commands` often keeps the
                // first enabled state, so ⌘] stayed inert after Back created
                // a forward entry. `goBack` / `goForward` already no-op at ends.
                Button {
                    appDelegate.coordinators.navigation.goBack()
                } label: {
                    Text(L10n.Workspace.goBack)
                }
                .keyboardShortcut("[", modifiers: .command)

                Button {
                    appDelegate.coordinators.navigation.goForward()
                } label: {
                    Text(L10n.Workspace.goForward)
                }
                .keyboardShortcut("]", modifiers: .command)

                Button {
                    appDelegate.coordinators.regionFocus.focus(.searchField)
                } label: {
                    Text(L10n.Workspace.focusOmnibar)
                }
                .keyboardShortcut("k", modifiers: .command)

                Button {
                    appDelegate.coordinators.regionFocus.move(.next)
                } label: {
                    Text(L10n.Workspace.nextRegion)
                }
                .keyboardShortcut("`", modifiers: .control)

                Button {
                    appDelegate.coordinators.regionFocus.move(.previous)
                } label: {
                    Text(L10n.Workspace.previousRegion)
                }
                .keyboardShortcut("`", modifiers: [.control, .shift])
            }
        }
        #if DEBUG
        Window(Text(verbatim: "Canvas Kit Gallery"), id: "canvasKitGallery") {
            GraphCanvasKitGallery()
        }
        .defaultSize(width: 900, height: 760)
        #endif
    }
}

/// The Graph menu. Next and Previous Section are the Evidence graph's keyboard sections (the cards,
/// the toolbar, the Citations panel). They are menu items, not key handlers, because Control-Tab
/// reaches the window's key equivalents before any view's `keyDown`, and the window walks its key
/// view loop with it; a menu item takes it first. Off the graph's cards page they are disabled and
/// Control-Tab keeps the system's meaning; on it, with keyboard navigation off, a sheet up, or the
/// keyboard outside the page region, they step the window's key view loop as the system would.
struct GraphCommands: Commands {
    @FocusedValue(\.evidenceGraphSectionMove) private var sectionMove

    var body: some Commands {
        let _ = EvidenceGraphRenderCounts.bump(.menuBody)
        CommandMenu(Text(L10n.Graph.menu)) {
            Button {
                sectionMove?.move(.next)
            } label: {
                Text(L10n.Graph.nextSection)
            }
            .keyboardShortcut(.tab, modifiers: .control)
            .disabled(sectionMove == nil)

            Button {
                sectionMove?.move(.previous)
            } label: {
                Text(L10n.Graph.previousSection)
            }
            .keyboardShortcut(.tab, modifiers: [.control, .shift])
            .disabled(sectionMove == nil)
        }
    }
}
