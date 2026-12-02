import SwiftUI

/// The one sheet presenter. Every kit sheet (`pvFormDialog`, `pvConfirm`, the
/// delete-impact notice) and every feature sheet presents through `.pvSheet`,
/// so Escape and a click outside the sheet follow one rule: ``PVSheetDismiss``.
/// A dirty sheet asks before it closes, from either route; the visible Cancel
/// button still closes at once. Menus and popovers are not this path.
///
/// Content closes its sheet through ``PVSheetClose`` (`@Environment(\.pvSheetClose)`),
/// so a row that closes the sheet and then navigates meets the same dirty rule.
/// Every step that runs after the sheet closes runs once the sheet has gone.
///
/// A sheet is an entry on the window's list of unsaved work while it is up (``PVSheetCloseState``):
/// a leave (Back, Quit, Sign out) is answered by the sheet first, so it closes when clean and
/// asks its own "Discard changes?" when dirty.
///
/// The chrome wraps a sheet's content with both close routes and the discard question.
private struct PVSheetChrome<Content: View>: View {
    let isRunning: Bool
    let isDirty: Bool
    /// Prefix for the discard question's `.confirm` / `.cancel` ids.
    let accessibilityIdentifierPrefix: String?
    @ViewBuilder let content: () -> Content

    @State private var state: PVSheetCloseState
    @State private var innerEditOpen = false
    @State private var returnTaken = false
    @State private var toasts = PVToastList()

    init(
        isRunning: Bool,
        isDirty: Bool,
        accessibilityIdentifierPrefix: String?,
        isPresented: @escaping @MainActor () -> Bool,
        close: @escaping @MainActor () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.isRunning = isRunning
        self.isDirty = isDirty
        self.accessibilityIdentifierPrefix = accessibilityIdentifierPrefix
        self.content = content
        _state = State(initialValue: PVSheetCloseState(close: close, isPresented: isPresented))
    }

    var body: some View {
        sheetBody
            .environment(\.pvSheetClose, PVSheetClose(
                run: { next in state.run(next) },
                afterSave: { next in state.closeSaved(then: next) }
            ))
            .environment(\.pvSheetReturnTaken, returnTaken)
            // A sheet covers the window, so a toast raised inside it joins the sheet's own stack.
            .environment(\.pvSheetToasts, toasts)
            .overlay { PVToastStack(list: toasts, identifier: "sheet.toasts") }
            .onPreferenceChange(PVSheetInnerEditKey.self) { open in
                innerEditOpen = open
                pushState()
            }
            .onPreferenceChange(PVSheetReturnTakenKey.self) { returnTaken = $0 }
            // A zero-size button owns Escape, so the rule lives in one place and
            // no visible Cancel needs its own key.
            .background {
                Button(action: { state.dismiss() }) { EmptyView() }
                    // While an inner edit is open its own handler takes Escape.
                    .keyboardShortcut(innerEditOpen ? nil : .cancelAction)
                    .focusable(false)
                    .frame(width: 0, height: 0)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
            .pvOutsideClick(isEnabled: !state.isConfirmingDiscard, perform: { state.dismiss() })
            .onAppear {
                state.appeared()
                pushState()
            }
            .onChange(of: isRunning) { pushState() }
            .onChange(of: isDirty) { pushState() }
            .onDisappear { state.closed() }
            .pvUnsavedWork(state.unsavedKind)
    }

    private func pushState() {
        state.update(isRunning: isRunning, isDirty: isDirty, innerEditOpen: innerEditOpen)
    }

    @ViewBuilder
    private var sheetBody: some View {
        if state.isConfirmingDiscard {
            PVConfirmContent(
                copy: .discardChanges,
                tone: .danger,
                accessibilityIdentifierPrefix: PVFormDialogAccessibility.identifier(
                    prefix: accessibilityIdentifierPrefix,
                    suffix: "discard"
                ),
                onConfirm: { state.discard() },
                onCancel: { state.keepEditing() },
                detail: { EmptyView() }
            )
        } else {
            content()
        }
    }
}

/// One sheet's close state, as a reference so the sheet's entry on the window's list reads it and a
/// test drives it: the "Discard changes?" question, its one gate holding the one step to run once
/// the sheet has gone, and what a leave asks of the sheet.
///
/// Every step that runs after the sheet closes (Discard's, a close-then-run's, a save's, a leave's)
/// is held in the gate and runs from ``closed()``, on the sheet's `onDisappear`, so a navigation
/// or the check's next question starts only once the sheet has gone. Closing is derived: the
/// presenting binding reads nil and `closed()` has not run.
@MainActor
@Observable
final class PVSheetCloseState {
    @ObservationIgnored private let close: @MainActor () -> Void
    @ObservationIgnored private let isPresented: @MainActor () -> Bool
    @ObservationIgnored private var gate = PVDiscardGate()

