import Foundation

/// One page of Promote (S9-44): a row list, not a step machine. Decisions
/// live here. The model loads the proposal and promotes Done.
struct PromoteFlow: Equatable, Sendable {
    /// Default name orders for row titles. Empty keeps stored part order.
    var nameOrders = NameFormatOrders()

    enum Target: Equatable, Sendable {
        /// No choice yet. Every row Promote suggests no record for starts here, so Skip and New are explicit.
        case unset
        case handle(id: String, ref: String, title: PVTitleSource?)
        case newKind
        case skip

        var token: String {
            switch self {
            case .unset: ""
            case .handle(let id, _, _): Self.handleToken(id)
            case .newKind: "new"
            case .skip: "skip"
            }
        }

        /// The menu option value that stands for the record with this id.
        static func handleToken(_ id: String) -> String { "handle:\(id)" }

        /// The menu option value for "Find another record…": a sentinel that opens a search and is
        /// never a target.
        static let findToken = "find"

        var handleID: String? {
            if case .handle(let id, _, _) = self { return id }
            return nil
        }

        var handleRef: String? {
            if case .handle(_, let ref, _) = self { return ref }
            return nil
        }
    }

    /// Why a suggested row moved on the last proposal. The page words it.
    enum Reason: Equatable, Sendable {
        /// Reached from this neighbor row once it was matched, through the link this bridge records
        /// (empty when the link is only implied).
        case via(neighborID: String, bridgeID: String)
        /// Settling put this row's pair here because of this neighbor.
        case neighborPlaced(neighborID: String)
        /// Settling moved this row's pair because of this neighbor.
        case neighborMoved(neighborID: String)
        /// Settling released this row's pair because of this neighbor.
        case neighborReleased(neighborID: String)

        /// Why settling released an earlier pair of this row; nil when it did not.
        init?(move proposal: CatalogPromoteGraphAlignmentRow) {
            guard let code = proposal.moveReason, !proposal.moveNeighborSubjectID.isEmpty else { return nil }
            let id = proposal.moveNeighborSubjectID
            switch code {
            case .neighborPlaced: self = .neighborPlaced(neighborID: id)
            case .neighborMoved: self = .neighborMoved(neighborID: id)
            case .neighborReleased: self = .neighborReleased(neighborID: id)
            case .unrecognized: return nil
            }
        }

        /// The neighbor the proposal reached this row from; nil when it did not.
        init?(via proposal: CatalogPromoteGraphAlignmentRow) {
            guard !proposal.viaNeighborSubjectID.isEmpty else { return nil }
            self = .via(neighborID: proposal.viaNeighborSubjectID, bridgeID: proposal.viaBridgeSubjectID)
        }
    }

    /// Whether a connection promotes on Done, and if not, why.
    enum ConnectionState: Equatable, Sendable {
        case promotes
        /// An end does not promote: `endID` is the Subject Go names as waiting, and `why` is Go's
        /// outcome for it (skipped, unset or not on the page).
        case waits(endID: String?, why: PromoteConnectionOutcome)
        /// Both ends land on one record; `ref` is that record's.
        case selfLink(ref: String)
        /// Filing it would make places loop.
        case closesCycle

        /// The Subject the connection waits for; nil when it promotes, is a self-link or would loop.
        var waitingEndID: String? {
            if case .waits(let endID, _) = self { return endID }
            return nil
        }
    }

    /// Why a row may be the same entity as another row on this page.
    enum DuplicateNote: Equatable, Sendable {
        /// Both rows land on one handle (or the other took the one this wanted).
        case sharesHandle(otherName: String, ref: String)
        /// Both rows mint New handles and their values match.
        case alsoNew(otherName: String)
    }

    struct Alternative: Equatable, Sendable, Identifiable {
        var id: String
        var ref: String
        /// The menu's form: a person sorted ("Smith, John"). Every other kind reads the same everywhere.
        /// Nil when the engine titles the record by its ref or sent no summary: the ref then shows alone.
        var title: PVTitleSource?
        /// Dates, place, or other secondary line under the name.
        var subtitle: String = ""
    }

    /// Which targets would leave a record titled by its ref, as the last proposal said: Promote then
    /// offers a research label there.
    struct TitledByRef: Equatable, Sendable {
        /// A record minted for the row's Subject.
        var new = false
        /// The records the row can join.
        var handles: Set<String> = []
    }

