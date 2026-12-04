import Foundation
import Testing
@testable import Provenencia

@MainActor
struct LeaveCommandsTests {
    /// T-1 (D-1, AC-1.2, AC-2.3): a command asks the leave check first.
    @Test func eachCommandAsksFirst() {
        let sheet = SheetShown()
        let check = WorkspaceLeaveCheck.testing(sheet: sheet)
        var signedOut = 0
        let coordinator = LeaveCommand(leaveCheck: check, isAvailable: { true }, step: { signedOut += 1 })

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
    }

    /// The commands read the window's model: unavailable until it loads, available with a project open.
    @Test func leaveCommandsFollowTheModel() async {
        let folders = OnboardingFolders.previewWithProject()
        let project = folders.documentsDirectory.appendingPathComponent("Smith Family.provenencia")
        let store = FakeStore(identity: PreviewFixture.identity, activeProjectDir: project.path)
        let coordinators = WindowCoordinators(store: store, folders: folders, leaveCheck: .testing())
        let commands = coordinators.leaveCommands
        #expect(!commands.signOut.isAvailable)
        #expect(!commands.closeProject.isAvailable)

        await coordinators.model.load()
        #expect(commands.signOut.isAvailable)
        #expect(commands.closeProject.isAvailable)
    }

    /// Each command runs its own step, once, after the leave check lets it go, and never the other's.
    @Test(arguments: [true, false])
    func eachCommandRunsOnlyItsOwnStep(signOutFirst: Bool) {
        let check = WorkspaceLeaveCheck.testing()
        var signOutSteps = 0
        var closeSteps = 0
        let commands = LeaveCommands(
            signOut: LeaveCommand(leaveCheck: check, isAvailable: { true }, step: { signOutSteps += 1 }),
            closeProject: LeaveCommand(leaveCheck: check, isAvailable: { true }, step: { closeSteps += 1 })
        )

        (signOutFirst ? commands.signOut : commands.closeProject).run()
        #expect(signOutSteps == (signOutFirst ? 1 : 0))
        #expect(closeSteps == (signOutFirst ? 0 : 1))
    }
}
