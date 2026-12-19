import Foundation
import Observation

/// Create / place / drag / connect logic for the Evidence graph (S6-03 / S6-04).
@MainActor
@Observable
final class EvidenceGraphModel {
    struct CreateDraft: Equatable {
        var label: String = ""
        var description: String = ""
    }

    /// The Evidence graph this canvas shows. Its Source reads (`sourceRow`,
    /// citation counts, the Source page) stay on `sourceID`.
    let graphID: String
    let sourceID: String
    let session: WorkspaceSession
    let store: any GenealogyStore
    let userID: String
    /// The Citations control: the Artifacts the graph links, the shown one's Citations and file.
    let citations: EvidenceGraphCitationsModel
    /// Writes the cells cards move to.
    let positions: EvidenceGraphPositionWriter

    /// The palette tool armed, if any. A Shift-drag on empty canvas selects without arming Select; the pointer reads Shift at the press.
    var tool: EvidenceGraphTool? {
        didSet { if tool != nil { entry.close() } }
    }

    /// The create or edit sheet, if one is open. Place stays armed while the create sheet is open.
    /// A picture's drawing goes when the sheet leaves the picture, by any way out.
    var sheet: EvidenceGraphSheet? {
        didSet {
            guard sheet?.rowValue?.kind != .depiction else { return }
            dropPictureSheet()
        }
    }
    /// The picture sheet's viewer and drawing while the picture sheet shows; nil otherwise.
    var pictureSheet: EvidenceCardPictureSheet?
    /// Cards a drag in flight moves: the anchor first, then the other selected
    /// subjects in snapshot order. Cleared when the drop commits.
    var groupDragIDs: [String] = []
    /// The Unpromote confirm's state, bound with `.unpromoteConfirm(flow:…)`.
    let unpromote = UnpromoteFlow()
    /// Subject pending DeleteImpact confirm or notice.
    let deleteImpact = DeleteImpactFlow()
    var pendingImpact: PVDeleteImpactRequest? {
        get { deleteImpact.request }
        set { deleteImpact.applyRequest(newValue) }
    }
    /// The saved row's right-click menu while it is open; nil otherwise. ``openRowMenu(_:)`` sets it,
    /// the view's menu clears it as it closes.
    var rowMenu: EvidenceRowMenu?
    var isDeleting: Bool { deleteImpact.isRunning }
    var deleteError: String? { deleteImpact.error }
    var isSaving = false
    var hoverGridX: Int64?
    var hoverGridY: Int64?
    /// Grid-space point for the connect rubber-band (under cursor).
    var connectHoverPoint: CGPoint?
    /// The selected cards, and the one Return (or Space on a selected card with no focus) opened for
    /// its inner controls: the card the keyboard is "inside". A click or a rotor pick selects one; a
    /// rectangle selects several. Tab moves ``cardFocus``, not this.
    var selection = GraphCanvasSelection() {
        didSet { entry.selectionChanged(to: selection) }
    }
    /// Where the keyboard is among the cards: the focused card and, inside the opened one, the part.
    /// Placed by Tab, never by the mouse; read through ``resolvedCardFocus``.
    var cardFocus = GraphCanvasFocus()
    /// Counts the key moves that ask the camera to show the focus (Tab, entering and leaving a card,
    /// an arrival, a gone card's replacement); a click moves the ring but not the camera.
    var focusRevealRequest = 0
    /// The last Go to the Graph menu asked for, carried out by the page's views; set by
    /// ``goTo(_:)``. Nil until the first.
    private(set) var goToRequest: EvidenceGraphGoToRequest?
    /// The toolbar item the keyboard is on (``EvidenceGraphTool/paletteItem``), kept while it is away
    /// and set by a press on any tool. Nil until the keyboard first enters the toolbar.
    var paletteCursor: EvidenceGraphTool?
    /// Whether the canvas holds the keys (it is first responder). The focus ring shows only then.
    var canvasHasKeys = false
    /// This graph's render work, counted in debug builds for the render tests. Never observed.
    @ObservationIgnored let renderCounts = EvidenceGraphRenderCounts()
    /// The open row on a subject card: its draft, step and live view. Built on first use, since its
    /// reads of the snapshot and the selected Citation go through the model.
    @ObservationIgnored private(set) lazy var entry: EvidenceCardEntryController = {
        let controller = EvidenceCardEntryController(
            entry: ObservationEntryModel(store: store, session: session, userID: userID, graphID: graphID),
            snapshot: { [weak self] in self?.currentSnapshot() },
            selectedCitationID: { [weak self] in self?.citations.selectedCitationID },
            selectedCapabilities: { [weak self] in
                self?.citations.shownRow?.artifact.viewerKind.locatorCapabilities ?? .none
            },
            pictureDrawing: { [weak self] in self?.pictureSheet?.drawing },
            nameOrders: { [weak self] in self?.session.nameFormat ?? NameFormatOrders() }
        )
        controller.onNewTerm = { [weak self] draft in self?.sheet = .newTerm(draft) }
        controller.onValueSheet = { [weak self] value in self?.openValueSheet(value) }
        return controller
    }()
    /// Canvas while a drag has carried a card past the resting document.
    /// Cleared when the drop lands; the snapshot's own fit takes over.
    var liveCanvas: EvidenceGraphCanvas?

