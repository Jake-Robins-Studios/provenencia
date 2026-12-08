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

/// Holds what `pvAnnounce(changesOf:)` last spoke from and whether a post is already queued.
/// An AppKit control holds one of its own and calls `change`, so its speech obeys the same
/// once-per-turn rule.
@MainActor
final class PVChangesAnnouncer<Value> {
    private var spokenFrom: Value?
    private var newest: Value?
    private var isScheduled = false

    /// Records `value` as the newest and queues one post for the next main-queue turn. Changes that
    /// land before it runs share that post, compared with the value last spoken from.
    func change(
        to value: Value?,
        isSame: @escaping (Value, Value) -> Bool,
        suppressed: Bool,
        priority: NSAccessibilityPriorityLevel,
        utterance: @escaping (Value?, Value) -> String?
    ) {
        newest = value
        guard !isScheduled else { return }
        isScheduled = true
        DispatchQueue.main.async { @MainActor [self] in
            isScheduled = false
            let old = spokenFrom
            spokenFrom = newest
            guard let new = newest, !suppressed, old.map({ !isSame($0, new) }) ?? true,
                  let text = utterance(old, new) else { return }
            AccessibilityAnnouncement.post(text, priority: priority)
        }
    }
}

/// Speaks what `utterance` returns for each change of `value`, at most once per main-queue turn.
private struct PVChangesAnnounceModifier<Value: Equatable>: ViewModifier {
    @Environment(\.pvAnnounceSuppressed) private var suppressed
    let value: Value?
    let priority: NSAccessibilityPriorityLevel
    let utterance: (Value?, Value) -> String?
    @State private var announcer = PVChangesAnnouncer<Value>()

    func body(content: Content) -> some View {
        content.onChange(of: value) { _, new in
            announcer.change(to: new, isSame: { $0 == $1 }, suppressed: suppressed, priority: priority, utterance: utterance)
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

    /// Speaks what `utterance(old, new)` returns for each change of `value`, at most once per
    /// main-queue turn, from the value it last spoke from (nil before the first). A nil `value` is
    /// recorded and says nothing; the view's first value is not spoken.
    func pvAnnounce<Value: Equatable>(
        changesOf value: Value?,
        priority: NSAccessibilityPriorityLevel = .medium,
        utterance: @escaping (Value?, Value) -> String?
    ) -> some View {
        modifier(PVChangesAnnounceModifier(value: value, priority: priority, utterance: utterance))
    }

    /// Speaks `text` (nothing when nil) when the view appears or the text changes.
    func pvAnnounce(_ text: String?, priority: NSAccessibilityPriorityLevel = .medium) -> some View {
        modifier(PVAnnounceModifier(text: text, priority: priority))
    }
}
