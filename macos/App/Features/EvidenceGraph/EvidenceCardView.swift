import AppKit
import SwiftUI

/// Subject and bridge cards drawn in AppKit.
///
/// The canvas hosts one of these per card. It lays the card out once, from its
/// content (``EvidenceCardShape``), and paints that layout; the layout's hit map is
/// what edges and the pointer read, so a wrapped title or value moves its band
/// with the paint. The placement preview is this view built with ``init(ghostOf:)``.
final class EvidenceCardView: GraphCanvasItemView {
    private(set) var layout: EvidenceCardLayout
    private var shape: EvidenceCardShape
    private var card: EvidenceCanvasCard
    private let isGhost: Bool
    private let actions: (EvidenceCanvasCard) -> [NSAccessibilityCustomAction]
    private let record: (EvidenceCardLayout, String) -> Void
    private var loads: [String: Task<Void, Never>] = [:]

    convenience init(card: EvidenceCanvasCard, actions: [NSAccessibilityCustomAction]) {
        self.init(card: card, actions: { _ in actions }, record: { _, _ in }, isGhost: false)
    }

    /// The card's view. `actions` names its VoiceOver actions for a model, and `record` receives
    /// its hit map when it is built and each time it adopts a new model while live.
    convenience init(
        card: EvidenceCanvasCard,
        actions: @escaping (EvidenceCanvasCard) -> [NSAccessibilityCustomAction],
        record: @escaping (EvidenceCardLayout, String) -> Void
    ) {
        self.init(card: card, actions: actions, record: record, isGhost: false)
    }

    /// The placement ghost: the same paint at 62% opacity, with no VoiceOver
    /// element and no actions.
    convenience init(ghostOf card: EvidenceCanvasCard) {
        self.init(card: card, actions: { _ in [] }, record: { _, _ in }, isGhost: true)
    }

