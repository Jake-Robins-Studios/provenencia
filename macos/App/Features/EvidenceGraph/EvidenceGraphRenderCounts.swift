import Foundation

/// How often one graph page's render work runs, counted in debug builds only so a test can hold a
/// drag or a save to a small constant. Each ``EvidenceGraphModel`` owns its own, so graphs built by
/// other tests running beside it never add to it. Release builds count nothing.
@MainActor
final class EvidenceGraphRenderCounts {
    enum Kind: CaseIterable {
        /// `EvidenceGraphContent.body`: the page, and with it the Graph menu's input.
        case pageBody
        /// `EvidenceGraphDocumentBody.body`.
        case documentBody
        /// One `publishHitTargets` run.
        case hitTargetsPublished
        /// One part's VoiceOver name built by a publish.
        case spokenName
    }

    #if DEBUG
    private var counts: [Kind: Int] = [:]

    func bump(_ kind: Kind, by amount: Int = 1) {
        counts[kind, default: 0] += amount
    }

    func count(_ kind: Kind) -> Int {
        counts[kind, default: 0]
    }

    func reset() {
        counts = [:]
    }
    #else
    @inline(__always) func bump(_ kind: Kind, by amount: Int = 1) {}
    #endif
}
