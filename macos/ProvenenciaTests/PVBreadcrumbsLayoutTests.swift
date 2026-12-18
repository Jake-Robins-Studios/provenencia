import SwiftUI
import Testing
@testable import Provenencia

/// `PVBreadcrumbsLayout.widths`: the crumb cut rule, driven without a view.
@Suite
struct PVBreadcrumbsLayoutTests {
    private struct Case: CustomTestStringConvertible {
        let name: String
        let ideals: [CGFloat]
        var minimums: [CGFloat]? = nil
        let available: CGFloat
        var spacing: CGFloat = 0
        let expected: [CGFloat]

        var testDescription: String { name }
    }

    private static let cases: [Case] = [
        Case(name: "fits", ideals: [100, 50, 80], available: 400, expected: [100, 50, 80]),
        Case(name: "exact", ideals: [100, 100], available: 200, expected: [100, 100]),
        Case(name: "cap", ideals: [400, 50], available: 1000, expected: [280, 50]),
        Case(name: "one", ideals: [400], available: 200, expected: [200]),
        Case(name: "none", ideals: [], available: 200, expected: []),
        Case(name: "squeeze", ideals: [400, 400, 70], available: 400, expected: [165, 165, 70]),
        Case(name: "short keeps", ideals: [60, 400, 400, 70], available: 400, expected: [60, 135, 135, 70]),
        Case(name: "last reduced", ideals: [100, 100, 300], available: 200, expected: [20, 20, 160]),
        Case(
            name: "minimum holds", ideals: [300, 300, 50], minimums: [20, 120, 20], available: 250,
            expected: [80, 120, 50]
        ),
        Case(
            name: "short and floored in one pass", ideals: [30, 200, 200, 50], minimums: [0, 40, 40, 20],
            available: 140, expected: [10, 40, 40, 50]
        ),
        Case(name: "floor", ideals: [100, 100, 100], available: 50, expected: [20, 20, 20]),
        Case(name: "spacing", ideals: [100, 100], available: 150, spacing: 8, expected: [42, 100]),
    ]

    @Test(arguments: cases)
    private func widthsFollowTheRule(_ c: Case) {
        let minimums = c.minimums ?? Array(repeating: 20, count: c.ideals.count)
        let widths = PVBreadcrumbsLayout.widths(
            ideals: c.ideals, minimums: minimums, maxWidth: 280, available: c.available, spacing: c.spacing
        )
        #expect(widths == c.expected)

        // One width per crumb; each at least its minimum when the minimums fit; the line within
        // `available` whenever the minimums fit.
        #expect(widths.count == c.ideals.count)
        let gaps = c.spacing * CGFloat(max(0, c.ideals.count - 1))
        if minimums.reduce(0, +) + gaps <= c.available {
            for (width, minimum) in zip(widths, minimums) {
                #expect(width >= minimum)
            }
            #expect(widths.reduce(0, +) + gaps <= c.available + 0.001)
        }
    }

    /// A fixed-seed probe of the Edges invariants over many made-up lines.
    @Test
    func invariantsHoldOnSeededLines() {
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        func next(_ bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 33) % UInt64(bound))
        }
        for _ in 0..<3000 {
            let count = 1 + next(4)
            let spacing: CGFloat = next(2) == 0 ? 0 : 8
            let ideals = (0..<count).map { _ in CGFloat(next(400)) }
            let minimums = (0..<count).map { _ in CGFloat(next(60)) }
            let available = CGFloat(next(600))
            let widths = PVBreadcrumbsLayout.widths(
                ideals: ideals, minimums: minimums, maxWidth: 280, available: available, spacing: spacing
            )
            #expect(widths.count == count)
            let clamped = zip(minimums, ideals).map { min($0, $1) }
            let gaps = spacing * CGFloat(count - 1)
            if clamped.reduce(0, +) + gaps <= available {
                for (width, minimum) in zip(widths, clamped) {
                    #expect(width >= minimum - 0.001)
                }
                #expect(widths.reduce(0, +) + gaps <= available + 0.001)
            }
        }
    }
}
