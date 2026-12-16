import AppKit

/// A bridge card's layout: its header, body sentence, extra property rows and
/// Add property row (or its open row) stacked from their content and the card's width, with
/// nothing drawn. ``EvidenceCardView`` paints from it, and hit targets and
/// edges read its ``hitMap``.
struct EvidenceBridgeCardLayout: Equatable, Sendable {
    nonisolated static let paddingX: CGFloat = 11
    nonisolated static let paddingTop: CGFloat = 9
    /// Painted header row of a cited card (type and ref) before the body sentence.
    nonisolated static let headerHeightCited: CGFloat = 22
    /// Painted header row of an uncited card (working label over type) before the body.
    nonisolated static let headerHeightUncited: CGFloat = 26
    nonisolated static let bodyGap: CGFloat = 7

    var size: CGSize
    var header: EvidenceCardPlaced<EvidenceCardHeaderLayout>
    /// The edge sentence of a cited card, or the honesty note of an uncited one, wrapped to three lines.
    var body: EvidenceCardTextSlot
    /// The rows' places, in order: saved rows, and the open row in the place of the row it edits.
    var slots: [EvidenceCardPlaced<EvidenceCardRowSlot>] = []
    /// The line color behind the rows and the gap above Add property, so each reads as a hairline.
    var stackFill: CGRect?
    /// The Add property row, or the open row while the card is live: the open row takes its place.
    /// Nil only on a cited card whose open row edits a saved row and so stands among the rows.
    var add: EvidenceCardPlaced<EvidenceCardAddSlot>?

    /// Where the body and the gap under it end; the stack starts here.
    private var bodyEnd: CGFloat
    private var isCited: Bool

    @MainActor
    init(
        placed: EvidenceGraphPlacedBridge,
        summary: String,
        orders: NameFormatOrders,
        cardinalityByKey: [String: PropertyCardinality] = [:],
        openRow: EvidenceCardOpenRow? = nil,
        width: CGFloat = EvidenceBridgeCard.width
    ) {
        isCited = placed.isCited
        let header = placed.isCited
            ? EvidenceCardHeaderLayout(
                title: nil,
                typeLine: EvidenceCardHeaderLayout.typeAndRef(typeLabel: placed.typeLabel, ref: placed.subject.ref),
                style: .bridgeCited, width: width, paddingX: Self.paddingX, minHeight: Self.headerHeightCited
            )
            : EvidenceCardHeaderLayout(
                title: placed.titleOrTypeLabel, typeLine: placed.typeLabel,
                style: .bridgeUncited, width: width, paddingX: Self.paddingX, minHeight: Self.headerHeightUncited
            )
        let text = placed.isCited ? summary : L10n.string(L10n.EvidenceGraph.bridgeHonestyBody)
        let bodyWidth = width - Self.paddingX * 2
        let bodyHeight = PVTextMetrics.textHeight(
            text, width: bodyWidth, font: EvidenceCardFonts.bridgeBody(cited: placed.isCited), maxLines: 3
        )
        var y = Self.paddingTop
        self.header = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: header)
        y += header.height + Self.bodyGap
        body = EvidenceCardTextSlot(text: text, rect: CGRect(x: Self.paddingX, y: y, width: bodyWidth, height: bodyHeight))
        y += bodyHeight + Self.bodyGap
        bodyEnd = y

        let rowParts = placed.isCited
            ? EvidenceCardRowLayout.layouts(
                for: EvidenceBridgeCard.extraObservations(for: placed), cardinalityByKey: cardinalityByKey,
                width: width, paddingX: Self.paddingX, orders: orders
            )
            : []
        let openLayout = openRow.map {
            EvidenceCardOpenRowLayout(
                step: $0.step, offersNegative: $0.offersNegative, editsPicture: $0.editsPicture,
                width: width, paddingX: Self.paddingX
            )
        }
        let (slotParts, addSlot) = EvidenceCardRowSlot.placing(
            rows: rowParts, open: openRow, openLayout: openLayout,
            add: .add(EvidenceCardAddRowLayout(quiet: !placed.isCited, width: width, paddingX: Self.paddingX))
        )
        add = addSlot.map { EvidenceCardPlaced(origin: .zero, part: $0) }
        size = CGSize(width: width, height: 0)
        stack(slots: slotParts, add: addSlot)
    }

    /// The saved rows, in order, at their places.
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>] {
        slots.compactMap { slot in
            slot.part.saved.map { EvidenceCardPlaced(origin: slot.origin, part: $0) }
        }
    }

    /// The open row at its place in the card: in the place of the row it edits, else in Add property's;
    /// nil while the card has none.
    var openRow: EvidenceCardPlaced<EvidenceCardOpenRowLayout>? {
        for slot in slots {
            if case .open(_, let row) = slot.part { return EvidenceCardPlaced(origin: slot.origin, part: row) }
        }
        return add.flatMap { add in add.part.openRow.map { EvidenceCardPlaced(origin: add.origin, part: $0) } }
    }

    /// This layout with other rows and Add property row, everything below the body stacked again.
    @MainActor
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddSlot) -> EvidenceBridgeCardLayout {
        var layout = self
        layout.stack(slots: rows.map(EvidenceCardRowSlot.saved), add: add)
        return layout
    }

    /// Places the slots and the Add property row (none while an open row stands among the rows) from the end
    /// of the body.
    @MainActor
    private mutating func stack(slots parts: [EvidenceCardRowSlot], add addPart: EvidenceCardAddSlot?) {
        let width = size.width
        var y = bodyEnd
        slots = []
        if isCited {
            (slots, y) = EvidenceCardRowLayout.stacked(parts, from: y + EvidenceCardRowLayout.hairline)
            if let addPart {
                add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
                y += addPart.height
            } else {
                add = nil
                y -= EvidenceCardRowLayout.hairline
            }
            let end = y
            stackFill = slots.first.map {
                CGRect(x: 0, y: $0.origin.y - 1, width: width, height: end - $0.origin.y + 1)
            }
        } else {
            // An uncited card has no rows to edit, so its open row or Add property row is always there.
            let addPart = addPart ?? .add(EvidenceCardAddRowLayout(quiet: true, width: width, paddingX: Self.paddingX))
            add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
            stackFill = nil
            y += addPart.height + Self.paddingTop
        }
        size = CGSize(width: width, height: y)
    }

    /// The hit map the pointer, edges and hit targets read.
    @MainActor
    var hitMap: EvidenceCardLayout {
        var regions: [String: CGRect] = [
            EvidenceBridgeCard.deleteActionID: header.frame(header.part.deleteHit),
        ].merging(EvidenceCardRowLayout.regions(of: rows)) { $1 }
        if isCited {
            regions[EvidenceBridgeCard.sentenceActionID] = body.rect
        }
        if let add, let addRow = add.part.addRow {
            regions[EvidenceSubjectCard.addPropertyActionID] = add.frame(addRow.rect)
        }
        return EvidenceCardLayout(size: size, regions: regions)
    }
}
