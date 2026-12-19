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

/// A part that stacks in a card's rows: it has a height, and the stack puts a hairline under it.
protocol EvidenceCardStackable: Equatable, Sendable {
    var height: CGFloat { get }
}

/// The fonts a card paints and measures with.
enum EvidenceCardFonts {
    static func title(size: CGFloat) -> NSFont { PVFont.nsDisplay(size: size, weight: PVFontWeight.medium) }
    static func typeLine(size: CGFloat) -> NSFont { PVFont.nsMono(size: size) }
    static var description: NSFont { PVFont.nsBody(size: 12.5, italic: true) }
    static var connecting: NSFont { PVFont.nsMono(size: 11) }
    static var rowLabel: NSFont { PVFont.nsMono(size: 9) }
    /// The tracking of a row's name line and every small-caps word beside it.
    nonisolated static let rowLabelKern: CGFloat = 0.7
    /// The "NOT" pill's word on a negative row: 9 pt mono, semibold.
    static var negatedTag: NSFont { PVFont.nsMono(size: 9, weight: PVFontWeight.semibold) }
    /// A row's value: serif at 13 pt, the same for a negative row.
    static var value: NSFont { PVFont.nsDisplay(size: 13, weight: PVFontWeight.regular) }
    /// The open row's field.
    static var field: NSFont { value }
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
        /// Whether the header has an Edit icon: a subject card's has; a connection's term is changed
        /// from its sentence's menu, so its header has the delete icon alone.
        var hasEdit: Bool

