#if DEBUG
import Foundation

/// One call a `FakeScript` recorded: the method's `CoreMethod` key and the arguments the fake
/// method passed to `FakeScript.enter`, read back with `arguments(as:)`.
struct FakeCall: Sendable {
    let method: Int32
    private let payload: any Sendable

    init(method: Int32, payload: any Sendable) {
        self.method = method
        self.payload = payload
    }

    /// The arguments as `T`. A mismatch stops the test, so a wrong cast fails loudly.
    func arguments<T>(as _: T.Type) -> T {
        guard let value = payload as? T else {
            preconditionFailure("FakeCall arguments are \(type(of: payload)), not \(T.self)")
        }
        return value
    }
}

/// The scripting hook for `FakeStore`: a test scripts a method's failure (`fail`), pauses it
/// (`hold`) and reads its calls (`calls`, `allCalls`), all keyed by the method's `CoreMethod`.
/// It scripts failures, holds and the call log, not answers: answers stay seeded properties.
/// A fake method joins by calling `try await script.enter(CoreMethod.x, arguments)` first and
/// by adding its `CoreMethod` to `wired`. The guard stops a test that names an unwired method,
/// but it does not catch a wired method that never calls `enter`: a hold on one would make
/// `untilSuspended` wait forever. Its own lock guards the state, taken only in synchronous
/// members (never across an `await`).
final class FakeScript: @unchecked Sendable {
    private let lock = NSLock()
    private let wired: Set<Int32>
    private var errors: [Int32: any Error] = [:]
    private var holds: [Int32: FakeHold] = [:]
    private var log: [FakeCall] = []

    init(wired: Set<Int32>) {
        self.wired = wired
    }

    /// Makes each later call of `method` throw `error` after its hold, until `fail(_:with: nil)`.
    func fail(_ method: Int32, with error: (any Error)?) {
        requireWired(method)
        lock.withLock { errors[method] = error }
    }

    /// The pause for `method`: the same `FakeHold` on every call.
    func hold(_ method: Int32) -> FakeHold {
        requireWired(method)
        return lock.withLock { () -> FakeHold in
            if let existing = holds[method] { return existing }
            let made = FakeHold()
            holds[method] = made
            return made
        }
    }

    /// Every recorded call, in order.
    var allCalls: [FakeCall] { lock.withLock { log } }

    /// The recorded calls of `method`, in order.
    func calls(_ method: Int32) -> [FakeCall] {
        requireWired(method)
        return lock.withLock { log.filter { $0.method == method } }
    }

    /// Empties the call log.
    func resetCalls() {
        lock.withLock { log = [] }
    }

    /// A wired fake method calls this first: it records the call, awaits the method's hold, then
    /// throws the scripted error if one is set then. A failed call is still recorded.
    func enter(_ method: Int32, _ arguments: any Sendable) async throws {
        requireWired(method)
        let hold = lock.withLock { () -> FakeHold in
            log.append(FakeCall(method: method, payload: arguments))
            if let existing = holds[method] { return existing }
            let made = FakeHold()
            holds[method] = made
            return made
        }
        await hold.wait()
        if let error = lock.withLock({ errors[method] }) {
            throw error
        }
    }

    private func requireWired(_ method: Int32) {
        guard wired.contains(method) else {
            let name = Provenencia_Engine_V1_Method(rawValue: Int(method)).map { "\($0)" } ?? "\(method)"
            preconditionFailure("FakeScript: \(name) is not wired; add its CoreMethod to FakeStore.script's wired set")
        }
    }
}
#endif
