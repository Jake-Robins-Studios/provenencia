import SwiftUI
import Testing
@testable import Provenencia

@MainActor
struct PVHelpIconTests {
    private func fittingSize(_ view: some View) -> CGSize {
        NSHostingView(rootView: view).fittingSize
    }

    /// An icon keeps its padded size, and a dot is a 24pt square whatever its style.
    @Test func theIconKeepsItsFrameAndADotIsASquare() {
        PVFontRegistration.registerBundledFontsIfNeeded()
        let label = LocalizedStringResource("Help")
        let icon = fittingSize(PVHelpIcon(icon: .info, label: label, help: label))
        #expect(icon.width == icon.height)
        for style in [PVStatusDot.Style.solid(PVColor.danger), .ring(PVColor.warning), .quiet] {
            #expect(fittingSize(PVHelpIcon(dot: style, label: label, help: "Needed for the citation.")) == CGSize(width: PVHelpIcon.dotFrame, height: PVHelpIcon.dotFrame))
        }
    }
}
