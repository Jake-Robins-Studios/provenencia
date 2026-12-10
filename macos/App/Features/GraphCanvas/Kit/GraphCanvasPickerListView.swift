import AppKit
import SwiftUI

/// How a picker's floating list looks and hangs: `.standard` is the design system's popup list;
/// a card passes its own (a kind-tinted drawer hanging from the open row).
struct GraphCanvasPickerListStyle: Equatable {
    var fill: Color
    /// The colour of the list's edge line, 1 pt.
    var edge: Color
    /// The fill of the highlighted row.
    var highlightFill: Color
    /// The colour of a 2 pt bar at the highlighted row's leading edge; nil draws none.
    var highlightBar: Color?
    /// Space kept clear on each side of the list's anchor: the list is narrower by twice it.
    var inset: CGFloat
    /// The top edge is open (no line, square corners): the list hangs from what it opens under.
    var opensFromTop: Bool

    static let standard = GraphCanvasPickerListStyle(
        fill: PVColor.surfaceCard, edge: PVColor.borderDefault, highlightFill: PVColor.surfaceSelected,
        highlightBar: nil, inset: 0, opensFromTop: false
    )

    /// A drawer in a kind's colours, with the kind's ink as the highlighted row's bar.
    static func drawer(_ kind: PVKindColors) -> GraphCanvasPickerListStyle {
        GraphCanvasPickerListStyle(
            fill: kind.tint, edge: kind.line, highlightFill: kind.chip, highlightBar: kind.ink,
            inset: 12, opensFromTop: true
        )
    }
}

/// The floating list of a canvas picker, hand-painted: only the rows in view (at most
/// ``GraphCanvasPickerListLayout/maxVisibleRows``) are drawn, so 300 options cost eight rows.
///
/// It takes values and reports pointer events; the picker view owns what they mean. The panel
/// that holds it never becomes key, so it tracks the pointer itself and takes the first click.
/// Its look is its ``GraphCanvasPickerListStyle``.
final class GraphCanvasPickerListView: NSView {
    private let font: NSFont
    private let style: GraphCanvasPickerListStyle
    private var rows: [PVComboBoxOption] = []
    private var highlighted: Int?
    private var firstVisible = 0
    private var query = ""
    private var emptyLine: String?
    private var layout: GraphCanvasPickerListLayout?
    /// Wheel travel not yet worth a row, in points.
    private var scrollRemainder: CGFloat = 0

    /// Points of wheel travel per row, and what one line of a coarse wheel counts for.
    private static let pointsPerRow: CGFloat = 10

    /// The line drawn when nothing matches, nil while rows show. For tests.
    var shownEmptyLine: String? { rows.isEmpty ? emptyLine : nil }

    /// The pointer is over this row (an index into the picker's matches).
    var onHover: ((Int) -> Void)?
    /// An enabled row was clicked (an index into the picker's matches).
    var onPick: ((Int) -> Void)?
    /// The wheel moved the list by this many rows; negative is toward the first row.
    var onScroll: ((Int) -> Void)?

    init(font: NSFont, style: GraphCanvasPickerListStyle = .standard) {
        self.font = font
        self.style = style
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.list)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    /// Shows `rows` from `firstVisible` with `highlighted` active, or `emptyLine` when there are
    /// none; `query` is marked in each label.
    func show(
        rows: [PVComboBoxOption], highlighted: Int?, firstVisible: Int, query: String,
        emptyLine: String?, layout: GraphCanvasPickerListLayout
    ) {
        self.rows = rows
        self.highlighted = highlighted
        self.firstVisible = firstVisible
        self.query = query
        self.emptyLine = emptyLine
        self.layout = layout
        needsDisplay = true
    }

    // MARK: Painting

    override func draw(_ dirtyRect: NSRect) {
        guard let layout else { return }
        let painter = PVPainter()
        // An open top edge is drawn past the list's top and clipped away.
        let shape = style.opensFromTop
            ? CGRect(x: 0, y: -PVRadius.md, width: bounds.width, height: bounds.height + PVRadius.md)
            : bounds
        painter.beginClip(bounds, radius: 0)
        painter.fillRound(shape, radius: PVRadius.md, style.fill)
        painter.endClip()
        if rows.isEmpty {
            if let emptyLine {
                painter.text(
                    emptyLine, in: layout.textRect(slot: 0), font: italic(font),
                    color: PVColor.textMuted, lines: 1
                )
            }
        } else {
            for slot in 0..<min(layout.shownRows, rows.count - firstVisible) {
                drawRow(rows[firstVisible + slot], slot: slot, index: firstVisible + slot, layout: layout, painter)
            }
        }
        painter.beginClip(bounds, radius: 0)
        painter.strokeRound(shape.insetBy(dx: 0.5, dy: 0.5), radius: PVRadius.md, style.edge, width: 1)
        painter.endClip()
    }

    private func drawRow(
        _ option: PVComboBoxOption, slot: Int, index: Int, layout: GraphCanvasPickerListLayout,
        _ painter: PVPainter
    ) {
        if index == highlighted {
            let row = layout.rowRect(slot: slot)
            painter.fill(row, style.highlightFill)
            if let bar = style.highlightBar {
                painter.fill(CGRect(x: row.minX, y: row.minY, width: 2, height: row.height), bar)
            }
        }
        let text = layout.textRect(slot: slot)
        let opacity = option.isDisabled ? 0.42 : 1
        painter.text(option.label, in: text, font: font, color: PVColor.textPrimary.opacity(opacity), lines: 1)
        guard let mark = GraphCanvasPickerListLayout.markRect(label: option.label, query: query, font: font, in: text)
        else { return }
        painter.beginClip(mark, radius: 0)
        painter.fill(mark, PVColor.markBackground.opacity(opacity))
        painter.text(option.label, in: text, font: font, color: PVColor.markForeground.opacity(opacity), lines: 1)
        painter.endClip()
    }

    private func italic(_ font: NSFont) -> NSFont {
        NSFontManager.shared.convert(font, toHaveTrait: .italicFontMask)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    // MARK: Pointer

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.acceptsMouseMovedEvents = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        addTrackingArea(NSTrackingArea(
            rect: .zero, options: [.mouseMoved, .activeAlways, .inVisibleRect], owner: self, userInfo: nil
        ))
    }

    /// The matches index under the event, or nil off the rows.
    private func row(under event: NSEvent) -> Int? {
        guard let layout, let slot = layout.slot(at: convert(event.locationInWindow, from: nil)) else { return nil }
        let index = firstVisible + slot
        return rows.indices.contains(index) ? index : nil
    }

    override func mouseMoved(with event: NSEvent) {
        if let index = row(under: event), !rows[index].isDisabled { onHover?(index) }
    }

    override func mouseDown(with event: NSEvent) {
        if let index = row(under: event), !rows[index].isDisabled { onPick?(index) }
    }

    /// One row per ten points of travel, keeping the remainder. A positive delta moves the list
    /// toward its first row, as an `NSScrollView`'s content moves.
    override func scrollWheel(with event: NSEvent) {
        let delta = event.hasPreciseScrollingDeltas
            ? event.scrollingDeltaY : event.scrollingDeltaY * Self.pointsPerRow
        scrollRemainder += delta
        let whole = (scrollRemainder / Self.pointsPerRow).rounded(.towardZero)
        guard whole != 0 else { return }
        scrollRemainder -= whole * Self.pointsPerRow
        onScroll?(-Int(whole))
    }
}
