import Foundation
import Testing
@testable import Provenencia

/// Whether a sheet is up, set by the test.
@MainActor
private final class Sheet {
    var shown = false
}

@MainActor
struct SignOutCoordinatorTests {
    /// T-7 (D-8, AC-1.5).
    @Test func signOutAsksFirst() {
        let sheet = Sheet()
        let check = WorkspaceLeaveCheck(windowShowsSheet: { sheet.shown })
        let coordinator = SignOutCoordinator(leaveCheck: check)
        var signedOut = 0
        coordinator.action = { signedOut += 1 }

        coordinator.signOut()
        #expect(signedOut == 1)
        #expect(!check.isHolding)

        var discards = 0
        check.work.add(.asked(PVUnsavedAsked(
            state: { .dirty }, label: { "a draft" }, discard: { discards += 1 }, show: {}
        )))
        coordinator.signOut()
        #expect(signedOut == 1)
        #expect(check.isHolding)
        #expect(check.held == .leaveWorkspace)
        check.discard()
        #expect(signedOut == 2 && discards == 1)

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
