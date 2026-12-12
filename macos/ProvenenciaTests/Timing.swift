import Foundation
import Testing

/// A duration in milliseconds, for the timings tests print.
func milliseconds(_ duration: Duration) -> Double {
    Double(duration.components.attoseconds) / 1e15 + Double(duration.components.seconds) * 1e3
}

/// The fastest of `runs` timed calls of `run`, in milliseconds. Each run gets a fresh state from
/// `prepare()`, made outside the timed span, and `check` reads the state after it, also outside it.
func bestOfMilliseconds<S>(
    runs: Int, prepare: () -> S, _ run: (inout S) -> Void, check: (S) -> Void = { _ in }
) -> Double {
    var best = Double.infinity
    for _ in 0..<runs {
        var state = prepare()
        best = min(best, milliseconds(ContinuousClock().measure { run(&state) }))
        check(state)
    }
    return best
}

/// The fastest of `runs` timed calls of `run`, in milliseconds.
func bestOfMilliseconds(runs: Int, _ run: () -> Void) -> Double {
    bestOfMilliseconds(runs: runs, prepare: {}, { _ in run() })
}

/// Where every Swift timing check lives, as `core/perftest` is where Go's do. A budget is checked
/// only when the test process reads `PROVENENCIA_PERF=1`, which `scripts/test.sh swift-perf` sets,
/// on the user's Mac, one test at a time. Every other run (`xcode-test`) runs the same test on a
/// small fixture (`size`), prints the figure and checks no time.
///
/// A budget lives in a file named `<Name>PerfTests.swift` whose suite is `<Name>PerfTests`, so
/// `swift-perf` finds it; `within` records an issue when its test is elsewhere. A guard on an
/// algorithm does not time: it asserts the path the code took.
///
/// One decision rule serves every budget: the median of 7 runs; over budget, the median of 21 decides.
enum PerfTest {
    static let envName = "PROVENENCIA_PERF"
    static let logEnvName = "PROVENENCIA_PERF_LOG"
    static let commitEnvName = "PROVENENCIA_PERF_COMMIT"
    static let dirtyEnvName = "PROVENENCIA_PERF_DIRTY"

    private static let firstRuns = 7
    private static let retryRuns = 21
    private static let slowRun = Duration.seconds(5)
    private static let slowFirst = 3
    private static let slowRetry = 7

    /// True in `swift-perf`: budgets are checked.
    static var isOn: Bool { ProcessInfo.processInfo.environment[envName] == "1" }

    /// `full` when budgets are checked and `small` otherwise, so the ordinary run builds a cheap
    /// fixture and `swift-perf` builds the real one.
    static func size(_ full: Int, small: Int) -> Int { isOn ? full : small }

    /// One thing to time: each run takes a fresh state from `prepare` (untimed), `run` is timed, and
    /// `check` reads the state after it (untimed).
    struct Timed<State> {
        var prepare: () -> State
        var run: (inout State) -> Void
        var check: (State) -> Void = { _ in }
    }

    /// What the decision rule found.
    struct Verdict {
        var median: Duration
        var runs: Int
        /// The first set's median and runs; the same as `median` and `runs` when no retry ran.
        var firstMedian: Duration
        var firstRuns: Int
        var retried: Bool
        var over: Bool
    }

    /// Fails the test when `what` takes longer than `budget`: in `swift-perf`, by the decision rule;
    /// elsewhere it runs once and prints. Returns the figure.
    @discardableResult
    static func within<S>(
        _ what: String, budget: Duration, _ timed: Timed<S>,
        sourceLocation: SourceLocation = #_sourceLocation
    ) -> Duration {
        needPerfFile(sourceLocation: sourceLocation)
        let budgetMS = Int(milliseconds(budget))
        guard isOn else {
            let duration = once(timed)
            print("\(what): \(format(duration)) ms (budget \(budgetMS) ms, not checked outside swift-perf)")
            return duration
        }
        let verdict = decide(sample: { once(timed) }, over: { $0 > budget })
        record(what, verdict, budget: budget, sourceLocation: sourceLocation)
        if verdict.over {
            Issue.record(
                Comment(rawValue: "\(what) took \(format(verdict.median)) ms, over the \(budgetMS) ms budget "
                    + "(median of \(verdict.runs) runs, after a median of \(verdict.firstRuns) of "
                    + "\(format(verdict.firstMedian)) ms)"),
                sourceLocation: sourceLocation)
            return verdict.median
        }
        print("\(what): \(format(verdict.median)) ms (budget \(budgetMS) ms)")
        return verdict.median
    }

    /// Runs `timed` for a figure no budget decides: once outside `swift-perf`, the median of 7 in
    /// it. Returns the figure.
    @discardableResult
    static func measure<S>(
        _ what: String, _ timed: Timed<S>, sourceLocation: SourceLocation = #_sourceLocation
    ) -> Duration {
        guard isOn else {
            let duration = once(timed)
            print("\(what): \(format(duration)) ms (not checked outside swift-perf)")
            return duration
        }
        let verdict = decide(sample: { once(timed) }, over: nil)
        print("\(what): \(format(verdict.median)) ms (median of \(verdict.runs) runs)")
        record(what, verdict, budget: nil, sourceLocation: sourceLocation)
        return verdict.median
    }