    struct Row: Equatable, Sendable, Identifiable {
        var subjectID: String
        var kind: EvidencePrimaryKind
        var name: String
        var ref: String
        var anchor: Bool
        var target: Target
        var menu: [Alternative]
        var decided: Bool
        /// A suggested row whose target moved on the last proposal.
        var updated: Bool
        /// Ref of the stronger handle a decided row's neighbors point at.
        var conflictNote: String?
        /// The row the proposal says this one may duplicate.
        var proposedDuplicateOf: String?
        var duplicateNote: DuplicateNote?
        /// What the Updated caption words: why settling moved this row, else the neighbor the proposal reached it from; nil when it names neither.
        var caption: Reason? = nil
        /// An Event's date as the Events list lists it, without the source's words for it; empty for anything else.
        var date: String = ""
        /// Which targets would leave the record titled by its ref (Go's call, rebuilt by every proposal).
        var titledByRef = TitledByRef()
        /// The research label as typed; kept whatever the target, sent only while the field shows.
        var label = ""
        var id: String { subjectID }

        /// Whether the row offers a research label: its target would leave the record titled by its ref.
        /// An anchor, an unset row and Skip never do.
        var offersLabel: Bool {
            guard !anchor else { return false }
            switch target {
            case .newKind: return titledByRef.new
            case .handle(let id, _, _): return titledByRef.handles.contains(id)
            case .unset, .skip: return false
            }
        }

        /// Whether the row shows the research label field with text typed in it.
        var hasTypedLabel: Bool {
            offersLabel && PVInlineDraft<String>.textDiffers(label, "")
        }

        /// Whether leaving the page would lose this row's work: it is decided, or it shows a typed label.
        var hasUnsavedWork: Bool {
            decided || hasTypedLabel
        }

        /// The menu item a record token names, the one decoder of `Target.handleToken`.
        func menuItem(forToken token: String) -> Alternative? {
            menu.first { Target.handleToken($0.id) == token }
        }

        /// The ref the page names this row by: its record's when it has one, else its Source ref.
        var shownRef: String { target.handleRef ?? ref }
    }

    @dynamicMemberLookup
    struct Bridge: Equatable, Sendable, Identifiable {
        var fact: BridgeFact
        var state: ConnectionState
        var id: String { fact.id }
        var promotes: Bool { state == .promotes }

        subscript<T>(dynamicMember key: KeyPath<BridgeFact, T> & Sendable) -> T { fact[keyPath: key] }

        func name(of endID: String?) -> String { fact.name(of: endID) }
    }

    /// What a row says of a connection's other end when that end is not a row to work on.
    struct OtherEnd: Equatable, Sendable {
        var name: String
        /// The end is already promoted (an anchor), not just missing from the page.
        var promoted: Bool
    }

    /// A connection as one row shows it.
    struct RowConnection: Equatable, Sendable, Identifiable {
        var bridge: Bridge
        var otherEnd: OtherEnd?
        var id: String { bridge.id }
    }

    struct Anchor: Equatable, Sendable {
        var id: String
        var ref: String
        /// Nil when the handle is titled by its ref: the ref then shows alone.
        var title: PVTitleSource?
    }

    struct SubjectFact: Equatable, Sendable {
        var id: String
        var kind: EvidencePrimaryKind
        var name: String
        var ref: String
        /// Set when the subject is already promoted.
        var anchor: Anchor?
        /// An Event's date as the Events list lists it, without the source's words for it; empty for anything else.
        var date: String = ""
    }

    struct BridgeFact: Equatable, Sendable {
        var id: String
        var sentence: String
        /// The connection's term in lowercase ("spouse"): a row's reason names it; nil when the
        /// connection has none.
        var term: String?
        var endAName: String = ""
        var endBName: String = ""
        var mark: PVMarkKey = .subjectRelationship
        var endA: String?
        var endB: String?

        /// The name of one end, as its row reads; empty when `endID` is neither end.
        func name(of endID: String?) -> String {
            guard let endID else { return "" }
            if endID == endA { return endAName }
            if endID == endB { return endBName }
            return ""
        }
    }

