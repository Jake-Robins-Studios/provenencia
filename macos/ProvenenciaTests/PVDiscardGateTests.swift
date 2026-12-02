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
        #expect(gate.holdsStep)
        let step = gate.discard()
        step?()
        #expect(ran == 1)
        let again = gate.discard()
        #expect(again == nil)
        #expect(!gate.holdsStep)
    }

    @Test func keepEditingDropsTheStep() {
        var gate = PVDiscardGate()
        gate.hold {}
        let held = gate.keepEditing()
        #expect(held)
        let after = gate.discard()
        #expect(after == nil)
        #expect(!gate.holdsStep)
    }

    @Test func keepEditingWithNothingHeld() {
        var gate = PVDiscardGate()
        let held = gate.keepEditing()
        #expect(!held)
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
        #expect(!gate.holdsStep)

        gate.hold {}
        #expect(gate.keepEditingStep() == nil)

        gate.hold({}, onKeepEditing: { ran += 1 })
        let held = gate.keepEditing()
        #expect(held)
        #expect(gate.keepEditingStep() == nil)
        #expect(ran == 1)
    }

    @Test func sheetCloseOutcomes() {
        var ran = 0
        var gate = PVDiscardGate()
        let step: @MainActor () -> Void = { ran += 1 }

        #expect(PVSheetCloseRule.outcome(
            isRunning: true, isDirty: true, isConfirmingDiscard: false, next: step, gate: &gate
        ) == .nothing)
        #expect(!gate.holdsStep)

        // An open inner edit stands the outside-click path down.
        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: true, isConfirmingDiscard: false, innerEditOpen: true,
            next: step, gate: &gate
        ) == .nothing)
        #expect(!gate.holdsStep)

        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: true, isConfirmingDiscard: true, next: step, gate: &gate
        ) == .keepEditing)
        #expect(!gate.holdsStep)

        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: false, isConfirmingDiscard: false, next: step, gate: &gate
        ) == .closeThenRun)
        #expect(!gate.holdsStep)
        #expect(ran == 0)

        // Dirty: the step waits in the gate. Keep editing drops it.
        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: true, isConfirmingDiscard: false, next: step, gate: &gate
        ) == .askToDiscard)
        #expect(gate.holdsStep)
        let dropped = gate.keepEditing()
        #expect(dropped)
        #expect(!gate.holdsStep)
        #expect(ran == 0)

        // Dirty again: Discard hands the step out to run after the close.
        _ = PVSheetCloseRule.outcome(
            isRunning: false, isDirty: true, isConfirmingDiscard: false, next: step, gate: &gate
        )
        gate.discard()?()
        #expect(ran == 1)
    }

    /// D-2: a leave (`leave: true`) holds its step and its Keep editing half; running answers nothing,
    /// a question already up stays, dirty or an open inner edit asks, clean closes.
    @Test func sheetCloseOutcomesForALeave() {
        var ran = 0
        var kept = 0
        var gate = PVDiscardGate()
        let step: @MainActor () -> Void = { ran += 1 }
        let half: @MainActor () -> Void = { kept += 1 }

        #expect(PVSheetCloseRule.outcome(
            isRunning: true, isDirty: true, isConfirmingDiscard: false, leave: true, next: step, gate: &gate
        ) == .nothing)
        #expect(!gate.holdsStep)

        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: false, isConfirmingDiscard: false, leave: true, next: step, gate: &gate
        ) == .closeThenRun)
        #expect(!gate.holdsStep)

        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: false, isConfirmingDiscard: false, innerEditOpen: true, leave: true,
            next: step, onKeepEditing: half, gate: &gate
        ) == .askToDiscard)
        #expect(gate.holdsStep)

        // The question is up: it stays and holds the newer leave's step and half.
        #expect(PVSheetCloseRule.outcome(
            isRunning: false, isDirty: true, isConfirmingDiscard: true, leave: true,
            next: step, onKeepEditing: half, gate: &gate
        ) == .keepQuestion)
        gate.keepEditingStep()?()
        #expect(kept == 1 && ran == 0)
    }
}
