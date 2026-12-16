import Foundation
import Observation
import os
import Testing
@testable import Provenencia

/// The app's half of Go's list order (S16-26): `CatalogListKey` compares as Go's
/// `conclusionsummaries.ListKey` does, and `Array.mergeSorted` puts a re-read row where its key
/// falls without moving the others.
@Suite
struct CatalogListMergeTests {
    private struct Row: CatalogListRow, Equatable {
        var id: String
        var listKey: CatalogListKey
        var note = ""

        init(_ id: String, _ position: UInt8, last: Bool = false, note: String = "") {
            self.id = id
            listKey = CatalogListKey(last: last, primary: Data([position]), ref: id)
            self.note = note
        }
    }

    private func ids(_ rows: [Row]) -> [String] { rows.map(\.id) }

    /// AC-1.2 - AC-1.4, D-8.
    @Test func mergeSortedPlacesRowsByKey() {
        let list = [Row("a", 1), Row("b", 3), Row("c", 5)]

        var moved = list
        moved.mergeSorted([Row("b", 6)], replacing: ["b"])
        #expect(ids(moved) == ["a", "c", "b"])

        var inserted = list
        inserted.mergeSorted([Row("d", 2)], replacing: ["d"])
        #expect(ids(inserted) == ["a", "d", "b", "c"])

        var removed = list
        removed.mergeSorted([], replacing: ["b"])
        #expect(ids(removed) == ["a", "c"])

        var replaced = list
        replaced.mergeSorted([Row("a", 1, note: "new")], replacing: [])
        #expect(ids(replaced) == ["a", "b", "c"])
        #expect(replaced.first?.note == "new")

        var empty: [Row] = []
        empty.mergeSorted([Row("x", 9)], replacing: ["x"])
        #expect(ids(empty) == ["x"])

        var last = list
        last.mergeSorted([Row("z", 0, last: true), Row("y", 7)], replacing: ["z", "y"])
        #expect(ids(last) == ["a", "b", "c", "y", "z"])
    }

    /// Several fresh rows keep their key order, and a fresh row goes after a kept row with an equal key.
    @Test func mergeSortedKeepsFreshRowsInKeyOrder() {
        var list = [Row("a", 1), Row("c", 5)]
        list.mergeSorted([Row("e", 5), Row("b", 3), Row("d", 5)], replacing: ["b", "d", "e"])
        #expect(ids(list) == ["a", "b", "c", "d", "e"])
    }

    private struct KeyRow: Decodable {
        var last: Bool
        var primary: String
        var keyRef: String

        enum CodingKeys: String, CodingKey {
            case last, primary
            case keyRef = "key_ref"
        }

        var key: CatalogListKey {
            var bytes = Data()
            var index = primary.startIndex
            while index < primary.endIndex {
                let next = primary.index(index, offsetBy: 2)
                bytes.append(UInt8(primary[index..<next], radix: 16) ?? 0)
                index = next
            }
            return CatalogListKey(last: last, primary: bytes, ref: keyRef)
        }
    }

    private struct KeysFile: Decodable {
        var titles: [KeyRow]
        var dates: [KeyRow]
    }

    /// AC-2.6, D-6: the keys Go gives for AC-2.2's titles and AC-2.3's dates, in Go's order
    /// (`core/database/conclusionsummaries/testdata/list_keys.json`, which Go's `TestListKeysFile`
    /// holds), order the same here.
    @Test func listKeyOrderMatchesGo() throws {
        let url = repoFileURL("core/database/conclusionsummaries/testdata/list_keys.json")
        let file = try JSONDecoder().decode(KeysFile.self, from: Data(contentsOf: url))
        #expect(file.titles.count == 5 && file.dates.count == 5)
        for rows in [file.titles, file.dates] {
            let keys = rows.map(\.key)
            for (earlier, later) in zip(keys, keys.dropFirst()) {
                #expect(earlier < later)
                #expect(!(later < earlier))
            }
        }
    }

    /// F-3: `==` agrees with `<`: refs that Swift's `String` calls equal but whose bytes differ
    /// are different keys, and exactly one is less.
    @Test func listKeyEqualityIsByteWise() {
        let a = CatalogListKey(last: false, primary: Data(), ref: "\u{e9}")
        let b = CatalogListKey(last: false, primary: Data(), ref: "e\u{301}")
        #expect(!(a == b))
        #expect((a < b) != (b < a))
    }

