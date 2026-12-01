import Foundation
import Testing

@testable import Provenencia

@MainActor
struct OrderedWritesTests {
    private struct Boom: Error {}

    /// A gate a test opens to let a write's work finish.
    @MainActor
    private final class Gate {
        private var continuation: CheckedContinuation<Void, Never>?
        private var opened = false

        func wait() async {
            if opened { return }
            await withCheckedContinuation { continuation = $0 }
        }

        func open() {
            opened = true
            continuation?.resume()
            continuation = nil
        }
    }

    @MainActor
    private final class Log {
        var ran: [Int] = []
        var replies: [(value: Int, isNewest: Bool)] = []
        var failures: [Int?] = []
    }

    private func enqueue(
        _ writes: OrderedWrites<Int>, _ value: Int, log: Log, gate: Gate? = nil, fails: Bool = false
    ) {
        writes.enqueue({
            log.ran.append(value)
            await gate?.wait()
            if fails { throw Boom() }
            return value
        }, onReply: { log.replies.append(($0, $1)) },
        onFailure: { _, last in log.failures.append(last) })
    }

    @Test func runsInOrder() async {
        let writes = OrderedWrites<Int>()
        let log = Log()
        let first = Gate(), second = Gate()
        enqueue(writes, 1, log: log, gate: first)
        enqueue(writes, 2, log: log, gate: second)
        enqueue(writes, 3, log: log)
        #expect(!writes.isIdle)
        second.open()
        first.open()
        await writes.settle()
        #expect(log.ran == [1, 2, 3])
        #expect(log.replies.map(\.value) == [1, 2, 3])
        #expect(writes.isIdle)
    }

    @Test func onlyTheLastIsNewest() async {
        let writes = OrderedWrites<Int>()
        let log = Log()
        let gate = Gate()
        enqueue(writes, 1, log: log, gate: gate)
        enqueue(writes, 2, log: log)
        enqueue(writes, 3, log: log)
        gate.open()
        await writes.settle()
        #expect(log.replies.map(\.isNewest) == [false, false, true])
    }

    @Test func failureDropsTheRestAndGivesTheLastSuccess() async {
        let writes = OrderedWrites<Int>()
        let log = Log()
        enqueue(writes, 1, log: log)
        enqueue(writes, 2, log: log, fails: true)
        enqueue(writes, 3, log: log)
        await writes.settle()
        #expect(log.ran == [1, 2])
        #expect(log.replies.map(\.value) == [1])
        #expect(log.failures == [1])
    }

    @Test func idleAgainAfterFailure() async {
        let writes = OrderedWrites<Int>()
        let log = Log()
        enqueue(writes, 1, log: log)
        enqueue(writes, 2, log: log, fails: true)
        await writes.settle()
        #expect(writes.isIdle)
        enqueue(writes, 3, log: log, fails: true)
        await writes.settle()
        #expect(log.failures == [1, nil])
        enqueue(writes, 4, log: log)
        await writes.settle()
        #expect(log.replies.map(\.value) == [1, 4])
    }
}
