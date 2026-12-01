import Foundation

/// Writes that must all land, in the order they were made, with the newest owning the screen: a
/// reorder pressed several times a second sends the whole order each time, and no reply or revert
/// may undo a later press. Each write starts after the previous one ended; `LatestCall` is the
/// other shape, where a newer call drops the older. It serves one whole value written again and
/// again (a board's rows), not writes that each change a part.
///
/// `work` runs on the main actor, as does what handles its outcome. Unlike `LatestCall`, the queue
/// keeps itself and its handlers alive until every write has ended, so letting go of it never
/// drops a queued write or its handlers: the chain ends when the queue drains, so nothing cycles.
@MainActor
final class OrderedWrites<Value> {
    private var tail: Task<Void, Never>?
    /// The place of the last write enqueued, and of the last that ended (ran or was dropped).
    private var enqueued = 0
    private var finished = 0
    /// Writes up to this place are dropped: a failure ended them.
    private var droppedThrough = 0
    /// What the store holds as far as this queue knows: the caller's value when the current run
    /// started (nil between runs), and the last reply since.
    private var runBase: Value?
    private var lastSuccess: Value?

    /// True when no write is waiting or running.
    var isIdle: Bool { finished == enqueued }

    /// Queues `work` behind the writes already queued and returns at once. `current` is what the
    /// caller holds now, before this write: a write that starts a run (the queue was idle, or a
    /// failure just ended the last run) keeps it as the run's base. `onReply` gets its answer, and
    /// whether nothing was queued after it. On a failure `onFailure` gets the error and what the
    /// store holds: the last reply since the run started (`isReply`), else the run's base; the
    /// writes queued behind the failed one never run, and a write queued after it starts a new run.
    func enqueue(
        current: Value,
        _ work: @escaping @MainActor () async throws -> Value,
        onReply: @escaping @MainActor (Value, _ isNewest: Bool) -> Void,
        onFailure: @escaping @MainActor (Error, _ held: Value, _ isReply: Bool) -> Void
    ) {
        if isIdle || runBase == nil {
            runBase = current
            lastSuccess = nil
        }
        enqueued += 1
        let mine = enqueued
        let previous = tail
        tail = Task { @MainActor in
            await previous?.value
            defer { finished = mine }
            guard mine > droppedThrough else { return }
            do {
                let value = try await work()
                lastSuccess = value
                onReply(value, mine == enqueued)
            } catch {
                let held = lastSuccess ?? runBase
                let isReply = lastSuccess != nil
                runBase = nil
                lastSuccess = nil
                droppedThrough = enqueued
                if let held { onFailure(error, held, isReply) }
            }
        }
    }

    /// Returns once every queued write has ended, following any queued while it waited. Tests
    /// await this instead of polling against a deadline.
    func settle() async {
        while let held = tail {
            await held.value
            if tail == held { return }
        }
    }
}
