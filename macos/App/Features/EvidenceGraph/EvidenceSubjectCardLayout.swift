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
    var add: EvidenceCardPlaced<EvidenceCardAddRowLayout>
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

        let leading = EvidenceCitedPropertyMarks.leadingInset(shell: Self.paddingX)
        let valueWidth = width - leading - Self.paddingX - 20
        let rowParts = placed.isCited
            ? placed.observations.map {
                EvidenceCardRowLayout(
                    observation: $0, width: width, leading: leading, trailing: Self.paddingX,
                    valueWidth: valueWidth, orders: orders
                )
            }
            : []
        let addPart = EvidenceCardAddRowLayout(quiet: !placed.isCited, width: width, paddingX: Self.paddingX)
        add = EvidenceCardPlaced(origin: .zero, part: addPart)
        footer = EvidenceCardPlaced(
            origin: .zero,
            part: EvidenceCardFooterLayout(promoted: placed.membership != nil, width: width, paddingX: Self.paddingX)
        )
        size = CGSize(width: width, height: 0)
        stack(rows: rowParts, add: addPart)
    }

    /// This layout with other rows and Add property row, everything below the body line stacked again.
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddRowLayout) -> EvidenceSubjectCardLayout {
        var layout = self
        layout.stack(rows: rows, add: add)
        return layout
    }

    /// Places the rows, Add property row and footer from the end of the body line.
    private mutating func stack(rows parts: [EvidenceCardRowLayout], add addPart: EvidenceCardAddRowLayout) {
        let width = size.width
        var y = bodyEnd
        rows = []
        if isCited {
            y += Self.bodyGap + EvidenceCardRowLayout.hairline
            for part in parts {
                rows.append(EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: part))
                y += part.height + EvidenceCardRowLayout.hairline
            }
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
            EvidenceSubjectCard.addPropertyActionID: add.frame(add.part.rect),
        ]
        for row in rows {
            regions[EvidenceSubjectCard.editPropertyActionID(observationID: row.part.observationID)] = row.frame(row.part.rect)
        }
        switch footer.part.content {
        case .promote:
            regions[EvidenceSubjectCard.promoteActionID] = footer.frame(footer.part.rect)
        case .promoted(let handle, _, let slot):
            regions[EvidenceSubjectCard.openHandleActionID] = footer.frame(handle)
            regions[EvidenceSubjectCard.unpromoteActionID] = footer.frame(slot)
        }
        return EvidenceCardLayout(size: size, regions: regions)
    }
}
