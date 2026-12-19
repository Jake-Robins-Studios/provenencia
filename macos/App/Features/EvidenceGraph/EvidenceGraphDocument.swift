import AppKit
import SwiftUI

// MARK: - Document (paint-only; AppKit owns pointer)

/// Reads live drag offsets so the document can grow before the drop, without
/// the SwiftUI base layer following every pointer event (cards are canvas
/// items, not part of it).
struct EvidenceGraphDragCanvasSize: View {
    let snapshot: EvidenceGraphSnapshot
    @Bindable var pointer: GraphCanvasPointerController
    @Bindable var model: EvidenceGraphModel

    var body: some View {
        let board = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot, dragOffsets: pointer.offsets)
        )
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onChange(of: board) { _, board in
                guard pointer.draggingItemID != nil else { return }
                model.liveCanvas = board
            }
            .onChange(of: pointer.draggingItemID) { _, id in
                if id == nil {
                    model.liveCanvas = nil
                }
            }
    }
}

/// The selection rectangle, drawn in the document so it scales with zoom. This
/// is the only reader of ``GraphCanvasPointerController/marqueeRect`` (grid
/// space): the document body must not follow a property that changes every
/// pointer event.
struct EvidenceGraphMarquee: View {
    @Bindable var pointer: GraphCanvasPointerController
    @Environment(\.graphCanvasContentOrigin) private var origin