        static let subject = Style(
            chipSize: 28, markSize: 15, titleSize: 16, typeSize: 10, typeKern: 0.6, hasEdit: true
        )
        static let bridgeCited = Style(
            chipSize: 22, markSize: 12, titleSize: 14, typeSize: 9.5, typeKern: 0.6, hasEdit: false
        )
        static let bridgeUncited = Style(
            chipSize: 22, markSize: 12, titleSize: 14, typeSize: 9.5, typeKern: 1, hasEdit: false
        )
    }

    nonisolated static let iconSize: CGFloat = 12
    nonisolated static let iconSpacing: CGFloat = 6
    nonisolated static let hitSize: CGFloat = 28
    /// The gap between the title and the type line under it.
    nonisolated static let typeLineGap: CGFloat = 2

    var style: Style
    var height: CGFloat
    var chip: CGRect
    var mark: CGRect
    /// Nil on a header that is only a type line.
    var title: EvidenceCardTextSlot?
    var typeLine: EvidenceCardTextSlot
    /// Nil on a header whose style has no Edit icon.
    var editIcon: CGRect?
    var deleteIcon: CGRect
    var editHit: CGRect?
    var deleteHit: CGRect

    @MainActor
    init(title: String?, typeLine: String, style: Style, width: CGFloat, paddingX: CGFloat, minHeight: CGFloat) {
        self.style = style
        chip = CGRect(x: paddingX, y: 0, width: style.chipSize, height: style.chipSize)
        mark = CGRect(
            x: chip.midX - style.markSize / 2, y: chip.midY - style.markSize / 2,
            width: style.markSize, height: style.markSize
        )
        let titleX = chip.maxX + 10
        let titleWidth = width - titleX - paddingX - 40
        let typeFont = EvidenceCardFonts.typeLine(size: style.typeSize)
        if let title {
            let titleFont = EvidenceCardFonts.title(size: style.titleSize)
            // The header holds the title as it paints, in its slot beside the icons, and the type line below it.
            let titleHeight = PVTextMetrics.textHeight(title, width: titleWidth, font: titleFont, maxLines: 2)
            height = max(minHeight, titleHeight + Self.typeLineGap + PVTextMetrics.fontLineHeight(typeFont))
            self.title = EvidenceCardTextSlot(
                text: title, rect: CGRect(x: titleX, y: 0, width: titleWidth, height: titleHeight)
            )
            self.typeLine = EvidenceCardTextSlot(
                text: typeLine, rect: CGRect(x: titleX, y: titleHeight + Self.typeLineGap, width: titleWidth, height: 14)
            )
        } else {
            height = minHeight
            self.title = nil
            self.typeLine = EvidenceCardTextSlot(
                text: typeLine, rect: CGRect(x: titleX, y: height / 2 - 6, width: titleWidth, height: 14)
            )
        }
        let deleteX = width - paddingX - Self.iconSize
        editIcon = style.hasEdit
            ? CGRect(x: deleteX - (Self.iconSize + Self.iconSpacing), y: 2, width: Self.iconSize, height: Self.iconSize)
            : nil
        deleteIcon = CGRect(x: deleteX, y: 2, width: Self.iconSize, height: Self.iconSize)
        editHit = editIcon.map(Self.hit(on:))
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

/// One property row: its label, value, tag and conflict note. Rects are local to
/// the row's top-leading corner.
struct EvidenceCardRowLayout: EvidenceCardStackable {
    enum Value: Equatable, Sendable {
        case text(EvidenceCardTextSlot)
        case likeness(relPath: String, rect: CGRect)
    }

    /// A row with a one-line value is this high, one with two lines `twoLineHeight`, a likeness `likenessHeight`.
    /// The value's lines start at `valueY` and are 13 pt each (the 13 pt serif's ascent and descent), and the
    /// room under the last one is `labelY`, the room over the name line: 25 + 13 + 10 and 25 + 26 + 10.
    nonisolated static let oneLineHeight: CGFloat = 48
    nonisolated static let twoLineHeight: CGFloat = 61
    nonisolated static let likenessHeight: CGFloat = 60
    /// The line between two stacked rows.
    nonisolated static let hairline: CGFloat = 1
    /// Side of a likeness row's image tile.
    nonisolated static let likenessTile: CGFloat = 32
    /// Where the name line and the value start in a row.
    nonisolated static let labelY: CGFloat = 10
    nonisolated static let valueY: CGFloat = 25
    /// The "NOT" pill of a negative row: its height, the room each side of its word, the gap to the value, and the word's tracking.
    nonisolated static let pillHeight: CGFloat = 15
    nonisolated static let pillInsetX: CGFloat = 5
    nonisolated static let pillInsetY: CGFloat = 2
    nonisolated static let pillGap: CGFloat = 6
    nonisolated static let negatedTagKern: CGFloat = 0.72

    private(set) var observationID: String
    /// The whole row: the card's width by its height. The one stored fact of the row's height.
    private(set) var rect: CGRect
    private(set) var label: EvidenceCardTextSlot
    private(set) var negatedTag: EvidenceCardTextSlot?
    private(set) var isNegated: Bool
    private(set) var value: Value
    /// "one of 2 values" on a row that competes with others for a one-value Property; nil on any other.
    private(set) var conflictNote: EvidenceCardTextSlot?
    /// What VoiceOver reads for the row, "Occupation, Farmer", with its polarity and conflict.
    private(set) var spoken: String

    var height: CGFloat { rect.height }

    /// The row of one observation in a card `width` wide whose content starts `paddingX`
    /// in: the one way a card builds a row, so both kinds and the tests lay out the same.
    @MainActor
    init(observation: CatalogObservation, width: CGFloat, paddingX: CGFloat, orders: NameFormatOrders) {
        let leading = EvidenceCitedPropertyMarks.leadingInset(shell: paddingX)
        let valueWidth = width - leading - paddingX - 20
        observationID = observation.id
        let label = observation.propertyLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        isNegated = EvidenceCitedPropertyMarks.isNegated(observation)
        let tag = L10n.string(L10n.EvidenceGraph.negatedPrefix).localizedUppercase
        let pillWidth = isNegated
            ? PVTextMetrics.textWidth(tag, font: EvidenceCardFonts.negatedTag, kern: Self.negatedTagKern) + 2 * Self.pillInsetX
            : 0
        let inset = isNegated ? pillWidth + Self.pillGap : 0
        let valueX = leading + inset
        let valueFont = EvidenceCardFonts.value
        let relPath = Self.likenessRelPath(observation)
        let text = relPath == nil ? ObservationValueDisplay.string(for: observation, orders: orders) : ""
        let height: CGFloat
        if relPath != nil {
            height = Self.likenessHeight
        } else {
            let valueHeight = PVTextMetrics.textHeight(
                text, width: max(valueWidth - inset, 20), font: valueFont, maxLines: 2
            )
            height = valueHeight > PVTextMetrics.fontLineHeight(valueFont) * 1.5
                ? Self.twoLineHeight : Self.oneLineHeight
        }
        rect = CGRect(x: 0, y: 0, width: width, height: height)
        let labelText = label.isEmpty ? observation.propertyKey : label
        self.label = EvidenceCardTextSlot(
            text: labelText,
            rect: CGRect(x: leading, y: Self.labelY, width: valueWidth, height: 12)
        )
        negatedTag = isNegated
            ? EvidenceCardTextSlot(
                text: tag,
                rect: CGRect(x: leading, y: Self.valueY + 1, width: pillWidth, height: Self.pillHeight)
            )
            : nil
        if let relPath {
            value = .likeness(
                relPath: relPath,
                rect: CGRect(x: valueX, y: Self.valueY - 4, width: Self.likenessTile, height: Self.likenessTile)
            )
        } else {
            value = .text(EvidenceCardTextSlot(
                text: text,
                rect: CGRect(x: valueX, y: Self.valueY, width: max(valueWidth - inset, 20), height: height - Self.valueY - 9)
            ))
        }
        conflictNote = nil
        spoken = Self.spoken(for: observation, orders: orders)
    }

    /// What VoiceOver reads for `observation`'s row, "Occupation, Farmer": the card builds its row
    /// with it, its hit map carries it to the row's VoiceOver child, and a save speaks the row it wrote with it.
    /// `conflictCount` is how many rows compete for the Property (2 or more says so after the row).
    @MainActor
    static func spoken(for observation: CatalogObservation, orders: NameFormatOrders, conflictCount: Int? = nil) -> String {
        let label = observation.propertyLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        let labelText = label.isEmpty ? observation.propertyKey : label
        let text = likenessRelPath(observation) == nil ? ObservationValueDisplay.string(for: observation, orders: orders) : ""
        let parts = EvidenceCitedPropertyMarks.isNegated(observation)
            ? [labelText, L10n.string(L10n.EvidenceGraph.negatedAccessibility), text]
            : [labelText, text]
        let spoken = parts.filter { !$0.isEmpty }.joined(separator: ", ")
        guard let conflictCount, conflictCount >= 2 else { return spoken }
        return spoken + ", " + L10n.EvidenceGraph.conflictOneOf(count: conflictCount)
    }

    /// This row marked as one of `count` competing values: "one of `count` values" is painted at the
    /// trailing end of the name line and spoken after the row.
    @MainActor
    func competing(
        count: Int, of observation: CatalogObservation, width: CGFloat, paddingX: CGFloat, orders: NameFormatOrders
    ) -> EvidenceCardRowLayout {
        var row = self
        let note = L10n.EvidenceGraph.conflictOneOf(count: count)
        let noteWidth = PVTextMetrics.textWidth(note, font: EvidenceCardFonts.rowLabel, kern: EvidenceCardFonts.rowLabelKern)
        row.conflictNote = EvidenceCardTextSlot(
            text: note,
            rect: CGRect(x: width - paddingX - noteWidth - 2, y: Self.labelY, width: noteWidth + 2, height: 12)
        )
        row.spoken = Self.spoken(for: observation, orders: orders, conflictCount: count)
        return row
    }

    /// This row `delta` taller: its rect and its text value's slot move together.
    func grown(by delta: CGFloat) -> EvidenceCardRowLayout {
        var row = self
        row.rect.size.height += delta
        if case .text(var slot) = value {
            slot.rect.size.height += delta
            row.value = .text(slot)
        }
        return row
    }

    /// Stacks `parts` from `y`, each on the hairline under the last. Returns them placed
    /// and the y under the last one's hairline.
    static func stacked<Part: EvidenceCardStackable>(
        _ parts: [Part], from y: CGFloat
    ) -> (rows: [EvidenceCardPlaced<Part>], end: CGFloat) {
        var y = y
        var rows: [EvidenceCardPlaced<Part>] = []
        for part in parts {
            rows.append(EvidenceCardPlaced(origin: CGPoint(x: 0, y: y), part: part))
            y += part.height + hairline
        }
        return (rows, y)
    }

    /// The row layouts of `observations`, each in a card `width` wide: the one way both kinds build
    /// their rows, with each competing run's rows marked.
    @MainActor
    static func layouts(
        for observations: [CatalogObservation],
        cardinalityByKey: [String: PropertyCardinality],
        width: CGFloat,
        paddingX: CGFloat,
        orders: NameFormatOrders
    ) -> [EvidenceCardRowLayout] {
        var rows = observations.map {
            EvidenceCardRowLayout(observation: $0, width: width, paddingX: paddingX, orders: orders)
        }
        let counts = EvidenceCitedPropertyMarks.conflictCounts(in: observations, cardinalityByKey: cardinalityByKey)
        for (index, observation) in observations.enumerated() {
            guard let count = counts[observation.propertyKey], count >= 2 else { continue }
            rows[index] = rows[index].competing(
                count: count, of: observation, width: width, paddingX: paddingX, orders: orders
            )
        }
        return rows
    }

    /// The hit-map region of each placed row, by its edit-property action id.
    @MainActor
    static func regions(of rows: [EvidenceCardPlaced<EvidenceCardRowLayout>]) -> [String: CGRect] {
        Dictionary(uniqueKeysWithValues: rows.map {
            (EvidenceSubjectCard.editPropertyActionID(observationID: $0.part.observationID), $0.frame($0.part.rect))
        })
    }

    /// What VoiceOver reads for each of `rows`, by observation id.
    static func spokenNames(of rows: [EvidenceCardPlaced<EvidenceCardRowLayout>]) -> [String: String] {
        Dictionary(rows.map { ($0.part.observationID, $0.part.spoken) }, uniquingKeysWith: { first, _ in first })
    }

    /// The image path when the row holds a depiction, else nil.
    static func likenessRelPath(_ observation: CatalogObservation) -> String? {
        guard let path = observation.depiction?.imageRelPath.trimmingCharacters(in: .whitespacesAndNewlines),
              !path.isEmpty else { return nil }
        return path
    }
}

/// A place among a card's rows: a saved row, or the open row that an edit puts in its place.
enum EvidenceCardRowSlot: EvidenceCardStackable {
    case saved(EvidenceCardRowLayout)
    /// The open row editing the Observation `observationID`.
    case open(observationID: String, EvidenceCardOpenRowLayout)

    var height: CGFloat {
        switch self {
        case .saved(let row): row.height
        case .open(_, let row): row.height
        }
    }

    /// The saved row of the slot; nil while it is the open row.
    var saved: EvidenceCardRowLayout? {
        if case .saved(let row) = self { row } else { nil }
    }

    /// The places of a card's rows and what ends them: every saved row, and, while `open` is given, the
    /// open row (built here at the card's `width`), in the place of the row it edits (`open`'s Observation)
    /// with no Add property row after it, else in Add property's. The one placing both card kinds make:
    /// without an open row the Add property row is quiet on an uncited card (`cited` false), a full row on a
    /// cited one.
    @MainActor
    static func placing(
        rows: [EvidenceCardRowLayout],
        open: EvidenceCardOpenRow?,
        cited: Bool,
        width: CGFloat,
        paddingX: CGFloat
    ) -> (slots: [EvidenceCardRowSlot], add: EvidenceCardAddSlot?) {
        let openLayout = open.map {
            EvidenceCardOpenRowLayout(
                step: $0.step, offersNegative: $0.offersNegative, editsPicture: $0.editsPicture,
                width: width, paddingX: paddingX
            )
        }
        var slots = rows.map(EvidenceCardRowSlot.saved)
        var add: EvidenceCardAddSlot? = openLayout.map { .open($0) }
            ?? (cited ? .add(EvidenceCardAddRowLayout(quiet: false, width: width, paddingX: paddingX))
                : .quiet(width: width, paddingX: paddingX))
        if let openLayout, let id = open?.observationID,
           let index = rows.firstIndex(where: { $0.observationID == id }) {
            slots[index] = .open(observationID: id, openLayout)
            add = nil
        }
        return (slots, add)
    }
}

/// A card layout that stacks its rows in ``EvidenceCardRowSlot`` places and ends them with an Add property
/// row or the open row: the one home of how a card reads its saved rows and its open row back.
protocol EvidenceCardRowStacked {
    /// The rows' places, in order: saved rows, and the open row in the place of the row it edits.
    var slots: [EvidenceCardPlaced<EvidenceCardRowSlot>] { get }
    /// The Add property row, or the open row while the card is live: the open row takes its place.
    var add: EvidenceCardPlaced<EvidenceCardAddSlot>? { get }
}

extension EvidenceCardRowStacked {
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

// MARK: - Open row

/// A card's open row: the row a researcher types a new Observation into. It is the same height
/// in every step, so opening it, moving through it and saving never move the rows above it. It is
/// as high as a one-line row, so opening one moves nothing; the open row of a saved picture is as
/// high as the saved picture's row.
/// Rects are local to the row's top-leading corner.
struct EvidenceCardOpenRowLayout: Equatable, Sendable {
    nonisolated static let height: CGFloat = EvidenceCardRowLayout.oneLineHeight
    /// Where the value step's field starts: just under the title, so in a one-line row's height its
    /// underline stays 3 pt clear of the rule under the row.
    nonisolated static let valueFieldY: CGFloat = EvidenceCardRowLayout.valueY - 4
    /// Side of the image tile an open row paints for a picture it edits: smaller than a saved row's
    /// (``EvidenceCardRowLayout/likenessTile``), so the tile fits under the title.
    nonisolated static let likenessTile: CGFloat = 24
    /// The focus rules above and below the row.
    nonisolated static let ruleWidth: CGFloat = 2

    /// The whole row: the card's width by its height.
    private(set) var rect: CGRect
    /// The rule above and the rule below the row.
    private(set) var rules: [CGRect]
    /// The property's name over the field, in the value step.
    private(set) var title: CGRect
    /// Where the step's control sits: centred in the property step, under the title in the value step.
    private(set) var field: CGRect
    /// The Negative checkbox's frame, ring margin included, at the trailing end of the name line;
    /// nil when the row offers none, or its value is edited in the sheet.
    private(set) var negative: CGRect?
    /// The error mark at the row's trailing end.
    private(set) var errorIcon: CGRect
    /// The "Saving" word at the row's trailing end, on the title's line.
    private(set) var status: CGRect
    /// The saved picture's tile, under the title; nil unless the row edits a picture.
    private(set) var tile: CGRect?

    /// This row's height: the standard one, or a saved picture's row's.
    var height: CGFloat { rect.height }

    /// How far the Negative checkbox's label ends from the row's trailing edge.
    nonisolated static let negativeTrailing: CGFloat = 12
    /// The gap between the title and the Negative checkbox.
    nonisolated static let negativeGap: CGFloat = 8

    /// The Negative checkbox's look on the card: the kit's, with the card's row-label font and tracking.
    static var negativeStyle: GraphCanvasCheckboxStyle {
        var style = GraphCanvasCheckboxStyle.standard
        style.labelFont = EvidenceCardFonts.rowLabel
        style.labelKern = EvidenceCardFonts.rowLabelKern
        return style
    }

    @MainActor
    init(
        step: EvidenceCardRowStep, offersNegative: Bool = false, editsPicture: Bool = false,
        width: CGFloat, paddingX: CGFloat
    ) {
        let leading = EvidenceCitedPropertyMarks.leadingInset(shell: paddingX)
        let fieldWidth = width - leading - paddingX - 20
        let fieldHeight = GraphCanvasInputLayout(width: fieldWidth, font: EvidenceCardFonts.field, style: .flat).size.height
        let height = editsPicture ? EvidenceCardRowLayout.likenessHeight : Self.height
        rect = CGRect(x: 0, y: 0, width: width, height: height)
        rules = [
            CGRect(x: 0, y: 0, width: width, height: Self.ruleWidth),
            CGRect(x: 0, y: height - Self.ruleWidth, width: width, height: Self.ruleWidth),
        ]
        var titleWidth = fieldWidth
        if offersNegative {
            let size = GraphCanvasCheckboxLayout(
                label: L10n.string(L10n.EvidenceGraph.rowNegative), style: Self.negativeStyle
            ).size
            let frame = CGRect(
                x: width - Self.negativeTrailing + GraphCanvasFocusRing.width - size.width,
                y: EvidenceCardRowLayout.labelY - GraphCanvasFocusRing.width,
                width: size.width, height: size.height
            )
            negative = frame
            titleWidth = frame.minX - Self.negativeGap - leading
        } else {
            negative = nil
        }
        title = CGRect(x: leading, y: EvidenceCardRowLayout.labelY, width: titleWidth, height: 12)
        let fieldY: CGFloat = step == .value
            ? Self.valueFieldY
            : ((height - fieldHeight) / 2).rounded()
        field = CGRect(x: leading, y: fieldY, width: fieldWidth, height: fieldHeight)
        tile = editsPicture && step == .value
            ? CGRect(x: leading, y: fieldY, width: Self.likenessTile, height: Self.likenessTile)
            : nil
        errorIcon = CGRect(x: width - paddingX - 14, y: 26, width: 14, height: 14)
        status = CGRect(x: width - paddingX - 67, y: EvidenceCardRowLayout.labelY, width: 67, height: 12)
    }
}

/// What takes Add property's place at the end of a card's rows: the Add property row, or, while the
/// card is live, its open row. A live card has no Add property row.
enum EvidenceCardAddSlot: Equatable, Sendable {
    case add(EvidenceCardAddRowLayout)
    case open(EvidenceCardOpenRowLayout)

    var height: CGFloat {
        switch self {
        case .add(let row): row.height
        case .open(let row): row.height
        }
    }

    /// The Add property row of the slot; nil while it is the open row.
    var addRow: EvidenceCardAddRowLayout? {
        if case .add(let row) = self { row } else { nil }
    }

    /// The open row of the slot; nil while it is the Add property row.
    var openRow: EvidenceCardOpenRowLayout? {
        if case .open(let row) = self { row } else { nil }
    }

    /// An uncited card's quiet Add property row, which it always has: it has no rows to edit, so an open
    /// row takes its place and never stands among rows.
    @MainActor
    static func quiet(width: CGFloat, paddingX: CGFloat) -> EvidenceCardAddSlot {
        .add(EvidenceCardAddRowLayout(quiet: true, width: width, paddingX: paddingX))
    }

    /// This slot `delta` taller: only an Add property row grows; the open row is one height.
    func grown(by delta: CGFloat) -> EvidenceCardAddSlot {
        switch self {
        case .add(let row): .add(row.grown(by: delta))
        case .open: self
        }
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

    /// Promote (unpromoted) and the membership row (promoted, a name of one line) are this high, so promoting never moves an edge.
    nonisolated static let height: CGFloat = 36
    /// Width of the Unpromote square; also the footer height, so it is square.
    nonisolated static let unpromoteSlotWidth: CGFloat = 36
    /// The gap between the ref column and the name.
    nonisolated static let refGap: CGFloat = 8
    /// Room kept for the chevron at the handle's trailing end.
    nonisolated static let nameTrailing: CGFloat = 29
    /// The ref column is as wide as the longest ref the footer paints, so the name gets the rest of the row.
    @MainActor static var refWidth: CGFloat { PVTextMetrics.textWidth("CPR-2AB91", font: EvidenceCardFonts.footerRef) }
    /// The whole footer: the card's width by its height.
    var rect: CGRect
    var content: Content

    var height: CGFloat { rect.height }

    /// The footer is always `height`; a promoted name is one line, cut with an ellipsis to fit.
    @MainActor
    init(promoted: Bool, width: CGFloat, paddingX: CGFloat) {
        let nameX = paddingX + Self.refWidth + Self.refGap
        let nameWidth = width - Self.unpromoteSlotWidth - 1 - Self.nameTrailing - nameX
        rect = CGRect(x: 0, y: 0, width: width, height: Self.height)
        if promoted {
            let slot = CGRect(x: width - Self.unpromoteSlotWidth, y: 0, width: Self.unpromoteSlotWidth, height: Self.height)
            let hairline = CGRect(x: slot.minX - 1, y: 8, width: 1, height: Self.height - 16)
            let handle = CGRect(x: 0, y: 0, width: hairline.minX, height: Self.height)
            let nameTop = rect.midY - 8
            content = .promoted(
                handle: handle, hairline: hairline, slot: slot,
                ref: CGRect(x: paddingX, y: nameTop + 1, width: Self.refWidth, height: 14),
                name: CGRect(x: nameX, y: nameTop, width: nameWidth, height: 16),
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

    /// The membership row's name as the footer paints it: the record's name, else the kind's
    /// "open" words, italic unless a stored name.
    @MainActor
    static func promotedName(
        for subject: EvidenceGraphPlacedSubject, orders: NameFormatOrders
    ) -> (text: String, italic: Bool)? {
        guard let membership = subject.membership else { return nil }
        let stored = ConclusionSummaryDisplay.namedTitle(membership: membership, orders: orders)
        let text = stored?.text ?? L10n.string(subject.kind.descriptor.copy.openPage)
        switch stored {
        case .name?: return (text, false)
        case .label?, .ref?, nil: return (text, true)
        }
    }
}
