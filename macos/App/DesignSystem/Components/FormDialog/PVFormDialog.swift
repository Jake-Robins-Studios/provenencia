import SwiftUI

/// Form dialog sheet — the macOS answer to `components/feedback/Dialog.jsx`
/// for short create/edit panels (Add Source, Add Artifact, icon pickers, etc.).
///
/// Same presentation family as the confirm sheet: a window-owned `.sheet`
/// (no custom scrim, corner radius, or shadow on the panel). Composes
/// ``PVPanel`` for chrome; the sunken footer band is content, carried over
/// from `Dialog.jsx`. Prefer ``PVConfirm`` for destructive / irreversible
/// confirmations — this type is for forms with a content slot.

struct PVFormDialogCopy {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource?
    /// Already-localized title, for copy that includes a ref ("Edit ART-7QK2M").
    /// When set it is drawn instead of `title`.
    let verbatimTitle: String?
    /// Already-localized subtitle, for copy that includes a ref or a name.
    let verbatimSubtitle: String?
    let confirm: LocalizedStringResource
    let cancel: LocalizedStringResource

    init(
        title: LocalizedStringResource,
        subtitle: LocalizedStringResource? = nil,
        verbatimSubtitle: String? = nil,
        confirm: LocalizedStringResource,
        cancel: LocalizedStringResource
    ) {
        self.title = title
        self.verbatimTitle = nil
        self.subtitle = subtitle
        self.verbatimSubtitle = verbatimSubtitle
        self.confirm = confirm
        self.cancel = cancel
    }

    /// Copy whose title and subtitle are already localized strings.
    init(
        verbatimTitle: String,
        verbatimSubtitle: String?,
        confirm: LocalizedStringResource,
        cancel: LocalizedStringResource
    ) {
        // `title` is never drawn when `verbatimTitle` is set.
        self.title = LocalizedStringResource(stringLiteral: verbatimTitle)
        self.verbatimTitle = verbatimTitle
        self.subtitle = nil
        self.verbatimSubtitle = verbatimSubtitle
        self.confirm = confirm
        self.cancel = cancel
    }
}

/// The form dialog's shared constants.
enum PVFormDialog {
    /// The width a form dialog opens at unless its caller sets one.
    static let defaultWidth: CGFloat = 480
}

/// Pure enablement rules for the form-dialog footer — extracted so unit tests
/// can cover them without mounting SwiftUI.
enum PVFormDialogControls {
    static func isCancelDisabled(isRunning: Bool) -> Bool { isRunning }

    /// The form body is read-only while the dialog runs, so nothing changes under a write.
    static func isFormDisabled(isRunning: Bool) -> Bool { isRunning }

    static func isConfirmDisabled(isRunning: Bool, confirmDisabled: Bool) -> Bool {
        isRunning || confirmDisabled
    }
}

/// Accessibility ids for form-dialog chrome buttons.
enum PVFormDialogAccessibility {
    /// `{prefix}.{suffix}` when a prefix is set; otherwise `nil` (no id).
    static func identifier(prefix: String?, suffix: String) -> String? {
        guard let prefix else { return nil }
        return "\(prefix).\(suffix)"
    }
}

/// Sheet body for a short form. Layout chrome comes from ``PVPanel``
/// (including the warm card fill). Corner radius, shadow, and scrim stay on
/// the sheet window.
struct PVFormDialogContent<Form: View>: View {
    let copy: PVFormDialogCopy
    let width: CGFloat
    let isRunning: Bool
    let confirmDisabled: Bool
    /// When set, confirm/cancel mint `{prefix}.confirm` / `{prefix}.cancel`.
    let accessibilityIdentifierPrefix: String?
    let confirm: Confirm
    let onCancel: () -> Void
    @ViewBuilder let form: () -> Form

    /// What Confirm does.
    enum Confirm {
        /// Runs the caller's action at once.
        case action(() -> Void)
        /// Runs the save and hands the step it returns to the sheet, which runs it once the sheet
        /// has gone; nil keeps the sheet open (a refusal the form shows).
        case save(@MainActor () async -> (@MainActor () -> Void)?)
    }

    /// The body scrolls between the fixed title and footer, growing with its content up to
    /// ``PVFormDialogBodyCap``: the parent window's height less a margin and the title and footer.
    let scrollsBody: Bool
    /// Where the scrolling body opens, and its return to the top after a refusal shown there.
    let scroll: PVFormDialogScroll?


