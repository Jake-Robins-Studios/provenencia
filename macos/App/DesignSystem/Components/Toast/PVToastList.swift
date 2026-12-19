import SwiftUI

/// One card in a ``PVToastList``. The `id` survives a refresh, so a card that
/// moves to the top keeps its view identity. VoiceOver does not read a refreshed card
/// again when its text is unchanged; new text is spoken.
struct PVToastEntry: Identifiable, Equatable {
    let id: UUID
    let tone: PVToastTone
    let title: String?
    let message: String?
}

/// The toasts of one host (the workspace window, a sheet, or Onboarding), newest first, each
/// leaving on its own timer or when dismissed. Kept apart from the view so a test proves the
/// timing without a window or a real wait (the shape of ``PVClipboardCopyState``).
///
/// Every add makes a card and returns its id; the list never compares text. A caller
/// that wants one card for a repeating event adds under a `key`: while a card is listed
/// under that key, the next add with it gives that card the new text, moves it to the
/// top, keeps its `id`, and restarts its five seconds. There is no cap.
@MainActor
@Observable
final class PVToastList {
    /// How long a card stays before it leaves on its own.
    static let lifetime: Duration = .seconds(5)

    private(set) var entries: [PVToastEntry] = []

    @ObservationIgnored private let sleep: @MainActor (Duration) async -> Void
    @ObservationIgnored private var timers: [PVToastEntry.ID: LatestCall] = [:]
    /// The card each key holds while it is listed.
    @ObservationIgnored private var keyed: [String: PVToastEntry.ID] = [:]

    init(sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.sleep = sleep
    }

    /// Adds a card on top and returns its id. An empty title or message counts as
    /// none. With a `key`, a card still listed under it takes the new text in place, moves
    /// to the top, and its five seconds restart; after that card left, the add makes a new
    /// card that the key now holds.
    @discardableResult
    func add(
        tone: PVToastTone,
        title: String?,
        message: String?,
        key: String? = nil
    ) -> PVToastEntry.ID {
        let title = title.flatMap { $0.isEmpty ? nil : $0 }
        let message = message.flatMap { $0.isEmpty ? nil : $0 }
        let id: PVToastEntry.ID
        if let key, let held = keyed[key], let index = entries.firstIndex(where: { $0.id == held }) {
            entries.remove(at: index)
            id = held
        } else {
            id = UUID()
            if let key { keyed[key] = id }
        }
        entries.insert(PVToastEntry(id: id, tone: tone, title: title, message: message), at: 0)
        startTimer(for: id)
        return id
    }

    /// Removes one card and its timer. An unknown id does nothing.
    func dismiss(_ id: PVToastEntry.ID) {
        timers.removeValue(forKey: id)?.cancel()
        keyed = keyed.filter { $0.value != id }
        entries.removeAll { $0.id == id }
    }

    private func startTimer(for id: PVToastEntry.ID) {
        let timer = timers[id] ?? LatestCall(sleep: sleep)
        timers[id] = timer
        timer.fire(after: Self.lifetime) { [weak self] in self?.dismiss(id) }
    }
}
