import AppKit
import SwiftUI

/// How a canvas message panel looks and hangs: the drawer shell a picker's list shares
/// (``GraphCanvasDrawerStyle``) and the colour of its words.
struct GraphCanvasMessagePanelStyle: Equatable {
    var shell: GraphCanvasDrawerStyle
    var text: Color

    static let standard = GraphCanvasMessagePanelStyle(shell: .standard, text: PVColor.textPrimary)

    /// An error under a card's open row: the drawer's kind tint, with danger for its line and words.
    static func drawer(_ kind: PVKindColors) -> GraphCanvasMessagePanelStyle {
        GraphCanvasMessagePanelStyle(shell: .drawer(kind, edge: PVColor.danger), text: PVColor.danger)
    }
}

/// A message that floats under a view, off the card that shows it, so the view keeps its height:
/// the error under a card's open row. It hangs in its own child panel as a picker's list does,
/// framed under ``anchorRect`` (the anchor's bounds by default) and following the window.
/// `message` nil hides it. The panel never takes key, so the control behind keeps its keys.
@MainActor
final class GraphCanvasMessagePanel {
    private static let font = PVFont.nsBody(size: 12)
    private static let padding = EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10)

    private let anchor: NSView
    private let style: GraphCanvasMessagePanelStyle
    private let host: PVPopupWindowHost
    private let content: GraphCanvasMessagePanelView

    /// The rect, in the anchor's coordinates, the panel hangs from; nil is the anchor's bounds.
    var anchorRect: (() -> CGRect)? {
        didSet { sync() }
    }

    /// The words shown; nil hides the panel.
    var message: String? {
        didSet {
            guard message != oldValue else { return }
            content.message = message
            sync()
        }
    }

    init(anchor: NSView, style: GraphCanvasMessagePanelStyle = .standard) {
        self.anchor = anchor
        self.style = style
        content = GraphCanvasMessagePanelView(style: style, font: Self.font, padding: Self.padding)
        host = PVPopupWindowHost(hasShadow: style.shell.hasShadow, content: content)
        host.anchor = anchor
        host.onFollow = { [weak self] in self?.sync() }
    }

    /// The panel's frame on screen while it shows, nil otherwise.
    var frameOnScreen: CGRect? { host.frame }

    /// Hides the panel and drops its window, for when the anchor leaves its window.
    func tearDown() {
        host.tearDown()
    }

    /// Frames, shows or hides the panel for the current message and anchor.
    func sync() {
        guard let message, !message.isEmpty, anchor.window != nil else {
            host.hide()
            return
        }
        let rect = anchorRect?() ?? anchor.bounds
        let textWidth = rect.width - 2 * style.shell.inset - Self.padding.leading - Self.padding.trailing
        let height = ceil(
            PVTextMetrics.textHeight(message, width: textWidth, font: Self.font, maxLines: 3)
                + Self.padding.top + Self.padding.bottom
        )
        guard let frame = style.shell.screenFrame(
            hangingFrom: rect, in: anchor, anchor: anchor, contentHeight: height
        ) else { return }
        content.setFrameSize(frame.size)
        if host.isShown {
            host.setFrame(frame)
        } else {
            host.show(at: frame)
        }
        content.needsDisplay = true
    }
}

/// The panel's painted content: the style's fill and edge, and the message.
private final class GraphCanvasMessagePanelView: NSView {
    private let style: GraphCanvasMessagePanelStyle
    private let font: NSFont
    private let padding: EdgeInsets

    var message: String? {
        didSet {
            setAccessibilityLabel(message)
            needsDisplay = true
        }
    }

    init(style: GraphCanvasMessagePanelStyle, font: NSFont, padding: EdgeInsets) {
        self.style = style
        self.font = font
        self.padding = padding
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        style.shell.fillShell(in: bounds, painter: painter)
        style.shell.strokeShell(in: bounds, painter: painter)
        guard let message else { return }
        painter.text(
            message,
            in: CGRect(
                x: padding.leading, y: padding.top,
                width: bounds.width - padding.leading - padding.trailing,
                height: bounds.height - padding.top - padding.bottom
            ),
            font: font, color: style.text, lines: 3
        )
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}
