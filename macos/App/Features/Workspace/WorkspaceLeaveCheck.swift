import Foundation
import Observation

/// The window's one leave check. Every way of leaving a place (`go(to:)`, Back, Forward, the
/// history menu) asks it before the move runs. It holds the one held leave and asks each entry of
/// the window's list of unsaved work (`PVUnsavedWork`):
///
/// 1. An entry that asks itself (the Citation composer; later a sheet) is asked in turn, newest
///    added first, each once per leave. One that returns true holds the leave until it answers
///    through `proceed()` (the walk goes on) or `keepEditing(showing: false)`.
/// 2. Then one confirm names every dirty entry that is asked (`ask`). Discard drops them and runs
///    the step; Keep editing runs the Keep editing half and shows the first dirty entry.
///
/// A `.saving` entry is not asked (a leave lets it through). The check is held at the Scene and
/// handed to the workspace, so Quit, the window's close and Sign out can ask it too; the
/// workspace leaving drops what it holds (`reset()`).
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

    @ObservationIgnored private var gate = PVDiscardGate()
    @ObservationIgnored private var queue: [PVUnsavedEntry.ID] = []
    /// Which question the check is on. Each ask, each answer and each `clear()` moves it on, so a
    /// reply from an earlier turn answers nothing.
    @ObservationIgnored private var turn = 0

    var isHolding: Bool { held != nil }

    init(work: PVUnsavedWork = PVUnsavedWork()) {
        self.work = work
    }

    /// Asks the entries about `pending`. True when a question holds it: the caller runs nothing,
    /// and `step` runs on Discard (or once an entry lets the leave go on). False when nothing is
    /// unsaved: the caller runs the step itself. A leave asked while one is held replaces it and
    /// the walk starts again.
    func hold(
        _ pending: PendingNavigation,
        step: @escaping @MainActor () -> Void,
        onKeepEditing: (@MainActor () -> Void)? = nil
    ) -> Bool {
        held = pending
        ask = nil
        turn += 1
        gate.hold(step, onKeepEditing: onKeepEditing)
        queue = work.entries.reversed().compactMap { entry -> PVUnsavedEntry.ID? in
            if case .asksItself = entry.kind { return entry.id }
            return nil
        }
        if walk() { return true }
        clear()
        return false
    }

    /// An entry that held the leave lets it go on: the walk resumes, and the step runs when no
    /// entry is left to ask. With nothing held, nothing.
    func proceed() {
        guard isHolding else { return }
        turn += 1
        if !walk() {
            let step = gate.discard()
            clear()
            step?()
        }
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

    /// The workspace is leaving: drops the held leave and its half, run neither.
    func reset() {
        clear()
    }

    private func clear() {
        held = nil
        ask = nil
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
                  case .asksItself(let askItself) = entry.kind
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