    private init(
        card: EvidenceCanvasCard,
        actions: @escaping (EvidenceCanvasCard) -> [NSAccessibilityCustomAction],
        record: @escaping (EvidenceCardLayout, String) -> Void,
        isGhost: Bool
    ) {
        self.card = card
        self.isGhost = isGhost
        self.actions = actions
        self.record = record
        let shape = EvidenceCardShape(card: card)
        self.shape = shape
        self.layout = shape.hitMap
        super.init(contentSize: layout.size)
        if isGhost {
            setAccessibilityElement(false)
        } else {
            setAccessibilityElement(true)
            setAccessibilityRole(.group)
            let prefix = card.isBridge ? "evidenceGraph.bridge." : "evidenceGraph.subject."
            setAccessibilityIdentifier(prefix + card.id)
            applyAccessibility()
            record(layout, card.id)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Takes `card` as this view's model: its shape, hit map, spoken label, selected state and actions.
    private func apply(card: EvidenceCanvasCard) {
        self.card = card
        shape = EvidenceCardShape(card: card)
        layout = shape.hitMap
        applyAccessibility()
        record(layout, card.id)
        loadMissingLikenesses()
    }

    private func applyAccessibility() {
        guard !isGhost else { return }
        let rows = shape.rows.map(\.part.spoken).joined(separator: ". ")
        let label = [card.text.accessibilityLabel, rows].filter { !$0.isEmpty }.joined(separator: ". ")
        setAccessibilityLabel(label)
        setAccessibilityCustomActions(actions(card))
        setAccessibilitySelected(card.state.isSelected || card.state.isActivated || card.state.isConnectingFrom)
    }

    /// A card takes a new model while live, so its open row grows and shrinks the card
    /// and the cursor stays in the row's control.
    override func adoptLive(model: any Equatable) -> Bool {
        guard !isGhost, let next = model as? EvidenceCanvasCard else { return false }
        apply(card: next)
        adopt(contentSize: layout.size)
        placeLive()
        return true
    }

    /// The row's control takes the cursor when it is first hosted; a later push of the card (a hover,
    /// a cleared error, a save's start) leaves it where it is.
    override func didHostLive() {
        placeLive()
        (liveContent as? EvidenceCardLiveRowView)?.focusControl()
    }

    /// Frames the live row's controls at the open row's slots.
    private func placeLive() {
        guard let live = liveContent as? EvidenceCardLiveRowView, let open = shape.openRow else { return }
        live.place(open)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            loads.values.forEach { $0.cancel() }
            loads = [:]
        } else {
            loadMissingLikenesses()
        }
    }

    /// One decode per missing likeness image, calling `invalidatePaint()` when
    /// it lands. A ghost, and a card with no project folder, paint the
    /// placeholder only.
    private func loadMissingLikenesses() {
        guard !isGhost, !card.projectDir.isEmpty else { return }
        let projectDir = card.projectDir
        for relPath in likenessRelPaths where loads[relPath] == nil {
            guard ThumbnailCache.shared.cachedImage(projectDir: projectDir, relPath: relPath) == nil else { continue }
            loads[relPath] = Task { @MainActor [weak self] in
                _ = await ThumbnailCache.shared.image(projectDir: projectDir, relPath: relPath)
                guard !Task.isCancelled else { return }
                self?.invalidatePaint()
            }
        }
    }

    override func paint() {
        let alpha: CGFloat = {
            if isGhost { return 0.62 }
            if card.state.isDragging { return 0.92 }
            if case .subject(let placed) = card.placed, !placed.isCited { return 0.76 }
            return 1
        }()
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current?.cgContext.setAlpha(alpha)
        let painter = PVPainter()
        switch (shape, card.placed) {
        case (.subject(let layout), .subject(let placed)):
            Self.paintSubject(layout, placed: placed, card: card, painter: painter)
        case (.bridge(let layout), .bridge(let placed)):
            Self.paintBridge(layout, placed: placed, card: card, painter: painter)
        case (.subject, .bridge), (.bridge, .subject):
            break
        }
        NSGraphicsContext.restoreGraphicsState()
        // After the alpha is restored, so an uncited card's ring is as strong as a cited card's.
        paintFocus(painter)
    }

    /// The images of the card's likeness rows, in row order, then the saved picture the open row edits.
    private var likenessRelPaths: [String] {
        Self.likenessRelPaths(rows: shape.rows, open: card.state.openRow)
    }

    static func likenessRelPaths(
        rows: [EvidenceCardPlaced<EvidenceCardRowLayout>], open: EvidenceCardOpenRow?
    ) -> [String] {
        var paths = rows.compactMap { row -> String? in
            if case .likeness(let relPath, _) = row.part.value { relPath } else { nil }
        }
        if case .likeness(let relPath)? = open?.savedValue { paths.append(relPath) }
        return paths
    }
}

// MARK: - Painter

extension PVPainter {
    /// The conflict bracket beside a run of rows that disagree: 2 pt, with a tick at each end.
    func bracket(_ rect: CGRect) {
        let x = rect.minX + 6
        let top = rect.minY + 8
        let bottom = rect.maxY - 8
        let path = NSBezierPath()
        path.move(to: NSPoint(x: x + 5, y: top))
        path.line(to: NSPoint(x: x, y: top))
        path.line(to: NSPoint(x: x, y: bottom))
        path.line(to: NSPoint(x: x + 5, y: bottom))
        path.lineWidth = 2
        path.lineCapStyle = .butt
        path.lineJoinStyle = .miter
        Self.color(PVColor.warning).setStroke()
        path.stroke()
    }
}

// MARK: - Paint

private extension EvidenceCardView {
    /// The keyboard's ring (CD-25): the kit's `GraphCanvasFocusRing`, stroked 3 pt (the board draws 2 pt;
    /// the 3 pt stays, user 2026-12-17), around the card 2 pt clear of its own ring, or inside the
    /// focused part's region. A ghost has none.
    func paintFocus(_ painter: PVPainter) {
        guard !isGhost, let mark = card.state.focus else { return }
        switch mark {
        case .card:
            let gap = Self.outerRingWidth(for: card) + 2
            let around = CGRect(origin: .zero, size: layout.size).insetBy(dx: -gap, dy: -gap)
            GraphCanvasFocusRing(around: around, cornerRadius: PVRadius.md + gap).paint(painter)
        case .part(let id):
            guard let region = layout.regions[id] else { return }
            GraphCanvasFocusRing(around: region.insetBy(dx: 3, dy: 3), cornerRadius: 3).paint(painter)
        }
    }

