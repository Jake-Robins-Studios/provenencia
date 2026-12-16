import SwiftUI

/// What an unsaved-work entry says of itself when the window asks: its draft differs from what is
/// saved (`dirty`), or a save or other work of it is running (`saving`).
enum PVUnsavedState: Equatable {
    case dirty
    case saving

    /// The one order every entry reports in: `.saving` while its save runs, else `.dirty` while
    /// its draft differs from what is saved, else nil.
    static func of(saving: Bool, dirty: Bool) -> PVUnsavedState? {
        if saving { return .saving }
        return dirty ? .dirty : nil
    }
}

/// How an entry that asks itself answers the leave check once its own question is settled: let the
/// leave go on, or keep editing.
struct PVUnsavedReply {
    let proceed: @MainActor () -> Void
    let keepEditing: @MainActor () -> Void
}

/// An entry the window's leave check asks, and answers for: it reports its state and says what it
/// is, and the check raises one question over every dirty one. Every closure is read when the check
/// asks, not when the entry was added, so a draft that changes after it mounted is asked as it is.
struct PVUnsavedAsked {
    /// `.saving` while its save or other work runs, else `.dirty` while it differs from what is saved, else nil.
    let state: @MainActor () -> PVUnsavedState?
    /// What is unsaved, as it reads mid-sentence ("3 Promote decisions"): the question names it.
    let label: @MainActor () -> String
    /// Drops the unsaved work (Discard).
    let discard: @MainActor () -> Void
    /// Brings the entry's own place into view (Keep editing).
    let show: @MainActor () -> Void
    /// Whether its last save ended in a failure that left the draft open. The leave check reads it
    /// when a save it waited on settles: a failed save cancels the leave and shows the entry.
    let saveFailed: @MainActor () -> Bool
}

/// One entry of the window's list: asked by the check, or asking itself.
struct PVUnsavedEntry: Identifiable {
    enum Kind {
        /// The check asks `state` and raises one confirm over every dirty entry.
        case asked(PVUnsavedAsked)
        /// The entry raises its own question. `ask` returns true when it holds the leave, and
        /// calls its reply only after returning. `saving` and `saveFailed` report a save of its
        /// own as an asked entry's do; the defaults report none.
        case asksItself(
            ask: @MainActor (PVUnsavedReply) -> Bool,
            saving: @MainActor () -> Bool = { false },
            saveFailed: @MainActor () -> Bool = { false }
        )

        /// A save or other work of the entry is running.
        @MainActor var isSaving: Bool {
            switch self {
            case .asked(let asked): asked.state() == .saving
            case .asksItself(_, let saving, _): saving()
            }
        }

        /// The entry's last save failed and left its draft open.
        @MainActor var saveFailed: Bool {
            switch self {
            case .asked(let asked): asked.saveFailed()
            case .asksItself(_, _, let saveFailed): saveFailed()
            }
        }
    }

    let id: UUID
    let kind: Kind
}

/// The window's list of unsaved work, in the order entries were added. A mounted view adds its
/// entry through ``SwiftUI/View/pvUnsavedWork(_:)`` and the list drops it when the view goes; the
/// window's leave check reads it. It draws nothing. The shape of ``PVToastList``: observable, `add`
/// returns an id, remove by id.
@MainActor
@Observable
final class PVUnsavedWork {
    private(set) var entries: [PVUnsavedEntry] = []

    /// Adds an entry last and returns its id.
    @discardableResult
    func add(_ kind: PVUnsavedEntry.Kind) -> PVUnsavedEntry.ID {
        let entry = PVUnsavedEntry(id: UUID(), kind: kind)
        entries.append(entry)
        return entry.id
    }

    /// Removes one entry. An unknown id does nothing.
    func remove(_ id: PVUnsavedEntry.ID) {
        entries.removeAll { $0.id == id }
    }
}

private struct PVUnsavedWorkKey: EnvironmentKey {
    static let defaultValue: PVUnsavedWork? = nil
}

extension EnvironmentValues {
    /// The window's list of unsaved work, set by `OnboardingView`; `nil` outside the window (a
    /// preview), where an entry added through `pvUnsavedWork(_:)` goes nowhere.
    var pvUnsavedWork: PVUnsavedWork? {
        get { self[PVUnsavedWorkKey.self] }
        set { self[PVUnsavedWorkKey.self] = newValue }
    }
}

/// Adds its entries, in order, while the view is on screen and removes its own ids when it goes.
private struct PVUnsavedWorkInstall: ViewModifier {
    let kinds: [PVUnsavedEntry.Kind]
    @Environment(\.pvUnsavedWork) private var work
    @State private var entryIDs: [PVUnsavedEntry.ID] = []

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard entryIDs.isEmpty else { return }
                entryIDs = kinds.compactMap { work?.add($0) }
            }
            .onDisappear {
                for id in entryIDs { work?.remove(id) }
                entryIDs = []
            }
    }
}

extension View {
    /// Puts `kind` on the window's list of unsaved work while this view is on screen, so every way
    /// of leaving asks it first. One install for every page, inline draft and sheet that holds
    /// unsaved work; the closures it carries are read live, so build them from a model that
    /// holds the draft.
    func pvUnsavedWork(_ kind: PVUnsavedEntry.Kind) -> some View {
        pvUnsavedWork([kind])
    }

    /// Puts every kind of `kinds` on the list, in order, from one install: a page that holds
    /// several drafts adds them all here, once, and each is removed when the view goes.
    func pvUnsavedWork(_ kinds: [PVUnsavedEntry.Kind]) -> some View {
        modifier(PVUnsavedWorkInstall(kinds: kinds))
    }
}
