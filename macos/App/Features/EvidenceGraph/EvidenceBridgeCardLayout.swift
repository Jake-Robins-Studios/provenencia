import AppKit

/// A bridge card's layout: its header, body sentence, extra property rows and
/// Add property row stacked from their content and the card's width, with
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
    /// The citation pencil in the body's trailing column. Always held; drawn and hit only when the card can cite.
    var editCitationIcon: CGRect
    /// The citation pencil's hit: ``EvidenceCardHeaderLayout/hitSize`` square, centred on the icon.
    var editCitationHit: CGRect
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>] = []
    /// The line color behind the rows and the gap above Add property, so each reads as a hairline.
    var stackFill: CGRect?
    var add: EvidenceCardPlaced<EvidenceCardAddSlot>

    /// Where the body and the gap under it end; the stack starts here.
    private var bodyEnd: CGFloat
    private var isCited: Bool

    @MainActor
    init(
        placed: EvidenceGraphPlacedBridge,
        summary: String,
        orders: NameFormatOrders,
        cardinalityByKey: [String: PropertyCardinality] = [:],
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
        let bodyWidth = width - Self.paddingX * 2 - 20
        let bodyHeight = PVTextMetrics.textHeight(
            text, width: bodyWidth, font: EvidenceCardFonts.bridgeBody(cited: placed.isCited), maxLines: 3
        )
        var y = Self.paddingTop
        self.header = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: header)
        y += header.height + Self.bodyGap
        body = EvidenceCardTextSlot(text: text, rect: CGRect(x: Self.paddingX, y: y, width: bodyWidth, height: bodyHeight))
        let iconSize = EvidenceCardHeaderLayout.iconSize
        let iconX = width - Self.paddingX - iconSize
            - (placed.isCited ? 0 : iconSize + EvidenceCardHeaderLayout.iconSpacing)
        editCitationIcon = CGRect(x: iconX, y: y + 2, width: iconSize, height: iconSize)
        let hitSize = EvidenceCardHeaderLayout.hitSize
        editCitationHit = CGRect(
            x: editCitationIcon.midX - hitSize / 2, y: editCitationIcon.midY - hitSize / 2,
            width: hitSize, height: hitSize
        )
        y += bodyHeight + Self.bodyGap
        bodyEnd = y

        let rowParts = placed.isCited
            ? EvidenceCardRowLayout.layouts(
                for: EvidenceBridgeCard.extraObservations(for: placed), cardinalityByKey: cardinalityByKey,
                width: width, paddingX: Self.paddingX, orders: orders
            )
            : []
        let slot = EvidenceCardAddSlot.add(EvidenceCardAddRowLayout(quiet: !placed.isCited, width: width, paddingX: Self.paddingX))
        add = EvidenceCardPlaced(origin: .zero, part: slot)
        size = CGSize(width: width, height: 0)
        stack(rows: rowParts, add: slot)
    }

    /// This layout with other rows and Add property row, everything below the body stacked again.
    func restacked(rows: [EvidenceCardRowLayout], add: EvidenceCardAddSlot) -> EvidenceBridgeCardLayout {
        var layout = self
        layout.stack(rows: rows, add: add)
        return layout
    }

    /// Places the rows and the Add property row from the end of the body.
    private mutating func stack(rows parts: [EvidenceCardRowLayout], add addPart: EvidenceCardAddSlot) {
        let width = size.width
        var y = bodyEnd
        rows = []
        if isCited {
            (rows, y) = EvidenceCardRowLayout.stacked(parts, from: y + EvidenceCardRowLayout.hairline)
            add = EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: addPart)
            stackFill = rows.first.map {
                CGRect(x: 0, y: $0.origin.y - 1, width: width, height: add.origin.y - $0.origin.y + 1)
            }
            y += addPart.height
        } else {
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
            EvidenceBridgeCard.editActionID: header.frame(header.part.editHit),
            EvidenceBridgeCard.deleteActionID: header.frame(header.part.deleteHit),
            EvidenceBridgeCard.editCitationActionID: editCitationHit,
        ].merging(EvidenceCardRowLayout.regions(of: rows)) { $1 }
        if isCited {
            regions[EvidenceBridgeCard.sentenceActionID] = body.rect
        }
        if let addRow = add.part.addRow {
            regions[EvidenceSubjectCard.addPropertyActionID] = add.frame(addRow.rect)
        }
        return EvidenceCardLayout(size: size, regions: regions)
    }
}
