import SwiftUI
import Testing
@testable import Provenencia

@MainActor
struct PVHelpIconTests {
    private func fittingSize(_ view: some View) -> CGSize {
        NSHostingView(rootView: view).fittingSize
    }

    /// The icon is square.
    @Test func theIconIsSquare() {
        PVFontRegistration.registerBundledFontsIfNeeded()
        let label = LocalizedStringResource("Help")
        let icon = fittingSize(PVHelpIcon(icon: .info, label: label, help: label))
        #expect(icon.width == icon.height)
    }
}