    var entryID: String
    var mappedRest = false
    var rows: [Row] = []
    var bridges: [BridgeFact] = []
    /// What Done will do with each unfiled connection, as the last proposal said, by bridge id.
    /// Go decides every state; a bridge with no outcome is not shown or counted.
    private(set) var outcomes: [String: CatalogPromoteGraphAlignmentConnection] = [:]
    var revision: Int64 = 0
    var saving = false
    /// Whether a proposal has loaded the rows: before it, no row has a target to send.
    private(set) var loaded = false
    var staleNote: String?
    var manual = false

    /// The rows decided by hand or fixed: what Done sends as decided.
    var decidedRows: [Row] { rows.filter(\.decided) }

    /// How many rows show a typed research label that Done has not saved.
    var unsavedLabelCount: Int { rows.filter(\.hasTypedLabel).count }

    /// Work made by hand that Done has not saved, a decision or a typed research label; a row that left
    /// the proposal is nothing to lose.
    var hasUnsavedDecisions: Bool { manual && rows.contains(where: \.hasUnsavedWork) }

    var visibleRows: [Row] {
        guard mappedRest else { return rows.filter { $0.subjectID == entryID } }
        return rows
    }

    /// One block of the page: a kind's rows to work and its already-promoted anchors.
    struct Section {
        /// The kind's type key.
        var id: String
        var title: LocalizedStringResource
        var meta: String
        var rows: [Row]
        var anchors: [Row]
    }

    /// The page's sections: one per kind in `kinds` (the palette's order), then any other kind that
    /// has rows, in `allCases` order. A kind with no rows and no anchors has none.
    func sections(kinds: [EvidencePrimaryKind]) -> [Section] {
        let working = visibleRows.filter { !$0.anchor }
        let anchors = mappedRest ? rows.filter(\.anchor) : []
        var ordered: [EvidencePrimaryKind] = []
        for kind in kinds + EvidencePrimaryKind.allCases where !ordered.contains(kind) {
            ordered.append(kind)
        }
        return ordered.compactMap { kind in
            let kindRows = working.filter { $0.kind == kind }
            let promoted = anchors.filter { $0.kind == kind }
            guard !kindRows.isEmpty || !promoted.isEmpty else { return nil }
            let total = kindRows.count + promoted.count
            let meta = promoted.isEmpty
                ? L10n.Promote.sectionCount(total)
                : L10n.Promote.sectionCountPromoted(rows: total, promoted: promoted.count)
            return Section(
                id: kind.rawValue, title: kind.descriptor.copy.promoteSection,
                meta: meta, rows: kindRows, anchors: promoted
            )
        }
    }

    var restCount: Int { rows.filter { $0.subjectID != entryID }.count }

    var promoteCount: Int {
        scope.filter { row in
            guard !row.anchor else { return false }
            switch row.target {
            case .handle, .newKind: return true
            case .skip, .unset: return false
            }
        }.count
    }

    var skipCount: Int { scope.filter { !$0.anchor && $0.target == .skip }.count }

    /// Rows with no target yet.
    var unsetCount: Int { scope.filter { !$0.anchor && $0.target == .unset }.count }

    /// Every visible row has a target. An unset row blocks Done.
    var targetsChosen: Bool {
        unsetCount == 0
    }

    var connectionCount: Int { connections.filter(\.promotes).count }

    private var scope: [Row] { visibleRows }

    /// The one Subject a proposal is asked about: the page's entry, until the rest is mapped; nil
    /// for every Subject. Done sends the same rows.
    var onlySubjectID: String? { mappedRest ? nil : entryID }

    /// Every connection Go reported as not yet promoted, with whether it promotes and, if not, why.
    /// The page words each state and decides none.
    var connections: [Bridge] {
        bridges.compactMap { fact in
            outcomes[fact.id].map { Bridge(fact: fact, state: state(of: $0, for: fact)) }
        }
    }

    private func state(of connection: CatalogPromoteGraphAlignmentConnection, for fact: BridgeFact) -> ConnectionState {
        let waiting = connection.waitingSubjectID.isEmpty ? nil : connection.waitingSubjectID
        switch connection.outcome {
        case .files: return .promotes
        case .skipped, .unset, .notOnPage: return .waits(endID: waiting, why: connection.outcome)
        case .selfLink: return .selfLink(ref: row(fact.endA)?.shownRef ?? row(fact.endB)?.shownRef ?? "")
        case .cycle: return .closesCycle
        case .unrecognized: return .waits(endID: nil, why: .notOnPage)
        }
    }