    @FocusState private var cancelFocused: Bool
    @State private var bodyHeight: CGFloat = 0
    /// The content height of the window the sheet hangs from; nil until it is attached.
    @State private var parentHeight: CGFloat?
    /// The whole panel's height, title and footer included.
    @State private var panelHeight: CGFloat = 0
    /// The scrolling body's own height on screen.
    @State private var shownBodyHeight: CGFloat = 0
    @Environment(\.pvSheetReturnTaken) private var returnTaken
    @Environment(\.pvSheetClose) private var sheetClose

    init(
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        confirm: Confirm,
        onCancel: @escaping () -> Void,
        @ViewBuilder form: @escaping () -> Form
    ) {
        self.scrollsBody = scrollsBody
        self.scroll = scroll
        self.copy = copy
        self.width = width
        self.isRunning = isRunning
        self.confirmDisabled = confirmDisabled
        self.accessibilityIdentifierPrefix = accessibilityIdentifierPrefix
        self.confirm = confirm
        self.onCancel = onCancel
        self.form = form
    }

    init(
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void,
        @ViewBuilder form: @escaping () -> Form
    ) {
        self.init(
            copy: copy, width: width, isRunning: isRunning, confirmDisabled: confirmDisabled,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix, scrollsBody: scrollsBody,
            scroll: scroll, confirm: .action(onConfirm), onCancel: onCancel, form: form
        )
    }

    /// A form whose Confirm saves: `onSave` returns the step to run once the sheet has gone, or nil
    /// to keep the sheet open (a refusal the form shows).
    init(
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        onSave: @escaping @MainActor () async -> (@MainActor () -> Void)?,
        onCancel: @escaping () -> Void,
        @ViewBuilder form: @escaping () -> Form
    ) {
        self.init(
            copy: copy, width: width, isRunning: isRunning, confirmDisabled: confirmDisabled,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix, scrollsBody: scrollsBody,
            scroll: scroll, confirm: .save(onSave), onCancel: onCancel, form: form
        )
    }

    private func runConfirm() {
        switch confirm {
        case .action(let action):
            action()
        case .save(let save):
            let close = sheetClose
            Task { @MainActor in
                if let step = await save() { close.afterSave(step) }
            }
        }
    }

    var body: some View {
        PVPanel(
            title: formDialogTitle(copy),
            subtitle: formDialogSubtitle(copy),
            width: width,
            footerChrome: .sunken
        ) {
            formBody
                .disabled(PVFormDialogControls.isFormDisabled(isRunning: isRunning))
        } footer: {
            HStack(spacing: PVSpacing.space5) {
                Spacer(minLength: PVSpacing.space8)
                Button(L10n.string(copy.cancel)) { onCancel() }
                    .buttonStyle(.pv(.secondary, size: .lg))
                    .disabled(PVFormDialogControls.isCancelDisabled(isRunning: isRunning))
                    .focused($cancelFocused)
                    .modifier(FormDialogOptionalAccessibilityIdentifier(
                        prefix: accessibilityIdentifierPrefix,
                        suffix: "cancel"
                    ))
                Button(L10n.string(copy.confirm)) { runConfirm() }
                    .buttonStyle(.pv(.primary, size: .lg))
                    .keyboardShortcut(PVSheetDefaultAction.shortcut(returnTaken: returnTaken))
                    .disabled(PVFormDialogControls.isConfirmDisabled(
                        isRunning: isRunning,
                        confirmDisabled: confirmDisabled
                    ))
                    .modifier(FormDialogOptionalAccessibilityIdentifier(
                        prefix: accessibilityIdentifierPrefix,
                        suffix: "confirm"
                    ))
                    .overlay(alignment: .trailing) {
                        if isRunning {
                            ProgressView()
                                .controlSize(.small)
                                .offset(x: 22)
                        }
                    }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panelHeight = $0 }
        .pvSheetParentHeight { parentHeight = $0 }
    }

    /// Tallest the scrolling body grows before it scrolls: the parent window's height less the
    /// margins and the title and footer (the panel's height less the body's shown height).
    private var bodyCap: CGFloat {
        PVFormDialogBodyCap.height(parentHeight: parentHeight, chrome: panelHeight - shownBodyHeight)
    }
}

/// Where a form dialog's scrolling body goes: the section it opens at, and its top after a refusal shown there.
struct PVFormDialogScroll: Equatable {
    /// The kit's own anchor id, at the top of the scrolling body.
    static let topAnchor = "pv.formDialog.top"
    /// The `.id` of the section the body opens at the top of; nil opens at the top.
    let opensAt: AnyHashable?
    /// Each change scrolls the body to ``topAnchor``.
    private(set) var request = 0

    init(opensAt section: AnyHashable? = nil) {
        opensAt = section
    }

