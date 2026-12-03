import AppKit
import Foundation
import Testing
@testable import Provenencia

@Suite(.tempFolders) @MainActor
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

    @Test func launchTurnsOffWindowTabs() throws {
        let before = NSWindow.allowsAutomaticWindowTabbing
        defer { NSWindow.allowsAutomaticWindowTabbing = before }
        NSWindow.allowsAutomaticWindowTabbing = true
        let delegate = ProvenenciaAppDelegate()
        delegate.openedCopies = try TempFolders.makeFolder()
        delegate.applicationWillFinishLaunching(
            Notification(name: NSApplication.willFinishLaunchingNotification)
        )
        #expect(!NSWindow.allowsAutomaticWindowTabbing)
    }

    /// T-7 (AC-1.6): launch and quit remove the copies folder, a locked copy too; a folder
    /// already gone is no error.
    @Test func launchAndQuitRemoveOpenedCopies() throws {
        func lockedCopiesFolder() throws -> URL {
            let copies = try TempFolders.makeFolder()
            let folder = copies.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            let file = folder.appendingPathComponent("copy.pdf")
            try Data("x".utf8).write(to: file)
            #expect(chmod(file.path, 0o400) == 0)
            #expect(chmod(folder.path, 0o500) == 0)
            return copies
        }
        let delegate = ProvenenciaAppDelegate()
        let before = NSWindow.allowsAutomaticWindowTabbing
        defer { NSWindow.allowsAutomaticWindowTabbing = before }

        delegate.openedCopies = try lockedCopiesFolder()
        delegate.applicationWillFinishLaunching(Notification(name: NSApplication.willFinishLaunchingNotification))
        #expect(!FileManager.default.fileExists(atPath: delegate.openedCopies.path))

        delegate.openedCopies = try lockedCopiesFolder()
        delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
        #expect(!FileManager.default.fileExists(atPath: delegate.openedCopies.path))

        delegate.openedCopies = try TempFolders.makeFolder().appendingPathComponent("absent")
        delegate.applicationWillFinishLaunching(Notification(name: NSApplication.willFinishLaunchingNotification))
        delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
    }

    /// A delegate whose coordinators hold a leave check that reads `sheet` and records replies.
    private func quittingDelegate(sheet: SheetShown) -> (ProvenenciaAppDelegate, WorkspaceLeaveCheck, Replies) {
        let delegate = ProvenenciaAppDelegate()
        let check = WorkspaceLeaveCheck.testing(sheet: sheet)
        delegate.coordinators = WindowCoordinators(leaveCheck: check)
        let replies = Replies()
        delegate.replyToTerminate = { replies.values.append($0) }
        return (delegate, check, replies)
    }

    private func addDraft(to check: WorkspaceLeaveCheck) {
        check.work.add(Draft().kind)
    }

    /// T-3 (D-5, D-6, AC-1.7).
    @Test func quitWithNothingUnsavedTerminatesNow() {
        let (delegate, _, replies) = quittingDelegate(sheet: SheetShown())
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateNow)
        #expect(replies.values.isEmpty)
    }

    /// T-3 (D-6, AC-1.1, AC-1.2, AC-1.3).
    @Test func quitAsksAndRepliesOnce() {
        let (delegate, check, replies) = quittingDelegate(sheet: SheetShown())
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

    /// T-13 (AC-1.4).
    @Test func quitWaitsForASave() async {
        let (delegate, check, replies) = quittingDelegate(sheet: SheetShown())
        let save = Draft("a save", state: .saving)
        check.work.add(save.kind)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        #expect(replies.values.isEmpty)
        save.state = nil
        #expect(await waitUntil { replies.values == [true] })

        let (failing, failingCheck, failingReplies) = quittingDelegate(sheet: SheetShown())
        let failed = Draft("a save", state: .saving)
        failingCheck.work.add(failed.kind)
        #expect(failing.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        failed.failed = true
        failed.state = .dirty
        #expect(await waitUntil { failingReplies.values == [false] })
    }

    /// T-6 (D-4, AC-1.5): a sheet up while another leave's question holds the window refuses Quit.
    @Test func quitWithASheetUpWhileALeaveIsHeldIsCancelled() {
        let sheet = SheetShown()
        let (delegate, check, replies) = quittingDelegate(sheet: sheet)
        addDraft(to: check)
        #expect(check.hold(.back, step: {}))
        sheet.shown = true
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateCancel)
        #expect(replies.values.isEmpty)
        #expect(check.held == .back)
    }

    /// T-6 (D-4, AC-1.1): with nothing held a sheet answers Quit itself; nothing unsaved quits.
    @Test func quitWithASheetUpAndNothingHeldGoesToTheSheet() {
        let sheet = SheetShown()
        sheet.shown = true
        let (delegate, _, replies) = quittingDelegate(sheet: sheet)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateNow)
        #expect(replies.values.isEmpty)
    }

    /// T-3 (D-3, AC-2.2).
    @Test func aLeaveOverAHeldQuitRepliesNo() {
        let (delegate, check, replies) = quittingDelegate(sheet: SheetShown())
        addDraft(to: check)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateLater)
        #expect(check.hold(.back, step: {}))
        #expect(replies.values == [false])
    }
}

/// The replies a held Quit was answered with.
@MainActor
private final class Replies {
    var values: [Bool] = []
}