    /// Each connection under every end that is a working row, keyed by the row's subject id and
    /// ordered by state, then sentence. The other end gets a note when it is not a working row.
    var connectionsByRow: [String: [RowConnection]] {
        let working = Set(scope.filter { !$0.anchor }.map(\.subjectID))
        let anchors = Set(rows.filter(\.anchor).map(\.subjectID))
        var byRow: [String: [RowConnection]] = [:]
        for bridge in connections {
            let ends = [bridge.endA, bridge.endB]
            var seen = Set<String>()
            for case let end? in ends where working.contains(end) && seen.insert(end).inserted {
                let far = end == bridge.endA ? bridge.endB : bridge.endA
                var note: OtherEnd?
                if let far, !working.contains(far) {
                    let name = bridge.name(of: far)
                    if !name.isEmpty { note = OtherEnd(name: name, promoted: anchors.contains(far)) }
                }
                byRow[end, default: []].append(RowConnection(bridge: bridge, otherEnd: note))
            }
        }
        for key in byRow.keys {
            byRow[key]?.sort(by: Self.shownBefore)
        }
        return byRow
    }

    private static func stateRank(_ state: ConnectionState) -> Int {
        switch state {
        case .promotes: 0
        case .waits: 1
        case .selfLink, .closesCycle: 2
        }
    }

    private static func shownBefore(_ a: RowConnection, _ b: RowConnection) -> Bool {
        let rankA = stateRank(a.bridge.state)
        let rankB = stateRank(b.bridge.state)
        if rankA != rankB { return rankA < rankB }
        switch a.bridge.sentence.localizedStandardCompare(b.bridge.sentence) {
        case .orderedAscending: return true
        case .orderedDescending: return false
        case .orderedSame: return a.id < b.id
        }
    }

    /// The bridge on the page with this Subject id, or nil when it is not on the page.
    func bridge(_ id: String) -> BridgeFact? {
        bridges.first { $0.id == id }
    }

    /// The row for this Subject, or nil when it is not on the page.
    func row(_ subjectID: String?) -> Row? {
        guard let subjectID else { return nil }
        return rows.first { $0.subjectID == subjectID }
    }

    mutating func load(
        entryID: String,
        proposal: CatalogPromoteGraphAlignmentProposal,
        subjects: [SubjectFact],
        bridges: [BridgeFact]
    ) {
        self.entryID = entryID
        loaded = true
        self.bridges = bridges
        outcomes = Self.outcomes(of: proposal)
        revision = proposal.revision
        let byID = Dictionary(uniqueKeysWithValues: subjects.map { ($0.id, $0) })
        rows = proposal.rows.compactMap { proposalRow in
            guard let fact = byID[proposalRow.subjectID] else { return nil }
            return Self.makeRow(proposalRow, fact: fact, previous: nil, orders: nameOrders)
        }
        noteDuplicates()
    }

