import Foundation
import Observation
import os
import Testing
@testable import Provenencia

/// A sheet's close state with a `close` that counts and un-presents it, and a reply that counts.
@MainActor
private final class SheetProbe {
    var presented = true
    var closes = 0
    var proceeds = 0
    var keeps = 0
    var nexts = 0

    lazy var state = PVSheetCloseState(
        close: { [unowned self] in
            closes += 1
            presented = false
        },
        isPresented: { [unowned self] in presented }
    )

    var reply: PVUnsavedReply {
        PVUnsavedReply(proceed: { self.proceeds += 1 }, keepEditing: { self.keeps += 1 })
    }

    var next: @MainActor () -> Void { { self.nexts += 1 } }

    init(isDirty: Bool = false, innerEditOpen: Bool = false) {
        state.appeared()
        state.update(isRunning: false, isDirty: isDirty, innerEditOpen: innerEditOpen)
    }
}

@Suite
@MainActor
struct PVSheetCloseStateTests {
    /// F-8 (UX-1): a confirm's step, handed to the sheet's close state, runs only once the sheet
    /// has gone, so a question it opens next does not open over the closing one.
    @Test func aConfirmStepRunsOnlyOnceTheSheetHasGone() {
        let sheet = SheetProbe()
        sheet.state.run(sheet.next)
        #expect(sheet.closes == 1 && sheet.nexts == 0)
        sheet.state.closed()
        #expect(sheet.nexts == 1)
        sheet.state.closed()
        #expect(sheet.nexts == 1)
    }

    /// T-1 (D-1, D-3, AC-1.3).
    @Test func aCleanSheetClosesThenTheLeaveGoesOn() {
        let sheet = SheetProbe()
        #expect(sheet.state.ask(sheet.reply))
        #expect(sheet.closes == 1 && sheet.proceeds == 0)
        #expect(!sheet.state.isConfirmingDiscard)

        sheet.state.closed()
        #expect(sheet.proceeds == 1)
        sheet.state.closed()
        #expect(sheet.proceeds == 1)
    }

    /// T-2 (D-1, D-2, AC-1.1, AC-1.2, AC-1.8).
    @Test func aDirtySheetAsksItsOwnQuestion() {
        let keep = SheetProbe(isDirty: true)
        #expect(keep.state.ask(keep.reply))
        #expect(keep.state.isConfirmingDiscard)
        #expect(keep.closes == 0)
        keep.state.keepEditing()
        #expect(keep.keeps == 1 && keep.proceeds == 0)
        #expect(!keep.state.isConfirmingDiscard)

        let discard = SheetProbe(isDirty: true)
        #expect(discard.state.ask(discard.reply))
        discard.state.discard()
        #expect(discard.closes == 1 && discard.proceeds == 0)
        discard.state.closed()
        #expect(discard.proceeds == 1 && discard.keeps == 0)

        // An inner edit open counts as dirty for a leave.
        let inner = SheetProbe(innerEditOpen: true)
        #expect(inner.state.ask(inner.reply))
        #expect(inner.state.isConfirmingDiscard)

        // A question Escape already raised stays, and holds the leave's step.
        let escaped = SheetProbe(isDirty: true)
        escaped.state.dismiss()
        #expect(escaped.state.isConfirmingDiscard)
        #expect(escaped.state.ask(escaped.reply))
        #expect(escaped.state.isConfirmingDiscard)
        escaped.state.discard()
        escaped.state.closed()
        #expect(escaped.proceeds == 1)
    }

    /// T-3 (D-2, D-3, D-6): every after-close step runs once, from `closed()`.
    @Test func afterCloseStepsRunOnceTheSheetHasGone() {
        let clean = SheetProbe()
        clean.state.run(clean.next)
        #expect(clean.closes == 1 && clean.nexts == 0)
        clean.state.closed()
        #expect(clean.nexts == 1)

        // A newer leave replaces a held content step.
        let replaced = SheetProbe(isDirty: true)
        replaced.state.run(replaced.next)
        #expect(replaced.state.isConfirmingDiscard)
        #expect(replaced.state.ask(replaced.reply))
        replaced.state.discard()
        replaced.state.closed()
        #expect(replaced.proceeds == 1 && replaced.nexts == 0)

        // The owner closes the sheet while its question holds a leave.
        let owner = SheetProbe(isDirty: true)
        #expect(owner.state.ask(owner.reply))
        owner.presented = false
        owner.state.closed()
        #expect(owner.proceeds == 1)

        // The binding already reads nil: the leave waits for `closed()` and writes nothing.
        let closing = SheetProbe()
        closing.presented = false
        #expect(closing.state.ask(closing.reply))
        #expect(closing.closes == 0 && closing.proceeds == 0)
        closing.state.closed()
        #expect(closing.proceeds == 1)
        #expect(!closing.state.ask(closing.reply))

        // A saved form closes with no question, then its step runs.
        let saved = SheetProbe(isDirty: true)
        saved.state.closeSaved(then: saved.next)
        #expect(!saved.state.isConfirmingDiscard)
        #expect(saved.closes == 1 && saved.nexts == 0)
        saved.state.closed()
        #expect(saved.nexts == 1)
    }

    /// T-4 (D-3, AC-1.6): saving, closing, and a run that ended with the sheet still up.
    @Test func savingClosingAndAFailedRun() {
        let sheet = SheetProbe()
        let state = sheet.state
        state.update(isRunning: true, isDirty: true, innerEditOpen: false)
        #expect(state.unsavedKind.isSaving)

        let fired = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking { _ = state.unsavedKind.isSaving } onChange: { fired.withLock { $0 = true } }
        state.update(isRunning: false, isDirty: true, innerEditOpen: false)
        #expect(fired.withLock { $0 })
        #expect(!state.unsavedKind.isSaving)
        #expect(state.unsavedKind.saveFailed)

        state.update(isRunning: true, isDirty: true, innerEditOpen: false)
        #expect(!state.unsavedKind.saveFailed)

        // The run ends and the owner clears the binding: the save worked.
        sheet.presented = false
        state.update(isRunning: false, isDirty: true, innerEditOpen: false)
        #expect(!state.unsavedKind.saveFailed)
        // Closing counts as saving until the sheet has gone.
        #expect(state.unsavedKind.isSaving)
        state.closed()
        #expect(!state.unsavedKind.isSaving)
    }
}