    /// Asks the body to scroll back to its top (a refusal shown there).
    mutating func toTop() {
        request += 1
    }
}


extension PVFormDialogContent {
    @ViewBuilder
    fileprivate var formBody: some View {
        if scrollsBody {
            PVFittedScrollView(maxHeight: bodyCap, onContentHeight: { bodyHeight = $0 }) {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id(PVFormDialogScroll.topAnchor)
                    form()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { shownBodyHeight = $0 }
            // The first scroll waits for the body's first measured height: before
            // it the scroll view is 0pt tall and a scroll lands nowhere. A refusal
            // shown at the top is the kit's restart path.
            .pvScrollsRowIntoView(
                scroll?.opensAt,
                anchor: .top,
                animated: false,
                restartsAt: AnyHashable(PVFormDialogScroll.topAnchor),
                whenChanged: scroll.map { AnyHashable($0.request) },
                whenRequested: AnyHashable(bodyHeight > 0)
            )
        } else {
            form()
        }
    }
}

private func formDialogTitle(_ copy: PVFormDialogCopy) -> Text {
    if let verbatim = copy.verbatimTitle, !verbatim.isEmpty {
        return Text(verbatim: verbatim)
    }
    return Text(copy.title)
}

private func formDialogSubtitle(_ copy: PVFormDialogCopy) -> Text? {
    if let verbatim = copy.verbatimSubtitle, !verbatim.isEmpty {
        return Text(verbatim: verbatim)
    }
    return copy.subtitle.map { Text($0) }
}

/// Applies `{prefix}.{suffix}` only when a prefix is provided.
private struct FormDialogOptionalAccessibilityIdentifier: ViewModifier {
    let prefix: String?
    let suffix: String

    func body(content: Content) -> some View {
        if let id = PVFormDialogAccessibility.identifier(prefix: prefix, suffix: suffix) {
            content.accessibilityIdentifier(id)
        } else {
            content
        }
    }
}

extension View {
    /// Sheet-based form dialog, presented through ``pvSheet(isPresented:isRunning:isDirty:accessibilityIdentifierPrefix:content:)``.
    /// Dismissal is left to the caller's binding so an async Create can stay on
    /// screen while it runs and keep field errors visible if validation or the
    /// store fails.
    ///
    /// Escape and a click outside the sheet close it; when `isDirty` is true
    /// either asks to discard or keep editing. The Cancel button still closes
    /// immediately. Menus and popovers are not this path.
    func pvFormDialog<Form: View>(
        isPresented: Binding<Bool>,
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        isDirty: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        onConfirm: @escaping () -> Void,
        @ViewBuilder form: @escaping () -> Form
    ) -> some View {
        pvFormDialog(
            isPresented: isPresented, copy: copy, width: width, isRunning: isRunning, isDirty: isDirty,
            confirmDisabled: confirmDisabled, accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            scrollsBody: scrollsBody, scroll: scroll, confirm: .action(onConfirm), form: form
        )
    }

    /// The one body of the two `isPresented:` overloads.
    private func pvFormDialog<Form: View>(
        isPresented: Binding<Bool>,
        copy: PVFormDialogCopy,
        width: CGFloat,
        isRunning: Bool,
        isDirty: Bool,
        confirmDisabled: Bool,
        accessibilityIdentifierPrefix: String?,
        scrollsBody: Bool,
        scroll: PVFormDialogScroll?,
        confirm: PVFormDialogContent<Form>.Confirm,
        @ViewBuilder form: @escaping () -> Form
    ) -> some View {
        pvSheet(
            isPresented: isPresented,
            isRunning: isRunning,
            isDirty: isDirty,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix
        ) {
            PVFormDialogContent(
                copy: copy,
                width: width,
                isRunning: isRunning,
                confirmDisabled: confirmDisabled,
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                scrollsBody: scrollsBody,
                scroll: scroll,
                confirm: confirm,
                onCancel: { isPresented.wrappedValue = false },
                form: form
            )
        }
    }
}

extension View {
    /// ``pvFormDialog(isPresented:copy:width:isRunning:isDirty:confirmDisabled:accessibilityIdentifierPrefix:onConfirm:form:)``
    /// whose Confirm saves: `onSave` runs the save and returns the step to run once the sheet has
    /// gone (a navigation to what the save made), or nil to stay open so the form's errors stay
    /// visible. The sheet then closes with no "Discard changes?" question, and the step runs
    /// after it has disappeared, so nothing it starts meets a sheet still on screen.
    func pvFormDialog<Form: View>(
        isPresented: Binding<Bool>,
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        isDirty: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        onSave: @escaping @MainActor () async -> (@MainActor () -> Void)?,
        @ViewBuilder form: @escaping () -> Form
    ) -> some View {
        pvFormDialog(
            isPresented: isPresented, copy: copy, width: width, isRunning: isRunning, isDirty: isDirty,
            confirmDisabled: confirmDisabled, accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            scrollsBody: scrollsBody, scroll: scroll, confirm: .save(onSave), form: form
        )
    }

