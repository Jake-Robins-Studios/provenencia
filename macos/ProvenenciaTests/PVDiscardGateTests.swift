import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct PVDiscardGateTests {
    @Test func discardHandsTheStepOutOnce() {
        var ran = 0
        var gate = PVDiscardGate()
        gate.hold { ran += 1 }
        let step = gate.discard()
        step?()
        #expect(ran == 1)
        let again = gate.discard()
        #expect(again == nil)
    }

    /// T-1 (D-4).
    @Test func keepEditingHandsOutTheHalfOnce() {
        var ran = 0
        var gate = PVDiscardGate()
        gate.hold({}, onKeepEditing: { ran += 1 })
        let half = gate.keepEditingStep()
        half?()
        #expect(ran == 1)
        #expect(gate.keepEditingStep() == nil)
        #expect(gate.discard() == nil)

        gate.hold {}
        #expect(gate.keepEditingStep() == nil)
    }

    @Test func escapeAnswersTheQuestionOverAnInnerEdit() {
        #expect(PVSheetDismiss.escapeShortcutActive(innerEditOpen: true, isConfirmingDiscard: true))
        #expect(!PVSheetDismiss.escapeShortcutActive(innerEditOpen: true, isConfirmingDiscard: false))
        #expect(PVSheetDismiss.escapeShortcutActive(innerEditOpen: false, isConfirmingDiscard: false))
        #expect(PVSheetDismiss.escapeShortcutActive(innerEditOpen: false, isConfirmingDiscard: true))
    }

    @Test func sheetCloseOutcomes() {
        // Running answers nothing, for Escape and a content close alike.
        #expect(PVSheetCloseRule.outcome(
            cause: .dismiss, isRunning: true, isDirty: true, isConfirmingDiscard: false
        ) == .nothing)
        #expect(PVSheetCloseRule.outcome(
            cause: .content, isRunning: true, isDirty: true, isConfirmingDiscard: false
        ) == .nothing)

        // An open inner edit stands the outside-click path down, and not a content close.
        #expect(PVSheetCloseRule.outcome(
            cause: .dismiss, isRunning: false, isDirty: true, isConfirmingDiscard: false, innerEditOpen: true
        ) == .nothing)
        #expect(PVSheetCloseRule.outcome(
            cause: .content, isRunning: false, isDirty: true, isConfirmingDiscard: false, innerEditOpen: true
        ) == .askToDiscard)

        #expect(PVSheetCloseRule.outcome(
            cause: .dismiss, isRunning: false, isDirty: true, isConfirmingDiscard: true
        ) == .keepEditing)
        #expect(PVSheetCloseRule.outcome(
            cause: .dismiss, isRunning: false, isDirty: false, isConfirmingDiscard: false
        ) == .closeThenRun)
        #expect(PVSheetCloseRule.outcome(
            cause: .content, isRunning: false, isDirty: true, isConfirmingDiscard: false
        ) == .askToDiscard)
    }

    /// D-2: a leave: running answers nothing, a question already up stays, dirty or an open inner
    /// edit asks, clean closes.
    @Test func sheetCloseOutcomesForALeave() {
        #expect(PVSheetCloseRule.outcome(
            cause: .leave, isRunning: true, isDirty: true, isConfirmingDiscard: false
        ) == .nothing)
        #expect(PVSheetCloseRule.outcome(
            cause: .leave, isRunning: false, isDirty: false, isConfirmingDiscard: false
        ) == .closeThenRun)
        #expect(PVSheetCloseRule.outcome(
            cause: .leave, isRunning: false, isDirty: false, isConfirmingDiscard: false, innerEditOpen: true
        ) == .askToDiscard)
        #expect(PVSheetCloseRule.outcome(
            cause: .leave, isRunning: false, isDirty: true, isConfirmingDiscard: true
        ) == .keepQuestion)
    }
}