    /// The width of the ring a card paints against its edge: a Subject's is 2 pt live and 1 pt
    /// selected, opened, connecting or dragging; a connection's is 2 pt when selected, opened, dragged or
    /// live; none at rest. The focus ring sits outside it, so the shell and the focus read this one.
    static func outerRingWidth(for card: EvidenceCanvasCard) -> CGFloat {
        let state = card.state
        switch card.placed {
        case .subject:
            if state.isLive { return 2 }
            return state.isSelected || state.isActivated || state.isConnectingFrom || state.isDragging ? 1 : 0
        case .bridge:
            return state.isSelected || state.isActivated || state.isDragging || state.isLive ? 2 : 0
        }
    }

    static func paintSubject(
        _ layout: EvidenceSubjectCardLayout,
        placed: EvidenceGraphPlacedSubject,
        card: EvidenceCanvasCard,
        painter: PVPainter
    ) {
        let style = PVKindColors(typeKey: placed.kind.rawValue)
        let state = card.state
        let ring = outerRingWidth(for: card)
        let selected = ring > 0

        paintSubjectShell(
            placed: placed, style: style, selected: selected, live: state.isLive, dragging: state.isDragging,
            ring: ring,
            width: layout.size.width, height: layout.size.height, painter: painter
        )
        let cardRect = CGRect(origin: .zero, size: layout.size)
        painter.beginClip(cardRect, radius: PVRadius.md)
        paintHeader(
            layout.header,
            chipFill: style.chip, chipInk: style.ink,
            chipLine: placed.isCited ? style.line : PVColor.borderDefault,
            mark: placed.kind.markKey, citedChip: placed.isCited, titleCited: placed.isCited,
            deleteHovered: state.hoveredActionID == EvidenceSubjectCard.deleteActionID,
            painter: painter
        )
        // Over the card's fill, so the line reads at full strength.
        if let line = layout.connectingLine {
            painter.text(
                L10n.string(L10n.EvidenceGraph.connectingFrom),
                in: line, font: EvidenceCardFonts.connecting, color: PVColor.accent, lines: 1
            )
        } else if let description = layout.description {
            painter.text(
                description.text, in: description.rect,
                font: EvidenceCardFonts.description, color: PVColor.textSecondary, lines: 3
            )
        }
        // The line color behind the rows, Add property and the footer's top, so
        // every 1pt gap between them reads as a hairline, as the board stacks them.
        if let fill = layout.stackFill { painter.fill(fill, style.line) }
        paintRows(
            layout.slots, observations: placed.isCited ? placed.observations : [],
            tint: style.tint, chip: style.chip, ink: style.ink, hovered: state.hoveredActionID,
            targeted: state.targetedActionID,
            projectDir: card.projectDir, cardinalityByKey: card.cardinalityByKey, painter: painter
        )
        if let open = state.openRow, let row = layout.openRow {
            paintOpenRow(row, open: open, style: style, projectDir: card.projectDir, painter: painter)
        } else if let add = layout.add, let row = add.part.addRow {
            paintAdd(
                EvidenceCardPlaced(origin: add.origin, part: row), availability: state.availability,
                hovered: state.hoveredActionID == EvidenceSubjectCard.addPropertyActionID,
                tint: style.tint, chip: style.chip, ink: style.ink, painter: painter
            )
        }
        if let rule = layout.footerRule { painter.fill(rule, style.line) }
        paintFooter(
            layout.footer, placed: placed, style: style,
            hovered: state.hoveredActionID, pressed: state.pressedActionID, orders: card.nameOrders, painter: painter
        )
        strokeCard(
            cardRect,
            color: selected || state.isLive ? style.ink : (placed.isCited ? style.line : PVColor.borderDefault),
            width: 1,
            dash: (placed.isCited || selected || state.isLive) ? [] : PVStroke.dashPattern,
            painter: painter
        )
        painter.endClip()
    }

