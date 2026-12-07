import AppKit

/// One painted string and the rect it is laid out in.
struct EvidenceCardTextSlot: Equatable, Sendable {
    var text: String
    var rect: CGRect
}

/// A part of a card at its place in the card: the part's rects are local to
/// `origin`, so a part is built without knowing where it will sit and a taller
/// part moves only what is stacked below it.
struct EvidenceCardPlaced<Part: Equatable & Sendable>: Equatable, Sendable {
    var origin: CGPoint
    var part: Part

    /// A part-local rect in card coordinates.
    func frame(_ local: CGRect) -> CGRect {
        local.offsetBy(dx: origin.x, dy: origin.y)
    }
}

/// The fonts a card paints and measures with.
enum EvidenceCardFonts {
    static func title(size: CGFloat) -> NSFont { PVFont.nsDisplay(size: size, weight: PVFontWeight.medium) }
    static func typeLine(size: CGFloat) -> NSFont { PVFont.nsMono(size: size) }
    static var description: NSFont { PVFont.nsBody(size: 12.5, italic: true) }
    static var connecting: NSFont { PVFont.nsMono(size: 11) }
    static var rowLabel: NSFont { PVFont.nsMono(size: 9) }
    static func value(negated: Bool) -> NSFont { PVFont.nsBody(size: 13, italic: negated) }
    static var add: NSFont { PVFont.nsBody(size: 12) }
    static func bridgeBody(cited: Bool) -> NSFont {
        cited
            ? PVFont.nsDisplay(size: 14.5, weight: PVFontWeight.medium)
            : PVFont.nsBody(size: 11.5, italic: true)
    }
    static var promote: NSFont { PVFont.nsBody(size: 13, weight: PVFontWeight.medium) }
    static var footerRef: NSFont { PVFont.nsMono(size: 10) }
    static func footerName(italic: Bool) -> NSFont { PVFont.nsBody(size: 12.5, italic: italic) }
}

// MARK: - Header

/// A card's header: the kind chip, the title and type line, and the edit and
/// delete icons with their hit rects. Rects are local to the header's top-leading corner.
struct EvidenceCardHeaderLayout: Equatable, Sendable {
    struct Style: Equatable, Sendable {
        var chipSize: CGFloat
        var markSize: CGFloat
        var titleSize: CGFloat
        var typeSize: CGFloat
        var typeKern: CGFloat
        /// What the header's title block measures its width less: the card width less
        /// both paddings less this. The title paints in a narrower slot beside the icons.
        var blockInset: CGFloat
        /// The gap the header's title block measures between the title and the type line.
        var blockGap: CGFloat

        static let subject = Style(
            chipSize: 28, markSize: 15, titleSize: 16, typeSize: 10, typeKern: 0.6, blockInset: 78, blockGap: 2
        )
        static let bridgeCited = Style(
            chipSize: 22, markSize: 12, titleSize: 14, typeSize: 9.5, typeKern: 0.6, blockInset: 20, blockGap: 1
        )
        static let bridgeUncited = Style(
            chipSize: 22, markSize: 12, titleSize: 14, typeSize: 9.5, typeKern: 1, blockInset: 20, blockGap: 1
        )
    }

    nonisolated static let iconSize: CGFloat = 12
    nonisolated static let iconSpacing: CGFloat = 6
    nonisolated static let hitSize: CGFloat = 28

    var style: Style
    var height: CGFloat
    var chip: CGRect
    var mark: CGRect
    /// The cited badge on a large chip; nil on a small one.
    var badge: CGRect?
    /// Nil on a header that is only a type line.
    var title: EvidenceCardTextSlot?
    var typeLine: EvidenceCardTextSlot
    var editIcon: CGRect
    var deleteIcon: CGRect
    var editHit: CGRect
    var deleteHit: CGRect