    /// The one rule every budget uses: the median of 7 runs, or of 3 when the first takes over five
    /// seconds; over, a fresh sample of 21 (7 when its first takes over five seconds) decides. A
    /// figure with no budget passes `over` as nil.
    static func decide(sample: () -> Duration, over: ((Duration) -> Bool)?) -> Verdict {
        let first = take(sample, runs: firstRuns, slowRuns: slowFirst)
        var verdict = Verdict(
            median: first.median, runs: first.runs, firstMedian: first.median, firstRuns: first.runs,
            retried: false, over: false)
        if let over, over(first.median) {
            let retry = take(sample, runs: retryRuns, slowRuns: slowRetry)
            verdict.median = retry.median
            verdict.runs = retry.runs
            verdict.retried = true
            verdict.over = over(retry.median)
        }
        return verdict
    }

    /// One line of the history file, in the shape `core/perftest` writes (no `ratio`, `den_ns` or
    /// `count`), so `scripts/perf-report.py` reads both.
    static func historyLine(
        test: String, what: String, ns: Int64, budgetNS: Int64, runs: Int, retried: Bool,
        environment: [String: String], at: Date
    ) -> Data {
        struct Line: Encodable {
            var commit: String
            var dirty: Bool
            var at: String
            var test: String
            var what: String
            var ns: Int64
            var budgetNS: Int64
            var runs: Int
            var retried: Bool

            enum CodingKeys: String, CodingKey {
                case commit, dirty, at, test, what, ns, runs, retried
                case budgetNS = "budget_ns"
            }
        }
        let stamp = ISO8601DateFormatter()
        stamp.formatOptions = [.withInternetDateTime]
        stamp.timeZone = TimeZone(identifier: "UTC")
        let line = Line(
            commit: environment[commitEnvName] ?? "", dirty: environment[dirtyEnvName] == "1",
            at: stamp.string(from: at), test: test, what: what, ns: ns, budgetNS: budgetNS, runs: runs,
            retried: retried)
        return (try? JSONEncoder().encode(line)) ?? Data()
    }

    /// One run of `timed`: a fresh state, the timed `run`, then `check`.
    private static func once<S>(_ timed: Timed<S>) -> Duration {
        var state = timed.prepare()
        let duration = ContinuousClock().measure { timed.run(&state) }
        timed.check(state)
        return duration
    }

    private static func take(_ sample: () -> Duration, runs: Int, slowRuns: Int) -> (median: Duration, runs: Int) {
        var durations = [sample()]
        let count = durations[0] > slowRun ? slowRuns : runs
        while durations.count < count { durations.append(sample()) }
        durations.sort()
        return (durations[durations.count / 2], count)
    }

    /// `duration` in milliseconds, one decimal.
    private static func format(_ duration: Duration) -> String {
        String(format: "%.1f", milliseconds(duration))
    }

    /// A budget is checked only in a file `swift-perf` selects: the file's name ends in
    /// `PerfTests.swift`.
    private static func needPerfFile(sourceLocation: SourceLocation) {
        let fileID = Test.current?.sourceLocation.fileID ?? ""
        guard !fileID.hasSuffix("PerfTests.swift") else { return }
        Issue.record(
            Comment(rawValue: "\(fileID): a timing test lives in a file whose name ends in PerfTests.swift, "
                + "so swift-perf runs it"),
            sourceLocation: sourceLocation)
    }

    /// Appends the figure to the history file when `PROVENENCIA_PERF_LOG` names one. A file that
    /// cannot be written records an issue: a silent gap would read as no creep.
    private static func record(
        _ what: String, _ verdict: Verdict, budget: Duration?, sourceLocation: SourceLocation
    ) {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment[logEnvName], !path.isEmpty else { return }
        let fileID = Test.current?.sourceLocation.fileID ?? ""
        let file = fileID.split(separator: "/").last.map(String.init) ?? fileID
        var name = Test.current?.name ?? ""
        if name.hasSuffix("()") { name.removeLast(2) }
        let test = (file.hasSuffix(".swift") ? String(file.dropLast(".swift".count)) : file) + "/" + name
        var line = historyLine(
            test: test, what: what, ns: nanoseconds(verdict.median), budgetNS: budget.map(nanoseconds) ?? 0,
            runs: verdict.runs, retried: verdict.retried, environment: environment, at: Date())
        line.append(0x0A)
        do {
            if !FileManager.default.fileExists(atPath: path) {
                guard FileManager.default.createFile(atPath: path, contents: nil) else {
                    throw CocoaError(.fileWriteUnknown)
                }
            }
            let handle = try FileHandle(forWritingTo: URL(fileURLWithPath: path))
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: line)
        } catch {
            Issue.record(
                Comment(rawValue: "perftest: \(logEnvName) \(path): \(error)"), sourceLocation: sourceLocation)
        }
    }

    private static func nanoseconds(_ duration: Duration) -> Int64 {
        duration.components.seconds * 1_000_000_000 + duration.components.attoseconds / 1_000_000_000
    }
}