    /// The open row: a deeper tint between 2 pt rules in the kind's ink (danger with an error), the
    /// Property's name over the value field, and the error mark or "Saving" at the trailing end. The
    /// control itself is live, over this paint. While the sheet edits the value there is no control:
    /// the field reads the saved value of an edit (a picture's image as a muted tile), or that the
    /// value is in the sheet.
    static func paintOpenRow(
        _ placed: EvidenceCardPlaced<EvidenceCardOpenRowLayout>,
        open: EvidenceCardOpenRow,
        style: PVKindColors,
        projectDir: String,
        painter: PVPainter
    ) {
        let row = placed.part
        let hasError = open.error != nil
        painter.fill(placed.frame(row.rect), style.chip)
        let ruleColor: Color = hasError ? PVColor.danger : style.ink
        for rule in row.rules { painter.fill(placed.frame(rule), ruleColor) }
        if open.step == .value {
            painter.text(
                open.propertyLabel, in: placed.frame(row.title),
                font: EvidenceCardFonts.rowLabel, color: style.ink, lines: 1, kern: EvidenceCardFonts.rowLabelKern, uppercased: true
            )
        }
        if open.inSheet {
            switch open.savedValue {
            case .text(let saved)?:
                painter.text(
                    saved, in: placed.frame(row.field), font: EvidenceCardFonts.value, color: PVColor.textMuted, lines: 1
                )
            case .likeness(let relPath)?:
                if let tile = row.tile {
                    // Muted: the row is being edited, so its old picture reads as the past value.
                    NSGraphicsContext.saveGraphicsState()
                    NSGraphicsContext.current?.cgContext.setAlpha(0.55)
                    painter.tile(
                        ThumbnailCache.shared.cachedImage(projectDir: projectDir, relPath: relPath),
                        in: placed.frame(tile), radius: 4
                    )
                    NSGraphicsContext.restoreGraphicsState()
                }
            case nil:
                painter.text(
                    L10n.string(L10n.EvidenceGraph.rowInSheet), in: placed.frame(row.field),
                    font: PVFont.nsBody(size: 13, italic: true), color: PVColor.textFaint, lines: 1
                )
            }
        }
        if hasError {
            painter.symbol(PVSymbol.danger, in: placed.frame(row.errorIcon), PVColor.danger)
        } else if open.isSaving {
            painter.text(
                L10n.string(L10n.EvidenceGraph.rowSaving),
                in: placed.frame(row.status),
                font: EvidenceCardFonts.rowLabel, color: PVColor.textMuted, lines: 1, kern: EvidenceCardFonts.rowLabelKern, uppercased: true
            )
        }
    }

    static func paintBridge(
        _ layout: EvidenceBridgeCardLayout,
        placed: EvidenceGraphPlacedBridge,
        card: EvidenceCanvasCard,
        painter: PVPainter
    ) {
        let state = card.state
        let ring = outerRingWidth(for: card)
        let selected = ring > 0
        let rect = CGRect(origin: .zero, size: layout.size)
        if ring > 0 {
            painter.fillRound(rect.insetBy(dx: -ring, dy: -ring), radius: PVRadius.md + ring / 2, PVColor.graphRing)
        }
        painter.fillRound(
            rect, radius: PVRadius.md, PVColor.surfaceCard,
            shadow: cardShadow(selected: selected, live: state.isLive, dragging: state.isDragging, restingAlpha: placed.isCited ? 0.08 : 0.06, restingBlur: 4, restingY: 1)
        )
        painter.beginClip(rect, radius: PVRadius.md)
        paintHeader(
            layout.header,
            chipFill: PVColor.surfaceSunken, chipInk: PVColor.textMuted, chipLine: PVColor.borderSubtle,
            mark: placed.kind.markKey, citedChip: true, titleCited: placed.isCited,
            deleteHovered: state.hoveredActionID == EvidenceBridgeCard.deleteActionID,
            painter: painter
        )
        // The targeted sentence (its menu is open) paints nothing of its own: the menu says what was
        // clicked (user, 2026-12-12).
        painter.text(
            layout.body.text, in: layout.body.rect,
            font: EvidenceCardFonts.bridgeBody(cited: placed.isCited),
            color: placed.isCited ? PVColor.textPrimary : PVColor.textMuted, lines: 3
        )
        // Behind the rows and the gap above Add property, so each reads as a hairline.
        if let fill = layout.stackFill { painter.fill(fill, PVKindColors.bridge.line) }
        let style = PVKindColors.bridge
        paintRows(
            layout.slots,
            observations: placed.isCited ? EvidenceBridgeCard.extraObservations(for: placed) : [],
            tint: style.tint, chip: style.chip, ink: style.ink,
            hovered: state.hoveredActionID, targeted: state.targetedActionID, projectDir: card.projectDir,
            cardinalityByKey: card.cardinalityByKey, painter: painter
        )
        if let open = state.openRow, let row = layout.openRow {
            paintOpenRow(row, open: open, style: style, projectDir: card.projectDir, painter: painter)
        } else if let add = layout.add, let row = add.part.addRow {
            paintAdd(
                EvidenceCardPlaced(origin: add.origin, part: row), availability: state.availability,
                hovered: state.hoveredActionID == EvidenceSubjectCard.addPropertyActionID,
                tint: style.tint, chip: style.chip, ink: style.ink, painter: painter
            )
        }
        strokeCard(
            rect,
            color: selected ? PVColor.accent : PVColor.borderSubtle,
            width: 1,
            painter: painter
        )
        painter.endClip()
    }