    /// F-6: `CatalogListRows.merge` is `mergeSorted` on both paths: random sorted lists with equal
    /// keys, random dropped and fresh ids (overlapping, unknown). At most 16 ids touched is the
    /// indexed path by the app's rule; adding 17 ids of the list forces the one pass the same way.
    @Test func listRowsMergeMatchesMergeSorted() {
        var random = SplitMix(seed: 0x5016_26F6)
        for _ in 0..<500 {
            let count = random.next(in: 0...200)
            var rows: [Row] = []
            for n in 0..<count { rows.append(Row("r\(n)", UInt8(random.next(in: 0...40) * 2))) }
            rows.sort { $0.listKey == $1.listKey ? $0.id < $1.id : $0.listKey < $1.listKey }
            let known = rows.map(\.id)
            var ids: [String] = []
            for _ in 0..<random.next(in: 0...8) { ids.append(Self.pickID(known, &random)) }
            var freshIDs: [String] = []
            for _ in 0..<random.next(in: 0...8) {
                let id = Self.pickID(known, &random)
                if !freshIDs.contains(id) { freshIDs.append(id) }
            }
            let fresh = freshIDs.map { Row($0, UInt8(random.next(in: 0...80)), note: "fresh") }
            let fresh2 = freshIDs.map { Row($0, UInt8(random.next(in: 0...80)), note: "fresh2") }
            var expected = rows
            expected.mergeSorted(fresh, replacing: ids)
            let list = CatalogListRows(rows)
            // At most 16 touched ids: the indexed path.
            #expect(merged(list, fresh, ids).rows == expected)
            if rows.count > CatalogListRows<Row>.indexedMergeLimit {
                // 17 more ids the list holds: past the limit, the one pass.
                let wide = ids + rows.prefix(CatalogListRows<Row>.indexedMergeLimit + 1).map(\.id)
                var wideExpected = rows
                wideExpected.mergeSorted(fresh, replacing: wide)
                #expect(merged(list, fresh, wide).rows == wideExpected)
            }
            // The index follows the merge: a second indexed merge on the result still matches.
            var again = expected
            again.mergeSorted(fresh2, replacing: ids)
            #expect(merged(merged(list, fresh, ids), fresh2, ids).rows == again)
        }
    }

    private func merged(_ list: CatalogListRows<Row>, _ fresh: [Row], _ ids: [String]) -> CatalogListRows<Row> {
        var copy = list
        copy.merge(fresh, replacing: ids)
        return copy
    }

    private static func pickID(_ known: [String], _ random: inout SplitMix) -> String {
        let n = random.next(in: 0..<(known.count + 5))
        return n < known.count ? known[n] : "u\(n - known.count)"
    }

    /// D-5, AC-2.1, AC-2.2: the guard on the algorithm counts, it does not time. A write touching up to
    /// `indexedMergeLimit` ids takes the indexed path, one past it the one pass, and either way the
    /// rows equal `mergeSorted`'s. Each write replaces its first id with a fresh row (a new key) and
    /// drops the rest, all distinct rows of the list.
    @Test func mergeTakesTheIndexedPathUpToTheLimit() {
        let count = 2_000
        let limit = CatalogListRows<CatalogPersonSummary>.indexedMergeLimit
        let list = CatalogListRows((0..<count).map { catalogListPersonRow("r\($0)", $0 * 2) })
        func write(touching touched: Int) -> (path: CatalogListRows<CatalogPersonSummary>.MergePath, matches: Bool) {
            let ids = (0..<touched).map { list[$0 * (count / touched) + 7].id }
            let fresh = [catalogListPersonRow(ids[0], count + 1)]
            var expected = list.rows
            expected.mergeSorted(fresh, replacing: ids)
            var merged = list
            let path = merged.merge(fresh, replacing: ids)
            return (path, merged.rows == expected)
        }
        #expect(limit == 16)
        for (touched, path) in [(2, CatalogListRows<CatalogPersonSummary>.MergePath.indexed), (limit, .indexed),
                                (limit + 1, .onePass), (200, .onePass)] {
            let result = write(touching: touched)
            #expect(result.path == path, "\(touched) ids")
            #expect(result.matches, "\(touched) ids")
        }
    }

    /// F-6: `moveActivity` moves only the named rows with an older revision, as the array scan does.
    @Test func listRowsMoveActivityTouchesOnlyNamedRows() {
        func person(_ id: String, _ n: Int, revision: Int64) -> CatalogPersonSummary {
            var row = CatalogPersonSummary(
                entity: CatalogCanonicalEntity(id: id, ref: id, subjectTypeID: "t", label: ""),
                name: nil,
                nameValueCount: 0
            )
            row.listKey = CatalogListKey(last: false, primary: Data([UInt8(n)]), ref: id)
            row.updated = CatalogActivity(revision: revision, at: "then")
            return row
        }
        // Rows b and c share a key, so the walk over the equal run is exercised.
        let rows = [person("a", 1, revision: 1), person("b", 2, revision: 1), person("c", 2, revision: 9), person("d", 3, revision: 1)]
        let activity = CatalogActivity(revision: 5, at: "now")
        let ids: Set<String> = ["b", "c", "zz"]
        var list = CatalogListRows(rows)
        var scanned = rows
        let moved = list.moveActivity(ids: ids, activity: activity)
        let scanMoved = scanned.moveActivity(ids: ids, activity: activity)
        #expect(moved && scanMoved)
        #expect(list.rows == scanned)
        let revisions: [Int64] = list.rows.map { $0.updated.revision }
        #expect(revisions == [1, 5, 9, 1])
        let again = list.moveActivity(ids: ids, activity: activity)
        let unknown = list.moveActivity(ids: ["zz"], activity: activity)
        #expect(!again && !unknown)
    }

