import Foundation

/// The newest of a stream of calls: starting one cancels the one pending and
/// drops its result, so only the call started last applies. A search typed
/// into, a count refreshed after each write, a preview rendered per keystroke:
/// each holds one, and so does a timer a restart or `cancel()` drops (`fire(after:_:)`).
///
/// `work` runs on the main actor; `apply` gets its result there, and never the
/// result of a call a newer one (or `cancel()`) has replaced.
@MainActor
final class LatestCall {
    private var task: Task<Void, Never>?
    private var generation = 0
    private let sleep: @MainActor (Duration) async -> Void

    /// `sleep` waits out an `after:` delay; a test passes a `ManualSleep`'s so no delay is real.
    init(sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.sleep = sleep
    }

    /// Starts `work` after `delay` as the newest call and returns at once.
    func start<T: Sendable>(
        after delay: Duration = .zero,
        _ work: @escaping @MainActor () async throws -> T,
        apply: @escaping @MainActor (Result<T, Error>) -> Void
    ) {
        task?.cancel()
        generation += 1
        let mine = generation
        task = Task { @MainActor [weak self, sleep] in
            if delay > .zero {
                await sleep(delay)
            }
            guard let self, mine == self.generation else { return }
            let result: Result<T, Error>
            do {
                result = .success(try await work())
            } catch {
                result = .failure(error)
            }
            guard mine == self.generation else { return }
            apply(result)
        }
    }

    /// Runs `action` after `delay` unless `cancel()` or a newer start or fire came first.
    func fire(after delay: Duration, _ action: @escaping @MainActor () -> Void) {
        start(after: delay, {}, apply: { _ in action() })
    }

    /// `start`, returning once this call's `apply` ran or a newer call (or
    /// `cancel()`) replaced it.
    func run<T: Sendable>(
        after delay: Duration = .zero,
        _ work: @escaping @MainActor () async throws -> T,
        apply: @escaping @MainActor (Result<T, Error>) -> Void
    ) async {
        start(after: delay, work, apply: apply)
        await task?.value
    }

    /// Returns once the newest call has finished or been cancelled, following
    /// any call started while it waited. Tests await this instead of polling
    /// against a deadline, which a busy main actor can outlast.
    func settle() async {
        while let held = task {
            await held.value
            if task == held { return }
        }
    }

    /// Drops the pending call and its result.
    func cancel() {
        task?.cancel()
        task = nil
        generation += 1
    }
}
