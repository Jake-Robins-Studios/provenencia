import AppKit

/// A subject card's layout: its header, body line, property rows, Add property row
/// and footer stacked from their content and the card's width, with nothing
/// drawn. ``EvidenceCardView`` paints from it, and hit targets and edges read
/// its ``hitMap``. Rects of a placed part are local to the part's origin.
struct EvidenceSubjectCardLayout: Equatable, Sendable {
    nonisolated static let paddingX: CGFloat = 13
    nonisolated static let paddingTop: CGFloat = 11
    nonisolated static let headerMinHeight: CGFloat = 28
    nonisolated static let bodyGap: CGFloat = 9
    /// Uncited cards: the footer sits this far below the quiet Add property
    /// row (on top of the body gap), under a 1pt dashed rule.
    nonisolated static let uncitedFooterTopMargin: CGFloat = 2
    nonisolated static let uncitedFooterRule: CGFloat = 1

    var size: CGSize
    var header: EvidenceCardPlaced<EvidenceCardHeaderLayout>
    /// The description, wrapped to three lines; nil without one, and while the card is connecting.
    var description: EvidenceCardTextSlot?
    /// The "Connecting from" line that replaces the description.
    var connectingLine: CGRect?
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>] = []
    /// The line color behind a cited card's rows, Add property and the footer's top, so each
    /// 1pt gap between them reads as a hairline.
    var stackFill: CGRect?
    /// The Add property row, or the open row while the card is live: the open row takes its place.
    var add: EvidenceCardPlaced<EvidenceCardAddSlot>
    /// The 1pt rule above an uncited card's footer.
    var footerRule: CGRect?
    var footer: EvidenceCardPlaced<EvidenceCardFooterLayout>

    /// Where the header and body line end; the stack starts here.
    private var bodyEnd: CGFloat
    private var isCited: Bool

    @MainActor
    init(
        placed: EvidenceGraphPlacedSubject,
        connectingFrom: Bool,
        orders: NameFormatOrders,
        cardinalityByKey: [String: PropertyCardinality] = [:],
        openRow: EvidenceCardOpenRow? = nil,
        width: CGFloat = EvidenceSubjectCard.width
    ) {
        isCited = placed.isCited
        let header = EvidenceCardHeaderLayout(
            title: placed.titleOrTypeLabel, typeLine: EvidenceCardHeaderLayout.typeAndRef(typeLabel: placed.typeLabel, ref: placed.subject.ref), style: .subject,
            width: width, paddingX: Self.paddingX, minHeight: Self.headerMinHeight
        )
        var y = Self.paddingTop
        self.header = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: header)
        y += header.height

        if connectingFrom {
            y += Self.bodyGap
            let line = PVTextMetrics.fontLineHeight(EvidenceCardFonts.connecting)
            connectingLine = CGRect(x: Self.paddingX, y: y, width: width - 26, height: line)
            y += line
        } else {
            let text = placed.subject.description.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                y += Self.bodyGap
                let bodyWidth = width - Self.paddingX * 2
                let height = PVTextMetrics.textHeight(text, width: bodyWidth, font: EvidenceCardFonts.description, maxLines: 3)
                description = EvidenceCardTextSlot(
                    text: text, rect: CGRect(x: Self.paddingX, y: y, width: bodyWidth, height: height)
                )
                y += height
            }
        }
        bodyEnd = y

        let rowParts = placed.isCited
            ? EvidenceCardRowLayout.layouts(
                for: placed.observations, cardinalityByKey: cardinalityByKey,
                width: width, paddingX: Self.paddingX, orders: orders
            )
            : []
        let slot: EvidenceCardAddSlot = openRow.map {
            .open(EvidenceCardOpenRowLayout(step: $0.step, width: width, paddingX: Self.paddingX))
        } ?? .add(EvidenceCardAddRowLayout(quiet: !placed.isCited, width: width, paddingX: Self.paddingX))
        add = EvidenceCardPlaced(origin: .zero, part: slot)
        let promotedName = EvidenceCardFooterLayout.promotedName(for: placed, orders: orders)
        footer = EvidenceCardPlaced(
            origin: .zero,
            part: EvidenceCardFooterLayout(
                promoted: placed.membership != nil, width: width, paddingX: Self.paddingX,
                name: promotedName?.text ?? "", nameItalic: promotedName?.italic ?? false
            )
        )
        size = CGSize(width: width, height: 0)
        stack(rows: rowParts, add: slot)
    }

    /// This layout with other rows and Add property row, everything below the body line stacked again.
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddSlot) -> EvidenceSubjectCardLayout {
        var layout = self
        layout.stack(rows: rows, add: add)
        return layout
    }

    /// The open row at its place in the card; nil while the card shows Add property.
    var openRow: EvidenceCardPlaced<EvidenceCardOpenRowLayout>? {
        add.part.openRow.map { EvidenceCardPlaced(origin: add.origin, part: $0) }
    }

    /// Places the rows, the slot and the footer from the end of the body line.
    private mutating func stack(rows parts: [EvidenceCardRowLayout], add addPart: EvidenceCardAddSlot) {
        let width = size.width
        var y = bodyEnd
        rows = []
        if isCited {
            (rows, y) = EvidenceCardRowLayout.stacked(parts, from: y + Self.bodyGap + EvidenceCardRowLayout.hairline)
            add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
            y += addPart.height + EvidenceCardRowLayout.hairline
            footer.origin = CGPoint(x: 0, y: y)
            stackFill = rows.first.map {
                CGRect(x: 0, y: $0.origin.y - 1, width: width, height: footer.origin.y - $0.origin.y + 1)
            }
            footerRule = nil
        } else {
            y += Self.bodyGap
            add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
            y += addPart.height + Self.bodyGap + Self.uncitedFooterTopMargin + Self.uncitedFooterRule
            footer.origin = CGPoint(x: 0, y: y)
            stackFill = nil
            footerRule = CGRect(x: 0, y: y - Self.uncitedFooterRule, width: width, height: Self.uncitedFooterRule)
        }
        y += footer.part.height
        size = CGSize(width: width, height: y)
    }

    /// The hit map the pointer, edges and hit targets read.
    @MainActor
    var hitMap: EvidenceCardLayout {
        var regions: [String: CGRect] = [
            EvidenceSubjectCard.editActionID: header.frame(header.part.editHit),
            EvidenceSubjectCard.deleteActionID: header.frame(header.part.deleteHit),
        ].merging(EvidenceCardRowLayout.regions(of: rows)) { $1 }
        if let addRow = add.part.addRow {
            regions[EvidenceSubjectCard.addPropertyActionID] = add.frame(addRow.rect)
        }
        switch footer.part.content {
        case .promote:
            regions[EvidenceSubjectCard.promoteActionID] = footer.frame(footer.part.rect)
        case .promoted(let handle, _, let slot, _, _, _):
            regions[EvidenceSubjectCard.openHandleActionID] = footer.frame(handle)
            regions[EvidenceSubjectCard.unpromoteActionID] = footer.frame(slot)
        }
        return EvidenceCardLayout(size: size, regions: regions)
    }
}
