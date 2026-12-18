import SwiftUI

/// The one focus handle every kit field takes (`PVInput`, `PVTextArea`,
/// `PVComboBox`, `PVSelect`, `PVSegmentedControl`, `PVButton`, `PVCheckbox`,
/// `PVInkLink`). A control with no key handler of its own takes it through
/// `pvFieldFocus`, which applies `.focused($binding, equals:)`, so a write to
/// the host's `FocusState` lands in the field; `PVTextArea`, `PVSelect` and
/// `PVComboBox`, which claim Tab in their own key handlers, apply
/// `PVFieldFocusModifier` directly. A handle may also carry a Tab neighbour:
/// the field to move to on Tab (`next`) and on Shift-Tab (`previous`). With no
/// neighbour a field leaves Tab to the key loop.
struct PVFieldFocus {
    let isActive: () -> Bool
    let focus: () -> Void
    let resign: () -> Void
    fileprivate let apply: (AnyView) -> AnyView
    let next: (@MainActor () -> Void)?
    let previous: (@MainActor () -> Void)?

    init(
        isActive: @escaping () -> Bool,
        focus: @escaping () -> Void,
        resign: @escaping () -> Void,
        apply: @escaping (AnyView) -> AnyView,
        next: (@MainActor () -> Void)? = nil,
        previous: (@MainActor () -> Void)? = nil
    ) {
        self.isActive = isActive
        self.focus = focus
        self.resign = resign
        self.apply = apply
        self.next = next
        self.previous = previous
    }

    @MainActor
    private init<Value: Hashable>(
        _ binding: FocusState<Value?>.Binding,
        equals value: Value,
        next: Value?,
        previous: Value?
    ) {
        let claims = Self.claims(next: next, previous: previous) { neighbour in
            FocusClaim.claim(binding, neighbour)
        }
        self.init(
            isActive: { binding.wrappedValue == value },
            focus: { binding.wrappedValue = value },
            resign: {
                if binding.wrappedValue == value { binding.wrappedValue = nil }
            },
            apply: { view in AnyView(view.focused(binding, equals: value)) },
            next: claims.next,
            previous: claims.previous
        )
    }

    /// A handle for a field in a form's Tab order: its neighbours are the
    /// fields listed before and after `value` in `order`. With no order it has
    /// none.
    @MainActor
    init<Value: Hashable>(
        _ binding: FocusState<Value?>.Binding,
        equals value: Value,
        in order: [Value] = []
    ) {
        let neighbours = Self.neighbours(of: value, in: order)
        self.init(binding, equals: value, next: neighbours.next, previous: neighbours.previous)
    }

    /// A copy of this handle whose Tab neighbours are `next` and `previous`
    /// (nil clears one). A host's handle joins a form's loop this way: the
    /// handle keeps its focus binding and takes the form's neighbours.
    func replacingNeighbours(
        next: (@MainActor () -> Void)?,
        previous: (@MainActor () -> Void)?
    ) -> PVFieldFocus {
        PVFieldFocus(
            isActive: isActive,
            focus: focus,
            resign: resign,
            apply: apply,
            next: next,
            previous: previous
        )
    }

    /// The claim a Tab press takes: `previous` for Shift-Tab, else `next`.
    /// Nil leaves the key to the key loop.
    func tabClaim(shift: Bool) -> (@MainActor () -> Void)? {
        shift ? previous : next
    }

    /// Takes a Tab press for the neighbour it names: runs the claim and reports
    /// the key handled. With no neighbour the key is left to the key loop.
    /// `KeyPress` has no test initialiser, so the caller passes the Shift state.
    @MainActor
    func claimTab(shift: Bool) -> KeyPress.Result {
        guard let claim = tabClaim(shift: shift) else { return .ignored }
        claim()
        return .handled
    }

    /// The fields after and before `value`'s first place in `order`; nil at
    /// the ends, for an empty order and for a value not in `order`.
    @MainActor
    static func neighbours<Value: Equatable>(
        of value: Value,
        in order: [Value]
    ) -> (next: Value?, previous: Value?) {
        guard let index = order.firstIndex(of: value) else { return (nil, nil) }
        return (
            next: order.indices.contains(index + 1) ? order[index + 1] : nil,
            previous: index > 0 ? order[index - 1] : nil
        )
    }

