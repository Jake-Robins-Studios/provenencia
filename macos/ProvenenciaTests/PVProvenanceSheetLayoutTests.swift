import AppKit
import SwiftUI
import Testing
@testable import Provenencia

/// How long the provenance sheet takes to lay out its record table (S15-27 D-14, T-7).
@Suite(.serialized, .hostedWindows)
@MainActor
struct PVProvenanceSheetLayoutTests {
    /// A fresh sheet of `count` records at `.ready`, laid out once: the time to build and lay it out
    /// is a figure, and the height of the scroll area's document is read from the last run's host
    /// after the timing.
    private func firstLayout(records count: Int) -> CGFloat {
        let content = PVProvenancePreviewData.content(
            groups: [PVProvenanceSheetContent.Group(owner: nil, records: PVProvenancePreviewData.records(count, formatted: true))], summary: nil)
        var last: NSHostingView<PVProvenanceSheet>?
        PerfTest.measure(
            "first layout at \(count) records",
            PerfTest.Timed(prepare: {}, run: { _ in
                let (_, host) = hostInBorderlessWindow(
                    PVProvenanceSheet(content: content, idPrefix: "timing", open: { _, _ in }),
                    windowSize: CGSize(width: 880, height: 900))
                host.layoutSubtreeIfNeeded()
                last = host
            }))
        return last.flatMap { descendant(NSScrollView.self, in: $0)?.documentView?.frame.height } ?? -1
    }

    @Test func firstLayoutAt300And1200Records() {
        var heights: [CGFloat] = []
        for count in [300, 1200] {
            let height = firstLayout(records: count)
            heights.append(height)
            print("provenance sheet document height at \(count) records: \(height) pt")
        }
        // The fold bounds what draws: the same height at both counts.
        #expect(heights[0] > 0)
        #expect(heights[0] == heights[1])
    }
}
