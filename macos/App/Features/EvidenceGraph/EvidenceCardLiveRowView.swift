import AppKit

/// The live controls of a subject card's open row: the step's kit control (a picker for a Property,
/// a term or a yes or no; an input for text or a number, flat on its underline) and the floating
/// panel that holds the error. The card paints the row's chrome; this view only holds the control
/// at the row's field and routes its keys to the ``EvidenceCardEntryController``.
///
/// The control is the row's only stop. It keeps the cursor while a save runs, and the controller
/// ignores its keys then. The view is kept across every step and every repaint of the card, so the
/// cursor stays in it.
@MainActor
final class EvidenceCardLiveRowView: GraphCanvasLiveContentView {
    private unowned let controller: EvidenceCardEntryController
    private let style: PVKindColors
    private var panel: GraphCanvasMessagePanel!
    private var picker: GraphCanvasPickerView?
    private var input: GraphCanvasInputView?
    private var rowFrame: CGRect = .zero
    private var fieldFrame: CGRect = .zero
    private var shownError: String?

    private static let font = EvidenceCardFonts.field

    init(controller: EvidenceCardEntryController) {
        self.controller = controller
        style = PVKindColors(typeKey: controller.subjectKind?.rawValue ?? "")
        super.init(frame: .zero)
        panel = GraphCanvasMessagePanel(anchor: self, style: .drawer(style))
        panel.anchorRect = { [weak self] in self?.rowFrame ?? .zero }
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// The control, once built: the picker or the input.
    var control: NSView? { picker ?? input }

    /// The step's picker, when the step has one. For tests.
    var currentPicker: GraphCanvasPickerView? { picker }

    /// The step's text input, when the step has one. For tests.
    var currentInput: GraphCanvasInputView? { input }

    /// Frames the control at the row's field, in this view's coordinates, and builds it on first use.
    func place(row: CGRect, field: CGRect) {
        rowFrame = row
        let sizeChanged = field.size != fieldFrame.size
        fieldFrame = field
        if control == nil || sizeChanged {
            rebuild()
        } else {
            control?.frame.origin = field.origin
        }
        syncMessage()
    }

    /// The step, the Property or the saved state changed: the control follows.
    func stepChanged() {
        guard fieldFrame != .zero else { return }
        rebuild()
        syncMessage()
    }

    /// The error, or its absence, shows in the panel.
    func syncMessage() {
        let error = controller.liveOpenRow?.row.error
        guard error != shownError else { return }
        shownError = error
        panel.message = error
    }

    /// The canvas scrolled, panned or zoomed: the list is drawn at actual size, so it closes (the
    /// row, its step and the typed query stay). The error panel hangs from the row, so it follows it.
    /// A reveal the canvas runs itself moves the camera too; the list then follows the field.
    override func viewportChanged(byReveal: Bool) {
        if byReveal {
            picker?.reanchorList()
        } else {
            picker?.closeList()
        }
        panel.sync()
    }

    /// The cursor goes to the control.
    func focusControl() {
        focus(stopAt: 0)
    }

    /// The chosen Property's terms loaded after the picker was built: it lists them, keeping what was typed.
    func termsLoaded() {
        guard controller.editor == .term, let picker else { return }
        picker.options = controller.termOptions()
    }

    /// A term made in the sheet is the value: the picker reads it, and lists it on a retype.
    func showChosenTerm(id: String) {
        guard let picker else { return }
        picker.options = controller.termOptions()
        if let option = picker.options.first(where: { $0.value == id }) { picker.text = option.label }
        focusControl()
    }

    /// Drops the error panel and every window the controls own, for a row that ends or whose card
    /// leaves the window.
    func tearDown() {
        panel.tearDown()
        picker?.removeFromSuperview()
        input?.removeFromSuperview()
        picker = nil
        input = nil
        stops = []
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil { panel.tearDown() }
    }

    // MARK: Building

    private func rebuild() {
        picker?.removeFromSuperview()
        input?.removeFromSuperview()
        picker = nil
        input = nil
        guard let values = controller.draft.value else { return }
        let subject = controller.subjectLabel
        switch controller.step {
        case .property:
            let made = makePicker(
                placeholder: L10n.string(L10n.EvidenceGraph.rowPropertyPlaceholder),
                label: L10n.EvidenceGraph.rowPropertyAccessibility(subject: subject),
                emptyLine: { _ in L10n.string(L10n.EvidenceGraph.rowNoPropertyMatches) }
            )
            made.options = controller.propertyOptions()
            if controller.hasProperty { made.text = controller.propertyLabel }
            made.onPick = { [weak self] option in self?.controller.choose(propertyID: option.value) }
        case .value:
            switch controller.editor {
            case .text, .number:
                let number = controller.editor == .number
                makeInput(
                    placeholder: L10n.string(number ? L10n.EvidenceGraph.rowNumberPlaceholder : L10n.EvidenceGraph.rowValuePlaceholder),
                    label: controller.propertyLabel,
                    text: number ? values.valueFields.valueIntegerText : values.valueFields.valueText,
                    number: number
                )
            case .term:
                let made = makePicker(
                    placeholder: L10n.string(L10n.EvidenceGraph.rowTermPlaceholder),
                    label: controller.propertyLabel,
                    emptyLine: { _ in "" }
                )
                made.options = controller.termOptions()
                made.pinnedOption = PVComboBoxOption(value: Self.newTermValue, label: L10n.string(L10n.EvidenceGraph.rowNewTerm))
                made.onPick = { [weak self, weak made] option in
                    guard let self else { return }
                    if option.value == Self.newTermValue {
                        controller.beginNewTerm(label: made?.text ?? "")
                    } else {
                        Task { await self.controller.chooseTerm(id: option.value) }
                    }
                }
                if !values.valueFields.valueTermID.isEmpty,
                   let chosen = made.options.first(where: { $0.value == values.valueFields.valueTermID }) {
                    made.text = chosen.label
                }
            case .choice:
                let made = makePicker(
                    placeholder: L10n.string(L10n.EvidenceGraph.rowYesNoPlaceholder),
                    label: controller.propertyLabel,
                    emptyLine: { _ in "" }
                )
                made.options = [
                    PVComboBoxOption(value: "yes", label: PropertyValueType.booleanText(true)),
                    PVComboBoxOption(value: "no", label: PropertyValueType.booleanText(false)),
                ]
                made.onPick = { [weak self] option in
                    guard let self else { return }
                    Task { await self.controller.chooseBoolean(option.value == "yes") }
                }
            case .sheet, nil:
                break
            }
        }
        stops = (picker?.keyView ?? input?.keyView).map { [$0] } ?? []
        if window != nil { focusControl() }
    }

    private static let newTermValue = "evidenceGraph.row.newTerm"

    private func makePicker(
        placeholder: String, label: String, emptyLine: @escaping (String) -> String
    ) -> GraphCanvasPickerView {
        let made = GraphCanvasPickerView(
            width: fieldFrame.width, font: Self.font, placeholder: placeholder, accessibilityLabel: label,
            style: .flat, listStyle: .drawer(style), emptyLine: emptyLine
        )
        made.frame.origin = fieldFrame.origin
        made.listAnchor = { [weak self, weak made] in
            guard let self, let made else { return .zero }
            return made.convert(rowFrame, from: self)
        }
        made.onCommand = { [weak self] command in
            guard let self else { return }
            Task { await self.controller.handle(command) }
        }
        picker = made
        addSubview(made)
        return made
    }

    private func makeInput(placeholder: String, label: String, text: String, number: Bool) {
        let layout = GraphCanvasInputLayout(width: fieldFrame.width, font: Self.font, style: .flat)
        let made = GraphCanvasInputView(
            layout: layout, font: Self.font, text: text, placeholder: placeholder, accessibilityLabel: label
        )
        made.frame.origin = fieldFrame.origin
        made.onTextChange = { [weak self, weak made] text in
            guard let self, let made else { return }
            // Keys do nothing during a save: the field shows the draft's text again.
            if controller.draft.isSaving {
                let kept = controller.draft.value?.valueFields
                made.text = (number ? kept?.valueIntegerText : kept?.valueText) ?? ""
                return
            }
            controller.setText(text, number: number)
        }
        made.onCommand = { [weak self] command in
            guard let self else { return }
            Task { await self.controller.handle(command) }
        }
        input = made
        addSubview(made)
    }
}