    /// Seeded type ids keyed by primary or bridge kind rawValue.
    var typeIDByKind: [String: String] {
        Dictionary(primaryAndBridgeTypes.map { ($0.key, $0.id) }, uniquingKeysWith: { first, _ in first })
    }

    var typeLabelByKind: [String: String] {
        Dictionary(primaryAndBridgeTypes.map { ($0.key, $0.label) }, uniquingKeysWith: { first, _ in first })
    }

    /// False when this graph links no Artifact — disables cite controls (S7-09).
    /// True while the graph list cannot say (no value yet or refetching); a graph
    /// missing from a settled list cannot be cited.
    var canCite: Bool {
        switch session.evidenceGraphPresence(id: graphID) {
        case .present(let graph): graph.hasArtifact
        case .unknown: true
        case .gone: false
        }
    }

    /// What a write that cites the selected Citation does now (a card's Add property row, Connect): run, ask for a Citation first, or nothing.
    /// `needsCitation` is only when the shown Artifact's Citation list has loaded and is empty; a
    /// list not loaded or failed reads `ready`, and a save refuses with the same words.
    var citeAvailability: EvidenceCiteAvailability {
        guard canCite else { return .unavailable }
        if let listed = citations.listedCitationsHandle?.value, listed.isEmpty { return .needsCitation }
        return .ready
    }

    /// True once the settled graph list no longer has this graph.
    var graphIsGone: Bool { session.evidenceGraphPresence(id: graphID).isGone }

    /// The notice to show as the page leaves for the list: nil unless the graph is gone. It names no
    /// graph: the name is gone with it.
    var goneNotice: String? { graphIsGone ? L10n.string(L10n.EvidenceGraph.goneNotice) : nil }

    var connectRulesError: String? {
        errorMessage(session.queryHandle(connectRulesKey) as QueryHandle<[CatalogConnectRule]>?)
    }

    private var graphRowsHandle: QueryHandle<EvidenceGraphRows>? { session.queryHandle(graphKey) }

    private var graphPositionsHandle: QueryHandle<[String: CatalogGridCell]>? { session.queryHandle(positionsKey) }

    /// Every card reads the Properties list, so its failed read is the graph's read error too.
    private var fieldsHandle: QueryHandle<PropertiesSnapshot>? { session.queryHandle(fieldsKey) }

    /// The graph's load error, rows first, then the cards' cells, then the Properties list: shown whether or not a stale
    /// value is kept, and held through a retry after a first-load failure so the callout stays mounted.
    var graphReadError: String? {
        let error = graphRowsHandle?.reading.noticeError ?? graphPositionsHandle?.reading.noticeError
            ?? fieldsHandle?.reading.noticeError
        return error.map(L10n.Errors.message(for:))
    }

