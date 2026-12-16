import Foundation
import Testing
@testable import Provenencia

/// The strings table's timing (S20-28): `swift-perf` checks the budget; the ordinary run formats a
/// hundred strings and checks no time.
@Suite(.serialized)
struct L10nResolutionPerfTests {
    /// Guards against copy resolving through `String(localized: LocalizedStringResource)`,
    /// which re-parses the strings table on every call (~1.5 ms; 1,000 calls ≈ 1.5 s).
    /// The cached path takes a few milliseconds for the same work.
    @Test func formatDoesNotReparseTheStringsTable() {
        let count = PerfTest.size(1_000, small: 100)
        // decided: S20-28: 2.5 x the largest of three idle Mac medians (14.8 ms), 2026-12-12
        PerfTest.within(
            "1000 formatted strings", budget: .milliseconds(40),
            PerfTest.Timed(prepare: {}, run: { _ in
                for index in 0..<count {
                    _ = L10n.EvidenceGraph.deleteAccessibility(kind: "Person", label: "Ada", ref: "PER-\(index)")
                }
            }))
    }
}