    /// The "Discard changes?" question is up.
    private(set) var isConfirmingDiscard = false
    private var isRunning = false
    private var isDirty = false
    private var innerEditOpen = false
    /// A run ended since the last one began.
    private var runEnded = false
    /// The sheet has disappeared (`closed()` ran) and not appeared again.
    private var gone = false

    init(close: @escaping @MainActor () -> Void, isPresented: @escaping @MainActor () -> Bool) {
        self.close = close
        self.isPresented = isPresented
    }

    /// The presenting binding reads nil, and the sheet has not yet gone.
    private var closing: Bool { !gone && !isPresented() }

    /// Takes the sheet's inputs. A run going true to false sets `runEnded`; a new run clears it.
    func update(isRunning: Bool, isDirty: Bool, innerEditOpen: Bool) {
        if isRunning != self.isRunning {
            runEnded = !isRunning
            self.isRunning = isRunning
        }
        if isDirty != self.isDirty { self.isDirty = isDirty }
        if innerEditOpen != self.innerEditOpen { self.innerEditOpen = innerEditOpen }
    }

    /// Escape and a click outside: the dirty rule with no step to run after. An open inner edit
    /// takes both itself.
    func dismiss() {
        _ = perform({}, honoringInnerEdit: true)
    }

    /// Closes the sheet by the dirty rule, then runs `next` once the sheet has gone. A dirty sheet
    /// asks first and holds `next` behind the question; Keep editing drops it.
    func run(_ next: @escaping @MainActor () -> Void) {
        _ = perform(next, honoringInnerEdit: false)
    }

    /// A save finished and its sheet closes with no question: holds `next` for ``closed()`` and
    /// closes when still presented.
    func closeSaved(then next: @escaping @MainActor () -> Void) {
        gate.hold(next)
        isConfirmingDiscard = false
        if isPresented() { close() }
    }

    /// The question's Discard: the sheet closes; the held step runs once it has gone.
    func discard() {
        isConfirmingDiscard = false
        close()
    }

    /// The question's Keep editing: the held step is dropped and its Keep editing half runs.
    func keepEditing() {
        isConfirmingDiscard = false
        gate.keepEditingStep()?()
    }

    /// A leave asks the sheet. False once the sheet has gone. While it closes, `reply.proceed` is
    /// held for ``closed()``. Otherwise the rule answers (clean: closes; dirty or an inner edit
    /// open: asks its own question) and the reply's answers are its step and its Keep editing half.
    func ask(_ reply: PVUnsavedReply) -> Bool {
        if gone { return false }
        if closing {
            gate.hold(reply.proceed)
            return true
        }
        if perform(reply.proceed, honoringInnerEdit: false, leave: true, onKeepEditing: reply.keepEditing) == .nothing {
            Task { @MainActor in reply.keepEditing() }
        }
        return true
    }

    /// The sheet's `onAppear`.
    func appeared() {
        gone = false
    }

    /// The sheet's `onDisappear`: it has gone. The held step runs, once.
    func closed() {
        gone = true
        isConfirmingDiscard = false
        gate.discard()?()
    }

