import Foundation
import Testing
@testable import Provenencia

/// An asked entry whose state and calls the test sets and counts.
@MainActor
private final class Draft {
    var state: PVUnsavedState?
    let label: String
    var discards = 0
    var shows = 0

    init(_ label: String, state: PVUnsavedState? = .dirty) {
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

/// An entry that asks itself: holds while `holds`, counts its asks and keeps the reply.
@MainActor
private final class SelfAsker {
    var holds: Bool
    var asks = 0
    var reply: PVUnsavedReply?

    init(holds: Bool) { self.holds = holds }

    var kind: PVUnsavedEntry.Kind {
        .asksItself(ask: { reply in
            self.asks += 1
            self.reply = reply
            return self.holds
        })
    }
}

@MainActor
private final class Steps {
    var step = 0
    var half = 0
}

/// Whether a sheet is up, set by the test.
@MainActor
private final class Sheet {
    var shown = false
}

@MainActor
struct WorkspaceLeaveCheckTests {
    private func hold(_ check: WorkspaceLeaveCheck, _ steps: Steps, _ pending: PendingNavigation = .back) -> Bool {
        check.hold(pending, step: { steps.step += 1 }, onKeepEditing: { steps.half += 1 })
    }

    /// T-3 (D-6, D-12, AC-1.5, AC-1.7).
    @Test func nothingDirtyRunsAtOnce() {
        let check = WorkspaceLeaveCheck()
        let steps = Steps()
        #expect(!hold(check, steps))
        #expect(!check.isHolding)

        let saving = Draft("a save", state: .saving)
        check.work.add(saving.kind)
        #expect(!hold(check, steps))
        #expect(!check.isHolding)
        #expect(steps.step == 0)

        let dirty = Draft("a draft")
        check.work.add(dirty.kind)
        #expect(hold(check, steps))
        #expect(check.ask?.labels == ["a draft"])
        #expect(check.isHolding)
    }

    @Test func discardMessageNamesEveryLabel() {
        let copy = PVConfirmCopy.discardChanges(naming: [
            "3 Promote decisions", L10n.string(L10n.SourceTypes.unsavedChanges),
        ])
        #expect(copy.title == "Discard changes?")
        #expect(copy.message == "This discards 3 Promote decisions and the changes to this Source type.")
        #expect(copy.confirm == "Discard")
        #expect(copy.cancel == "Keep editing")
        #expect(L10n.Promote.unsavedDecisions(count: 1) == "1 Promote decision")
        #expect(L10n.Promote.unsavedDecisions(count: 3) == "3 Promote decisions")
    }

    /// T-4 (D-5, D-8, AC-1.2, AC-1.3).
    @Test func discardKeepEditingAndReset() {
        let check = WorkspaceLeaveCheck()
        let steps = Steps()
        let a = Draft("a")
        let b = Draft("b")
        check.work.add(a.kind)
        check.work.add(b.kind)
        #expect(hold(check, steps))
        #expect(check.ask?.labels == ["a", "b"])

        check.discard()
        #expect(a.discards == 1 && b.discards == 1)
        #expect(steps.step == 1 && steps.half == 0)
        #expect(!check.isHolding && check.ask == nil)

        check.keepEditing(showing: true)
        #expect(steps.half == 0 && a.shows == 0)

        #expect(hold(check, steps))
        check.keepEditing(showing: true)
        #expect(steps.half == 1)
        #expect(a.shows == 1 && b.shows == 0)
        #expect(steps.step == 1)
        #expect(!check.isHolding)

        let gone = check.work.add(Draft("gone").kind)
        #expect(hold(check, steps))
        check.work.remove(gone)
        check.discard()
        #expect(a.discards == 2 && b.discards == 2)

        #expect(hold(check, steps))
        check.reset()
        #expect(!check.isHolding)
        #expect(steps.step == 2 && steps.half == 2)
        check.discard()
        #expect(steps.step == 2)
    }

    /// A reply answers for its own turn: once the walk has moved past it, it does nothing.
    @Test func aLateReplyDoesNotDropTheNextQuestion() {
        let check = WorkspaceLeaveCheck()
        let steps = Steps()
        let x = SelfAsker(holds: true)
        let z = Draft("z")
        check.work.add(x.kind)
        check.work.add(z.kind)
        #expect(hold(check, steps))
        let reply = x.reply

        reply?.proceed()
        #expect(check.ask?.labels == ["z"])
        reply?.keepEditing()
        #expect(check.isHolding)
        #expect(check.ask?.labels == ["z"])
        reply?.proceed()
        #expect(check.ask?.labels == ["z"])
        #expect(steps.step == 0 && steps.half == 0)
    }

    /// T-5 (D-6, D-7).
    @Test func asksItselfFirstNewestFirst() {
        let check = WorkspaceLeaveCheck()
        let steps = Steps()
        let x = SelfAsker(holds: false)
        let y = SelfAsker(holds: true)
        let z = Draft("z")
        check.work.add(x.kind)
        check.work.add(y.kind)
        check.work.add(z.kind)

        #expect(hold(check, steps))
        #expect(y.asks == 1 && x.asks == 0)
        #expect(check.ask == nil)

        y.holds = false
        y.reply?.proceed()
        #expect(x.asks == 1 && y.asks == 1)
        #expect(check.ask?.labels == ["z"])

        // A leave asked over the held one ends it as Keep editing (its half runs).
        y.holds = true
        #expect(hold(check, steps))
        #expect(steps.step == 0 && steps.half == 1)
        // A reply's Keep editing drops the step and shows nothing.
        y.reply?.keepEditing()
        #expect(!check.isHolding)
        #expect(z.shows == 0)
        #expect(steps.step == 0 && steps.half == 2)

        // A second leave while one is held replaces it and the walk starts again.
        #expect(hold(check, steps, .back))
        let before = y.asks
        let second = Steps()
        #expect(check.hold(.forward, step: { second.step += 1 }, onKeepEditing: nil))
        #expect(check.held == .forward)
        #expect(y.asks == before + 1)
        y.holds = false
        y.reply?.proceed()
        check.discard()
        #expect(second.step == 1 && steps.step == 0)
        // The replaced leave's half ran.
        #expect(steps.half == 3)
    }

    /// T-1 (D-1, D-2, AC-1.7, AC-2.1).
    @Test func leaveRunsHoldsOrRefuses() {
        let sheet = Sheet()
        let check = WorkspaceLeaveCheck(windowShowsSheet: { sheet.shown })
        let steps = Steps()
        func leave() -> WorkspaceLeaveCheck.Outcome {
            check.leave(step: { steps.step += 1 }, onKeepEditing: { steps.half += 1 })
        }

        #expect(leave() == .leaves)
        #expect(steps.step == 0 && !check.isHolding)

        let saving = check.work.add(Draft("a save", state: .saving).kind)
        #expect(leave() == .leaves)
        #expect(!check.isHolding)
        check.work.remove(saving)

        let dirty = Draft("a draft")
        check.work.add(dirty.kind)
        #expect(leave() == .held)
        #expect(check.held == .leaveWorkspace)
        #expect(check.ask?.labels == ["a draft"])
        check.discard()
        #expect(steps.step == 1 && steps.half == 0)

        sheet.shown = true
        let asker = SelfAsker(holds: true)
        check.work.add(asker.kind)
        #expect(leave() == .refused)
        #expect(!check.isHolding)
        #expect(asker.asks == 0)
        #expect(steps.step == 1 && steps.half == 0)

        let empty = WorkspaceLeaveCheck(windowShowsSheet: { sheet.shown })
        #expect(empty.leave(step: {}) == .refused)
    }

    /// F-1: a held leave brings the window forward so its confirm is seen; nothing else does.
    @Test func aHeldLeaveBringsTheWindowForward() {
        let sheet = Sheet()
        var raised = 0
        let check = WorkspaceLeaveCheck(
            windowShowsSheet: { sheet.shown },
            bringWindowForward: { raised += 1 }
        )

        #expect(check.leave(step: {}) == .leaves)
        #expect(raised == 0)

        check.work.add(Draft("a draft").kind)
        #expect(check.leave(step: {}) == .held)
        #expect(raised == 1)
        check.keepEditing(showing: false)

        #expect(hold(check, Steps()))
        #expect(raised == 1)
        check.keepEditing(showing: false)

        sheet.shown = true
        #expect(check.leave(step: {}) == .refused)
        #expect(raised == 1)
    }

    /// T-2 (D-3, AC-2.2).
    @Test func aReplacedLeaveEndsAsKeepEditing() {
        let check = WorkspaceLeaveCheck()
        let dirty = Draft("a draft")
        check.work.add(dirty.kind)
        var a = 0
        var stepA = 0
        var stepB = 0
        #expect(check.hold(.back, step: { stepA += 1 }, onKeepEditing: { a += 1 }))
        #expect(check.hold(.forward, step: { stepB += 1 }))
        #expect(a == 1 && stepA == 0)
        #expect(check.held == .forward)
        check.discard()
        #expect(stepB == 1 && stepA == 0)

        #expect(check.hold(.back, step: { stepA += 1 }, onKeepEditing: { a += 1 }))
        check.reset()
        #expect(a == 2 && stepA == 0)
        #expect(!check.isHolding)
    }
}