    @MainActor
    init(title: String?, typeLine: String, style: Style, width: CGFloat, paddingX: CGFloat, minHeight: CGFloat) {
        self.style = style
        chip = CGRect(x: paddingX, y: 0, width: style.chipSize, height: style.chipSize)
        mark = CGRect(
            x: chip.midX - style.markSize / 2, y: chip.midY - style.markSize / 2,
            width: style.markSize, height: style.markSize
        )
        badge = style.chipSize >= 28 ? CGRect(x: chip.minX - 5, y: chip.maxY - 9, width: 14, height: 14) : nil
        let titleX = chip.maxX + 10
        let titleWidth = width - titleX - paddingX - 40
        let typeFont = EvidenceCardFonts.typeLine(size: style.typeSize)
        if let title {
            let titleFont = EvidenceCardFonts.title(size: style.titleSize)
            let block = PVTextMetrics.textHeight(
                title, width: width - paddingX * 2 - style.blockInset, font: titleFont, maxLines: 2
            ) + style.blockGap + PVTextMetrics.fontLineHeight(typeFont)
            height = max(minHeight, block)
            let titleHeight = PVTextMetrics.textHeight(title, width: titleWidth, font: titleFont, maxLines: 2)
            self.title = EvidenceCardTextSlot(
                text: title, rect: CGRect(x: titleX, y: 0, width: titleWidth, height: titleHeight)
            )
            self.typeLine = EvidenceCardTextSlot(
                text: typeLine, rect: CGRect(x: titleX, y: titleHeight + 2, width: titleWidth, height: 14)
            )
        } else {
            height = minHeight
            self.title = nil
            self.typeLine = EvidenceCardTextSlot(
                text: typeLine, rect: CGRect(x: titleX, y: height / 2 - 6, width: titleWidth, height: 14)
            )
        }
        let deleteX = width - paddingX - Self.iconSize
        editIcon = CGRect(x: deleteX - (Self.iconSize + Self.iconSpacing), y: 2, width: Self.iconSize, height: Self.iconSize)
        deleteIcon = CGRect(x: deleteX, y: 2, width: Self.iconSize, height: Self.iconSize)
        editHit = Self.hit(on: editIcon)
        deleteHit = Self.hit(on: deleteIcon)
    }

    /// The type line of a card with a ref: "Person · CPR-2AB91"; the type alone without one.
    static func typeAndRef(typeLabel: String, ref: String) -> String {
        let ref = ref.trimmingCharacters(in: .whitespacesAndNewlines)
        return ref.isEmpty ? typeLabel : "\(typeLabel) · \(ref)"
    }

    /// A hit is `hitSize` wide, centred on its icon, from the header's top.
    private static func hit(on icon: CGRect) -> CGRect {
        CGRect(x: icon.midX - hitSize / 2, y: 0, width: hitSize, height: hitSize)
    }
}

// MARK: - Property row

/// One property row: its label, value, tag and edit pencil. Rects are local to
/// the row's top-leading corner.
struct EvidenceCardRowLayout: Equatable, Sendable {
    enum Value: Equatable, Sendable {
        case text(EvidenceCardTextSlot)
        case likeness(relPath: String, rect: CGRect)
    }

    /// The least a row is high.
    nonisolated static let minHeight: CGFloat = 46
    /// The line between two stacked rows.
    nonisolated static let hairline: CGFloat = 1
    /// Side of a likeness row's image tile.
    nonisolated static let likenessTile: CGFloat = 32

    private(set) var observationID: String
    /// The whole row: the card's width by its height. The one stored fact of the row's height.
    private(set) var rect: CGRect
    private(set) var label: EvidenceCardTextSlot
    private(set) var negatedTag: EvidenceCardTextSlot?
    private(set) var isNegated: Bool
    private(set) var value: Value
    private(set) var pencil: CGRect

    var height: CGFloat { rect.height }

