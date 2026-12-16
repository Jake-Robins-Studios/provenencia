import Foundation
import Testing
@testable import Provenencia

/// The list merge's timings (S20-28): `swift-perf` checks the budget at full size and records the
/// figures; the ordinary run does the same work on a small list and checks no time. What the merge
/// takes the one pass or the indexed path for is `CatalogListMergeTests`'s count, not a clock.
@Suite(.serialized)
struct CatalogListMergePerfTests {
    private func personList(_ count: Int) -> CatalogListRows<CatalogPersonSummary> {
        CatalogListRows((0..<count).map { catalogListPersonRow(UUID().uuidString, $0 * 2) })
    }

    /// F-4, Scale: one merge of one fresh row replacing two ids over a Person list as large as the
    /// large fixture's (20,115 rows) stays linear: the budget catches a slip to O(n * k) inside the
    /// one pass; the 80,000-row run is a figure.
    @Test func mergeSortedAtScale() {
        func merge(rows count: Int) -> PerfTest.Timed<[CatalogPersonSummary]> {
            let list = personList(count).rows
            let dropped = [list[count / 3].id, list[count / 2].id]
            let fresh = [catalogListPersonRow(dropped[0], count / 2 * 2 + 1)]
            return PerfTest.Timed(
                prepare: { list }, run: { $0.mergeSorted(fresh, replacing: dropped) },
                check: { #expect($0.count == count - 1) })
        }
        // decided: S20-28: 2.5 x the largest of three idle Mac medians (17.3 ms), 2026-12-12
        PerfTest.within(
            "mergeSorted at 20115 rows", budget: .milliseconds(50), merge(rows: PerfTest.size(20_115, small: 2_000)))
        PerfTest.measure("mergeSorted at 80000 rows", merge(rows: PerfTest.size(80_000, small: 8_000)))
    }

    /// F-6, Scale: one fresh row replacing two ids costs the rows it touched, and the one pass (17
    /// ids, past `indexedMergeLimit`) costs the list. The write as the session applies it: the cached
    /// value is shared with the handle, so the merge works on a copy, and the copy is timed with it.
    @Test func listRowsAtScale() {
        func merge(rows count: Int, indexed: Bool) -> PerfTest.Timed<CatalogListRows<CatalogPersonSummary>> {
            let list = personList(count)
            var dropped = [list[count / 3].id, list[count / 2].id]
            // The one pass touches 17 ids, past `indexedMergeLimit`: 15 more rows the list holds.
            if !indexed { dropped += (0..<15).map { list[count / 4 + $0].id } }
            let fresh = [catalogListPersonRow(dropped[0], count / 2 * 2 + 1)]
            let expected = count - dropped.count + 1
            return PerfTest.Timed(
                prepare: { list }, run: { $0.merge(fresh, replacing: dropped) },
                check: { #expect($0.count == expected) })
        }
        let large = PerfTest.size(20_115, small: 2_000)
        let larger = PerfTest.size(80_000, small: 8_000)
        PerfTest.measure("merge, indexed, 20115 rows", merge(rows: large, indexed: true))
        PerfTest.measure("merge, indexed, 80000 rows", merge(rows: larger, indexed: true))
        PerfTest.measure("merge, one pass, 20115 rows", merge(rows: large, indexed: false))
        PerfTest.measure("merge, one pass, 80000 rows", merge(rows: larger, indexed: false))
    }

    /// F-9: a write of 200 ids (100 replaced by rows with new keys, 100 dropped) over the list: both
    /// paths are linear, so the chosen path costs about what `mergeSorted` does. Both are figures;
    /// which path `merge` takes is `CatalogListMergeTests`'s count.
    @Test func listRowsLargeWrite() {
        let count = PerfTest.size(20_115, small: 2_000)
        var random = SplitMix(seed: 0x5016_26F9)
        let list = personList(count)
        let ids = (0..<200).map { list[$0 * (count / 200) + 7].id }
        let fresh = ids.prefix(100).map { catalogListPersonRow($0, random.next(in: 0...(count * 2))) }
        PerfTest.measure(
            "200-id write at 20115 rows, mergeSorted",
            PerfTest.Timed(
                prepare: { list.rows }, run: { $0.mergeSorted(fresh, replacing: ids) },
                check: { #expect($0.count == count - 100) }))
        PerfTest.measure(
            "200-id write at 20115 rows, merge",
            PerfTest.Timed(
                prepare: { list }, run: { $0.merge(fresh, replacing: ids) },
                check: { #expect($0.count == count - 100) }))
    }
}
