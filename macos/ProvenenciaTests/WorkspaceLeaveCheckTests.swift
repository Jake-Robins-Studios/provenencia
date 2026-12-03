import Foundation
import Observation
import Testing
@testable import Provenencia

/// An entry that asks itself: holds while `holds`, counts its asks and keeps the reply.
@MainActor
@Observable
private final class SelfAsker {
    @ObservationIgnored var holds: Bool
    @ObservationIgnored var asks = 0
    @ObservationIgnored var reply: PVUnsavedReply?
    var saving = false
    var failed = false

    init(holds: Bool) { self.holds = holds }

    var kind: PVUnsavedEntry.Kind {
        .asksItself(ask: { reply in
            self.asks += 1
            self.reply = reply
            return self.holds
        }, saving: { self.saving }, saveFailed: { self.failed })
    }
}

@MainActor
private final class Steps {
    var step = 0
    var half = 0
}

@MainActor
struct WorkspaceLeaveCheckTests {
    private func hold(_ check: WorkspaceLeaveCheck, _ steps: Steps, _ pending: PendingNavigation = .back) -> Bool {
        check.hold(pending, step: { steps.step += 1 }, onKeepEditing: { steps.half += 1 })
    }

    /// T-3 (D-6, D-12, AC-1.5, AC-1.7).
    @Test func nothingDirtyRunsAtOnce() {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        #expect(!hold(check, steps))
        #expect(!check.isHolding)

        let dirty = Draft("a draft")
        check.work.add(dirty.kind)
        #expect(hold(check, steps))
        #expect(check.ask?.labels == ["a draft"])
        #expect(check.isHolding)
    }

    /// F-1 (UX-1): Discard closes the question first; the step runs once its sheet has gone.
    @Test func discardRunsTheStepOnceTheQuestionHasGone() {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        let dirty = Draft("a draft")
        check.work.add(dirty.kind)
        #expect(hold(check, steps))
        check.questionShownChanged(true)

        check.confirmDiscard()
        #expect(check.question == nil)
        #expect(steps.step == 0 && dirty.discards == 0)
        // The question's own close is not Keep editing.
        check.questionDismissed()
        #expect(check.isHolding && steps.half == 0)

        check.questionShownChanged(false)
        #expect(steps.step == 1 && dirty.discards == 1)
        #expect(!check.isHolding && !check.isDiscardPending)
    }

    @Test func discardWithNoQuestionOnScreenRunsAtOnce() {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        check.work.add(Draft("a draft").kind)
        #expect(hold(check, steps))
        check.confirmDiscard()
        #expect(steps.step == 1 && !check.isHolding)
    }

    @Test func questionDismissedKeepsEditing() {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        check.work.add(Draft("a draft").kind)
        #expect(hold(check, steps))
        check.questionShownChanged(true)
        check.questionDismissed()
        #expect(!check.isHolding && steps.step == 0 && steps.half == 1)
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
        let check = WorkspaceLeaveCheck.testing()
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
        let check = WorkspaceLeaveCheck.testing()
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
        let check = WorkspaceLeaveCheck.testing()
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
        let sheet = SheetShown()
        let check = WorkspaceLeaveCheck.testing(sheet: sheet)
        let steps = Steps()
        func leave() -> WorkspaceLeaveCheck.Outcome {
            check.leave(step: { steps.step += 1 }, onKeepEditing: { steps.half += 1 })
        }

        #expect(leave() == .leaves)
        #expect(steps.step == 0 && !check.isHolding)

        let saving = check.work.add(Draft("a save", state: .saving).kind)
        #expect(leave() == .held)
        #expect(check.isHolding && check.ask == nil)
        check.reset()
        check.work.remove(saving)
        steps.half = 0

        let dirty = Draft("a draft")
        check.work.add(dirty.kind)
        #expect(leave() == .held)
        #expect(check.held == .leaveWorkspace)
        #expect(check.ask?.labels == ["a draft"])
        check.discard()
        #expect(steps.step == 1 && steps.half == 0)

        // With nothing held a sheet answers the leave itself, as an entry: nothing unsaved goes on.
        sheet.shown = true
        let empty = WorkspaceLeaveCheck.testing(sheet: sheet)
        #expect(empty.leave(step: {}) == .leaves)

        // A leave is held and a sheet is up: the sheet is its question, so another is refused and
        // the held one stays.
        let asker = SelfAsker(holds: true)
        check.work.add(asker.kind)
        #expect(hold(check, steps))
        #expect(asker.asks == 1)
        #expect(leave() == .refused)
        #expect(check.held == .back)
        #expect(asker.asks == 1)
        #expect(steps.step == 1 && steps.half == 0)
    }

    /// T-5 (D-1, AC-1.4): a sheet is asked before the page's own entries, and the page's confirm
    /// comes once the sheet has gone.
    @Test func aSheetIsAskedBeforeThePlace() {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        check.work.add(Draft("a draft").kind)
        var presented = true
        let sheet = PVSheetCloseState(close: { presented = false }, isPresented: { presented })
        sheet.appeared()
        sheet.update(isRunning: false, isDirty: true, innerEditOpen: false)
        let entry = check.work.add(sheet.unsavedKind)

        #expect(hold(check, steps))
        #expect(sheet.isConfirmingDiscard)
        #expect(check.ask == nil)

        sheet.discard()
        #expect(check.ask == nil)
        sheet.closed()
        check.work.remove(entry)
        #expect(check.ask?.labels == ["a draft"])
    }

