import Foundation
@testable import Provenencia

/// Whether a sheet is up over the window, set by the test.
@MainActor
final class SheetShown {
    var shown = false
}

/// An asked entry whose state and calls the test sets and counts.
@MainActor
final class Draft {
    var state: PVUnsavedState?
    let label: String
    var discards = 0
    var shows = 0

    init(_ label: String = "a draft", state: PVUnsavedState? = .dirty) {
        self.label = label
        self.state = state
    }

    var kind: PVUnsavedEntry.Kind {
        .asked(PVUnsavedAsked(
            state: { self.state },
            label: { self.label },
            discard: { self.discards += 1 },
            show: { self.shows += 1 }
        ))
    }
}

extension WorkspaceLeaveCheck {
    /// A leave check for a test: it reads `sheet` for a sheet being up, and `bringForward` stands
    /// in for raising the window, so no test brings a window forward.
    static func testing(
        sheet: SheetShown = SheetShown(),
        bringForward: @escaping @MainActor () -> Void = {}
    ) -> WorkspaceLeaveCheck {
        WorkspaceLeaveCheck(windowShowsSheet: { sheet.shown }, bringWindowForward: bringForward)
    }
}