    /// Turns a neighbour value into the claim that moves focus to it; a nil
    /// neighbour stays nil.
    @MainActor
    static func claims<Value>(
        next: Value?,
        previous: Value?,
        claim: @escaping @MainActor (Value) -> Void
    ) -> (next: (@MainActor () -> Void)?, previous: (@MainActor () -> Void)?) {
        var nextClaim: (@MainActor () -> Void)?
        var previousClaim: (@MainActor () -> Void)?
        if let next { nextClaim = { claim(next) } }
        if let previous { previousClaim = { claim(previous) } }
        return (next: nextClaim, previous: previousClaim)
    }
}

extension KeyEquivalent {
    /// AppKit reports Shift-Tab as this character (U+0019), not as `.tab` with
    /// Shift, so `.onKeyPress(.tab)` never sees it.
    static let backTab = KeyEquivalent("\u{19}")
}

/// Claims Tab and Shift-Tab for the neighbour a field's handle names: the claim
/// for kit fields with no key handler of their own (`PVInput`,
/// `PVSegmentedControl`, `PVButton`, `PVCheckbox`, `PVInkLink`). A control takes
/// it through `pvFieldFocus`. With no neighbour the handler ignores the key, so
/// the key loop keeps it. The handler is always attached, never branched on the
/// neighbours: a handle's neighbours can change while its field holds the
/// cursor (a name's Form gains its Tab step on the first letter), and a branch
/// there would rebuild the text field around the cursor (`DesignSystem/README.md`,
/// "Interaction state").
struct PVFieldTabClaim: ViewModifier {
    let focus: PVFieldFocus?

    func body(content: Content) -> some View {
        content.onKeyPress(keys: [.tab, .backTab], phases: .down) { press in
            focus?.claimTab(shift: press.key == .backTab) ?? .ignored
        }
    }
}

extension View {
    /// Gives a control the host's focus handle: focusable without Full Keyboard Access, the handle's
    /// `.focused` binding, and its Tab neighbours (`PVFieldTabClaim`). With a `returnAction`, Return
    /// runs it while the control is focused and, inside a kit sheet, is taken from Confirm and Done
    /// (`pvActivatesOnReturn`, `pvSheetTakesReturn`); without one Return stays the sheet's. With no
    /// handle the control is as it was, plus the region entry point a page's `pvRegionEntry(rank:)`
    /// reaches (`pvRegionEntryPoint`, on every path). `alwaysFocusable: false` leaves focusability to
    /// the key loop (a Tab stop only with Full Keyboard Access), for a link whose neighbours are not
    /// Tab stops of their own.
    func pvFieldFocus(
        _ focus: PVFieldFocus?,
        returnAction: (() -> Void)? = nil,
        alwaysFocusable: Bool = true
    ) -> AnyView {
        guard let focus else { return AnyView(pvRegionEntryPoint()) }
        let base = alwaysFocusable ? AnyView(focusable()) : AnyView(self)
        let control = AnyView(base.modifier(PVFieldTabClaim(focus: focus)))
        guard let returnAction else { return AnyView(focus.apply(control).pvRegionEntryPoint()) }
        return AnyView(focus.apply(AnyView(
            control
                .pvActivatesOnReturn(when: focus.isActive(), returnAction)
                .pvSheetTakesReturn(focus.isActive())
        )).pvRegionEntryPoint())
    }

    /// A field's focus: the host's handle with its Tab claim, else `own`.
    func pvFieldFocus(_ host: PVFieldFocus?, own: FocusState<Bool>.Binding) -> some View {
        modifier(PVFieldTabClaim(focus: host))
            .modifier(PVFieldFocusModifier(host: host, own: own))
    }
}

/// Applies a host's `PVFieldFocus` to a field, or the field's own focus when
/// it has no host. For fields that claim Tab in their own key handlers
/// (`PVTextArea`, `PVSelect`, `PVComboBox`), which cannot take `pvFieldFocus`'s
/// Tab claim.
struct PVFieldFocusModifier: ViewModifier {
    let host: PVFieldFocus?
    var own: FocusState<Bool>.Binding

    @ViewBuilder
    func body(content: Content) -> some View {
        if let host {
            host.apply(AnyView(content)).pvRegionEntryPoint()
        } else {
            content.focused(own).pvRegionEntryPoint()
        }
    }
}

/// The one resolution of "the host's handle, else the field's own focus", so
/// no field repeats it.
extension Optional where Wrapped == PVFieldFocus {
    func isActive(own: Bool) -> Bool {
        self?.isActive() ?? own
    }

    func focus(own: FocusState<Bool>.Binding) {
        if let self { self.focus() } else { own.wrappedValue = true }
    }

    func resign(own: FocusState<Bool>.Binding) {
        if let self { self.resign() } else { own.wrappedValue = false }
    }
}
