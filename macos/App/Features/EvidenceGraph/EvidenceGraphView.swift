import AppKit
import SwiftUI

/// Workspace destination for one Evidence graph: the one place of the graph's two pages, the cards
/// and the Citation composer.
///
/// Product place under Sources (`WorkspaceLocation.evidenceGraph(…)`). The root holds the model, its
/// reads and the gone notice for both pages, and shows the page the location names
/// (`WorkspaceLocation.sourceSurface`): opening, switching and closing the composer never remounts the
/// graph. The cards compose the reusable [`GraphCanvas`](../GraphCanvas/) shell with primary + bridge
/// cards, palette place/create/connect, and drag persist (S6-02–S6-04).
struct EvidenceGraphView: View {
    let graphID: String
    let sourceID: String
    let session: WorkspaceSession
    let store: any GenealogyStore
    let userID: String

    @Environment(WorkspaceNavigation.self) private var navigation
    @State private var model: EvidenceGraphModel

    private var fieldsKey: CatalogQueryKey {
        CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
    }

    init(
        graphID: String,
        sourceID: String,
        session: WorkspaceSession,
        store: any GenealogyStore,
        userID: String
    ) {
        self.init(model: EvidenceGraphModel(
            graphID: graphID,
            sourceID: sourceID,
            session: session,
            store: store,
            userID: userID
        ))
    }

    /// The graph for a model built elsewhere; the model is the one source of its ids.
    init(model: EvidenceGraphModel) {
        graphID = model.graphID
        sourceID = model.sourceID
        session = model.session
        store = model.store
        userID = model.userID
        _model = State(initialValue: model)
    }

