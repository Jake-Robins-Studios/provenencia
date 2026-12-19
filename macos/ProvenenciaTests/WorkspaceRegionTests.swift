import Testing
@testable import Provenencia

@Suite
@MainActor
struct WorkspaceRegionTests {
    @Test func candidatesSkipTheCurrentRegionAndWrap() {
        #expect(WorkspaceRegion.candidates(from: .page, step: .next) == [.navigation, .toolbar])
        #expect(WorkspaceRegion.candidates(from: .navigation, step: .next) == [.toolbar, .page])
        #expect(WorkspaceRegion.candidates(from: .navigation, step: .previous) == [.page, .toolbar])
        #expect(WorkspaceRegion.candidates(from: .toolbar, step: .previous) == [.navigation, .page])
        #expect(WorkspaceRegion.candidates(from: nil, step: .next) == [.navigation, .toolbar, .page])
        #expect(WorkspaceRegion.candidates(from: nil, step: .previous) == [.page, .toolbar, .navigation])
    }

    @Test func walkTriesEveryRankOfARegionBeforeTheNext() {
        #expect(WorkspaceRegion.attempts(from: .toolbar, step: .next) == [
            .init(region: .page, rank: 0), .init(region: .page, rank: 1), .init(region: .page, rank: 2),
            .init(region: .navigation, rank: 0), .init(region: .navigation, rank: 1), .init(region: .navigation, rank: 2),
        ])
        let fromNone = WorkspaceRegion.attempts(from: nil, step: .previous)
        #expect(fromNone.count == 9)
        #expect(fromNone.first == .init(region: .page, rank: 0))
    }

    @Test func requestsCountSoTheSameMoveTwiceIsNew() {
        let coordinator = WorkspaceRegionCoordinator()
        coordinator.move(.next)
        let first = coordinator.request
        coordinator.move(.next)
        let second = coordinator.request
        #expect(first?.move == second?.move)
        #expect(first?.generation == 1)
        #expect(second?.generation == 2)
        #expect(first != second)
        coordinator.focus(.searchField)
        #expect(coordinator.request?.move == .entry(.searchField))
        #expect(coordinator.request?.generation == 3)
    }

    @Test func onlyARegionMoveLandsAStop() {
        let stop = PVRegionEntry(region: WorkspaceRegion.page.rawValue, rank: 0)
        let other = PVRegionEntry(region: WorkspaceRegion.page.rawValue, rank: 1)
        // A click, a Tab or AppKit's own fallback puts the keyboard on the stop with no move in flight.
        #expect(!stop.isLanded(focused: stop, moving: nil))
        // A move to another stop is not this stop's landing.
        #expect(!stop.isLanded(focused: stop, moving: other))
        // The move's write reaching this stop is its landing.
        #expect(stop.isLanded(focused: stop, moving: stop))
        // The move is in flight but the keyboard is elsewhere.
        #expect(!stop.isLanded(focused: other, moving: stop))
        #expect(!stop.isLanded(focused: nil, moving: stop))
    }

    @Test func holdingFallsBackToThePageForAnAppKitResponder() {
        #expect(WorkspaceRegion.holding(focused: .toolbar, appKitResponder: true) == .toolbar)
        #expect(WorkspaceRegion.holding(focused: nil, appKitResponder: true) == .page)
        #expect(WorkspaceRegion.holding(focused: nil, appKitResponder: false) == nil)
    }
}