    /// True while a read of the graph rows or the cards' cells is running: a first load or a
    /// refetch beside a stale value.
    var isRereadingGraph: Bool {
        (graphRowsHandle?.isReading ?? false) || (graphPositionsHandle?.isReading ?? false)
            || (fieldsHandle?.isReading ?? false)
    }

    /// Bumps for each failed graph read, so the read-error callout speaks again.
    var graphReadFailureRevision: Int {
        (graphRowsHandle?.failureRevision ?? 0) + (graphPositionsHandle?.failureRevision ?? 0)
            + (fieldsHandle?.failureRevision ?? 0)
    }

    /// Reads the graph again after a failed read: the rows, and the cards' cells and the Properties
    /// list when theirs failed.
    func readGraphAgain() {
        let _: QueryHandle<EvidenceGraphRows> = session.reread(graphKey)
        if graphPositionsHandle?.failure != nil {
            let _: QueryHandle<[String: CatalogGridCell]> = session.reread(positionsKey)
        }
        if fieldsHandle?.failure != nil {
            let _: QueryHandle<PropertiesSnapshot> = session.reread(fieldsKey)
        }
    }

    private func errorMessage<Value>(_ handle: QueryHandle<Value>?) -> String? {
        handle?.failure.map(L10n.Errors.message(for:))
    }

    var sourceTitle: String { sourceRow?.title ?? "" }

    var sourceRef: String? {
        let ref = sourceRow?.ref.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ref.isEmpty ? nil : ref
    }