    private static func outcomes(of proposal: CatalogPromoteGraphAlignmentProposal) -> [String: CatalogPromoteGraphAlignmentConnection] {
        Dictionary(proposal.connections.map { ($0.bridgeSubjectID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    mutating func mapRest() {
        mappedRest = true
    }

    /// Returns true when suggested rows should be proposed again.
    @discardableResult
    mutating func setTarget(subjectID: String, token: String) -> Bool {
        guard let index = rows.firstIndex(where: { $0.subjectID == subjectID }), !rows[index].anchor else { return false }
        guard let next = target(for: token, on: rows[index]) else { return false }
        return select(next, at: index)
    }

    /// Holds a record Promote did not offer: it joins the row's menu as the
    /// researcher's choice, titled as the menu titles every record, then is
    /// selected like a menu pick. Returns true when suggested rows should be
    /// proposed again.
    @discardableResult
    mutating func hold(subjectID: String, id: String, ref: String, summary: CatalogConclusionSummary?) -> Bool {
        guard !id.isEmpty,
              let index = rows.firstIndex(where: { $0.subjectID == subjectID }),
              !rows[index].anchor else { return false }
        let item: Alternative
        if let offered = rows[index].menu.first(where: { $0.id == id }) {
            item = offered
        } else {
            item = Self.item(
                id: id, ref: ref, summary: summary, orders: nameOrders
            )
            rows[index].menu.append(item)
        }
        return select(.handle(id: item.id, ref: item.ref, title: item.title), at: index)
    }

    /// Types a research label on a working row. It does not decide the row: the target stays the
    /// proposal's, and no proposal is asked for.
    mutating func setLabel(subjectID: String, text: String) {
        guard let index = rows.firstIndex(where: { $0.subjectID == subjectID }), !rows[index].anchor else { return }
        rows[index].label = text
        manual = true
    }

    /// Selects a target on a working row: the old target's caption goes, the
    /// row is decided. Returns true.
    private mutating func select(_ next: Target, at index: Int) -> Bool {
        if next != rows[index].target {
            // The caption worded a move of the old target.
            rows[index].target = next
            rows[index].caption = nil
        }
        rows[index].decided = true
        rows[index].updated = false
        manual = true
        noteDuplicates()
        return true
    }

    /// The targets for these rows as the page holds them, for a proposal: a handle, New, or Skip.
    /// An unset row has none.
    func fixed(for rows: [Row]) -> [CatalogPromoteGraphAlignmentFixed] {
        rows.compactMap { fixedTarget(of: $0) }
    }

    private func fixedTarget(of row: Row) -> CatalogPromoteGraphAlignmentFixed? {
        switch row.target {
        case .handle(let id, _, _):
            return CatalogPromoteGraphAlignmentFixed(subjectID: row.subjectID, handleID: id)
        case .newKind:
            return CatalogPromoteGraphAlignmentFixed(subjectID: row.subjectID, target: .new)
        case .skip:
            return CatalogPromoteGraphAlignmentFixed(subjectID: row.subjectID, target: .skip)
        case .unset:
            return nil
        }
    }

    /// Fold a new proposal. Decided rows keep their choice.
    mutating func merge(_ proposal: CatalogPromoteGraphAlignmentProposal, subjects: [SubjectFact]) {
        outcomes = Self.outcomes(of: proposal)
        revision = proposal.revision
        let byID = Dictionary(uniqueKeysWithValues: subjects.map { ($0.id, $0) })
        let previous = Dictionary(uniqueKeysWithValues: rows.map { ($0.subjectID, $0) })
        rows = proposal.rows.compactMap { proposalRow in
            guard let fact = byID[proposalRow.subjectID] else { return nil }
            return Self.makeRow(proposalRow, fact: fact, previous: previous[proposalRow.subjectID], orders: nameOrders)
        }
        noteDuplicates()
    }

    /// The rows Done sends, one per row it promotes, each with its research label while the field shows.
    func batchRows() -> [CatalogPromoteBatchRow] {
        promotedRows.compactMap { row in
            fixedTarget(of: row).map { CatalogPromoteBatchRow(fixed: $0, label: row.offersLabel ? row.label : "") }
        }
    }

    /// The rows Done promotes: visible, not already promoted, with a target.
    private var promotedRows: [Row] {
        scope.filter { !$0.anchor && $0.target != .unset }
    }

    /// Rows that would land on one handle, or that the proposal says may be
    /// the same entity, name each other.
    private mutating func noteDuplicates() {
        var owners: [String: [Int]] = [:]
        for index in rows.indices {
            rows[index].duplicateNote = nil
            if let id = rows[index].target.handleID, !rows[index].anchor {
                owners[id, default: []].append(index)
            }
        }
        for (_, indexes) in owners where indexes.count > 1 {
            for index in indexes {
                guard let ref = rows[index].target.handleRef else { continue }
                let other = indexes.first { $0 != index } ?? index
                rows[index].duplicateNote = .sharesHandle(otherName: rows[other].name, ref: ref)
            }
        }
        for index in rows.indices where rows[index].duplicateNote == nil && !rows[index].anchor {
            guard let otherID = rows[index].proposedDuplicateOf,
                  let other = row(otherID)
            else { continue }
            if let ref = other.target.handleRef {
                rows[index].duplicateNote = .sharesHandle(otherName: other.name, ref: ref)
            } else if rows[index].target == .newKind, other.target == .newKind {
                rows[index].duplicateNote = .alsoNew(otherName: other.name)
            }
        }
    }

    /// The target a menu token names on this row; nil for a token that names none (the search
    /// entry, an unknown token, a record not in the menu).
    private func target(for token: String, on row: Row) -> Target? {
        if token == Target.skip.token { return .skip }
        if token == Target.newKind.token { return .newKind }
        if let alt = row.menuItem(forToken: token) {
            return .handle(id: alt.id, ref: alt.ref, title: alt.title)
        }
        return nil
    }

    private static func makeRow(
        _ proposal: CatalogPromoteGraphAlignmentRow,
        fact: SubjectFact,
        previous: Row?,
        orders: NameFormatOrders
    ) -> Row {
        if let anchor = fact.anchor {
            return Row(
                subjectID: fact.id, kind: fact.kind, name: fact.name, ref: fact.ref,
                anchor: true,
                target: .handle(id: anchor.id, ref: anchor.ref, title: anchor.title),
                menu: [],
                decided: false, updated: false, conflictNote: nil, proposedDuplicateOf: nil, duplicateNote: nil,
                date: fact.date
            )
        }
        let menu = menu(for: proposal, orders: orders)
        let drafted = draftTarget(proposal, menu: menu)
        let caption = Reason(move: proposal) ?? Reason(via: proposal)
        if let previous, previous.decided {
            var kept = previous
            kept.conflictNote = proposal.conflictWithFixed ? proposal.alternatives.first?.handleRef : nil
            kept.caption = caption
            kept.proposedDuplicateOf = duplicateOf(proposal)
            kept.titledByRef = titledByRef(proposal)
            return kept
        }
        let updated = previous.map { !$0.anchor && $0.target != drafted } ?? false
        return Row(
            subjectID: fact.id, kind: fact.kind, name: fact.name, ref: fact.ref,
            anchor: false,
            target: drafted, menu: menu,
            decided: false, updated: updated, conflictNote: nil,
            proposedDuplicateOf: duplicateOf(proposal), duplicateNote: nil,
            caption: caption, date: fact.date,
            titledByRef: titledByRef(proposal), label: previous?.label ?? ""
        )
    }

    private static func titledByRef(_ proposal: CatalogPromoteGraphAlignmentRow) -> TitledByRef {
        TitledByRef(new: proposal.newTitledByRef, handles: proposal.titledByRefHandleIDs)
    }

    private static func duplicateOf(_ proposal: CatalogPromoteGraphAlignmentRow) -> String? {
        proposal.possibleDuplicate && !proposal.duplicateOfSubjectID.isEmpty ? proposal.duplicateOfSubjectID : nil
    }

    /// Where the row starts is Go's call (`graphalign.Row.Start`): a record named by `target` and
    /// `handleID`, or nothing, which leaves the choice open so Skip and New are the researcher's.
    private static func draftTarget(_ proposal: CatalogPromoteGraphAlignmentRow, menu: [Alternative]) -> Target {
        if proposal.target == .handle, let first = menu.first, first.id == proposal.handleID {
            return .handle(id: first.id, ref: first.ref, title: first.title)
        }
        return .unset
    }

    private static func menu(for proposal: CatalogPromoteGraphAlignmentRow, orders: NameFormatOrders) -> [Alternative] {
        var out: [Alternative] = []
        if proposal.target == .handle, !proposal.handleID.isEmpty {
            out.append(item(id: proposal.handleID, ref: proposal.handleRef, summary: proposal.summary, orders: orders))
        }
        for alt in proposal.alternatives where alt.handleID != proposal.handleID {
            out.append(item(id: alt.handleID, ref: alt.handleRef, summary: alt.summary, orders: orders))
        }
        return out
    }

    /// One menu item, titled sorted and subtitled from the record's summary, whichever way the
    /// record reached the menu.
    private static func item(
        id: String,
        ref: String,
        summary: CatalogConclusionSummary?,
        orders: NameFormatOrders
    ) -> Alternative {
        Alternative(
            id: id, ref: ref,
            title: summary.flatMap { ConclusionSummaryDisplay.namedTitle($0, style: .sorted, orders: orders) },
            subtitle: summary.map(ConclusionSummaryDisplay.secondary) ?? ""
        )
    }
}