    /// The row of one observation in a card `width` wide whose content starts `paddingX`
    /// in: the one way a card builds a row, so both kinds and the tests lay out the same.
    @MainActor
    init(observation: CatalogObservation, width: CGFloat, paddingX: CGFloat, orders: NameFormatOrders) {
        let leading = EvidenceCitedPropertyMarks.leadingInset(shell: paddingX)
        let trailing = paddingX
        let valueWidth = width - leading - paddingX - 20
        observationID = observation.id
        let label = observation.propertyLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        isNegated = EvidenceCitedPropertyMarks.isNegated(observation)
        let tag = L10n.string(L10n.EvidenceGraph.negatedPrefix).localizedUppercase
        let inset = isNegated
            ? PVTextMetrics.textWidth(tag, font: PVMicroCaps.nsFont, kern: PVMicroCaps.tracking) + PVSpacing.space2
            : 0
        let valueX = leading + inset
        let labelLine = PVTextMetrics.fontLineHeight(EvidenceCardFonts.rowLabel)
        let valueFont = EvidenceCardFonts.value(negated: isNegated)
        let relPath = Self.likenessRelPath(observation)
        let text = relPath == nil ? ObservationValueDisplay.string(for: observation, orders: orders) : ""
        let height: CGFloat
        if relPath != nil {
            height = max(Self.minHeight, labelLine + 3 + Self.likenessTile + 16)
        } else {
            let valueHeight = PVTextMetrics.textHeight(
                text, width: max(valueWidth - inset, 20), font: valueFont, maxLines: 2
            )
            height = max(Self.minHeight, labelLine + 3 + valueHeight + 16)
        }
        rect = CGRect(x: 0, y: 0, width: width, height: height)
        self.label = EvidenceCardTextSlot(
            text: label.isEmpty ? observation.propertyKey : label,
            rect: CGRect(x: leading, y: 8, width: valueWidth, height: 12)
        )
        negatedTag = isNegated
            ? EvidenceCardTextSlot(
                text: tag, rect: CGRect(x: leading, y: 22, width: inset - PVSpacing.space2, height: 14)
            )
            : nil
        if let relPath {
            value = .likeness(
                relPath: relPath,
                rect: CGRect(x: valueX, y: 22, width: Self.likenessTile, height: Self.likenessTile)
            )
        } else {
            value = .text(EvidenceCardTextSlot(
                text: text,
                rect: CGRect(x: valueX, y: 22, width: max(valueWidth - inset, 20), height: height - 30)
            ))
        }
        pencil = CGRect(x: width - trailing - 12, y: height / 2 - 6, width: 12, height: 12)
    }

    /// This row `delta` taller: its rect, its text value's slot and its pencil move together.
    func grown(by delta: CGFloat) -> EvidenceCardRowLayout {
        var row = self
        row.rect.size.height += delta
        if case .text(var slot) = value {
            slot.rect.size.height += delta
            row.value = .text(slot)
        }
        row.pencil.origin.y += delta / 2
        return row
    }

    /// Stacks `parts` from `y`, each on the hairline under the last. Returns them placed
    /// and the y under the last one's hairline.
    static func stacked(_ parts: [EvidenceCardRowLayout], from y: CGFloat) -> (rows: [EvidenceCardPlaced<EvidenceCardRowLayout>], end: CGFloat) {
        var y = y
        var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>] = []
        for part in parts {
            rows.append(EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: part))
            y += part.height + hairline
        }
        return (rows, y)
    }

    /// The hit-map region of each placed row, by its edit-property action id.
    @MainActor
    static func regions(of rows: [EvidenceCardPlaced<EvidenceCardRowLayout>]) -> [String: CGRect] {
        Dictionary(uniqueKeysWithValues: rows.map {
            (EvidenceSubjectCard.editPropertyActionID(observationID: $0.part.observationID), $0.frame($0.part.rect))
        })
    }

    /// The image path when the row holds a depiction, else nil.
    static func likenessRelPath(_ observation: CatalogObservation) -> String? {
        guard let path = observation.depiction?.imageRelPath.trimmingCharacters(in: .whitespacesAndNewlines),
              !path.isEmpty else { return nil }
        return path
    }
}

// MARK: - Add property row

