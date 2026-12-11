#if DEBUG
import AppKit
import SwiftUI

/// The Window menu's Debug-only entry that opens ``GraphCanvasKitGallery``.
struct GraphCanvasKitGalleryCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .windowList) {
            Button {
                openWindow(id: "canvasKitGallery")
            } label: {
                Text(verbatim: "Canvas Kit Gallery")
            }
        }
    }
}

/// Debug-only window that shows every canvas kit piece on its own, so the user
/// checks a piece before any card uses it. It needs no app environment; its
/// strings are verbatim because it never ships.
struct GraphCanvasKitGallery: View {
    private enum Appearance: String, CaseIterable, Identifiable {
        case system = "System"
        case light = "Light"
        case dark = "Dark"

        var id: String { rawValue }

        var scheme: ColorScheme? {
            switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
            }
        }
    }

    @State private var appearance = Appearance.system
    @State private var liveItem = GraphCanvasKitGalleryModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                section("Appearance") {
                    Picker(selection: $appearance) {
                        ForEach(Appearance.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                    } label: {
                        Text(verbatim: "Appearance")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 260)
                }
                section("Input") {
                    GraphCanvasKitGalleryInputs()
                        .frame(width: 560, height: 260)
                }
                section("Picker") {
                    GraphCanvasKitGalleryPicker()
                        .frame(width: 560, height: 80)
                }
                section("Open row pieces") {
                    GraphCanvasKitGalleryRowPieces()
                        .frame(width: 560, height: 150)
                }
                section("Checkbox") {
                    GraphCanvasKitGalleryCheckboxes()
                        .frame(width: 560, height: 60)
                }
                section("Focus ring") {
                    GraphCanvasKitGalleryRings()
                        .frame(width: 300, height: 240)
                }
                section("Live item") {
                    GraphCanvasKitGalleryCanvas(model: liveItem)
                        .frame(width: 700, height: 360)
                        .border(PVColor.borderDefault)
                    Text(verbatim: liveItem.isLive ? "Live: Test item" : "Live: none")
                        .font(PVFont.mono(size: PVTypeScale.caption))
                        .foregroundStyle(PVColor.textMuted)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(PVColor.surfaceRaised)
        .preferredColorScheme(appearance.scheme)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: title)
                .font(PVFont.display(size: 16))
                .foregroundStyle(PVColor.textPrimary)
            content()
        }
    }
}

// MARK: - Input section

/// Four inputs, each under a caption: empty, filled, text longer than its width, disabled.
private struct GraphCanvasKitGalleryInputs: NSViewRepresentable {
    func makeNSView(context: Context) -> GraphCanvasKitGalleryInputsView {
        GraphCanvasKitGalleryInputsView(frame: CGRect(x: 0, y: 0, width: 560, height: 260))
    }

    func updateNSView(_ nsView: GraphCanvasKitGalleryInputsView, context: Context) {}
}

private final class GraphCanvasKitGalleryInputsView: GraphCanvasLiveContentView {
    private static let font = PVFont.nsBody(size: 13)
    private static let captionFont = PVFont.nsMono(size: 11)
    private static let captionHeight: CGFloat = 16

    private struct Spec {
        var caption: String
        var width: CGFloat
        var text: String
        var placeholder: String
        var enabled = true
    }

    private static let specs = [
        Spec(caption: "Empty", width: 240, text: "", placeholder: "Placeholder"),
        Spec(caption: "Filled", width: 240, text: "Farmer", placeholder: ""),
        Spec(caption: "Long text in 120pt", width: 120, text: "Occupation of the head of household", placeholder: ""),
        Spec(caption: "Disabled", width: 240, text: "Farmer", placeholder: "", enabled: false),
    ]

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        var inputs: [GraphCanvasInputView] = []
        for (index, spec) in Self.specs.enumerated() {
            let layout = GraphCanvasInputLayout(width: spec.width, font: Self.font)
            let input = GraphCanvasInputView(
                layout: layout, font: Self.font, text: spec.text,
                placeholder: spec.placeholder, accessibilityLabel: spec.caption
            )
            input.isEnabled = spec.enabled
            input.frame.origin = CGPoint(x: 0, y: captionY(index) + Self.captionHeight)
            addSubview(input)
            if spec.enabled { inputs.append(input) }
        }
        stops = inputs.map(\.keyView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func captionY(_ index: Int) -> CGFloat {
        let height = GraphCanvasInputLayout(width: 240, font: Self.font).size.height
        return CGFloat(index) * (height + 26)
    }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        for (index, spec) in Self.specs.enumerated() {
            painter.text(
                spec.caption,
                in: CGRect(x: 0, y: captionY(index), width: bounds.width, height: Self.captionHeight),
                font: Self.captionFont, color: PVColor.textMuted, lines: 1
            )
        }
    }

    /// The captions label the inputs; they are not elements of their own.
    override func isAccessibilityElement() -> Bool { false }
}

// MARK: - Picker section

