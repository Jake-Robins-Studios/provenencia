import Foundation
import Testing
@testable import Provenencia

@MainActor
struct LeaveCommandsTests {
    /// A key path is not `Sendable`, so a case names the command under test.
    enum Which: CaseIterable, Sendable { case signOut, closeProject }

    /// T-1 (D-1, AC-1.2, AC-2.3): each command asks the leave check first.
    @Test(arguments: Which.allCases)
    func eachCommandAsksFirst(which: Which) {
        let sheet = SheetShown()
        let check = WorkspaceLeaveCheck.testing(sheet: sheet)
        let commands = LeaveCommands(leaveCheck: check)
        let coordinator = which == .signOut ? commands.signOut : commands.closeProject
        let other = which == .signOut ? commands.closeProject : commands.signOut
        var signedOut = 0
        var otherRuns = 0
        coordinator.step = { signedOut += 1 }
        other.step = { otherRuns += 1 }

        coordinator.run()
        #expect(signedOut == 1)
        #expect(!check.isHolding)

        let draft = Draft()
        let draftEntry = check.work.add(draft.kind)
        coordinator.run()
        #expect(signedOut == 1)
        #expect(check.isHolding)
        #expect(check.held == .leaveWorkspace)
        check.discard()
        #expect(signedOut == 2 && draft.discards == 1)

        coordinator.run()
        check.keepEditing(showing: true)
        #expect(signedOut == 2)
        #expect(!check.isHolding)

        check.work.remove(draftEntry)

        // Nothing held: a sheet answers the leave itself, so with nothing unsaved it goes on.
        sheet.shown = true
        coordinator.run()
        #expect(signedOut == 3)

        // A leave is held and a sheet is up: the leave is refused and the held leave stays.
        sheet.shown = false
        check.work.add(Draft().kind)
        #expect(check.hold(.back, step: {}))
        sheet.shown = true
        coordinator.run()
        #expect(signedOut == 3)
        #expect(check.held == .back)
        #expect(otherRuns == 0)
    }
}