/// The Add property row: a quiet line under an uncited card's body, or a full
/// row at the end of a cited card's stack. Rects are local to the row's top-leading corner.
struct EvidenceCardAddRowLayout: Equatable, Sendable {
    /// Painted height of the quiet row.
    nonisolated static let quietHeight: CGFloat = 26

    /// Height of the row in a cited stack: its line and a padding of 10 on each side.
    static var inStackHeight: CGFloat { PVTextMetrics.fontLineHeight(EvidenceCardFonts.add) + 20 }

    private(set) var isQuiet: Bool
    /// The whole row: the card's width by its height. The one stored fact of the row's height.
    private(set) var rect: CGRect
    private(set) var icon: CGRect
    private(set) var label: CGRect

    var height: CGFloat { rect.height }

    @MainActor
    init(quiet: Bool, width: CGFloat, paddingX: CGFloat) {
        isQuiet = quiet
        rect = CGRect(x: 0, y: 0, width: width, height: quiet ? Self.quietHeight : Self.inStackHeight)
        let y: CGFloat = quiet ? 4 : 9
        icon = CGRect(x: paddingX, y: y, width: EvidenceCardHeaderLayout.iconSize, height: EvidenceCardHeaderLayout.iconSize)
        label = CGRect(
            x: paddingX + EvidenceCardHeaderLayout.iconSize + EvidenceCardHeaderLayout.iconSpacing,
            y: y - 1, width: width - paddingX - 24, height: 16
        )
    }

    /// This row `delta` taller; its icon and label stay at the top.
    func grown(by delta: CGFloat) -> EvidenceCardAddRowLayout {
        var row = self
        row.rect.size.height += delta
        return row
    }
}

// MARK: - Footer

/// A subject card's footer: Promote over the whole footer, or the handle row and
/// the Unpromote slot. Rects are local to the footer's top-leading corner.
struct EvidenceCardFooterLayout: Equatable, Sendable {
    enum Content: Equatable, Sendable {
        case promote(icon: CGRect, label: CGRect)
        /// The handle row (its ref, name and chevron) beside the Unpromote slot.
        case promoted(handle: CGRect, hairline: CGRect, slot: CGRect, ref: CGRect, name: CGRect, chevron: CGRect)
    }

    /// Promote (unpromoted) and the membership row (promoted) are this high, so promoting never moves an edge.
    nonisolated static let height: CGFloat = 36
    /// Width of the Unpromote square; also the footer height, so it is square.
    nonisolated static let unpromoteSlotWidth: CGFloat = 36

    /// The whole footer: the card's width by `height`.
    var rect: CGRect
    var content: Content

    var height: CGFloat { rect.height }

    @MainActor
    init(promoted: Bool, width: CGFloat, paddingX: CGFloat) {
        rect = CGRect(x: 0, y: 0, width: width, height: Self.height)
        if promoted {
            let slot = CGRect(x: width - Self.unpromoteSlotWidth, y: 0, width: Self.unpromoteSlotWidth, height: Self.height)
            let hairline = CGRect(x: slot.minX - 1, y: 8, width: 1, height: Self.height - 16)
            let handle = CGRect(x: 0, y: 0, width: hairline.minX, height: Self.height)
            content = .promoted(
                handle: handle, hairline: hairline, slot: slot,
                ref: CGRect(x: paddingX, y: rect.midY - 7, width: 72, height: 14),
                name: CGRect(x: paddingX + 78, y: rect.midY - 8, width: handle.width - 120, height: 16),
                chevron: CGRect(x: handle.maxX - 27, y: rect.midY - 7, width: 14, height: 14)
            )
        } else {
            let line = PVTextMetrics.fontLineHeight(EvidenceCardFonts.promote)
            let icon: CGFloat = 13
            content = .promote(
                icon: CGRect(x: paddingX, y: rect.midY - icon / 2, width: icon, height: icon),
                label: CGRect(
                    x: paddingX + icon + 6, y: rect.midY - line / 2,
                    width: width - paddingX - icon - 20, height: line
                )
            )
        }
    }
}
