import AppKit
import Foundation
import Observation

/// The window's one leave check. Every way of leaving asks it before anything is lost: a move
/// to another place (`go(to:)`, Back, Forward, the history menu) through `hold`, and Quit, the
/// window's close, Sign out and Close project through `leave(step:onKeepEditing:)`. It holds the one held leave
/// and asks each entry of the window's list of unsaved work (`PVUnsavedWork`):
///
/// 0. While any entry reports a save running, the leave waits for it, with no question up. When
///    none is saving, a covered entry whose save failed cancels the leave and shows itself;
///    otherwise the walk below starts. A wait ends as Keep editing after `saveWaitLimit`.
/// 1. An entry that asks itself (a sheet; the Citation composer) is asked in turn, newest
///    added first, each once per leave. One that returns true holds the leave until it answers
///    through its reply: proceed (the walk goes on) or keep editing.
/// 2. Then one confirm names every dirty entry that is asked (`ask`). Discard drops them and runs
///    the step; Keep editing runs the Keep editing half and shows the first dirty entry.
///
/// `WindowCoordinators` owns the check and hands it to the workspace, so the app delegate (Quit)
/// and the Scene can ask it too. Keep editing is the one way a held leave ends without its step:
/// a leave replaced by another, and the workspace leaving (`reset()`), end that way.
@MainActor
@Observable
final class WorkspaceLeaveCheck {
    /// The question the confirm is asking: one per hold, naming what would be discarded.
    struct Ask: Identifiable, Equatable {
        let id = UUID()
        let labels: [String]
    }

    /// The window's list; views add their entries to it through `pvUnsavedWork(_:)`.
    let work: PVUnsavedWork
    /// The leave being held. Read by the composer's bridge only.
    private(set) var held: PendingNavigation?
    /// The confirm's question, while it is up.
    private(set) var ask: Ask?
    /// Whether the question's sheet is on screen, reported by the sheet.
    private(set) var questionShown = false
    /// The question's Discard was pressed: the question closes first and `discard()` runs once
    /// its sheet has gone, as every step after a sheet does.
    private(set) var isDiscardPending = false

    /// What the question's sheet shows: `ask`, until Discard is pressed.
    var question: Ask? { isDiscardPending ? nil : ask }

    @ObservationIgnored private var gate = PVDiscardGate()
    @ObservationIgnored private var queue: [PVUnsavedEntry.ID] = []
    /// Which question the check is on. Each ask, each answer and each `clear()` moves it on, so a
    /// reply from an earlier turn answers nothing.
    @ObservationIgnored private var turn = 0
    /// How long a leave waits for a save, counted from its press.
    @ObservationIgnored private let saveWaitLimit: Duration
    /// Sleeps for the limit; a test passes a `ManualSleep`'s.
    @ObservationIgnored private let sleep: @MainActor (Duration) async -> Void
    /// How many times a change to the saving entries has been looked at. A test reads it to know
    /// a change was seen.
    @ObservationIgnored private(set) var savesLooked = 0
    /// The entries a wait covers: every entry that reported saving at any check while waiting.
    /// Nil when no wait is on.
    @ObservationIgnored private var waitedOn: Set<PVUnsavedEntry.ID>?
    @ObservationIgnored private var waitLimit: Task<Void, Never>?
    /// Whether a sheet is up over the window. Every `pvSheet` answers a leave itself; while a
    /// leave is held, a sheet that is up is its question, so another leave that is not a
    /// navigation is refused.
    @ObservationIgnored private let windowShowsSheet: @MainActor () -> Bool
    /// Brings the window to the front, so a held leave's confirm is seen: Quit can arrive with the
    /// window hidden, minimized or behind another app.
    @ObservationIgnored private let bringWindowForward: @MainActor () -> Void

    /// What a leave that is not a navigation came to.
    enum Outcome: Equatable {
        /// Nothing is unsaved: the caller runs the step.
        case leaves
        /// A question holds the leave: the step runs on Discard.
        case held
        /// A leave is held and a sheet is up: nothing was asked and the held leave stays.
        case refused
    }

    var isHolding: Bool { held != nil }

    /// The sheet reports it appeared (true) or has gone (false). A Discard waiting on the sheet
    /// runs when it has gone.
    func questionShownChanged(_ shown: Bool) {
        questionShown = shown
        if !shown, isDiscardPending { discard() }
    }