/// One picker over 300 options, with a caption that says what was picked.
private struct GraphCanvasKitGalleryPicker: NSViewRepresentable {
    func makeNSView(context: Context) -> GraphCanvasKitGalleryPickerView {
        GraphCanvasKitGalleryPickerView(frame: CGRect(x: 0, y: 0, width: 560, height: 80))
    }

    func updateNSView(_ nsView: GraphCanvasKitGalleryPickerView, context: Context) {}
}

private final class GraphCanvasKitGalleryPickerView: GraphCanvasLiveContentView {
    private static let font = PVFont.nsBody(size: 13)
    private static let captionFont = PVFont.nsMono(size: 11)
    private static let captionHeight: CGFloat = 16

    /// Eight properties, then "Item 9" to "Item 300" with subtexts; "Item 13" is disabled.
    private static let options: [PVComboBoxOption] = {
        let names = ["Occupation", "Residence", "Religion", "Education", "Birth", "Death", "Burial", "Marriage"]
        let named = names.map { PVComboBoxOption(value: $0.lowercased(), label: $0) }
        let items = (9...300).map {
            PVComboBoxOption(value: "item-\($0)", label: "Item \($0)", subtext: "item-\($0)", isDisabled: $0 == 13)
        }
        return named + items
    }()

    private let picker = GraphCanvasPickerView(
        width: 240, font: GraphCanvasKitGalleryPickerView.font, placeholder: "Property",
        accessibilityLabel: "Property", emptyLine: { "No match for \u{201C}\($0)\u{201D}" }
    )
    private var picked: String?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        picker.options = Self.options
        // Birth and Death end in the mark: a sheet follows picking them.
        picker.markedValues = ["birth", "death"]
        picker.frame.origin = CGPoint(x: 0, y: Self.captionHeight)
        picker.onPick = { [weak self] option, _ in
            self?.picked = option.label
            self?.needsDisplay = true
        }
        addSubview(picker)
        stops = [picker.keyView]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        painter.text(
            "Picker", in: CGRect(x: 0, y: 0, width: bounds.width, height: Self.captionHeight),
            font: Self.captionFont, color: PVColor.textMuted, lines: 1
        )
        painter.text(
            "Picked: \(picked ?? "none")",
            in: CGRect(
                x: 0, y: Self.captionHeight + picker.frame.height + 4, width: bounds.width, height: Self.captionHeight
            ),
            font: Self.captionFont, color: PVColor.textMuted, lines: 1
        )
    }

    override func isAccessibilityElement() -> Bool { false }
}

// MARK: - Open row pieces section

/// What a card's open row is made of: a flat input on its underline, a picker with a drawer list
/// and a pinned "New term…" option, and the message panel hanging under a row. The tint stands in
/// for a Person card's open row.
private struct GraphCanvasKitGalleryRowPieces: NSViewRepresentable {
    func makeNSView(context: Context) -> GraphCanvasKitGalleryRowPiecesView {
        GraphCanvasKitGalleryRowPiecesView(frame: CGRect(x: 0, y: 0, width: 560, height: 150))
    }

    func updateNSView(_ nsView: GraphCanvasKitGalleryRowPiecesView, context: Context) {}
}

private final class GraphCanvasKitGalleryRowPiecesView: GraphCanvasLiveContentView {
    private static let font = PVFont.nsDisplay(size: 13, weight: PVFontWeight.regular)
    private static let rowRect = CGRect(x: 0, y: 8, width: 280, height: 56)
    private let style = PVKindColors(typeKey: EvidencePrimaryKind.person.rawValue)

    private let input: GraphCanvasInputView
    private let picker: GraphCanvasPickerView
    private var panel: GraphCanvasMessagePanel!

    override init(frame frameRect: NSRect) {
        let layout = GraphCanvasInputLayout(width: 240, font: Self.font, style: .flat)
        input = GraphCanvasInputView(
            layout: layout, font: Self.font, text: "", placeholder: "Value", accessibilityLabel: "Value"
        )
        picker = GraphCanvasPickerView(
            width: 240, font: Self.font, placeholder: "Term", accessibilityLabel: "Term",
            style: .flat, listStyle: .drawer(PVKindColors(typeKey: EvidencePrimaryKind.person.rawValue)),
            emptyLine: { _ in "" }
        )
        super.init(frame: frameRect)
        input.frame.origin = CGPoint(x: 20, y: Self.rowRect.minY + 24)
        picker.frame.origin = CGPoint(x: 300, y: Self.rowRect.minY + 24)
        picker.options = ["Farmer", "Cooper", "Cordwainer", "Miller"].map { PVComboBoxOption(value: $0, label: $0) }
        picker.pinnedOption = PVComboBoxOption(value: "new-term", label: "New term…")
        picker.listAnchor = { [weak self] in
            guard let self else { return .zero }
            return picker.convert(CGRect(x: 280, y: Self.rowRect.minY, width: 280, height: Self.rowRect.height), from: self)
        }
        addSubview(input)
        addSubview(picker)
        stops = [input.keyView, picker.keyView]
        panel = GraphCanvasMessagePanel(anchor: self, style: .drawer(style))
        panel.anchorRect = { Self.rowRect }
        // A number the row would refuse shows its message under the row.
        input.onTextChange = { [weak self] text in
            self?.panel.message = text.isEmpty ? nil : "Enter a whole number for the integer value."
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil { panel.tearDown() }
    }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        for x in [CGFloat(0), 280] {
            let row = Self.rowRect.offsetBy(dx: x, dy: 0)
            painter.fill(row, style.chip)
            painter.fill(CGRect(x: row.minX, y: row.minY, width: row.width, height: 2), style.ink)
            painter.fill(CGRect(x: row.minX, y: row.maxY - 2, width: row.width, height: 2), style.ink)
        }
        painter.text(
            "Flat input: type to show the message panel. Flat picker: drawer list, pinned New term….",
            in: CGRect(x: 0, y: 110, width: bounds.width, height: 16),
            font: PVFont.nsMono(size: 11), color: PVColor.textMuted, lines: 1
        )
    }

