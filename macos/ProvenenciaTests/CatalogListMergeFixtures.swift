import Foundation
@testable import Provenencia

/// A Person list row for the list-merge tests: the key is `n` as eight big-endian bytes padded to
/// 24, so rows built with rising `n` are in key order; the ref is `PRS-<n>`.
func catalogListPersonRow(_ id: String, _ n: Int) -> CatalogPersonSummary {
    var bytes = [UInt8](repeating: 0x20, count: 24)
    withUnsafeBytes(of: UInt64(n).bigEndian) { bytes.replaceSubrange(0..<8, with: $0) }
    var row = CatalogPersonSummary(
        entity: CatalogCanonicalEntity(id: id, ref: "PRS-\(n)", subjectTypeID: "t", label: ""),
        name: nil,
        nameValueCount: 0
    )
    row.listKey = CatalogListKey(last: false, primary: Data(bytes), ref: "PRS-\(n)")
    return row
}

/// A fixed-seed generator, so the random cases repeat.
struct SplitMix {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next(in range: ClosedRange<Int>) -> Int {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return range.lowerBound + Int(z % UInt64(range.count))
    }
    mutating func next(in range: Range<Int>) -> Int { next(in: range.lowerBound...(range.upperBound - 1)) }
}