    var graphKey: CatalogQueryKey {
        CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: graphID)
    }

    var positionsKey: CatalogQueryKey {
        EvidenceGraphSnapshotKeys(project: session.projectKey, graphId: graphID).positions
    }

    private var fieldsKey: CatalogQueryKey {
        CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
    }

    private var sourcesListKey: CatalogQueryKey {
        CatalogQueryKey.sourcesList(project: session.projectKey)
    }

    private var connectRulesKey: CatalogQueryKey {
        CatalogQueryKey.connectRules(project: session.projectKey)
    }

    private var fieldsSnapshot: PropertiesSnapshot? { fieldsHandle?.value }

    private var sourceRow: CatalogSource? { session.source(id: sourceID) }

    /// The places the cards lead to, from the graph as it stands.
    var locations: EvidenceGraphLocations {
        makeLocations(shownArtifactID: citations.shownArtifactID, selectedCitationID: citations.selectedCitationID)
    }

    /// The composer on a blank Citation on the shown Artifact (``EvidenceGraphLocations/newCitationLocation()``).
    /// Reads the shown Artifact only, not the selected Citation.
    func newCitationLocation() -> WorkspaceLocation? {
        makeLocations(shownArtifactID: citations.shownArtifactID, selectedCitationID: nil).newCitationLocation()
    }

    /// The composer on Citation `citationID` of the shown Artifact
    /// (``EvidenceGraphLocations/editCitationLocation(_:)``). Reads the shown Artifact only.
    func editCitationLocation(_ citationID: String) -> WorkspaceLocation? {
        makeLocations(shownArtifactID: citations.shownArtifactID, selectedCitationID: nil)
            .editCitationLocation(citationID)
    }

    /// Promote all's place. It names no Artifact or Citation, so it reads no part of the Citations
    /// model and a click on a Citation does not rerun the header.
    var promoteAllLocation: WorkspaceLocation? {
        makeLocations(shownArtifactID: "", selectedCitationID: nil).promoteAllLocation()
    }

    private func makeLocations(shownArtifactID: String, selectedCitationID: String?) -> EvidenceGraphLocations {
        EvidenceGraphLocations(
            snapshot: currentSnapshot(),
            graphID: graphID,
            sourceID: sourceID,
            sourceTitle: sourceRow?.title,
            orders: session.nameFormat,
            canCite: canCite,
            shownArtifactID: shownArtifactID,
            selectedCitationID: selectedCitationID
        )
    }

    private var primaryAndBridgeTypes: [CatalogSubjectType] {
        (fieldsSnapshot?.types ?? []).filter {
            EvidencePrimaryKind(rawValue: $0.key) != nil
                || EvidenceBridgeKind(rawValue: $0.key) != nil
        }
    }

    /// The Subject or bridge a location asked the graph to open on, until it is applied: held while
    /// `prepare()` has not ended.
    private var requestedSubjectID: String?
    /// Whether `prepare()` has run to its end, so the cards are readable.
    private var isPrepared = false
    /// The grid-space center of the card a request selected. Set each time a request finds its card;
    /// the canvas centers on it and then clears it (``clearPendingFocus()``), so a canvas that mounts
    /// later keeps the camera it was left on.
    private(set) var pendingFocus: CGPoint?

    init(
        graphID: String,
        sourceID: String,
        session: WorkspaceSession,
        store: any GenealogyStore,
        userID: String,
        defaults: UserDefaults = .standard
    ) {
        self.graphID = graphID
        self.sourceID = sourceID
        self.session = session
        self.store = store
        self.userID = userID
        citations = EvidenceGraphCitationsModel(
            graphID: graphID, sourceID: sourceID, session: session, defaults: defaults
        )
        positions = EvidenceGraphPositionWriter(
            session: session,
            store: store,
            positionsKey: EvidenceGraphSnapshotKeys(project: session.projectKey, graphId: graphID).positions
        )
    }

    /// Snapshot as loaded. Edges come from cited observations.
    var displaySnapshot: EvidenceGraphSnapshot {
        session.placedEvidenceGraphSnapshot(graphID: graphID)
    }

    /// Card copy for the same snapshot as ``displaySnapshot``, formatted once
    /// per change of the snapshot and the name orders.
    var displayText: EvidenceGraphText {
        session.derived(
            .evidenceGraphText(graphID: graphID),
            inputs: [.derived(.evidenceGraphContent(graphID: graphID))],
            extra: session.nameFormat
        ) {
            EvidenceGraphText(snapshot: session.evidenceGraphContent(graphID: graphID), orders: session.nameFormat)
        }
    }

    func prepare() async {
        let _: QueryHandle<EvidenceGraphRows> = session.query(graphKey)
        let _: QueryHandle<[String: CatalogGridCell]> = session.query(positionsKey)
        let _: QueryHandle<[CatalogConnectRule]> = session.query(connectRulesKey)
        let _: QueryHandle<PropertiesSnapshot> = session.query(fieldsKey)
        let _: QueryHandle<[CatalogSource]> = session.query(sourcesListKey)
        let _: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        citations.warm()
        _ = await session.readyValue(graphKey) as EvidenceGraphRows?
        _ = await session.readyValue(positionsKey) as [String: CatalogGridCell]?
        _ = await session.readyValue(fieldsKey) as PropertiesSnapshot?
        _ = await session.readyValue(connectRulesKey) as [CatalogConnectRule]?
        _ = await session.readyValue(sourcesListKey) as [CatalogSource]?
        _ = await session.readyValue(session.evidenceGraphsKey) as [CatalogEvidenceGraph]?
        await citations.ready()
        guard !Task.isCancelled else { return }
        if let message = connectRulesError {
            session.toasts.add(
                tone: .danger,
                title: L10n.string(L10n.EvidenceGraph.connectRulesUnavailableTitle),
                message: message
            )
        }
        if !canCite {
            disarmCiteTools()
        }
        isPrepared = true
        applyRequestedSubject()
    }

    /// A location asked the graph to open on Subject `subjectID` (nil asks nothing): it is selected
    /// and centered once `prepare()` has ended, or now when it has. Each ask applies once, so the same
    /// Subject asked twice is selected and centered twice.
    func requestOpen(subjectID: String?) {
        guard let subjectID else { return }
        requestedSubjectID = subjectID
        if isPrepared { applyRequestedSubject() }
    }

    /// The canvas has centered on ``pendingFocus``.
    func clearPendingFocus() {
        pendingFocus = nil
    }

    /// Selects the Subject or bridge the request named and records where its card stands. An id the
    /// graph does not hold selects nothing.
    private func applyRequestedSubject() {
        guard let id = requestedSubjectID else { return }
        requestedSubjectID = nil
        guard let snapshot = currentSnapshot() else { return }
        let placed: EvidenceCanvasCard.Placed
        if let primary = snapshot.primary(id: id) {
            placed = .subject(primary)
        } else if let bridge = snapshot.bridge(id: id) {
            placed = .bridge(bridge)
        } else {
            return
        }
        // The painted card's frame, as a resting card, not an estimate.
        let card = canvasCard(placed, text: displayText, state: .resting, snapshot: snapshot, cardinalityByKey: [:])
        let frame = EvidenceCardShape(card: card).hitMap.cardFrame(origin: card.origin)
        replacePrimarySelection([id])
        pendingFocus = CGPoint(x: frame.midX, y: frame.midY)
    }

    /// What one graph card draws: its copy from the graph's `text` (read once by the
    /// caller for a whole pass), the session's name format (subjects only, as bridge
    /// rows keep default orders) and project folder.
    func canvasCard(
        _ placed: EvidenceCanvasCard.Placed,
        text: EvidenceGraphText,
        state: EvidenceCanvasCard.State,
        snapshot: EvidenceGraphSnapshot,
        cardinalityByKey: [String: PropertyCardinality]
    ) -> EvidenceCanvasCard {
        let projectDir = session.projectKey.projectDir
        switch placed {
        case .bridge(let bridge):
            return EvidenceCanvasCard(
                placed: placed,
                text: text[bridge: bridge, in: snapshot],
                state: state,
                projectDir: projectDir,
                cardinalityByKey: cardinalityByKey
            )
        case .subject(let subject):
            return EvidenceCanvasCard(
                placed: placed,
                text: text[subject: subject],
                state: state,
                nameOrders: session.nameFormat,
                projectDir: projectDir,
                cardinalityByKey: cardinalityByKey
            )
        }
    }

    /// The kinds the palette offers: the engine's placeable types in palette order. With
    /// no snapshot, or one that names no placeable type, every primary kind.
    var paletteKinds: [EvidencePrimaryKind] {
        PropertiesSnapshot.primaryKindsInPaletteOrder(fieldsSnapshot)
    }

    func currentSnapshot() -> EvidenceGraphSnapshot? {
        guard let _: QueryHandle<EvidenceGraphRows> = session.queryHandle(graphKey) else {
            return nil
        }
        return displaySnapshot
    }
}

/// The Graph menu's Go to items: the model decides where the keyboard lands, the page carries it out.
extension EvidenceGraphModel {
    /// Whether a Go to is on: never under the graph's sheet, and Go to Citations only with an
    /// Artifact (the control exists only then). Before the graph's queries load the toolbar and the
    /// cards are on.
    func canGoTo(_ target: EvidenceGraphGoTo) -> Bool {
        guard sheet == nil else { return false }
        switch target {
        case .palette, .cards: return true
        case .citations: return !citations.artifactRows.isEmpty
        }
    }

    /// Asks for the keyboard to move to `target`. Citations lands on the list when it shows rows,
    /// else on New Citation. The page carries the ask out; asking never clears a focus itself.
    func goTo(_ target: EvidenceGraphGoTo) {
        guard canGoTo(target) else { return }
        let landing: EvidenceGraphGoToRequest.Landing = switch target {
        case .palette: .focus(.palette)
        case .citations: .focus(citations.listShowsRows ? .citationList : .newCitation)
        case .cards: .cards
        }
        goToRequest = EvidenceGraphGoToRequest(landing: landing, generation: (goToRequest?.generation ?? 0) + 1)
    }
}
