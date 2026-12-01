import Foundation
import Testing

@testable import Provenencia

@MainActor
struct OrderedWritesTests {
    private struct Boom: Error {}

    @MainActor
    private final class Log {
        var ran: [Int] = []
        var replies: [(value: Int, isNewest: Bool)] = []
        var failures: [(held: Int, isReply: Bool)] = []
    }

    private func enqueue(
        _ writes: OrderedWrites<Int>, _ value: Int, current: Int = 0, log: Log, gate: Gate? = nil,
        fails: Bool = false
    ) {
        writes.enqueue(current: current, {
            log.ran.append(value)
            await gate?.wait()
            if fails { throw Boom() }
            return value
        }, onReply: { log.replies.append(($0, $1)) },
        onFailure: { _, held, isReply in log.failures.append((held, isReply)) })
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
        enqueue(writes, 1, current: 10, log: log)
        enqueue(writes, 2, log: log, fails: true)
        enqueue(writes, 3, log: log)
        await writes.settle()
        #expect(log.ran == [1, 2])
        #expect(log.replies.map(\.value) == [1])
        #expect(log.failures.map(\.held) == [1])
        #expect(log.failures.map(\.isReply) == [true])
    }

    @Test func idleAgainAfterFailure() async {
        let writes = OrderedWrites<Int>()
        let log = Log()
        enqueue(writes, 1, log: log)
        enqueue(writes, 2, log: log, fails: true)
        await writes.settle()
        #expect(writes.isIdle)
        enqueue(writes, 3, current: 30, log: log, fails: true)
        await writes.settle()
        #expect(log.failures.map(\.held) == [1, 30])
        #expect(log.failures.map(\.isReply) == [true, false])
        enqueue(writes, 4, log: log)
        await writes.settle()
        #expect(log.replies.map(\.value) == [1, 4])
    }

    @Test func queuedWritesRunWhenTheLastReferenceGoes() async {
        var writes: OrderedWrites<Int>? = OrderedWrites<Int>()
        let log = Log()
        let first = Gate(), done = Gate()
        if let writes {
            enqueue(writes, 1, log: log, gate: first)
            enqueue(writes, 2, log: log)
            writes.enqueue(current: 0, { log.ran.append(3); done.open(); return 3 },
                onReply: { log.replies.append(($0, $1)) }, onFailure: { _, held, isReply in log.failures.append((held, isReply)) })
        }
        writes = nil
        first.open()
        await done.wait()
        #expect(log.ran == [1, 2, 3])
    }

    @Test func aWriteAfterAFailureBeforeTheDrainRevertsToItsOwnBase() async {
        let writes = OrderedWrites<Int>()
        let log = Log()
        let gate = Gate()
        writes.enqueue(current: 10, {
            log.ran.append(1)
            await gate.wait()
            throw Boom()
        }, onReply: { log.replies.append(($0, $1)) }, onFailure: { _, held, isReply in
            log.failures.append((held, isReply))
            // The failure is reported, but write 2's dropped task has not ended yet.
            self.enqueue(writes, 3, current: 30, log: log, fails: true)
        })
        enqueue(writes, 2, current: 20, log: log)
        gate.open()
        await writes.settle()
        #expect(log.ran == [1, 3])
        #expect(log.failures.map(\.held) == [10, 30])
        #expect(log.failures.map(\.isReply) == [false, false])
    }
}
