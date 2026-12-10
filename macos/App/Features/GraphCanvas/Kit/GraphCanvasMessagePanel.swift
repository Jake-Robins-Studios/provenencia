import AppKit
import SwiftUI

/// How a canvas message panel looks and hangs, as a list's style does
/// (``GraphCanvasPickerListStyle``).
struct GraphCanvasMessagePanelStyle: Equatable {
    var fill: Color
    /// The colour of the panel's edge line, 1 pt.
    var edge: Color
    var text: Color
    /// Space kept clear on each side of the anchor: the panel is narrower by twice it.
    var inset: CGFloat
    /// The top edge is open (no line, square corners): the panel hangs from what it opens under.
    var opensFromTop: Bool

    static let standard = GraphCanvasMessagePanelStyle(
        fill: PVColor.surfaceCard, edge: PVColor.borderDefault, text: PVColor.textPrimary,
        inset: 0, opensFromTop: false
    )

    /// An error under a card's open row: the drawer's kind tint, with danger for its line and words.
    static func drawer(_ kind: PVKindColors) -> GraphCanvasMessagePanelStyle {
        GraphCanvasMessagePanelStyle(
            fill: kind.tint, edge: PVColor.danger, text: PVColor.danger, inset: 12, opensFromTop: true
        )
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
        host = PVPopupWindowHost(hasShadow: true, content: content)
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
        guard let message, !message.isEmpty, let window = anchor.window else {
            host.hide()
            return
        }
        let rect = (anchorRect?() ?? anchor.bounds).insetBy(dx: style.inset, dy: 0)
        var onScreen = window.convertToScreen(anchor.convert(rect, to: nil))
        if style.opensFromTop { onScreen.origin.y += PVPopupListPlacement.gap }
        let textWidth = rect.width - Self.padding.leading - Self.padding.trailing
        let height = ceil(
            PVTextMetrics.textHeight(message, width: textWidth, font: Self.font, maxLines: 3)
                + Self.padding.top + Self.padding.bottom
        )
        guard let frame = PVPopupListPlacement.screenFrame(
            anchor: anchor, anchorRect: onScreen, width: rect.width, alignment: .leading,
            contentHeight: height, maxHeight: height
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
        let shape = style.opensFromTop
            ? CGRect(x: 0, y: -PVRadius.md, width: bounds.width, height: bounds.height + PVRadius.md)
            : bounds
        painter.beginClip(bounds, radius: 0)
        painter.fillRound(shape, radius: PVRadius.md, style.fill)
        painter.strokeRound(shape.insetBy(dx: 0.5, dy: 0.5), radius: PVRadius.md, style.edge, width: 1)
        painter.endClip()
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
