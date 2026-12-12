import Foundation
import Testing

/// `PerfTest`'s decision rule, its history line and its marker (S20-28), with durations scripted:
/// the rule is checked here, not by timing anything.
@Suite
struct TimingRuleTests {
    /// A sample closure that hands out `durations` in order, then repeats the last.
    private final class Script {
        var durations: [Duration]
        var taken = 0
        init(_ durations: [Duration]) { self.durations = durations }
        func next() -> Duration {
            defer { taken += 1 }
            return durations[min(taken, durations.count - 1)]
        }
    }

    private func ms(_ count: Int, _ value: Int) -> [Duration] {
        Array(repeating: .milliseconds(value), count: count)
    }

    /// D-3: the median of 7 runs, under budget, is the verdict and no retry runs.
    @Test func medianOfSevenUnderBudget() {
        let script = Script((1...7).map { .milliseconds($0) })
        let verdict = PerfTest.decide(sample: script.next, over: { $0 > .milliseconds(10) })
        #expect(verdict.median == .milliseconds(4))
        #expect(verdict.runs == 7)
        #expect(!verdict.retried)
        #expect(!verdict.over)
        #expect(script.taken == 7)
    }

    /// AC-3.2, D-3: over at 7, a fresh sample of 21 decides, and under it the budget holds.
    @Test func overThenUnderRetries() {
        let script = Script(ms(7, 12) + ms(21, 8))
        let verdict = PerfTest.decide(sample: script.next, over: { $0 > .milliseconds(10) })
        #expect(verdict.retried)
        #expect(!verdict.over)
        #expect(verdict.median == .milliseconds(8))
        #expect(verdict.runs == 21)
        #expect(verdict.firstRuns == 7)
        #expect(verdict.firstMedian == .milliseconds(12))
    }

    /// AC-3.3, D-3: over at 7 and at 21 fails.
    @Test func overTwiceFails() {
        let script = Script(ms(28, 12))
        let verdict = PerfTest.decide(sample: script.next, over: { $0 > .milliseconds(10) })
        #expect(verdict.retried)
        #expect(verdict.over)
        #expect(verdict.runs == 21)
    }

    /// D-3: a first run over 5 s makes a sample 3 runs, and 7 on the retry.
    @Test func slowFirstRunTakesThree() {
        let script = Script([.seconds(6)] + ms(2, 12) + [.seconds(6)] + ms(6, 12))
        let verdict = PerfTest.decide(sample: script.next, over: { $0 > .milliseconds(10) })
        #expect(verdict.firstRuns == 3)
        #expect(verdict.runs == 7)
        #expect(script.taken == 10)
    }

    /// AC-3.4, D-2: `within` outside a `…PerfTests` file records an issue and still runs; `measure`
    /// records none.
    @Test func withinOutsidePerfFileRecordsAnIssue() {
        var ran = 0
        let timed = PerfTest.Timed<Void>(prepare: {}, run: { _ in ran += 1 })
        withKnownIssue {
            PerfTest.within("x", budget: .seconds(1), timed)
        } matching: { issue in
            issue.comments.contains { $0.rawValue.contains("ends in PerfTests.swift") }
        }
        #expect(ran == 1)
        PerfTest.measure("x", timed)
        #expect(ran == 2)
    }

    /// D-7: the line has the keys `core/perftest` writes, and its `at` is UTC to the second.
    @Test func historyLineMatchesGo() throws {
        let at = try #require(
            ISO8601DateFormatter().date(from: "2026-12-11T10:00:00Z"))
        let data = try PerfTest.historyLine(
            test: "XPerfTests/x", what: "w", ns: 1_500_000, budgetNS: 10_000_000, runs: 7, retried: false,
            environment: ["PROVENENCIA_PERF_COMMIT": "abc", "PROVENENCIA_PERF_DIRTY": "1"], at: at)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["commit", "dirty", "at", "test", "what", "ns", "budget_ns", "runs", "retried"])
        #expect(object["commit"] as? String == "abc")
        #expect(object["dirty"] as? Bool == true)
        #expect(object["at"] as? String == "2026-12-11T10:00:00Z")
        #expect(object["ns"] as? Int == 1_500_000)
        #expect(object["budget_ns"] as? Int == 10_000_000)
        #expect(object["retried"] as? Bool == false)
    }

    /// D-4: outside `swift-perf` a fixture is its small size.
    @Test func sizeIsSmallOutsideTheStep() {
        #expect(PerfTest.size(20_115, small: 2_000) == 2_000)
    }
}
