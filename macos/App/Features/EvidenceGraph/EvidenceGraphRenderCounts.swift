import Foundation

/// How often the graph page's render work runs, counted in debug builds only so a test can hold a
/// drag or a save to a small constant. Release builds count nothing.
enum EvidenceGraphRenderCounts {
    enum Kind: CaseIterable {
        /// `EvidenceGraphContent.body`: the page, and with it the Graph menu's input.
        case pageBody
        /// `GraphCommands.body`: the Graph menu re-validated.
        case menuBody
        /// `EvidenceGraphDocumentBody.body`.
        case documentBody
        /// One `publishHitTargets` run.
        case hitTargetsPublished
        /// One card's VoiceOver rows built (`EvidenceCardSpokenRows`).
        case spokenRowsBuilt
        /// One part's VoiceOver name built.
        case spokenName
        /// One item's VoiceOver children rebuilt (`applyElements`).
        case elementsApplied
    }

    #if DEBUG
    // Debug-only and read by tests on the main actor; the work it counts runs there too.
    nonisolated(unsafe) private static var counts: [Kind: Int] = [:]

    static func bump(_ kind: Kind) {
        counts[kind, default: 0] += 1
    }

    static func count(_ kind: Kind) -> Int {
        counts[kind, default: 0]
    }

    static func reset() {
        counts = [:]
    }
    #else
    @inline(__always) static func bump(_ kind: Kind) {}
    #endif
}