    /// F-8: a patch through the session works on the cached rows in place, so a write costs the
    /// rows it touched, not a copy of the list: the rows keep their buffer.
    @MainActor
    @Test func sessionPatchKeepsTheCachedRowsBuffer() {
        let session = WorkspaceSession(
            projectKey: ProjectKey(projectDir: "/tmp/list-merge-buffer.provenencia"),
            store: FakeStore()
        )
        let key = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        let count = 20_115
        let dropped: [String]
        do {
            // The cached list is the only holder of its rows once this scope ends.
            let rows = (0..<count).map { catalogListPersonRow(UUID().uuidString, $0 * 2) }
            dropped = [rows[count / 3].id, rows[count / 2].id]
            session.setQueryValue(key, value: CatalogListRows(rows))
        }
        let fresh = [catalogListPersonRow(dropped[0], count / 2 * 2 + 1)]
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>>? = session.queryHandle(key)
        func address() -> Int? {
            handle?.value?.rows.withUnsafeBufferPointer { Int(bitPattern: $0.baseAddress) }
        }
        let before = address()
        let result = session.patchCached(key, as: CatalogListRows<CatalogPersonSummary>.self) { value in
            value.merge(fresh, replacing: dropped) // two removed, one inserted: capacity holds
            return true
        }
        #expect(result == .applied)
        #expect(handle?.value?.count == count - 1)
        // decided: S16-26 F-8 (a copy of the cached value would move the buffer)
        #expect(before != nil && address() == before)
    }

    /// F-10: a patch that changes nothing does not tell the handle's observers; one that changes
    /// something does.
    @MainActor
    @Test func noOpPatchNotifiesNoObserver() {
        let session = WorkspaceSession(
            projectKey: ProjectKey(projectDir: "/tmp/list-noop-patch.provenencia"),
            store: FakeStore()
        )
        let key = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        session.setQueryValue(key, value: CatalogListRows((0..<5).map { catalogListPersonRow("p\($0)", $0) } as [CatalogPersonSummary]))
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>>? = session.queryHandle(key)
        let revision = handle?.revision
        func fires(_ change: () -> Bool) -> (fired: Bool, result: CatalogPatchResult) {
            let fired = OSAllocatedUnfairLock(initialState: false)
            withObservationTracking { _ = handle?.value } onChange: { fired.withLock { $0 = true } }
            let result = session.patchCached(key, as: CatalogListRows<CatalogPersonSummary>.self) { _ in change() }
            return (fired.withLock { $0 }, result)
        }
        let noOp = fires { false }
        #expect(!noOp.fired)
        #expect(noOp.result == .unchanged)
        #expect(handle?.revision == revision)
        let changed = fires { true }
        #expect(changed.fired)
        #expect(changed.result == .applied)
    }

    /// T-7 (D-5): `removeRows` drops the named ids and keeps the order; an absent id is false; a
    /// write past `indexedMergeLimit` ids drops the same rows as removing them one by one.
    @Test func removeRowsDropsNamedIDs() {
        var list = CatalogListRows([Row("a", 1), Row("b", 3), Row("c", 5)])
        let removed = list.removeRows(of: .handle, ids: ["b"])
        #expect(removed)
        #expect(ids(list.rows) == ["a", "c"])
        let absent = list.removeRows(of: .handle, ids: ["b", "nope"])
        #expect(!absent)
        #expect(ids(list.rows) == ["a", "c"])

        let rows = (0..<40).map { Row("r\($0)", UInt8($0)) }
        let dropped = (0..<20).map { "r\($0 * 2)" }
        var together = CatalogListRows(rows)
        let droppedTogether = together.removeRows(of: .handle, ids: Set(dropped))
        #expect(droppedTogether)
        var oneByOne = CatalogListRows(rows)
        for id in dropped { _ = oneByOne.removeRows(of: .handle, ids: [id]) }
        #expect(ids(together.rows) == ids(oneByOne.rows))
        #expect(together.count == 20)
    }
}
