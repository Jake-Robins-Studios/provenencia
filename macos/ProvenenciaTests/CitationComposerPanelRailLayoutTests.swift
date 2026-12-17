import AppKit
import SwiftUI
import Testing
@testable import Provenencia

/// The composer's rail, measured with the app's real type.
@Suite
@MainActor
struct CitationComposerPanelRailLayoutTests {
    @Test func theRailStaysItsWidthWhateverItsLabel() {
        let rail = CitationComposerPanelRail(
            title: "A very long panel title that would run well past forty-four points",
            meta: "12345678",
            showsDot: true,
            symbol: .chevronBack
        ) {}
        let width = NSHostingView(rootView: rail).fittingSize.width
        #expect(width == CitationComposerView.railWidth, "the rail measured \(width)")
    }
}
