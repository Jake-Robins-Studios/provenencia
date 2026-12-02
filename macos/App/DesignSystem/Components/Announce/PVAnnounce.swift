import AppKit
import SwiftUI

/// Speaks a text through VoiceOver when the view appears and again whenever the
/// text changes to a different non-nil value. Kit components that show a result
/// or a failure (`PVToast`, `PVCallout`, `PVErrorText`)
/// use it, so no call site posts its own announcement.
///
/// The same text again while the view stays mounted is not spoken again. A view under
/// `pvAnnounceSuppressed` (a measuring copy that is never shown) speaks nothing.
private struct PVAnnounceModifier: ViewModifier {
    @Environment(\.pvAnnounceSuppressed) private var suppressed
    let text: String?
    let priority: NSAccessibilityPriorityLevel

    func body(content: Content) -> some View {
        content
            .onAppear { post(text) }
            .onChange(of: text) { _, new in post(new) }
    }

    private func post(_ text: String?) {
        guard let text, !suppressed else { return }
        AccessibilityAnnouncement.post(text, priority: priority)
    }
}

/// Speaks `text` each time `trigger` changes (not when the view appears), so the same text can be
/// spoken again for a repeated cause.
private struct PVTriggeredAnnounceModifier<Trigger: Equatable>: ViewModifier {
    @Environment(\.pvAnnounceSuppressed) private var suppressed
    let text: String?
    let trigger: Trigger
    let priority: NSAccessibilityPriorityLevel

    func body(content: Content) -> some View {
        content.onChange(of: trigger) {
            guard let text, !suppressed else { return }
            AccessibilityAnnouncement.post(text, priority: priority)
        }
    }
}

private struct PVAnnounceSuppressedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True inside a copy of a view that is laid out only to be measured and never shown, so what it
    /// mounts (a failure line, a callout) does not speak a second time. `PVPopupListMeasure` sets it.
    var pvAnnounceSuppressed: Bool {
        get { self[PVAnnounceSuppressedKey.self] }
        set { self[PVAnnounceSuppressedKey.self] = newValue }
    }
}

extension View {
    /// Speaks `text` (nothing when nil) each time `trigger` changes, though not when the view appears.
    func pvAnnounce(
        _ text: String?,
        trigger: some Equatable,
        priority: NSAccessibilityPriorityLevel = .medium
    ) -> some View {
        modifier(PVTriggeredAnnounceModifier(text: text, trigger: trigger, priority: priority))
    }

    /// Speaks `text` (nothing when nil) when the view appears or the text changes.
    func pvAnnounce(_ text: String?, priority: NSAccessibilityPriorityLevel = .medium) -> some View {
        modifier(PVAnnounceModifier(text: text, priority: priority))
    }
}