    /// The question's Discard button: the question closes, then `discard()` runs from the sheet's
    /// disappearance. With no sheet on screen it runs now.
    func confirmDiscard() {
        guard isHolding else { return }
        guard questionShown else { return discard() }
        isDiscardPending = true
    }

    /// The question closed by Cancel, Escape or a click outside: Keep editing, unless Discard is
    /// already closing it.
    func questionDismissed() {
        guard !isDiscardPending else { return }
        keepEditing(showing: true)
    }

    init(
        work: PVUnsavedWork = PVUnsavedWork(),
        windowShowsSheet: @escaping @MainActor () -> Bool = { NSApp.windows.contains { $0.attachedSheet != nil } },
        bringWindowForward: @escaping @MainActor () -> Void = WorkspaceLeaveCheck.raiseWindows,
        saveWaitLimit: Duration = .seconds(30),
        sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.saveWaitLimit = saveWaitLimit
        self.sleep = sleep
        self.work = work
        self.windowShowsSheet = windowShowsSheet
        self.bringWindowForward = bringWindowForward
    }

    /// Unhides the app, activates it and brings each main-capable window forward, restoring a
    /// minimized one.
    static func raiseWindows() {
        NSApp.unhide(nil)
        NSApp.activate()
        for window in NSApp.windows where window.canBecomeMain {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
        }
    }

    /// Asks about leaving the workspace (Quit, the window's close, Sign out, Close project). `.refused` with a
    /// system beep while a leave is held and a sheet is up, since that question could not be
    /// answered behind it (with nothing held, a sheet answers the leave itself, as an entry); `.held`
    /// when a question holds the leave (`step` runs on Discard, `onKeepEditing` on Keep editing);
    /// `.leaves` when nothing is unsaved, and the caller runs the step itself.
    func leave(
        step: @escaping @MainActor () -> Void,
        onKeepEditing: (@MainActor () -> Void)? = nil
    ) -> Outcome {
        if isHolding, windowShowsSheet() {
            NSSound.beep()
            return .refused
        }
        guard hold(.leaveWorkspace, step: step, onKeepEditing: onKeepEditing) else { return .leaves }
        bringWindowForward()
        return .held
    }

    /// Asks the entries about `pending`. True when a question holds it: the caller runs nothing,
    /// and `step` runs on Discard (or once an entry lets the leave go on). False when nothing is
    /// unsaved: the caller runs the step itself. A leave asked while one is held replaces it and
    /// the walk starts again, and the replaced leave ends as Keep editing (its half runs).
    func hold(
        _ pending: PendingNavigation,
        step: @escaping @MainActor () -> Void,
        onKeepEditing: (@MainActor () -> Void)? = nil
    ) -> Bool {
        if isHolding { keepEditing(showing: false) }
        held = pending
        ask = nil
        turn += 1
        gate.hold(step, onKeepEditing: onKeepEditing)
        if work.entries.contains(where: { $0.kind.isSaving }) {
            beginWait()
            return true
        }
        if startWalk() { return true }
        clear()
        return false
    }

    /// Builds the queue of self-asking entries (newest first) and walks it. True while waiting
    /// on an entry or the confirm.
    private func startWalk() -> Bool {
        queue = work.entries.reversed().compactMap { entry -> PVUnsavedEntry.ID? in
            if case .asksItself = entry.kind { return entry.id }
            return nil
        }
        return walk()
    }

    /// Starts waiting on the saving entries, with the time limit running.
    private func beginWait() {
        waitedOn = Set(work.entries.filter { $0.kind.isSaving }.map(\.id))
        let token = turn
        waitLimit = Task { @MainActor [weak self, saveWaitLimit, sleep] in
            await sleep(saveWaitLimit)
            guard !Task.isCancelled else { return }
            self?.waitLimitReached(turn: token)
        }
        watchSaves(turn: token)
    }

    /// Looks again when any entry's saving state or the list changes. One look per arming: the
    /// settle re-arms it while the wait is on.
    private func watchSaves(turn token: Int) {
        withObservationTracking {
            for entry in work.entries { _ = entry.kind.isSaving }
        } onChange: { [weak self] in
            Task { @MainActor in self?.savesChanged(turn: token) }
        }
    }