    /// The sheet's entry on the window's list: it asks itself while it is up. Closing counts as
    /// saving until the sheet has gone; a run that ended with the sheet still up is a failed save.
    var unsavedKind: PVUnsavedEntry.Kind {
        .asksItself(
            ask: { [weak self] reply in self?.ask(reply) ?? false },
            saving: { [weak self] in
                guard let self else { return false }
                return !gone && (closing || isRunning)
            },
            saveFailed: { [weak self] in
                guard let self else { return false }
                return runEnded && isPresented()
            }
        )
    }

    private func perform(
        _ next: @escaping @MainActor () -> Void,
        honoringInnerEdit: Bool,
        leave: Bool = false,
        onKeepEditing: (@MainActor () -> Void)? = nil
    ) -> PVSheetCloseRule.Outcome {
        let outcome = PVSheetCloseRule.outcome(
            isRunning: isRunning, isDirty: isDirty, isConfirmingDiscard: isConfirmingDiscard,
            innerEditOpen: leave ? innerEditOpen : honoringInnerEdit && innerEditOpen,
            leave: leave, next: next, onKeepEditing: onKeepEditing, gate: &gate
        )
        switch outcome {
        case .nothing, .keepQuestion:
            break
        case .keepEditing:
            keepEditing()
        case .askToDiscard:
            isConfirmingDiscard = true
        case .closeThenRun:
            gate.hold(next, onKeepEditing: onKeepEditing)
            close()
        }
        return outcome
    }
}

/// What a close request does to a sheet, apart from the views: the dirty rule
/// ``PVSheetDismiss`` picks the action, and a dirty sheet holds `next` in the
/// gate behind the "Discard changes?" question. A leave (`leave: true`) is not
/// Escape: running answers nothing, a question already up keeps it (holding the
/// newer step), dirty or an open inner edit asks, and clean closes.
enum PVSheetCloseRule {
    enum Outcome: Equatable {
        case nothing
        case keepEditing
        case askToDiscard
        case closeThenRun
        /// A leave met the question already up: it stays, holding the leave's step.
        case keepQuestion
    }

    @MainActor
    static func outcome(
        isRunning: Bool,
        isDirty: Bool,
        isConfirmingDiscard: Bool,
        innerEditOpen: Bool = false,
        leave: Bool = false,
        next: @escaping @MainActor () -> Void,
        onKeepEditing: (@MainActor () -> Void)? = nil,
        gate: inout PVDiscardGate
    ) -> Outcome {
        if leave {
            if isRunning { return .nothing }
            if isConfirmingDiscard {
                gate.hold(next, onKeepEditing: onKeepEditing)
                return .keepQuestion
            }
            if isDirty || innerEditOpen {
                gate.hold(next, onKeepEditing: onKeepEditing)
                return .askToDiscard
            }
            return .closeThenRun
        }
        switch PVSheetDismiss.action(
            isRunning: isRunning, isDirty: isDirty, isConfirmingDiscard: isConfirmingDiscard,
            innerEditOpen: innerEditOpen
        ) {
        case .ignore:
            return .nothing
        case .keepEditing:
            return .keepEditing
        case .confirmDiscard:
            gate.hold(next, onKeepEditing: onKeepEditing)
            return .askToDiscard
        case .close:
            return .closeThenRun
        }
    }
}

/// What content calls to close its sheet: a dirty sheet asks "Discard changes?"
/// first, and `next` runs only once the sheet is closed. Keep editing, Escape on
/// the question, or a click outside it drops `next`.
struct PVSheetClose {
    let run: @MainActor (@escaping @MainActor () -> Void) -> Void
    /// A save finished: `next` runs once the sheet has gone, and the sheet closes with no dirty
    /// question.
    let afterSave: @MainActor (@escaping @MainActor () -> Void) -> Void

    init(
        run: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void,
        afterSave: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void = { next in
            Task { @MainActor in next() }
        }
    ) {
        self.run = run
        self.afterSave = afterSave
    }