    override func isAccessibilityElement() -> Bool { false }
}

// MARK: - Checkbox section

/// Four checkboxes: off, on, disabled (on) and focused, with a caption for the last change.
private struct GraphCanvasKitGalleryCheckboxes: NSViewRepresentable {
    func makeNSView(context: Context) -> GraphCanvasKitGalleryCheckboxesView {
        GraphCanvasKitGalleryCheckboxesView(frame: CGRect(x: 0, y: 0, width: 560, height: 60))
    }

    func updateNSView(_ nsView: GraphCanvasKitGalleryCheckboxesView, context: Context) {}
}

private final class GraphCanvasKitGalleryCheckboxesView: GraphCanvasLiveContentView {
    private static let captionFont = PVFont.nsMono(size: 11)
    private static let captionHeight: CGFloat = 16
    private static let columnWidth: CGFloat = 120

    private struct Spec {
        var caption: String
        var isOn: Bool
        var enabled = true
    }

    private static let specs = [
        Spec(caption: "Off", isOn: false),
        Spec(caption: "On", isOn: true),
        Spec(caption: "Disabled", isOn: true, enabled: false),
        Spec(caption: "Focused", isOn: false),
    ]

    private var lastChange: Bool?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        var checkboxes: [GraphCanvasCheckboxView] = []
        for (index, spec) in Self.specs.enumerated() {
            let checkbox = GraphCanvasCheckboxView(
                isOn: spec.isOn, label: "Negative", style: .standard, accessibilityHelp: "The record says this is not so"
            )
            checkbox.isEnabled = spec.enabled
            checkbox.frame.origin = CGPoint(x: CGFloat(index) * Self.columnWidth, y: Self.captionHeight)
            checkbox.onChange = { [weak self] value in
                self?.lastChange = value
                self?.needsDisplay = true
            }
            addSubview(checkbox)
            if spec.enabled { checkboxes.append(checkbox) }
        }
        stops = checkboxes
    }

    /// The last checkbox takes the cursor, so the ring shows.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { focus(stopAt: stops.count - 1) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        for (index, spec) in Self.specs.enumerated() {
            painter.text(
                spec.caption,
                in: CGRect(x: CGFloat(index) * Self.columnWidth, y: 0, width: Self.columnWidth, height: Self.captionHeight),
                font: Self.captionFont, color: PVColor.textMuted, lines: 1
            )
        }
        let last = lastChange.map { $0 ? "on" : "off" } ?? "none"
        painter.text(
            "Last change: \(last)",
            in: CGRect(
                x: 0, y: Self.captionHeight + GraphCanvasCheckboxLayout(label: "Negative", style: .standard).size.height + 4,
                width: bounds.width, height: Self.captionHeight
            ),
            font: Self.captionFont, color: PVColor.textMuted, lines: 1
        )
    }

    override func isAccessibilityElement() -> Bool { false }
}

// MARK: - Focus ring section

/// Three targets, each with its ring outside it.
private struct GraphCanvasKitGalleryRings: NSViewRepresentable {
    func makeNSView(context: Context) -> GraphCanvasKitGalleryRingsView {
        GraphCanvasKitGalleryRingsView(frame: CGRect(x: 0, y: 0, width: 300, height: 240))
    }

    func updateNSView(_ nsView: GraphCanvasKitGalleryRingsView, context: Context) {}
}

private final class GraphCanvasKitGalleryRingsView: NSView {
    private static let targets: [(rect: CGRect, radius: CGFloat)] = [
        (CGRect(x: 8, y: 8, width: 240, height: 30), PVRadius.sm),
        (CGRect(x: 8, y: 62, width: 220, height: 120), 10),
        (CGRect(x: 8, y: 206, width: 24, height: 24), 12),
    ]

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        for target in Self.targets {
            painter.strokeRound(target.rect.insetBy(dx: 0.5, dy: 0.5), radius: target.radius, PVColor.borderDefault, width: 1)
            GraphCanvasFocusRing(around: target.rect, cornerRadius: target.radius).paint(painter)
        }
    }

    override func isAccessibilityElement() -> Bool { false }
}
#endif