    static func paintSubjectShell(
        placed: EvidenceGraphPlacedSubject,
        style: PVKindColors,
        selected: Bool,
        live: Bool,
        dragging: Bool,
        ring: CGFloat,
        width: CGFloat,
        height: CGFloat,
        painter: PVPainter
    ) {
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        // The kind's ink ring: its width is `outerRingWidth(for:)`, the focus ring's gap reads the same.
        if ring > 0 {
            painter.fillRound(rect.insetBy(dx: -ring, dy: -ring), radius: PVRadius.md + ring, style.ink.opacity(0.32))
        }
        painter.fillRound(
            rect, radius: PVRadius.md, placed.isCited ? style.tint : PVColor.surfaceCard,
            shadow: cardShadow(selected: selected, live: live, dragging: dragging, restingAlpha: placed.isCited ? 0.06 : 0, restingBlur: 6, restingY: 2)
        )
        if !placed.isCited { painter.fillRound(rect, radius: PVRadius.md, style.tint.opacity(0.38)) }
    }

    /// Resting, selected (medium) and live (large) shadows; a dragged card's own.
    static func cardShadow(
        selected: Bool,
        live: Bool,
        dragging: Bool,
        restingAlpha: CGFloat,
        restingBlur: CGFloat,
        restingY: CGFloat
    ) -> PVShadowLayer? {
        if dragging { return PVShadowLayer(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 4) }
        if live { return PVShadowLayer(color: Color.black.opacity(0.16), radius: 16, x: 0, y: 6) }
        if selected { return PVShadowLayer(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 3) }
        if restingAlpha <= 0 { return nil }
        return PVShadowLayer(color: Color.black.opacity(restingAlpha), radius: restingBlur, x: 0, y: restingY)
    }

    /// Inside stroke, drawn after the body so rows and the footer do not cover
    /// it. A centered stroke sat on the halo and only survived across the title.
    static func strokeCard(
        _ rect: CGRect,
        color: Color,
        width: CGFloat,
        dash: [CGFloat] = [],
        painter: PVPainter
    ) {
        let inset = width / 2
        painter.strokeRound(
            rect.insetBy(dx: inset, dy: inset),
            radius: max(PVRadius.md - inset, 0),
            color,
            width: width,
            dash: dash
        )
    }

    static func paintHeader(
        _ placed: EvidenceCardPlaced<EvidenceCardHeaderLayout>,
        chipFill: Color,
        chipInk: Color,
        chipLine: Color,
        mark: PVMarkKey,
        citedChip: Bool,
        titleCited: Bool,
        deleteHovered: Bool,
        painter: PVPainter
    ) {
        let header = placed.part
        let style = header.style
        let chipRect = placed.frame(header.chip)
        let radius: CGFloat = style.chipSize > 24 ? 4 : 3
        painter.fillRound(chipRect, radius: radius, chipFill)
        painter.strokeRound(chipRect, radius: radius, chipLine, width: 1, dash: citedChip ? [] : [3, 2])
        painter.mark(mark, in: placed.frame(header.mark), chipInk)
        let typeFont = EvidenceCardFonts.typeLine(size: style.typeSize)
        if let title = header.title {
            painter.text(
                title.text, in: placed.frame(title.rect),
                font: EvidenceCardFonts.title(size: style.titleSize),
                color: titleCited ? PVColor.textPrimary : PVColor.textSecondary, lines: 2
            )
            painter.text(
                header.typeLine.text, in: placed.frame(header.typeLine.rect),
                font: typeFont, color: chipInk, lines: 1, kern: style.typeKern, uppercased: true
            )
        } else {
            painter.text(
                header.typeLine.text, in: placed.frame(header.typeLine.rect),
                font: typeFont, color: PVColor.textMuted, lines: 1, kern: style.typeKern, uppercased: true
            )
        }
        if let editIcon = header.editIcon {
            painter.symbol(PVSymbol.penLine, in: placed.frame(editIcon), PVColor.textMuted)
        }
        painter.symbol(PVSymbol.trash, in: placed.frame(header.deleteIcon), deleteHovered ? PVColor.danger : PVColor.textMuted)
    }

