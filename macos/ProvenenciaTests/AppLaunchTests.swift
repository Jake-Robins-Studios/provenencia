import AppKit
import Foundation
import Testing
@testable import Provenencia

@Suite @MainActor
struct AppLaunchTests {
    @Test func hostRunsTheTestApp() {
        #expect(ProvenenciaMain.isTestHost)
        #expect(NSApplication.shared.activationPolicy() == .accessory)
    }

    @Test func noWindowIsVisible() {
        let visible = NSApplication.shared.windows.filter(\.isVisible)
        #expect(visible.isEmpty)
    }

    @Test func closingTheWindowQuits() {
        let delegate = ProvenenciaAppDelegate()
        #expect(delegate.applicationShouldTerminateAfterLastWindowClosed(NSApplication.shared))
    }

    @Test func launchTurnsOffWindowTabs() {
        let before = NSWindow.allowsAutomaticWindowTabbing
        defer { NSWindow.allowsAutomaticWindowTabbing = before }
        NSWindow.allowsAutomaticWindowTabbing = true
        ProvenenciaAppDelegate().applicationWillFinishLaunching(
            Notification(name: NSApplication.willFinishLaunchingNotification)
        )
        #expect(!NSWindow.allowsAutomaticWindowTabbing)
    }

    /// A delegate whose coordinators hold a leave check that reads `sheet` and records replies.
    private func quittingDelegate(sheet: SheetFlag) -> (ProvenenciaAppDelegate, WorkspaceLeaveCheck, Replies) {
        let delegate = ProvenenciaAppDelegate()
        let check = WorkspaceLeaveCheck(windowShowsSheet: { sheet.shown })
        delegate.coordinators = WindowCoordinators(leaveCheck: check)
        let replies = Replies()
        delegate.replyToTerminate = { replies.values.append($0) }
        return (delegate, check, replies)
    }

    private func addDraft(to check: WorkspaceLeaveCheck) {
        check.work.add(.asked(PVUnsavedAsked(state: { .dirty }, label: { "a draft" }, discard: {}, show: {})))
    }

    /// T-3 (D-5, D-6, AC-1.7).
    @Test func quitWithNothingUnsavedTerminatesNow() {
        let (delegate, _, replies) = quittingDelegate(sheet: SheetFlag())
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateNow)
        #expect(replies.values.isEmpty)
    }

    /// T-3 (D-6, AC-1.1, AC-1.2, AC-1.3).
    @Test func quitAsksAndRepliesOnce() {
        let (delegate, check, replies) = quittingDelegate(sheet: SheetFlag())
        addDraft(to: check)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        #expect(check.ask?.labels == ["a draft"])
        #expect(replies.values.isEmpty)
        check.discard()
        #expect(replies.values == [true])

        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        check.keepEditing(showing: true)
        #expect(replies.values == [true, false])
        #expect(!check.isHolding)
    }

    /// T-3 (D-2, AC-2.1).
    @Test func quitWithASheetOpenIsCancelled() {
        let sheet = SheetFlag()
        sheet.shown = true
        let (delegate, check, replies) = quittingDelegate(sheet: sheet)
        addDraft(to: check)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateCancel)
        #expect(replies.values.isEmpty)
        #expect(!check.isHolding)
    }

    /// T-3 (D-3, AC-2.2).
    @Test func aLeaveOverAHeldQuitRepliesNo() {
        let (delegate, check, replies) = quittingDelegate(sheet: SheetFlag())
        addDraft(to: check)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        #expect(check.hold(.back, step: {}))
        #expect(replies.values == [false])
    }
}

/// Whether a sheet is up, set by the test.
@MainActor
private final class SheetFlag {
    var shown = false
}

/// The replies a held Quit was answered with.
@MainActor
private final class Replies {
    var values: [Bool] = []
}