    @MainActor
    func callAsFunction(then next: @escaping @MainActor () -> Void = {}) {
        run(next)
    }
}

private struct PVSheetCloseKey: EnvironmentKey {
    /// Outside a sheet (previews) nothing closes; the step runs.
    nonisolated(unsafe) static let defaultValue = PVSheetClose(run: { next in
        Task { @MainActor in next() }
    })
}

private struct PVSheetToastsKey: EnvironmentKey {
    static let defaultValue: PVToastList? = nil
}

extension EnvironmentValues {
    /// The toast list of the sheet a view is in, set by `PVSheetChrome`; `nil` outside a sheet,
    /// where a workspace model adds to `WorkspaceSession.toasts`.
    var pvSheetToasts: PVToastList? {
        get { self[PVSheetToastsKey.self] }
        set { self[PVSheetToastsKey.self] = newValue }
    }
}

extension EnvironmentValues {
    var pvSheetClose: PVSheetClose {
        get { self[PVSheetCloseKey.self] }
        set { self[PVSheetCloseKey.self] = newValue }
    }
}

/// Whether content inside a sheet has an inner edit open (a row in edit, an
/// add row). Reduced with `||`.
private struct PVSheetInnerEditKey: PreferenceKey {
    static var defaultValue: Bool { false }
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

/// Whether content inside a sheet takes Return itself. Reduced with `||`.
private struct PVSheetReturnTakenKey: PreferenceKey {
    static var defaultValue: Bool { false }
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

private struct PVSheetReturnTakenEnvironmentKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True while content in the sheet reports it takes Return; the sheet's
    /// default button (Confirm, Done) then gives it up.
    var pvSheetReturnTaken: Bool {
        get { self[PVSheetReturnTakenEnvironmentKey.self] }
        set { self[PVSheetReturnTakenEnvironmentKey.self] = newValue }
    }
}

/// The sheet's default button: Return fires it, unless content in the sheet takes Return.
enum PVSheetDefaultAction {
    static func shortcut(returnTaken: Bool) -> KeyboardShortcut? {
        returnTaken ? nil : .defaultAction
    }
}

extension View {
    /// Reports an open inner edit to the enclosing sheet: Escape then reaches
    /// the edit's own handler, a click outside does nothing, and the sheet's
    /// default button gives up Return (``pvSheetTakesReturn(_:)``). Outside a
    /// sheet nothing reads it.
    func pvSheetInnerEdit(_ open: Bool) -> some View {
        preference(key: PVSheetInnerEditKey.self, value: open)
            .pvSheetTakesReturn(open)
    }

    /// Reports to the enclosing sheet that this content takes Return (a focused
    /// link or row), so the sheet's default button (Confirm, Done) gives it up.
    /// Outside a sheet nothing reads it.
    func pvSheetTakesReturn(_ taken: Bool) -> some View {
        preference(key: PVSheetReturnTakenKey.self, value: taken)
    }
}

extension View {
    /// Sheet for a snapshot item. Escape and an outside click close it through
    /// ``PVSheetDismiss``; `isDirty` makes both ask before closing. Dismissal
    /// stays on the caller's binding so an async action can keep the sheet up
    /// while `isRunning`.
    func pvSheet<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        isRunning: Bool = false,
        isDirty: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        sheet(item: item) { value in
            PVSheetChrome(
                isRunning: isRunning,
                isDirty: isDirty,
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                isPresented: { item.wrappedValue != nil },
                close: { item.wrappedValue = nil }
            ) {
                content(value)
            }
        }
    }

    /// Sheet for a flag. Same rules as ``pvSheet(item:isRunning:isDirty:accessibilityIdentifierPrefix:content:)``.
    func pvSheet<Content: View>(
        isPresented: Binding<Bool>,
        isRunning: Bool = false,
        isDirty: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(isPresented: isPresented) {
            PVSheetChrome(
                isRunning: isRunning,
                isDirty: isDirty,
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                isPresented: { isPresented.wrappedValue },
                close: { isPresented.wrappedValue = false },
                content: content
            )
        }
    }
}