    /// The saved rows among `rows`, and the bracket over each competing run; an open row among them
    /// is painted by ``paintOpenRow(_:open:style:projectDir:painter:)`` and keeps its place in the run.
    /// The `targeted` row (its menu is open) reads as the hovered one does, with a 2 pt ring in `ink` inset
    /// from its edges instead of the leading bar.
    static func paintRows(
        _ rows: [EvidenceCardPlaced<EvidenceCardRowSlot>],
        observations: [CatalogObservation],
        tint: Color,
        chip: Color,
        ink: Color,
        hovered: String?,
        targeted: String?,
        projectDir: String,
        cardinalityByKey: [String: PropertyCardinality],
        painter: PVPainter
    ) {
        for slot in rows {
            guard let row = slot.part.saved else { continue }
            let placed = EvidenceCardPlaced(origin: slot.origin, part: row)
            let rect = placed.frame(row.rect)
            let actionID = EvidenceSubjectCard.editPropertyActionID(observationID: row.observationID)
            let isTargeted = targeted == actionID
            let hot = hovered == actionID || isTargeted
            painter.fill(rect, hot ? chip : tint)
            if isTargeted {
                painter.strokeRound(rect.insetBy(dx: 2, dy: 2), radius: 3, ink, width: 2)
            } else if hot {
                painter.fill(CGRect(x: 0, y: rect.minY, width: 2, height: rect.height), ink)
            }
            painter.text(
                row.label.text, in: placed.frame(row.label.rect),
                font: EvidenceCardFonts.rowLabel, color: PVColor.textMuted, lines: 1, kern: EvidenceCardFonts.rowLabelKern, uppercased: true
            )
            if let tag = row.negatedTag {
                let pill = placed.frame(tag.rect)
                painter.strokeRound(
                    pill.insetBy(dx: 0.5, dy: 0.5), radius: 3, PVColor.danger, width: 1
                )
                painter.text(
                    tag.text,
                    in: pill.insetBy(dx: EvidenceCardRowLayout.pillInsetX, dy: EvidenceCardRowLayout.pillInsetY),
                    font: EvidenceCardFonts.negatedTag, color: PVColor.danger, lines: 1,
                    kern: EvidenceCardRowLayout.negatedTagKern
                )
            }
            switch row.value {
            case .likeness(let relPath, let tile):
                let image = ThumbnailCache.shared.cachedImage(projectDir: projectDir, relPath: relPath)
                painter.tile(image, in: placed.frame(tile), radius: 4)
            case .text(let value):
                painter.text(
                    value.text, in: placed.frame(value.rect),
                    font: EvidenceCardFonts.value, color: PVColor.textPrimary, lines: 2
                )
            }
            if let note = row.conflictNote {
                painter.text(
                    note.text, in: placed.frame(note.rect),
                    font: EvidenceCardFonts.rowLabel, color: PVColor.warning, lines: 1, kern: EvidenceCardFonts.rowLabelKern, uppercased: true
                )
            }
        }
        for run in EvidenceCitedPropertyMarks.conflictRuns(in: observations, cardinalityByKey: cardinalityByKey) {
            guard rows.indices.contains(run.lowerBound), rows.indices.contains(run.upperBound - 1) else { continue }
            let start = rows[run.lowerBound]
            let end = rows[run.upperBound - 1]
            painter.bracket(CGRect(x: 0, y: start.origin.y, width: 20, height: end.origin.y + end.part.height - start.origin.y))
        }
    }

