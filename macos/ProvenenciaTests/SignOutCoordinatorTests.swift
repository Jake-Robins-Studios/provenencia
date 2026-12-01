import Foundation
import Testing
@testable import Provenencia

@MainActor
struct SignOutCoordinatorTests {
    /// T-7 (D-8, AC-1.5).
    @Test func signOutAsksFirst() {
        let sheet = SheetShown()
        let check = WorkspaceLeaveCheck.testing(sheet: sheet)
        let coordinator = SignOutCoordinator(leaveCheck: check)
        var signedOut = 0
        coordinator.action = { signedOut += 1 }

        coordinator.signOut()
        #expect(signedOut == 1)
        #expect(!check.isHolding)

        let draft = Draft()
        check.work.add(draft.kind)
        coordinator.signOut()
        #expect(signedOut == 1)
        #expect(check.isHolding)
        #expect(check.held == .leaveWorkspace)
        check.discard()
        #expect(signedOut == 2 && draft.discards == 1)

        coordinator.signOut()
        check.keepEditing(showing: true)
        #expect(signedOut == 2)
        #expect(!check.isHolding)

        sheet.shown = true
        coordinator.signOut()
        #expect(signedOut == 2)
        #expect(!check.isHolding)
    }
}