    var body: some View {
        if let grid = pointer.marqueeRect {
            let rect = GraphCanvasCoordinates.documentRect(grid, origin: origin)
            Rectangle()
                .fill(PVColor.accent.opacity(0.09))
                .overlay(Rectangle().stroke(PVColor.accent, lineWidth: 1.5))
                .frame(width: rect.width, height: rect.height)
                .offset(x: rect.minX, y: rect.minY)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

struct EvidenceGraphDocument: View {
    @Bindable var graphHandle: QueryHandle<EvidenceGraphRows>
    @Bindable var fieldsHandle: QueryHandle<PropertiesSnapshot>
    @Bindable var model: EvidenceGraphModel
    let canvas: EvidenceGraphCanvas
    let navigation: WorkspaceNavigation
    @Environment(\.graphCanvasPointer) private var pointer
    @Environment(\.graphCanvasItems) private var items

    var body: some View {
        Group {
            if let pointer, let items {
                EvidenceGraphDocumentBody(
                    graphHandle: graphHandle,
                    fieldsHandle: fieldsHandle,
                    model: model,
                    canvas: canvas,
                    navigation: navigation,
                    pointer: pointer,
                    items: items
                )
            } else {
                Color.clear
                    .frame(width: canvas.size.width, height: canvas.size.height)
            }
        }
        .frame(width: canvas.size.width, height: canvas.size.height)
    }
}

/// The graph's base layer (grid, edges, rubber band, empty state), the placement preview and
/// the controller for its cards.
///
/// Cards are ``GraphCanvasItem``s: AppKit hosts and positions each one, and a
/// drag moves its view without running this body. Nothing here may read
/// ``GraphCanvasPointerController/offsets`` — observation is per property, so a
/// read would re-run this body on every pointer event. ``EvidenceGraphEdgesHost``
/// is the one view that follows live offsets.
struct EvidenceGraphDocumentBody: View {
    @Bindable var graphHandle: QueryHandle<EvidenceGraphRows>
    @Bindable var fieldsHandle: QueryHandle<PropertiesSnapshot>
    @Bindable var model: EvidenceGraphModel
    let canvas: EvidenceGraphCanvas
    let navigation: WorkspaceNavigation
    @Bindable var pointer: GraphCanvasPointerController
    let items: GraphCanvasItemLayer
    /// Painted card layouts; hit targets and edges follow these, not constants.
    @State private var cardLayouts = EvidenceCardLayoutStore()
    @Environment(\.graphCanvasViewport) private var viewport

    private var snapshot: EvidenceGraphSnapshot {
        model.displaySnapshot
    }

    private var subjects: [EvidenceGraphPlacedSubject] {
        snapshot.subjects
    }

    private var bridges: [EvidenceGraphPlacedBridge] {
        snapshot.bridges
    }

    private var inputMode: EvidenceCanvasInputMode {
        model.inputMode
    }

    private var selectedBridgeID: String? {
        bridges.contains(where: { $0.id == model.selection.single })
            ? model.selection.single
            : nil
    }

    private var contentSize: CGSize { canvas.size }

    var body: some View {
        let _ = model.renderCounts.bump(.documentBody)
        ZStack(alignment: .topLeading) {
            GraphCanvasGridView(contentSize: contentSize)
                .accessibilityHidden(true)

            EvidenceGraphEdgesHost(
                pointer: pointer,
                snapshot: snapshot,
                selectedBridgeID: selectedBridgeID,
                layouts: cardLayouts.layouts
            )
            .frame(width: contentSize.width, height: contentSize.height)

            if case .connecting = inputMode,
               let originID = model.tool?.connectOrigin,
               let origin = snapshot.primary(id: originID),
               let cursor = model.connectHoverPoint
            {
                EvidenceGraphConnectRubberBand(
                    origin: origin,
                    gridCursor: cursor,
                    layout: cardLayouts.layout(for: origin.id)
                )
                    .frame(width: contentSize.width, height: contentSize.height)
            }

            if subjects.isEmpty, bridges.isEmpty, graphHandle.status == .ready, !model.graphIsGone, inputMode == .idle {
                emptyOverlay
            }

            EvidenceGraphMarquee(pointer: pointer)

            EvidenceGraphDragCanvasSize(snapshot: snapshot, pointer: pointer, model: model)
        }
        .frame(width: contentSize.width, height: contentSize.height)
        .onAppear { wirePointer() }
        // A location asked for a Subject: scroll to its card once the reads have placed it, then let go
        // of the ask, so a canvas that mounts later keeps the camera it was left on.
        .onChange(of: model.pendingFocus, initial: true) { _, focus in
            guard let focus else { return }
            viewport?.center(onGridPoint: focus)
            model.clearPendingFocus()
        }
        // A row opened: the zoom goes to 100% (the list is drawn at actual size) and the card
        // shows with room under it for the list, scrolling the least distance.
        .onChange(of: model.entry.revealRequest) { _, _ in
            revealOpenRow()
        }
        // A key moved the focus to another card or part: scroll the least distance that shows it.
        .onChange(of: model.focusRevealRequest) { _, _ in
            revealFocus(model.resolvedCardFocus)
        }
        // The Graph menu's Go to Cards: the canvas takes the keys from wherever they are, as an arrival
        // from before the first card, so the remembered card, else the first, is focused.
        .onChange(of: model.goToRequest) { _, request in
            guard request?.landing == .cards, !navigation.leaveCheck.showsSheet else { return }
            viewport?.takeKeys(arrival: .next)
        }
        .onChange(of: inputMode) { _, _ in
            syncPointerMode()
        }
        .onChange(of: model.citeAvailability) { _, _ in
            publishHitTargets()
        }
        // A rename or a changed row speaks differently: VoiceOver's children follow the text.
        .onChange(of: model.displayText) { _, _ in
            publishHitTargets()
        }
        .onChange(of: pointer.draggingItemID) { _, _ in
            publishHitTargets()
        }
        // The placement preview is an item: it moves with the hover cell and is
        // rebuilt only when the armed kind changes.
        .onChange(of: previewToken, initial: true) { _, _ in
            pushPreview()
        }
        // Cards change only when what they draw does — never per drag frame.
        .onChange(of: cards, initial: true) { _, cards in
            model.settleCardFocus()
            pushItems(cards)
        }
        .onChange(of: EvidenceGraphHitRefresh.token(subjects: subjects, bridges: bridges)) { _, _ in
            cardLayouts.retain(only: Set(subjects.map(\.id) + bridges.map(\.id)))
            publishHitTargets()
        }
        // A card's painted layout moved (wrap, new row, footer swap): re-anchor its hits.
        .onChange(of: cardLayouts.layouts) { _, _ in
            publishHitTargets()
        }
    }

    /// Air around the revealed rect, in grid points. The list's room is added to the rect itself.
    private static let revealMargin: CGFloat = 24

    /// Brings the focused part, else its card, into view at the zoom the researcher has.
    private func revealFocus(_ focus: GraphCanvasFocus.Resolved) {
        guard let item = focus.item,
              let target = pointer.hitTargets.first(where: { $0.id == item })
        else { return }
        let rect = focus.part.flatMap { part in target.actions.first { $0.id == part }?.frame } ?? target.frame
        viewport?.reveal(gridRect: rect, margin: Self.revealMargin, magnification: viewport?.magnification ?? 1)
    }

    private func revealOpenRow() {
        guard let subjectID = model.entry.liveSubjectID, let layout = cardLayouts.layouts[subjectID] else { return }
        var rect: CGRect
        if let placed = snapshot.primary(id: subjectID) {
            rect = EvidenceSubjectCard.edgeFrame(for: placed, layout: layout)
        } else if let placed = snapshot.bridge(id: subjectID) {
            rect = EvidenceBridgeCard.contentFrame(for: placed, layout: layout)
        } else {
            return
        }
        rect.size.height += GraphCanvasPickerListLayout.maxHeight(font: EvidenceCardFonts.field)
        viewport?.reveal(gridRect: rect, margin: Self.revealMargin, magnification: 1)
    }

    private func wirePointer() {
        syncPointerMode()
        publishHitTargets()
        let model = model
        let navigation = navigation
        items.onRotorSelect = { id in
            model.pickCard(id: id)
        }
        pointer.onSelect = { id in
            model.pickCard(id: id)
        }
        pointer.onDeselect = {
            model.selectSubject(id: nil)
        }
        pointer.onDragBegan = { id in
            model.beginGroupDrag(anchor: id)
        }
        pointer.onToggleSelect = { id in
            model.toggleSubjectInSelection(id: id)
        }
        pointer.onMarqueeEnded = { ids, additive in
            model.finishRectangleSelection(ids, additive: additive)
        }
        pointer.onDragEnded = { id, delta in
            _ = model.commitGroupDrag(anchor: id, delta: delta)
        }
        pointer.onPlace = { point in
            model.beginCreate(at: point)
        }
        pointer.onConnectPick = { id in
            Task { await model.handleConnectPick(subjectID: id) }
        }
        // A saved row's and a sentence's menu items are also their VoiceOver actions.
        items.accessibilityActions = { itemID, actionID in
            guard let target = model.menuTarget(subjectID: itemID, actionID: actionID) else { return [] }
            return EvidenceRowMenu.items(target: target) { menuActionID in
                if let location = model.performMenuAction(subjectID: itemID, target: target, actionID: menuActionID) {
                    navigation.go(to: location)
                }
            }
            .filter(\.isEnabled)
            .map { item in
                NSAccessibilityCustomAction(name: L10n.string(item.title)) {
                    item.action()
                    return true
                }
            }
        }
        pointer.onItemAction = { id, actionID in
            if let location = model.performCardAction(subjectID: id, actionID: actionID) {
                navigation.go(to: location)
            }
        }
        pointer.onSecondaryClick = { click in
            model.openRowMenu(click)
        }
        pointer.onHover = { point in
            switch model.inputMode {
            case .placing:
                if let point {
                    model.updateHover(gridPoint: point)
                } else {
                    model.clearHover()
                }
            case .connecting:
                if let point {
                    model.updateConnectHover(gridPoint: point)
                } else {
                    model.clearHover()
                }
            case .idle, .selecting:
                break
            }
        }
    }

    private func syncPointerMode() {
        switch inputMode {
        case .idle:
            pointer.mode = .idle
        case .selecting:
            pointer.mode = .selecting
        case .placing:
            pointer.mode = .placing
            model.selectSubject(id: nil)
        case .connecting:
            pointer.mode = .connecting
        }
    }

    /// Hit rects at rest. Mid-drag the pointer owns the gesture and never
    /// hit-tests, and offsets are cleared before the drop's update.
    private func publishHitTargets() {
        let targets = Self.hitTargets(
            subjects: subjects, bridges: bridges, layouts: cardLayouts.layouts,
            availability: model.citeAvailability, text: model.displayText,
            cardinalityByKey: fieldsHandle.value?.cardinalityByKey ?? [:]
        )
        model.renderCounts.bump(.hitTargetsPublished)
        model.renderCounts.bump(.spokenName, by: targets.reduce(0) { $0 + $1.actions.filter { $0.accessibilityLabel != nil }.count })
        pointer.hitTargets = targets
    }

    /// One target per card whose layout is recorded, bridges first; a card without one has none yet.
    /// Each part that is spoken carries its VoiceOver name from `text`.
    static func hitTargets(
        subjects: [EvidenceGraphPlacedSubject],
        bridges: [EvidenceGraphPlacedBridge],
        layouts: [String: EvidenceCardLayout],
        availability: EvidenceCiteAvailability,
        text: EvidenceGraphText,
        cardinalityByKey: [String: PropertyCardinality] = [:]
    ) -> [GraphCanvasHitTarget] {
        var targets: [GraphCanvasHitTarget] = []
        for placed in bridges {
            guard let layout = layouts[placed.id] else { continue }
            // The rows the card lays out: a connection's own sentence is not one.
            let rows = EvidenceCardSpokenRows(
                EvidenceBridgeCard.extraObservations(for: placed), cardinalityByKey: cardinalityByKey
            )
            targets.append(
                GraphCanvasHitTarget(
                    id: placed.id,
                    frame: EvidenceBridgeCard.contentFrame(for: placed, layout: layout),
                    acceptsConnect: false,
                    actions: EvidenceBridgeCard.actionTargets(
                        for: placed, availability: availability, layout: layout,
                        spoken: { text.spoken($0, cardID: placed.id, rows: rows, availability: availability) }
                    )
                )
            )
        }
        for placed in subjects {
            guard let layout = layouts[placed.id] else { continue }
            let rows = EvidenceCardSpokenRows(placed.observations, cardinalityByKey: cardinalityByKey)
            targets.append(
                GraphCanvasHitTarget(
                    id: placed.id,
                    frame: EvidenceSubjectCard.edgeFrame(for: placed, layout: layout),
                    acceptsConnect: true,
                    actions: EvidenceSubjectCard.actionTargets(
                        for: placed, availability: availability, layout: layout,
                        spoken: { text.spoken($0, cardID: placed.id, rows: rows, availability: availability) }
                    )
                )
            )
        }
        return targets
    }

    /// What every card draws, bridges first so subjects paint above them.
    private var cards: [EvidenceCanvasCard] {
        let hovered = pointer.hoveredItemAction
        let pressed = pointer.pressedItemAction
        let availability = model.citeAvailability
        // One read of the open row per build, handed to the one card it is on.
        let openRows = model.entry.openRows(for: (bridges.map(\.id) + subjects.map(\.id)))
        // One read of the card focus per build, handed to the one card it is on.
        let focus = model.resolvedCardFocus
        func state(_ id: String) -> EvidenceCanvasCard.State {
            EvidenceCanvasCard.State(
                isSelected: model.selection.ids.contains(id),
                isActivated: model.selection.activated == id,
                isConnectingFrom: model.tool?.connectOrigin == id,
                isDragging: pointer.draggingItemID == id || pointer.draggingPeerIDs.contains(id),
                availability: availability,
                openRow: openRows[id],
                hoveredActionID: hovered?.itemID == id ? hovered?.actionID : nil,
                pressedActionID: pressed?.itemID == id ? pressed?.actionID : nil,
                targetedActionID: model.rowMenu?.targetedActionID(onCard: id),
                focus: model.focusMark(for: id, resolved: focus)
            )
        }
        let cardinalityByKey = fieldsHandle.value?.cardinalityByKey ?? [:]
        let snapshot = snapshot
        let text = model.displayText
        return bridges.map { placed in
            model.canvasCard(.bridge(placed), text: text, state: state(placed.id), snapshot: snapshot, cardinalityByKey: cardinalityByKey)
        } + subjects.map { placed in
            model.canvasCard(.subject(placed), text: text, state: state(placed.id), snapshot: snapshot, cardinalityByKey: cardinalityByKey)
        }
    }

    /// What the preview shows: the armed kind at the hovered cell.
    private struct PreviewToken: Equatable {
        var kind: String
        var gridX: Int64
        var gridY: Int64
    }

    private var previewToken: PreviewToken? {
        model.ghostPlacedSubject().map {
            PreviewToken(kind: $0.kind.rawValue, gridX: $0.gridX, gridY: $0.gridY)
        }
    }

    /// Shows the card a click would create, at the origin it would have.
    private func pushPreview() {
        guard let ghost = model.ghostPlacedSubject() else {
            items.preview = nil
            return
        }
        let card = EvidenceCanvasCard.ghost(ghost)
        items.preview = GraphCanvasPreview(
            origin: card.origin,
            model: ghost.kind.rawValue,
            makeView: { EvidenceCardView(ghostOf: card) }
        )
    }

    private func pushItems(_ cards: [EvidenceCanvasCard]) {
        let content = EvidenceCanvasCardContent(layouts: cardLayouts)
        let subjectsRotor = L10n.string(L10n.EvidenceGraph.subjectsRotor)
        let linksRotor = L10n.string(L10n.EvidenceGraph.linksRotor)
        items.update(cards.map { card in
            GraphCanvasItem(
                id: card.id,
                origin: card.origin,
                isRaised: card.state.isDragging || card.state.isActivated,
                rotor: GraphCanvasRotorEntry(
                    rotor: card.isBridge ? linksRotor : subjectsRotor,
                    label: card.text.accessibilityLabel
                ),
                model: card,
                makeView: { content.cardView(for: card) }
            )
        })
        // The open row's live controls go over its card once the card is an item. The host
        // sizes it from the card (D-2), so no height is given.
        // The controls stand where the row they edit (or Add property) was among VoiceOver's children,
        // and before the card's parts that follow it when that row has no element.
        items.live = model.entry.liveSubjectID.flatMap { id in
            model.entry.liveView.map { content in
                let standsIn = model.entry.openRows(for: [id])[id].map {
                    $0.observationID.map(EvidenceSubjectCard.editPropertyActionID(observationID:))
                        ?? EvidenceSubjectCard.addPropertyActionID
                }
                let parts = model.cardParts(id: id)
                let following = standsIn.flatMap { stand in parts.firstIndex { $0.id == stand } }
                    .map { parts[($0 + 1)...].map(\.id) } ?? []
                return GraphCanvasLive(id: id, content: content, height: nil, standsIn: standsIn, precedes: following)
            }
        }
    }

    private var emptyOverlay: some View {
        PVEmptyState(
            icon: .shapes,
            title: L10n.EvidenceGraph.emptyTitle,
            message: L10n.string(L10n.EvidenceGraph.emptyMessage)
        )
        .frame(width: 420)
        .position(x: contentSize.width / 2, y: contentSize.height / 2)
    }
}

/// Canvas hit targets must refresh when observation ids change, not only when
/// the row count does. Saving a citation deletes and reinserts its observations.
enum EvidenceGraphHitRefresh {
    static func token(
        subjects: [EvidenceGraphPlacedSubject],
        bridges: [EvidenceGraphPlacedBridge]
    ) -> String {
        var parts: [String] = []
        parts.reserveCapacity(subjects.count + bridges.count)
        for placed in subjects {
            parts.append(cardToken(id: placed.id, gridX: placed.gridX, gridY: placed.gridY, observations: placed.observations))
        }
        for placed in bridges {
            parts.append(cardToken(id: placed.id, gridX: placed.gridX, gridY: placed.gridY, observations: placed.observations))
        }
        return parts.joined(separator: "|")
    }

    private static func cardToken(
        id: String,
        gridX: Int64,
        gridY: Int64,
        observations: [CatalogObservation]
    ) -> String {
        let ids = observations.map(\.id).joined(separator: ",")
        return "\(id)@\(gridX),\(gridY):\(ids)"
    }
}
