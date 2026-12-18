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

    @Test func holdingFallsBackToThePageForAnAppKitResponder() {
        #expect(WorkspaceRegion.holding(focused: .toolbar, appKitResponder: true) == .toolbar)
        #expect(WorkspaceRegion.holding(focused: nil, appKitResponder: true) == .page)
        #expect(WorkspaceRegion.holding(focused: nil, appKitResponder: false) == nil)
    }
}