    private func savesChanged(turn token: Int) {
        savesLooked += 1
        guard turn == token, var covered = waitedOn else { return }
        let saving = work.entries.filter { $0.kind.isSaving }
        if !saving.isEmpty {
            covered.formUnion(saving.map(\.id))
            waitedOn = covered
            watchSaves(turn: token)
            return
        }
        if work.entries.contains(where: { covered.contains($0.id) && $0.kind.saveFailed }) {
            cancelLeaveShowing { covered.contains($0.id) && $0.kind.saveFailed }
            return
        }
        endWait()
        if !startWalk() { finish() }
    }

    /// The wait outlasted its limit: the leave ends as Keep editing, the first asked entry still
    /// saving is shown, and its save runs on.
    private func waitLimitReached(turn token: Int) {
        guard turn == token, waitedOn != nil else { return }
        cancelLeaveShowing { $0.kind.isSaving }
    }

    /// Ends the held leave as Keep editing, then shows the first asked entry that `matches`
    /// (chosen before the leave ends).
    private func cancelLeaveShowing(where matches: (PVUnsavedEntry) -> Bool) {
        let first = work.entries.compactMap { entry -> PVUnsavedAsked? in
            if case .asked(let asked) = entry.kind, matches(entry) { return asked }
            return nil
        }.first
        keepEditing(showing: false)
        first?.show()
    }

    /// Ends the wait: no limit left running, nothing covered.
    private func endWait() {
        waitLimit?.cancel()
        waitLimit = nil
        waitedOn = nil
    }

    /// An entry that held the leave lets it go on: the walk resumes, and the step runs when no
    /// entry is left to ask. With nothing held, nothing. Entries answer through the reply they
    /// were handed, which is scoped to its turn.
    private func proceed() {
        guard isHolding else { return }
        turn += 1
        if !walk() { finish() }
    }

    /// No entry is left to ask: the step runs.
    private func finish() {
        let step = gate.discard()
        clear()
        step?()
    }

    /// The confirm's Discard: drops each dirty asked entry, then runs the step.
    func discard() {
        guard isHolding else { return }
        for asked in dirtyAsked() {
            asked.discard()
        }
        let step = gate.discard()
        clear()
        step?()
    }

    /// Keep editing: the step is dropped and the Keep editing half runs. From the confirm
    /// (`showing: true`) the first dirty entry then shows itself; from an entry's reply or a
    /// cancelled leave (`showing: false`) nothing is shown. With nothing held, nothing.
    func keepEditing(showing: Bool) {
        guard isHolding else { return }
        let first = dirtyAsked().first
        let half = gate.keepEditingStep()
        clear()
        half?()
        if showing { first?.show() }
    }

    /// The workspace is leaving: a held leave ends as Keep editing with nothing shown, so a held
    /// Quit is answered.
    func reset() {
        keepEditing(showing: false)
    }

    private func clear() {
        endWait()
        held = nil
        ask = nil
        isDiscardPending = false
        queue = []
        gate = PVDiscardGate()
        turn += 1
    }

    /// Asks the next self-asking entry, then raises the confirm over the dirty asked ones.
    /// True while waiting on an entry or the confirm.
    private func walk() -> Bool {
        while !queue.isEmpty {
            let id = queue.removeFirst()
            guard let entry = work.entries.first(where: { $0.id == id }),
                  case .asksItself(let askItself, _, _) = entry.kind
            else { continue }
            turn += 1
            if askItself(reply(for: turn)) { return true }
        }
        let labels = dirtyAsked().map { $0.label() }
        guard !labels.isEmpty else { return false }
        ask = Ask(labels: labels)
        return true
    }

    /// The reply handed to the entry asked on `token`'s turn: it answers once, and only while the
    /// check is still on that turn.
    private func reply(for token: Int) -> PVUnsavedReply {
        var answered = false
        return PVUnsavedReply(
            proceed: { [weak self] in
                guard let self, !answered, self.turn == token else { return }
                answered = true
                self.proceed()
            },
            keepEditing: { [weak self] in
                guard let self, !answered, self.turn == token else { return }
                answered = true
                self.keepEditing(showing: false)
            }
        )
    }

    /// The asked entries whose state is dirty now, in the order added.
    private func dirtyAsked() -> [PVUnsavedAsked] {
        work.entries.compactMap { entry -> PVUnsavedAsked? in
            guard case .asked(let asked) = entry.kind, asked.state() == .dirty else { return nil }
            return asked
        }
    }
}