    var body: some View {
        Group {
            switch navigation.currentLocation.sourceSurface {
            case .citationComposer:
                composerPage
            default:
                cardsPage
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            await model.prepare()
        }
        .leavesForSectionRoot(when: model.graphIsGone, notice: model.goneNotice)
        // A link to a Subject on the graph that is open (and the one that opened it) reaches it here.
        .onChange(of: session.graphOpenRequest(for: graphID), initial: true) { _, request in
            model.requestOpen(subjectID: request.subjectID)
        }
    }

    private var composerPage: some View {
        CitationComposerView(
            sourceID: sourceID,
            graphID: graphID,
            opening: navigation.currentLocation,
            session: session,
            store: store,
            userID: userID
        )
    }

    private var cardsPage: some View {
        Group {
            if let graphHandle: QueryHandle<EvidenceGraphRows> = session.queryHandle(model.graphKey),
               let fieldsHandle: QueryHandle<PropertiesSnapshot> = session.queryHandle(fieldsKey)
            {
                EvidenceGraphContent(
                    graphHandle: graphHandle,
                    fieldsHandle: fieldsHandle,
                    model: model,
                    graphID: graphID,
                    sourceTitle: model.sourceTitle,
                    sourceRef: model.sourceRef,
                    navigation: navigation
                )
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(PVColor.surfacePage)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("workspace.destination.evidenceGraph")
    }
}

// MARK: - Content

private struct EvidenceGraphContent: View {
    @Bindable var graphHandle: QueryHandle<EvidenceGraphRows>
    @Bindable var fieldsHandle: QueryHandle<PropertiesSnapshot>
    @Bindable var model: EvidenceGraphModel
    let graphID: String
    let sourceTitle: String
    let sourceRef: String?
    let navigation: WorkspaceNavigation
    @FocusState private var focus: EvidenceGraphFocus?
    /// The cards' ask for the keys, as a Control-Tab move into them makes it.
    @State private var cardsKeysRequest: GraphCanvasKeysRequest?
    /// The last sheet that was open, so the dialog keeps its text while it closes.
    @State private var lastSheet: EvidenceGraphSheet?
    @Environment(\.pvWidthClass) private var widthClass
    /// The notices band's height at the bottom right, bottom padding included, for the Citations control
    /// above it to give way to.
    @State private var noticesBandHeight: CGFloat = 0

    private var snapshot: EvidenceGraphSnapshot {
        model.displaySnapshot
    }

    private var subjects: [EvidenceGraphPlacedSubject] {
        snapshot.subjects
    }

    private var bridges: [EvidenceGraphPlacedBridge] {
        snapshot.bridges
    }

    /// Downtown 4000×4000, one screen in from grid zero, until a card is within
    /// one card-width of an edge. Left and top spend that reserve in 800-point
    /// steps. A drag that has not landed yet can be larger.
    private var canvas: EvidenceGraphCanvas {
        var frames = EvidenceGraphPlacement.cardFrames(in: snapshot)
        if let ghost = model.ghostPlacedSubject() {
            frames.append(
                EvidenceGraphPlacement.subjectFrame(gridX: ghost.gridX, gridY: ghost.gridY)
            )
        }
        let fitted = EvidenceGraphPlacement.canvas(fitting: frames)
        guard let live = model.liveCanvas else { return fitted }
        return EvidenceGraphPlacement.union(fitted, live)
    }

    private var contentSize: CGSize { canvas.size }

    private var shownSheet: EvidenceGraphSheet? { model.sheet ?? lastSheet }

    private var sheetPresented: Binding<Bool> {
        Binding(
            get: { model.sheet != nil },
            set: { newValue in
                if !newValue { model.cancelSheet() }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            // Cells not read yet are no empty graph: wait for every read, or its failure (the
            // read-error callout is on the canvas).
            if model.session.evidenceGraphIsRead(graphID: graphID) {
                canvasPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(PVColor.surfacePage)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: model.canvasAccessibilityLabel))
        // One push per arm and one pop per disarm: switching between Place and
        // Connect keeps the crosshair already pushed.
        .onChange(of: model.tool?.isCiteTool == true) { _, armed in
            if armed {
                NSCursor.crosshair.push()
            } else {
                NSCursor.pop()
            }
        }
        // Leaving the cards (the composer opens, or the place closes) ends their tools.
        .onDisappear {
            if model.tool?.isCiteTool == true {
                NSCursor.pop()
            }
            model.disarmCiteTools()
        }
        .onChange(of: model.sheet) { old, sheet in
            if let sheet { lastSheet = sheet }
            // The row's cursor returns when a sheet over it has closed.
            if sheet == nil, old != nil { model.entry.refocus() }
        }
        .onChange(of: model.entry.draft.showRequest) { _, _ in
            model.entry.refocus()
        }
        .pvUnsavedWork(.asked(model.entry.draft.unsavedEntry(label: { [model] in
            L10n.EvidenceGraph.rowUnsavedLabel(
                property: model.entry.propertyLabel, subject: model.entry.subjectLabel
            )
        })))
        .pvFormDialog(
            isPresented: sheetPresented,
            copy: shownSheet.map { $0.copy(labels: model.sheetLabels, sentence: model.connectSubtitle) } ?? EvidenceGraphSheet.noSheetCopy,
            width: shownSheet?.width(widthClass: widthClass) ?? PVFormDialog.defaultWidth,
            isRunning: model.sheet?.isRunning(modelSaving: model.isSaving, row: model.rowSheetState) ?? model.isSaving,
            isDirty: model.sheet?.isDirty(row: model.rowSheetState) ?? false,
            confirmDisabled: !(model.sheet?.canConfirm(row: model.rowSheetState) ?? true),
            accessibilityIdentifierPrefix: shownSheet?.identifierPrefix ?? EvidenceGraphSheet.noSheetIdentifierPrefix,
            onSave: { await saveSheet() }
        ) {
            switch shownSheet {
            case .newTerm:
                EvidenceGraphNewTermForm(model: model, shown: shownSheet)
            case .rowValue:
                EvidenceGraphRowValueForm(model: model, shown: shownSheet)
            case .moveRow:
                EvidenceGraphMoveForm(model: model, shown: shownSheet)
            case .connect:
                EvidenceGraphConnectForm(model: model, shown: shownSheet)
            case .create, .edit, nil:
                EvidenceGraphCreateForm(model: model, shown: shownSheet)
            }
        }
        .pvDeleteImpact(
            flow: model.deleteImpact,
            accessibilityIdentifierPrefix: "evidenceGraph.deleteImpact",
            onConfirm: {
                Task { _ = await model.confirmPendingImpact() }
            },
            onNavigate: { location in
                navigation.go(to: location)
            }
        )
        .unpromoteConfirm(
            flow: model.unpromote,
            accessibilityIdentifierPrefix: "evidenceGraph.unpromote",
            onConfirm: { Task { await model.unpromote.confirm(session: model.session, userID: model.userID) } }
        )
    }

    /// The create/edit dialog's save: nil keeps the sheet open; the step runs once it has gone.
    private func saveSheet() async -> (@MainActor () -> Void)? {
        switch model.sheet {
        case .newTerm:
            guard await model.confirmNewTerm() else { return nil }
            return {}
        case .rowValue:
            guard await model.confirmRowValue() else { return nil }
            return {}
        case .moveRow:
            guard await model.confirmMove() else { return nil }
            return {}
        case .connect:
            guard await model.confirmConnect() else { return nil }
            return {}
        case .edit:
            guard await model.confirmEdit() != nil else { return nil }
            return {}
        case .create, nil:
            switch await model.confirmCreate() {
            case .failed:
                return nil
            case .savedWithoutRow:
                return {}
            case .saved(let id):
                model.selectSubject(id: id)
                return {}
            }
        }
    }

    private var header: some View {
        EvidenceGraphHeader(
            model: model,
            navigation: navigation,
            sourceTitle: sourceTitle,
            sourceRef: sourceRef,
            subjectCount: subjects.count + bridges.count
        )
    }

    /// The saved row's menu as the kit's state: open while the model holds one, and the model drops it
    /// as the kit closes it. A close the kit sends for the menu this binding was made for never drops a
    /// menu opened since on another row.
    private var rowMenuState: Binding<PVContextMenuState> {
        let presented = model.rowMenu
        return Binding(
            get: { PVContextMenuState(isPresented: model.rowMenu != nil, origin: model.rowMenu?.origin ?? .zero) },
            set: { if !$0.isPresented, let presented { model.closeRowMenu(presented) } }
        )
    }

    /// The open menu's items, each run as the card's action is.
    private var rowMenuItems: [PVActionMenuItem] {
        guard let menu = model.rowMenu else { return [] }
        return EvidenceRowMenu.items(target: menu.target) { actionID in
            if let location = model.performRowMenuAction(menu: menu, actionID: actionID) {
                navigation.go(to: location)
            }
        }
    }

    private var canvasPane: some View {
        ZStack(alignment: .top) {
            // The Subjects and Links rotors live on the canvas group (AppKit),
            // next to the card views they navigate.
            GraphCanvasScrollView(
                contentSize: contentSize,
                contentOrigin: canvas.origin,
                contentID: graphID,
                restoredCamera: model.session.graphCamera(for: graphID),
                onCameraChange: { camera in
                    model.session.setGraphCamera(camera, for: graphID)
                },
                accessibilityLabel: L10n.string(L10n.Workspace.evidenceGraphTitle),
                onKey: handleKey,
                onKeysChanged: keysChanged,
                keysRequest: cardsKeysRequest
            ) {
                EvidenceGraphDocument(
                    graphHandle: graphHandle,
                    fieldsHandle: fieldsHandle,
                    model: model,
                    canvas: canvas,
                    navigation: navigation
                )
            }
            .pvActionMenu(rowMenuState, accessibilityIdentifier: "evidenceGraph.rowMenu", items: rowMenuItems)

            HStack(alignment: .top, spacing: PVSpacing.space5) {
                EvidenceGraphPalette(model: model, focus: $focus)
                    .onControlTab(from: .palette, move: model.moveSection)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, PVSpacing.space5)
            .padding(.top, PVSpacing.space5)

            // The notices float at the bottom right, under the Citations control (user, 2026-12-10).
            VStack {
                Spacer(minLength: 0)
                HStack {
                    Spacer(minLength: 0)
                    EvidenceGraphCanvasNotices(
                        model: model,
                        navigation: navigation,
                        sourceTitle: sourceTitle,
                        sourceRef: sourceRef,
                        onDisarm: { focus = nil }
                    )
                }
                .padding(.horizontal, PVSpacing.space5)
                // space5 would sit on the canvas scroller; clear it plus a gap.
                .padding(.bottom, PVSpacing.space8)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { noticesBandHeight = $0 }
            }

            if EvidenceCitedPropertyMarks.graphHasConflict(
                subjects: subjects,
                bridges: bridges,
                cardinalityByKey: fieldsHandle.value?.cardinalityByKey ?? [:]
            ) {
                VStack {
                    Spacer(minLength: 0)
                    HStack {
                        EvidenceGraphRowMarksLegend()
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, PVSpacing.space5)
                // space5 would sit on the canvas scroller; clear it plus a gap.
                .padding(.bottom, PVSpacing.space8)
            }
        }
        // The Citations control floats at the top right (user, 2026-12-10).
        .overlay {
            EvidenceGraphCitationsHost(
                model: model, navigation: navigation, noticesBand: noticesBandHeight, focus: $focus
            )
        }
        .onChange(of: model.sectionRequest) { _, request in
            if let request { carryOut(request) }
        }
    }

    /// The canvas took or gave up the keys. Taking them ends the floats' focus, so a later claim of
    /// one is never already done.
    private func keysChanged(_ change: GraphCanvasKeysChange) {
        if case .gained = change { focus = nil }
        model.keysChanged(change)
    }

    /// Moves the keyboard to the section a Control-Tab asked for: a float's stop through the
    /// two-turn focus write, the cards through the canvas.
    private func carryOut(_ request: EvidenceGraphSectionRequest) {
        switch request.section {
        case .palette:
            FocusClaim.claim($focus, EvidenceGraphFocus?.some(.palette))
        case .citations:
            let stop: EvidenceGraphFocus = model.citations.listedCitationIDs.isEmpty ? .newCitation : .citationList
            FocusClaim.claim($focus, EvidenceGraphFocus?.some(stop))
        case .cards:
            focus = nil
            cardsKeysRequest = GraphCanvasKeysRequest(arrival: request.arrival, generation: request.generation)
        }
    }

    /// A key the canvas has as first responder; true when the graph used it.
    private func handleKey(_ key: GraphCanvasKey) -> Bool {
        let effect = model.handleKey(key, paletteHasFocus: focus == .palette)
        if effect.clearPaletteFocus {
            focus = nil
        }
        if let location = effect.location {
            navigation.go(to: location)
        }
        if !effect.moves.isEmpty {
            model.moveSubjects(effect.moves)
        }
        return effect.handled
    }
}

// MARK: - Control-Tab

extension View {
    /// Control-Tab (Control-Shift-Tab back) on anything inside this float moves the keyboard to the
    /// next page section, while keyboard navigation is on; with it off the key is left to the window.
    /// The header and the notices have none: Tab and Control-Backtick reach them.
    ///
    /// Two routes, one rule. A stop SwiftUI focuses itself (the palette, the Citation list) gets the
    /// key in `onKeyPress`; a stop that is its own AppKit view (the Citations buttons) is reached
    /// first as a window key equivalent, which ``ControlTabCatcher`` takes before the key view loop.
    func onControlTab(
        from section: EvidenceGraphPageSection,
        move: @escaping (EvidenceGraphPageSection, GraphCanvasFocus.Step) -> Void
    ) -> some View {
        background(ControlTabCatcher { move(section, $0) })
            .onKeyPress(.tab, phases: .down) { press in
                guard press.modifiers.contains(.control), NSApp.isFullKeyboardAccessEnabled else { return .ignored }
                move(section, press.modifiers.contains(.shift) ? .previous : .next)
                return .handled
            }
    }
}

/// Takes Control-Tab as a key equivalent while the window's first responder is a view drawn inside
/// the float this sits behind, so the window never walks its key view loop with it.
struct ControlTabCatcher: NSViewRepresentable {
    var move: (GraphCanvasFocus.Step) -> Void

    func makeNSView(context: Context) -> ControlTabCatcherView {
        let view = ControlTabCatcherView()
        view.move = move
        return view
    }

    func updateNSView(_ view: ControlTabCatcherView, context: Context) {
        view.move = move
    }
}

final class ControlTabCatcherView: NSView {
    var move: (GraphCanvasFocus.Step) -> Void = { _ in }
    var keyboardNavigation: () -> Bool = { NSApp.isFullKeyboardAccessEnabled }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown, event.keyCode == 48, event.modifierFlags.contains(.control),
              keyboardNavigation(), holdsFirstResponder else {
            return super.performKeyEquivalent(with: event)
        }
        move(event.modifierFlags.contains(.shift) ? .previous : .next)
        return true
    }

    /// The first responder is a view of its own (not the hosting view above this one) lying wholly
    /// inside the float's frame.
    private var holdsFirstResponder: Bool {
        guard let window, let responder = window.firstResponder as? NSView,
              responder !== self, !isDescendant(of: responder) else { return false }
        return convert(bounds, to: nil).contains(responder.convert(responder.bounds, to: nil))
    }
}
