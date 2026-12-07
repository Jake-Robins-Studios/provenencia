import AppKit
import SwiftUI

/// Subject and bridge cards drawn in AppKit.
///
/// The canvas hosts one of these per card. It lays the card out once, from its
/// content (``EvidenceCardShape``), and paints that layout; the layout's hit map is
/// what edges and the pointer read, so a wrapped title or value moves its band
/// with the paint. The placement preview is this view built with ``init(ghostOf:)``.
final class EvidenceCardView: GraphCanvasItemView {
    let layout: EvidenceCardLayout
    private let shape: EvidenceCardShape
    private let card: EvidenceCanvasCard
    private let isGhost: Bool
    private var loads: [String: Task<Void, Never>] = [:]

    convenience init(card: EvidenceCanvasCard, actions: [NSAccessibilityCustomAction]) {
        self.init(card: card, actions: actions, isGhost: false)
    }

    /// The placement ghost: the same paint at 62% opacity, with no VoiceOver
    /// element and no actions.
    convenience init(ghostOf card: EvidenceCanvasCard) {
        self.init(card: card, actions: [], isGhost: true)
    }

    private init(card: EvidenceCanvasCard, actions: [NSAccessibilityCustomAction], isGhost: Bool) {
        self.card = card
        self.isGhost = isGhost
        let shape = EvidenceCardShape(card: card)
        self.shape = shape
        self.layout = shape.hitMap
        super.init(contentSize: layout.size)
        if isGhost {
            setAccessibilityElement(false)
        } else {
            setAccessibilityElement(true)
            setAccessibilityRole(.group)
            setAccessibilityLabel(card.text.accessibilityLabel)
            let prefix = card.isBridge ? "evidenceGraph.bridge." : "evidenceGraph.subject."
            setAccessibilityIdentifier(prefix + card.id)
            setAccessibilityCustomActions(actions)
            if card.state.isSelected || card.state.isActivated || card.state.isConnectingFrom {
                setAccessibilitySelected(true)
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
    }

    /// The images of the card's likeness rows, in row order.
    private var likenessRelPaths: [String] {
        shape.rows.compactMap {
            if case .likeness(let relPath, _) = $0.part.value { relPath } else { nil }
        }
    }
}

// MARK: - Painter

extension PVPainter {
    /// The conflict bracket beside a run of rows that disagree.
    func bracket(_ rect: CGRect) {
        let box = rect
        let x = box.minX + 8
        let top = box.minY + 12
        let bottom = box.minY + max(box.height - 12, 14)
        let path = NSBezierPath()
        path.move(to: NSPoint(x: x + 5, y: top))
        path.line(to: NSPoint(x: x, y: top))
        path.line(to: NSPoint(x: x, y: bottom))
        path.line(to: NSPoint(x: x + 5, y: bottom))
        path.lineWidth = 1.5
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        Self.color(PVColor.warning).setStroke()
        path.stroke()
    }
}

// MARK: - Paint

private extension EvidenceCardView {
    static func paintSubject(
        _ layout: EvidenceSubjectCardLayout,
        placed: EvidenceGraphPlacedSubject,
        card: EvidenceCanvasCard,
        painter: PVPainter
    ) {
        let style = PVKindColors(typeKey: placed.kind.rawValue)
        let state = card.state
        let selected = state.isSelected || state.isActivated || state.isConnectingFrom || state.isDragging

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
        paintSubjectShell(
            placed: placed, style: style, selected: selected, dragging: state.isDragging,
            height: layout.size.height, painter: painter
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
        // The line color behind the rows, Add property and the footer's top, so
        // every 1pt gap between them reads as a hairline, as the board stacks them.
        if let fill = layout.stackFill { painter.fill(fill, style.line) }
        paintRows(
            layout.rows, observations: placed.isCited ? placed.observations : [],
            tint: style.tint, chip: style.chip, ink: style.ink, hovered: state.hoveredActionID,
            projectDir: card.projectDir, cardinalityByKey: card.cardinalityByKey, painter: painter
        )
        paintAdd(
            layout.add, canCite: state.canCite,
            hovered: state.hoveredActionID == EvidenceSubjectCard.addPropertyActionID,
            tint: style.tint, chip: style.chip, ink: style.ink, painter: painter
        )
        if let rule = layout.footerRule { painter.fill(rule, style.line) }
        paintFooter(
            layout.footer, placed: placed, style: style,
            hovered: state.hoveredActionID, pressed: state.pressedActionID, orders: card.nameOrders, painter: painter
        )
        strokeCard(
            cardRect,
            color: selected ? PVColor.accent : (placed.isCited ? style.line : PVColor.borderDefault),
            width: selected ? 1.5 : 1,
            dash: (placed.isCited || selected) ? [] : PVStroke.dashPattern,
            painter: painter
        )
        painter.endClip()
    }

    static func paintBridge(
        _ layout: EvidenceBridgeCardLayout,
        placed: EvidenceGraphPlacedBridge,
        card: EvidenceCanvasCard,
        painter: PVPainter
    ) {
        let state = card.state
        let selected = state.isSelected || state.isActivated || state.isDragging
        let rect = CGRect(origin: .zero, size: layout.size)
        if selected { painter.fillRound(rect.insetBy(dx: -3, dy: -3), radius: PVRadius.md + 2, PVColor.graphRing) }
        painter.fillRound(
            rect, radius: PVRadius.md, PVColor.surfaceCard,
            shadow: cardShadow(selected: selected, dragging: state.isDragging, restingAlpha: placed.isCited ? 0.08 : 0.06, restingBlur: 4, restingY: 1)
        )
        painter.beginClip(rect, radius: PVRadius.md)
        paintHeader(
            layout.header,
            chipFill: PVColor.surfaceSunken, chipInk: PVColor.textMuted, chipLine: PVColor.borderSubtle,
            mark: placed.kind.markKey, citedChip: true, titleCited: placed.isCited,
            deleteHovered: state.hoveredActionID == EvidenceBridgeCard.deleteActionID,
            painter: painter
        )
        painter.text(
            layout.body.text, in: layout.body.rect,
            font: EvidenceCardFonts.bridgeBody(cited: placed.isCited),
            color: placed.isCited ? PVColor.textPrimary : PVColor.textMuted, lines: 3
        )
        if state.canCite {
            painter.symbol(
                PVSymbol.penLine, in: layout.editCitationIcon,
                state.hoveredActionID == EvidenceBridgeCard.editCitationActionID ? PVColor.accent : PVColor.textMuted
            )
        }
        // Behind the rows and the gap above Add property, so each reads as a hairline.
        if let fill = layout.stackFill { painter.fill(fill, PVColor.borderSubtle) }
        paintRows(
            layout.rows, observations: placed.isCited ? EvidenceBridgeCard.extraObservations(for: placed) : [],
            tint: PVColor.surfaceCard, chip: PVColor.surfaceHover, ink: PVColor.textMuted,
            hovered: state.hoveredActionID, projectDir: card.projectDir,
            cardinalityByKey: card.cardinalityByKey, painter: painter
        )
        paintAdd(
            layout.add, canCite: state.canCite,
            hovered: state.hoveredActionID == EvidenceSubjectCard.addPropertyActionID,
            tint: PVColor.surfaceCard, chip: PVColor.surfaceHover, ink: PVColor.textMuted, painter: painter
        )
        strokeCard(
            rect,
            color: selected ? PVColor.accent : PVColor.borderSubtle,
            width: selected ? 1.5 : 1,
            painter: painter
        )
        painter.endClip()
    }

    static func paintSubjectShell(
        placed: EvidenceGraphPlacedSubject,
        style: PVKindColors,
        selected: Bool,
        dragging: Bool,
        height: CGFloat,
        painter: PVPainter
    ) {
        let rect = CGRect(x: 0, y: 0, width: EvidenceSubjectCard.width, height: height)
        if selected {
            painter.fillRound(rect.insetBy(dx: -3, dy: -3), radius: PVRadius.md + 2, PVColor.graphRing)
        }
        painter.fillRound(
            rect, radius: PVRadius.md, placed.isCited ? style.tint : PVColor.surfaceCard,
            shadow: cardShadow(selected: selected, dragging: dragging, restingAlpha: placed.isCited ? 0.06 : 0, restingBlur: 6, restingY: 2)
        )
        if !placed.isCited { painter.fillRound(rect, radius: PVRadius.md, style.tint.opacity(0.38)) }
    }

    /// The selection halo is the selected card's edge. A drop shadow on top of
    /// it draws a dark ring, which on a light grid reads as a black outline.
    static func cardShadow(
        selected: Bool,
        dragging: Bool,
        restingAlpha: CGFloat,
        restingBlur: CGFloat,
        restingY: CGFloat
    ) -> PVShadowLayer? {
        if dragging { return PVShadowLayer(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 4) }
        if selected || restingAlpha <= 0 { return nil }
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
        if let badgeLocal = header.badge {
            let badge = placed.frame(badgeLocal)
            painter.fillRound(badge, radius: 7, citedChip ? chipInk : PVColor.surfaceCard)
            painter.strokeRound(badge, radius: 7, PVColor.surfaceCard, width: 1.5)
            if citedChip {
                painter.symbol(PVSymbol.check, in: badge.insetBy(dx: 2.5, dy: 2.5), chipFill)
            } else {
                painter.symbol(PVSymbol.circleDashed, in: badge.insetBy(dx: 1, dy: 1), PVColor.evidenceUndocumented)
            }
        }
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
        painter.symbol(PVSymbol.penLine, in: placed.frame(header.editIcon), PVColor.textMuted)
        painter.symbol(PVSymbol.trash, in: placed.frame(header.deleteIcon), deleteHovered ? PVColor.danger : PVColor.textMuted)
    }

    static func paintRows(
        _ rows: [EvidenceCardPlaced<EvidenceCardRowLayout>],
        observations: [CatalogObservation],
        tint: Color,
        chip: Color,
        ink: Color,
        hovered: String?,
        projectDir: String,
        cardinalityByKey: [String: PropertyCardinality],
        painter: PVPainter
    ) {
        for placed in rows {
            let row = placed.part
            let rect = placed.frame(row.rect)
            let hot = hovered == EvidenceSubjectCard.editPropertyActionID(observationID: row.observationID)
            painter.fill(rect, hot ? chip : tint)
            if hot { painter.fill(CGRect(x: 0, y: rect.minY, width: 2, height: rect.height), ink) }
            painter.text(
                row.label.text, in: placed.frame(row.label.rect),
                font: EvidenceCardFonts.rowLabel, color: PVColor.textMuted, lines: 1, kern: 0.7, uppercased: true
            )
            if let tag = row.negatedTag {
                painter.text(
                    tag.text, in: placed.frame(tag.rect),
                    font: PVMicroCaps.nsFont, color: PVColor.danger, lines: 1, kern: PVMicroCaps.tracking
                )
            }
            switch row.value {
            case .likeness(let relPath, let tile):
                let image = ThumbnailCache.shared.cachedImage(projectDir: projectDir, relPath: relPath)
                painter.tile(image, in: placed.frame(tile), radius: 4)
            case .text(let value):
                painter.text(
                    value.text, in: placed.frame(value.rect),
                    font: EvidenceCardFonts.value(negated: row.isNegated),
                    color: row.isNegated ? PVColor.danger : PVColor.textPrimary, lines: 2
                )
            }
            painter.symbol(PVSymbol.penLine, in: placed.frame(row.pencil), PVColor.textFaint)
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
        canCite: Bool,
        hovered: Bool,
        tint: Color,
        chip: Color,
        ink: Color,
        painter: PVPainter
    ) {
        let add = placed.part
        let rect = placed.frame(add.rect)
        let hot = hovered && canCite
        if !add.isQuiet { painter.fill(rect, hot ? chip : tint) }
        if hot { painter.fill(CGRect(x: 0, y: rect.minY, width: 2, height: rect.height), ink) }
        let color: Color = canCite ? (hovered ? PVColor.textPrimary : PVColor.textMuted) : PVColor.textFaint
        painter.symbol(PVSymbol.plus, in: placed.frame(add.icon), color)
        painter.text(
            L10n.string(L10n.EvidenceGraph.addProperty),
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
        case .promoted(let handleLocal, let hairline, let slotLocal):
            guard let membership = subject.membership else { return }
            let handle = footer.frame(handleLocal)
            let slot = footer.frame(slotLocal)
            let down = pressed == EvidenceSubjectCard.openHandleActionID
            let hot = hovered == EvidenceSubjectCard.openHandleActionID
            if hot || down { painter.fill(handle, style.ink.opacity(down ? 0.18 : 0.10)) }
            painter.text(
                membership.entity.ref,
                in: CGRect(x: EvidenceSubjectCardLayout.paddingX, y: rect.midY - 7, width: 72, height: 14),
                font: EvidenceCardFonts.footerRef, color: style.ink, lines: 1
            )
            let stored = ConclusionSummaryDisplay.namedTitle(membership: membership, orders: orders)
            let name = stored?.text ?? L10n.string(subject.kind.descriptor.copy.openPage)
            var italic = true
            switch stored {
            case .name?: italic = false
            case .label?, .ref?, nil: break
            }
            painter.text(
                name,
                in: CGRect(x: EvidenceSubjectCardLayout.paddingX + 78, y: rect.midY - 8, width: handle.width - 120, height: 16),
                font: EvidenceCardFonts.footerName(italic: italic), color: style.ink, lines: 1
            )
            painter.symbol(PVSymbol.chevronForward, in: CGRect(x: handle.maxX - 27, y: rect.midY - 7, width: 14, height: 14), style.ink)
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
