import Foundation
import Observation
@testable import Provenencia

/// Whether a sheet is up over the window, set by the test.
@MainActor
final class SheetShown {
    var shown = false
}

/// An asked entry whose state and calls the test sets and counts.
@MainActor
@Observable
final class Draft {
    var state: PVUnsavedState?
    var failed = false
    @ObservationIgnored let label: String
    @ObservationIgnored var discards = 0
    @ObservationIgnored var shows = 0

    init(_ label: String = "a draft", state: PVUnsavedState? = .dirty) {
        self.label = label
        self.state = state
    }

    var kind: PVUnsavedEntry.Kind {
        .asked(PVUnsavedAsked(
            state: { self.state },
            label: { self.label },
            discard: { self.discards += 1 },
            show: { self.shows += 1 },
            saveFailed: { self.failed }
        ))
    }
}

extension WorkspaceLeaveCheck {
    /// A leave check for a test: it reads `sheet` for a sheet being up, and `bringForward` stands
    /// in for raising the window, so no test brings a window forward.
    static func testing(
        sheet: SheetShown = SheetShown(),
        bringForward: @escaping @MainActor () -> Void = {},
        sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) -> WorkspaceLeaveCheck {
        WorkspaceLeaveCheck(
            windowShowsSheet: { sheet.shown }, bringWindowForward: bringForward,
            sleep: sleep
        )
    }
}

/// An entry that asks itself, holds every leave, and keeps the reply it was handed to answer through.
@MainActor
final class ReplyBox {
    var reply: PVUnsavedReply?

    var holding: PVUnsavedEntry.Kind {
        .asksItself(ask: { reply in
            self.reply = reply
            return true
        })
    }
}
