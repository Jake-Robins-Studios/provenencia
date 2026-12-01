import Foundation

/// Writes that must all land, in the order they were made, with the newest owning the screen: a
/// reorder pressed several times a second sends the whole order each time, and no reply or revert
/// may undo a later press. Each write starts after the previous one ended; `LatestCall` is the
/// other shape, where a newer call drops the older. It serves one whole value written again and
/// again (a board's rows), not writes that each change a part.
///
/// `work` runs on the main actor, as does what handles its outcome.
@MainActor
final class OrderedWrites<Value> {
    private var tail: Task<Void, Never>?
    /// The place of the last write enqueued, and of the last that ended (ran or was dropped).
    private var enqueued = 0
    private var finished = 0
    /// Writes up to this place are dropped: a failure ended them.
    private var droppedThrough = 0
    private var lastSuccess: Value?

    /// True when no write is waiting or running.
    var isIdle: Bool { finished == enqueued }

    /// Queues `work` behind the writes already queued and returns at once. `onReply` gets its
    /// answer, and whether nothing was queued after it. On a failure `onFailure` gets the error and
    /// the last reply since the queue was idle (nil when none); the writes queued behind the
    /// failed one never run, and a write queued after it starts afresh.
    func enqueue(
        _ work: @escaping @MainActor () async throws -> Value,
        onReply: @escaping @MainActor (Value, _ isNewest: Bool) -> Void,
        onFailure: @escaping @MainActor (Error, _ lastSuccess: Value?) -> Void
    ) {
        if isIdle { lastSuccess = nil }
        enqueued += 1
        let mine = enqueued
        let previous = tail
        tail = Task { @MainActor [weak self] in
            await previous?.value
            guard let self else { return }
            defer { finished = mine }
            guard mine > droppedThrough else { return }
            do {
                let value = try await work()
                lastSuccess = value
                onReply(value, mine == enqueued)
            } catch {
                let last = lastSuccess
                lastSuccess = nil
                droppedThrough = enqueued
                onFailure(error, last)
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