    /// F-1: a held leave brings the window forward so its confirm is seen; nothing else does.
    @Test func aHeldLeaveBringsTheWindowForward() {
        let sheet = SheetShown()
        var raised = 0
        let check = WorkspaceLeaveCheck.testing(sheet: sheet, bringForward: { raised += 1 })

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
        #expect(check.leave(step: {}) == .held)
        #expect(raised == 2)
        check.keepEditing(showing: false)

        #expect(hold(check, Steps()))
        #expect(check.leave(step: {}) == .refused)
        #expect(raised == 2)
    }

    /// T-2 (D-3, AC-2.2).
    @Test func aReplacedLeaveEndsAsKeepEditing() {
        let check = WorkspaceLeaveCheck.testing()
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

    // MARK: - A save in flight

    /// T-1 (D-1, D-2, AC-1.1).
    @Test func aSaveInFlightHoldsTheLeaveUntilItSettles() async {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        let save = Draft("a save", state: .saving)
        check.work.add(save.kind)
        #expect(hold(check, steps))
        #expect(check.isHolding && check.ask == nil)
        #expect(steps.step == 0)

        save.state = nil
        #expect(await waitUntil { steps.step == 1 })
        #expect(!check.isHolding)
        #expect(steps.half == 0)
    }

    /// T-2 (D-4, AC-1.5).
    @Test func aSaveThatEndsDirtyIsAskedAbout() async {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        let save = Draft("the description", state: .saving)
        let title = Draft("the title")
        check.work.add(save.kind)
        check.work.add(title.kind)
        #expect(hold(check, steps))
        #expect(check.ask == nil)

        save.state = .dirty
        #expect(await waitUntil { check.ask != nil })
        #expect(check.ask?.labels == ["the description", "the title"])
        #expect(steps.step == 0)
    }

    /// T-3 (D-4, AC-1.2, AC-1.6).
    @Test func aFailedSaveCancelsTheLeaveAndShowsIt() async {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        let save = Draft("a save", state: .saving)
        check.work.add(save.kind)
        #expect(hold(check, steps))

        save.failed = true
        save.state = .dirty
        #expect(await waitUntil { steps.half == 1 })
        #expect(steps.step == 0)
        #expect(save.shows == 1)
        #expect(!check.isHolding)

        // A failed entry the wait did not cover does not cancel a later wait.
        let other = Draft("another save", state: nil)
        other.failed = true
        check.work.add(other.kind)
        save.failed = false
        save.state = .saving
        #expect(hold(check, steps))
        save.state = nil
        #expect(await waitUntil { steps.step == 1 })
        #expect(other.shows == 0)
    }

    /// T-4 (D-5, AC-1.7).
    @Test func aSaveOutlastingTheLimitEndsTheLeave() async {
        let timer = ManualSleep()
        let check = WorkspaceLeaveCheck.testing(sleep: { await timer.sleep($0) })
        let steps = Steps()
        let save = Draft("a save", state: .saving)
        check.work.add(save.kind)
        #expect(hold(check, steps))
        await waitForEvent { timer.sleeps == 1 }
        await timer.fire(0)
        #expect(steps.half == 1)
        #expect(save.shows == 1)
        #expect(!check.isHolding)

        let before = check.savesLooked
        save.state = nil
        await waitForEvent { check.savesLooked > before }
        #expect(steps.step == 0)
    }

    /// T-5 (D-1, D-3).
    @Test func aLeaveDuringTheWaitReplacesIt() async {
        let check = WorkspaceLeaveCheck.testing()
        let first = Steps()
        let second = Steps()
        let save = Draft("a save", state: .saving)
        check.work.add(save.kind)
        #expect(hold(check, first))
        #expect(check.hold(.forward, step: { second.step += 1 }, onKeepEditing: nil))
        #expect(first.half == 1 && first.step == 0)

        save.state = nil
        #expect(await waitUntil { second.step == 1 })
        #expect(first.step == 0)

        save.state = .saving
        #expect(hold(check, first))
        check.reset()
        #expect(first.half == 2)
        let before = check.savesLooked
        save.state = nil
        await waitForEvent { check.savesLooked > before }
        #expect(first.step == 0 && first.half == 2)
    }

    /// T-6 (D-3).
    @Test func aSaveStartedOrRemovedDuringTheWait() async {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        let one = Draft("one", state: .saving)
        let two = Draft("two", state: nil)
        check.work.add(one.kind)
        let twoID = check.work.add(two.kind)
        #expect(hold(check, steps))

        let before = check.savesLooked
        two.state = .saving
        one.state = nil
        await waitForEvent { check.savesLooked > before }
        #expect(check.isHolding)
        #expect(steps.step == 0)

        check.work.remove(twoID)
        #expect(await waitUntil { steps.step == 1 })
    }

    /// T-14 (D-4).
    @Test func aSavingSelfAskingEntryHoldsTheLeave() async {
        let check = WorkspaceLeaveCheck.testing()
        let steps = Steps()
        let asker = SelfAsker(holds: false)
        asker.saving = true
        check.work.add(asker.kind)
        #expect(hold(check, steps))
        #expect(asker.asks == 0)

        asker.saving = false
        #expect(await waitUntil { steps.step == 1 })
        #expect(asker.asks == 1)
    }
}
