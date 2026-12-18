import SwiftUI

extension View {
    /// Marks this view as a named keyboard region: arrow-key and Tab focus movement treats it as
    /// one section, and VoiceOver reads it as a group named `label`. It draws nothing. A named
    /// region is for the window's parts and a page's major parts; the kit's unnamed layout slots
    /// keep a bare `.focusSection()`.
    func pvFocusRegion(_ label: LocalizedStringResource) -> some View {
        focusSection()
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(label))
    }
}