    /// ``pvFormDialog(isPresented:copy:width:isRunning:isDirty:confirmDisabled:accessibilityIdentifierPrefix:onSave:form:)``
    /// for a form backed by a model the host sets: presented while `item` is non-nil. Escape,
    /// Cancel and a click outside clear `item`, except while `isRunning` (the caller's save in
    /// flight). A save that returns a step clears `item` itself, then the sheet runs the step once
    /// it has gone.
    func pvFormDialog<Model, Form: View>(
        item: Binding<Model?>,
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        isDirty: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        onSave: @escaping @MainActor (Model) async -> (@MainActor () -> Void)?,
        @ViewBuilder form: @escaping (Model) -> Form
    ) -> some View {
        pvFormDialog(
            isPresented: Binding(
                get: { item.wrappedValue != nil },
                set: { presented in
                    if !presented, !isRunning { item.wrappedValue = nil }
                }
            ),
            copy: copy,
            width: width,
            isRunning: isRunning,
            isDirty: isDirty,
            confirmDisabled: confirmDisabled,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            scrollsBody: scrollsBody,
            scroll: scroll,
            onSave: {
                guard let current = item.wrappedValue else { return nil }
                guard let step = await onSave(current) else { return nil }
                item.wrappedValue = nil
                return step
            }
        ) {
            if let current = item.wrappedValue {
                form(current)
            }
        }
    }

    /// ``pvFormDialog(item:copy:width:isRunning:isDirty:confirmDisabled:accessibilityIdentifierPrefix:onSave:form:)``
    /// for a save with nothing to run after the sheet: `onConfirm` runs the save and answers
    /// whether it succeeded; on true the dialog clears `item`, on false it stays open so the
    /// model's errors stay visible.
    func pvFormDialog<Model, Form: View>(
        item: Binding<Model?>,
        copy: PVFormDialogCopy,
        width: CGFloat = PVFormDialog.defaultWidth,
        isRunning: Bool = false,
        isDirty: Bool = false,
        confirmDisabled: Bool = false,
        accessibilityIdentifierPrefix: String? = nil,
        scrollsBody: Bool = false,
        scroll: PVFormDialogScroll? = nil,
        onConfirm: @escaping @MainActor (Model) async -> Bool,
        @ViewBuilder form: @escaping (Model) -> Form
    ) -> some View {
        pvFormDialog(
            item: item,
            copy: copy,
            width: width,
            isRunning: isRunning,
            isDirty: isDirty,
            confirmDisabled: confirmDisabled,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            scrollsBody: scrollsBody,
            scroll: scroll,
            onSave: { (model: Model) async -> (@MainActor () -> Void)? in
                guard await onConfirm(model) else { return nil }
                return {}
            },
            form: form
        )
    }
}

#Preview("Form dialog — Add source") {
    PVFormDialogContent(
        copy: PVFormDialogCopy(
            title: "Add source",
            subtitle: "A thin record now — artifacts, notes and metadata live on the Source page.",
            confirm: "Create source",
            cancel: "Cancel"
        ),
        onConfirm: {},
        onCancel: {}
    ) {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVField(label: "Type", marker: .required) {
                Text("Photograph")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            PVField(label: "Title", marker: .required) {
                PVInput(text: .constant(""))
            }
        }
    }
    .background(PVColor.surfaceCard)
}

#Preview("Form dialog — scrolling body") {
    PVFormDialogContent(
        copy: PVFormDialogCopy(
            verbatimTitle: "Edit ART-7QK2M",
            verbatimSubtitle: "SRC-4KD2P · 1880 U.S. census",
            confirm: "Save artifact",
            cancel: "Cancel"
        ),
        width: 560,
        scrollsBody: true,
        scroll: PVFormDialogScroll(opensAt: 3),
        onConfirm: {},
        onCancel: {}
    ) {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            ForEach(0..<8, id: \.self) { index in
                PVField(label: "Section \(index)") {
                    Text(verbatim: String(repeating: "Body ", count: 40))
                }
                .id(index)
            }
        }
    }
    .background(PVColor.surfaceCard)
}
