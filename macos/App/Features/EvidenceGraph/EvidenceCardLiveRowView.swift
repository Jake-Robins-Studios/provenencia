import AppKit

/// The live controls of a subject card's open row: the step's kit control (a picker for a Property,
/// a term or a yes or no; an input for text or a number, flat on its underline), the Negative
/// checkbox on the value step's name line where the Property takes one, and the floating panel that
/// holds the error. The card paints the row's chrome; this view only holds the controls at the
/// row's slots and routes their keys to the ``EvidenceCardEntryController``.
///
/// The stops are the control, then the checkbox while it shows. The control keeps the cursor while
/// a save runs, and the controller ignores keys then; the checkbox is hidden for the save. The view
/// is kept across every step and every repaint of the card, so the cursor stays in it.
@MainActor
final class EvidenceCardLiveRowView: GraphCanvasLiveContentView {
    private unowned let controller: EvidenceCardEntryController
    private let style: PVKindColors
    private var panel: GraphCanvasMessagePanel!
    private var picker: GraphCanvasPickerView?
    private var input: GraphCanvasInputView?
    private var checkbox: GraphCanvasCheckboxView?
    private var rowFrame: CGRect = .zero
    private var fieldFrame: CGRect = .zero
    private var negativeFrame: CGRect?
    private var shownError: String?

    private static let font = EvidenceCardFonts.field

    init(controller: EvidenceCardEntryController) {
        self.controller = controller
        style = controller.onBridge ? PVKindColors.bridge : PVKindColors(typeKey: controller.subjectKind?.rawValue ?? "")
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

    /// The Negative checkbox, when the step shows one. For tests.
    var currentCheckbox: GraphCanvasCheckboxView? { checkbox }

    /// Frames the controls at the open row's slots, in this view's coordinates, builds them on first
    /// use, and hides the checkbox while a save runs.
    func place(_ open: EvidenceCardPlaced<EvidenceCardOpenRowLayout>) {
        rowFrame = open.frame(open.part.rect)
        let field = open.frame(open.part.field)
        let sizeChanged = field.size != fieldFrame.size
        fieldFrame = field
        negativeFrame = open.part.negative.map { open.frame($0) }
        if control == nil || sizeChanged {
            rebuild()
        } else {
            control?.frame.origin = field.origin
            if let negativeFrame { checkbox?.frame.origin = negativeFrame.origin }
            syncCheckbox()
        }
        syncMessage()
    }

    /// The step, the Property or the saved state changed: the control follows.
    func stepChanged() {
        guard fieldFrame != .zero else { return }
        rebuild()
        syncMessage()
    }

    /// The error, or its absence, shows in the panel. The open row carries none while the sheet
    /// edits the value.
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
        // An edit opens before the terms land: its saved term shows once they do, unless typing began.
        if picker.text.isEmpty, let id = controller.draft.value?.values.valueFields.valueTermID, !id.isEmpty,
           let option = picker.options.first(where: { $0.value == id }) {
            picker.text = option.label
        }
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
        checkbox?.removeFromSuperview()
        picker = nil
        input = nil
        checkbox = nil
        stops = []
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil { panel.tearDown() }
    }

    // MARK: Building

    /// The checkbox shows on the value step where the Property takes a negative, the row has a slot
    /// for it (the card's layout follows the step, so the slot can arrive after the control) and no
    /// save runs. This makes the view match that, both ways, along with the stops: the control's key
    /// view and the checkbox when it shows. A save hides and disables it; anything else removes it. The
    /// cursor goes to the control if the checkbox had it. It is built from the draft, so a rebuild
    /// after a failed save still shows it checked.
    private func syncCheckbox() {
        guard let stop = (picker?.keyView ?? input?.keyView) else {
            checkbox?.removeFromSuperview()
            checkbox = nil
            stops = []
            return
        }
        let saving = controller.liveOpenRow?.row.isSaving ?? false
        if controller.offersNegative, let negativeFrame, !saving {
            let box = checkbox ?? makeCheckbox(at: negativeFrame)
            box.isHidden = false
            box.isEnabled = true
            stops = [stop, box]
            return
        }
        let hadCursor = checkbox != nil && window?.firstResponder === checkbox
        stops = [stop]
        if saving, let checkbox, controller.offersNegative, negativeFrame != nil {
            checkbox.isHidden = true
            checkbox.isEnabled = false
        } else {
            checkbox?.removeFromSuperview()
            checkbox = nil
        }
        if hadCursor { focusControl() }
    }

    private func rebuild() {
        picker?.removeFromSuperview()
        input?.removeFromSuperview()
        checkbox?.removeFromSuperview()
        picker = nil
        input = nil
        checkbox = nil
        guard let values = controller.draft.value?.values else { return }
        let subject = controller.subjectLabel
        switch controller.step {
        case .property:
            let made = makePicker(
                placeholder: L10n.string(L10n.EvidenceGraph.rowPropertyPlaceholder),
                label: L10n.EvidenceGraph.rowPropertyAccessibility(subject: subject),
                emptyLine: { _ in L10n.string(L10n.EvidenceGraph.rowNoPropertyMatches) }
            )
            made.options = controller.propertyOptions()
            made.markedValues = controller.sheetPropertyIDs()
            if controller.hasProperty { made.text = controller.propertyLabel }
            made.onPick = { [weak self] option, _ in self?.controller.choose(propertyID: option.value) }
            made.onTextChange = { [weak self] _ in self?.controller.clearError() }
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
                made.onPick = { [weak self, weak made] option, source in
                    guard let self else { return }
                    if option.value == Self.newTermValue {
                        controller.beginNewTerm(label: made?.text ?? "")
                    } else {
                        controller.chooseTerm(id: option.value)
                        submitIfReturn(source)
                    }
                }
                made.onTextChange = { [weak self] _ in self?.controller.clearPickedValue() }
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
                made.onPick = { [weak self] option, source in
                    guard let self else { return }
                    controller.chooseBoolean(option.value == "yes")
                    submitIfReturn(source)
                }
                made.onTextChange = { [weak self] _ in self?.controller.clearPickedValue() }
                if let held = values.valueFields.valueBoolean { made.text = PropertyValueType.booleanText(held) }
            case .sheet, nil:
                // The sheet edits the value: the row has no control and takes no focus.
                break
            }
        }
        syncCheckbox()
        if window != nil, !controller.isInSheet { focusControl() }
    }

    /// A Return that took a highlighted row fills the field and then submits; a Tab or a click only fills.
    private func submitIfReturn(_ source: GraphCanvasPickSource) {
        guard source == .submit else { return }
        Task { await controller.handle(.submit) }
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

    private func makeCheckbox(at frame: CGRect) -> GraphCanvasCheckboxView {
        let made = GraphCanvasCheckboxView(
            isOn: controller.isNegative, label: L10n.string(L10n.EvidenceGraph.rowNegative),
            style: EvidenceCardOpenRowLayout.negativeStyle,
            accessibilityHelp: L10n.string(L10n.EvidenceGraph.rowNegativeHelp)
        )
        made.frame.origin = frame.origin
        made.onChange = { [weak self] on in self?.controller.setNegative(on) }
        made.onCommand = { [weak self] command in
            guard let self else { return }
            Task { await self.controller.handle(command) }
        }
        checkbox = made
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
                let kept = controller.draft.value?.values.valueFields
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
