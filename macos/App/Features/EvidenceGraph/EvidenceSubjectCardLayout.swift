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
    /// The rows' places, in order: saved rows, and the open row in the place of the row it edits.
    var slots: [EvidenceCardPlaced<EvidenceCardRowSlot>] = []
    /// The line color behind a cited card's rows, Add property and the footer's top, so each
    /// 1pt gap between them reads as a hairline.
    var stackFill: CGRect?
    /// The Add property row, or the open row while the card is live: the open row takes its place.
    /// Nil only on a cited card whose open row edits a saved row and so stands among the rows.
    var add: EvidenceCardPlaced<EvidenceCardAddSlot>?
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
        let openLayout = openRow.map {
            EvidenceCardOpenRowLayout(
                step: $0.step, offersNegative: $0.offersNegative, editsPicture: $0.editsPicture,
                width: width, paddingX: Self.paddingX
            )
        }
        var slotParts = rowParts.map(EvidenceCardRowSlot.saved)
        var addSlot: EvidenceCardAddSlot? = openLayout.map { .open($0) }
            ?? .add(EvidenceCardAddRowLayout(quiet: !placed.isCited, width: width, paddingX: Self.paddingX))
        if let openLayout, let id = openRow?.observationID,
           let index = rowParts.firstIndex(where: { $0.observationID == id }) {
            slotParts[index] = .open(observationID: id, openLayout)
            addSlot = nil
        }
        add = addSlot.map { EvidenceCardPlaced(origin: .zero, part: $0) }
        footer = EvidenceCardPlaced(
            origin: .zero,
            part: EvidenceCardFooterLayout(
                promoted: placed.membership != nil, width: width, paddingX: Self.paddingX
            )
        )
        size = CGSize(width: width, height: 0)
        if placed.isCited {
            stackCited(slots: slotParts, add: addSlot)
        } else {
            // An uncited card has no rows to edit, so its open row or Add property row is always there.
            stackUncited(add: addSlot ?? .add(EvidenceCardAddRowLayout(quiet: true, width: width, paddingX: Self.paddingX)))
        }
    }

    /// This layout with other rows and Add property row, everything below the body line stacked again.
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddSlot) -> EvidenceSubjectCardLayout {
        var layout = self
        if isCited {
            layout.stackCited(slots: rows.map(EvidenceCardRowSlot.saved), add: add)
        } else {
            layout.stackUncited(add: add)
        }
        return layout
    }

    /// The saved rows, in order, at their places.
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>] {
        slots.compactMap { slot in
            slot.part.saved.map { EvidenceCardPlaced(origin: slot.origin, part: $0) }
        }
    }

    /// The open row at its place in the card: in the place of the row it edits, else in Add
    /// property's; nil while the card has none.
    var openRow: EvidenceCardPlaced<EvidenceCardOpenRowLayout>? {
        for slot in slots {
            if case .open(_, let row) = slot.part { return EvidenceCardPlaced(origin: slot.origin, part: row) }
        }
        return add.flatMap { add in add.part.openRow.map { EvidenceCardPlaced(origin: add.origin, part: $0) } }
    }

    /// Places a cited card's slots, Add property row (none while an open row stands among the rows)
    /// and footer from the end of the body line.
    private mutating func stackCited(slots parts: [EvidenceCardRowSlot], add addPart: EvidenceCardAddSlot?) {
        let width = size.width
        var y: CGFloat
        (slots, y) = EvidenceCardRowLayout.stacked(parts, from: bodyEnd + Self.bodyGap + EvidenceCardRowLayout.hairline)
        if let addPart {
            add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
            y += addPart.height + EvidenceCardRowLayout.hairline
        } else {
            add = nil
        }
        footer.origin = CGPoint(x: 0, y: y)
        stackFill = slots.first.map {
            CGRect(x: 0, y: $0.origin.y - 1, width: width, height: footer.origin.y - $0.origin.y + 1)
        }
        footerRule = nil
        y += footer.part.height
        size = CGSize(width: width, height: y)
    }

    /// Places an uncited card's Add property row (or open row) and footer from the end of the body line.
    private mutating func stackUncited(add addPart: EvidenceCardAddSlot) {
        let width = size.width
        slots = []
        var y = bodyEnd + Self.bodyGap
        add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
        y += addPart.height + Self.bodyGap + Self.uncitedFooterTopMargin + Self.uncitedFooterRule
        footer.origin = CGPoint(x: 0, y: y)
        stackFill = nil
        footerRule = CGRect(x: 0, y: y - Self.uncitedFooterRule, width: width, height: Self.uncitedFooterRule)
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
        if let add, let addRow = add.part.addRow {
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
