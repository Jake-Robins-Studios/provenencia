import CoreGraphics
import Testing
@testable import Provenencia

@Suite
struct FormDialogBodyCapTests {
    @Test func fillsTheParentWindowLessMarginsAndChrome() {
        // 900 tall parent, 40 pt margin top and bottom, 140 pt of title and footer.
        #expect(PVFormDialogBodyCap.height(parentHeight: 900, chrome: 140) == CGFloat(680))
    }

    @Test func growsAndShrinksWithTheParent() {
        let short = PVFormDialogBodyCap.height(parentHeight: 600, chrome: 140)
        let tall = PVFormDialogBodyCap.height(parentHeight: 1400, chrome: 140)
        #expect(short < tall)
        #expect(tall == CGFloat(1180))
    }

    @Test func neverCollapsesInATinyWindow() {
        #expect(PVFormDialogBodyCap.height(parentHeight: 200, chrome: 140) == PVFormDialogBodyCap.minimum)
    }

    @Test func unknownParentKeepsTheFixedCap() {
        #expect(PVFormDialogBodyCap.height(parentHeight: nil, chrome: 140) == PVFormDialogBodyCap.fallback)
    }
}