    static func paintAdd(
        _ placed: EvidenceCardPlaced<EvidenceCardAddRowLayout>,
        availability: EvidenceCiteAvailability,
        hovered: Bool,
        tint: Color,
        chip: Color,
        ink: Color,
        painter: PVPainter
    ) {
        let add = placed.part
        let rect = placed.frame(add.rect)
        let usable = availability != .unavailable
        let hot = hovered && usable
        if !add.isQuiet { painter.fill(rect, hot ? chip : tint) }
        if hot { painter.fill(CGRect(x: 0, y: rect.minY, width: 2, height: rect.height), ink) }
        let color: Color = usable ? (hovered ? PVColor.textPrimary : PVColor.textMuted) : PVColor.textFaint
        painter.symbol(PVSymbol.plus, in: placed.frame(add.icon), color)
        let words = availability == .needsCitation ? L10n.EvidenceGraph.addPropertyNeedsCitation : L10n.EvidenceGraph.addProperty
        painter.text(
            L10n.string(words),
            in: placed.frame(add.label),
            font: EvidenceCardFonts.add, color: color, lines: 1
        )
    }

    static func paintFooter(
        _ footer: EvidenceCardPlaced<EvidenceCardFooterLayout>,
        placed subject: EvidenceGraphPlacedSubject,
        style: PVKindColors,
        hovered: String?,
        pressed: String?,
        orders: NameFormatOrders,
        painter: PVPainter
    ) {
        let rect = footer.frame(footer.part.rect)
        painter.fill(rect, style.band)
        switch footer.part.content {
        case .promoted(let handleLocal, let hairline, let slotLocal, let refLocal, let nameLocal, let chevronLocal):
            guard let membership = subject.membership else { return }
            let handle = footer.frame(handleLocal)
            let slot = footer.frame(slotLocal)
            let down = pressed == EvidenceSubjectCard.openHandleActionID
            let hot = hovered == EvidenceSubjectCard.openHandleActionID
            if hot || down { painter.fill(handle, style.ink.opacity(down ? 0.18 : 0.10)) }
            painter.text(
                membership.entity.ref,
                in: footer.frame(refLocal),
                font: EvidenceCardFonts.footerRef, color: style.ink, lines: 1
            )
            let named = EvidenceCardFooterLayout.promotedName(for: subject, orders: orders)
            painter.text(
                named?.text ?? "",
                in: footer.frame(nameLocal),
                font: EvidenceCardFonts.footerName(italic: named?.italic ?? true), color: style.ink,
                lines: 1
            )
            painter.symbol(PVSymbol.chevronForward, in: footer.frame(chevronLocal), style.ink)
            painter.fill(footer.frame(hairline), style.line)
            let unpromoteDown = pressed == EvidenceSubjectCard.unpromoteActionID
            if unpromoteDown || hovered == EvidenceSubjectCard.unpromoteActionID {
                let side = PVControlSize.sm.height
                painter.fillRound(
                    CGRect(x: slot.midX - side / 2, y: slot.midY - side / 2, width: side, height: side),
                    radius: PVRadius.sm, style.ink.opacity(unpromoteDown ? 0.18 : 0.10)
                )
            }
            let glyph = PVControlSize.sm.iconGlyphSize
            painter.symbol(
                PVSymbol.unpromote,
                in: CGRect(x: slot.midX - glyph / 2, y: slot.midY - glyph / 2, width: glyph, height: glyph),
                style.ink
            )
        case .promote(let icon, let label):
            let hot = hovered == EvidenceSubjectCard.promoteActionID
                || pressed == EvidenceSubjectCard.promoteActionID
            if hot {
                painter.fill(rect, style.chip)
                painter.fill(CGRect(x: 0, y: rect.minY, width: 2, height: rect.height), style.ink)
            }
            painter.symbol(PVSymbol.promote, in: footer.frame(icon), style.ink)
            painter.text(
                L10n.string(L10n.EvidenceGraph.promote), in: footer.frame(label),
                font: EvidenceCardFonts.promote, color: style.ink, lines: 1
            )
        }
    }
}
