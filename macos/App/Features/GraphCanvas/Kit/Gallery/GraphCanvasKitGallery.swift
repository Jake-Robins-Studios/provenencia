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
