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

    @Test func holdingFallsBackToThePageForAnAppKitResponder() {
        #expect(WorkspaceRegion.holding(focused: .toolbar, appKitResponder: true) == .toolbar)
        #expect(WorkspaceRegion.holding(focused: nil, appKitResponder: true) == .page)
        #expect(WorkspaceRegion.holding(focused: nil, appKitResponder: false) == nil)
    }
}
