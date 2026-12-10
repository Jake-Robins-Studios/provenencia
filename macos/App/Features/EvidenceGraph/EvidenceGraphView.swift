import AppKit
import SwiftUI

/// Workspace destination for one Evidence graph.
///
/// Product place under Sources (`WorkspaceLocation.evidenceGraph(…)`). Composes the
/// reusable [`GraphCanvas`](../GraphCanvas/) shell with primary + bridge cards,
/// palette place/create/connect, and drag persist (S6-02–S6-04).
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
        userID: String,
        openingSubjectID: String? = nil
    ) {
        self.graphID = graphID
        self.sourceID = sourceID
        self.session = session
        self.store = store
        self.userID = userID
        _model = State(
            initialValue: EvidenceGraphModel(
                graphID: graphID,
                sourceID: sourceID,
                session: session,
                store: store,
                userID: userID,
                openingSubjectID: openingSubjectID
            )
        )
    }

    var body: some View {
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
        .task {
            await model.prepare()
        }
        .leavesForSectionRoot(when: model.graphIsGone)
        // One push per arm and one pop per disarm: switching between Place and
        // Connect keeps the crosshair already pushed.
        .onChange(of: model.tool?.isCiteTool == true) { _, armed in
            if armed {
                NSCursor.crosshair.push()
            } else {
                NSCursor.pop()
            }
        }
        .onDisappear {
            if model.tool?.isCiteTool == true {
                NSCursor.pop()
            }
        }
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
    /// The last sheet that was open, so the dialog keeps its text while it closes.
    @State private var lastSheet: EvidenceGraphSheet?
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
            canvasPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(PVColor.surfacePage)
        .onKeyPress(phases: .down) { press in
            handleKey(press)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: model.canvasAccessibilityLabel))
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
            copy: sheetCopy,
            isRunning: model.isSaving || (model.sheet?.newTermDraft?.isSaving ?? false),
            isDirty: model.sheet?.form?.isDirty ?? model.sheet?.newTermDraft?.isDirty ?? false,
            confirmDisabled: !(model.sheet?.canConfirm ?? true),
            accessibilityIdentifierPrefix: shownSheet?.identifierPrefix ?? EvidenceGraphSheet.noSheetIdentifierPrefix,
            onSave: { await saveSheet() }
        ) {
            if case .newTerm = shownSheet {
                EvidenceGraphNewTermForm(model: model, shown: shownSheet)
            } else {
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

    /// The dialog's words: a New term sheet names its Property; the others read their own.
    private var sheetCopy: PVFormDialogCopy {
        if case .newTerm(let draft) = shownSheet {
            return PVFormDialogCopy(
                verbatimTitle: L10n.EvidenceGraph.newTermTitle(property: model.newTermPropertyLabel(draft)),
                verbatimSubtitle: nil,
                confirm: L10n.EvidenceGraph.newTermConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        }
        return PVFormDialogCopy(
            title: shownSheet?.title ?? EvidenceGraphSheet.noSheetTitle,
            confirm: shownSheet?.confirmLabel ?? EvidenceGraphSheet.noSheetConfirmLabel,
            cancel: L10n.EvidenceGraph.createCancel
        )
    }

    /// The create/edit dialog's save: nil keeps the sheet open; the step runs once it has gone.
    private func saveSheet() async -> (@MainActor () -> Void)? {
        let goAfter = navigation.goAfterSaveFromHere()
        if case .newTerm = model.sheet {
            guard await model.confirmNewTerm() else { return nil }
            return {}
        }
        if case .edit = model.sheet {
            guard await model.confirmEdit() != nil else { return nil }
            return {}
        }
        switch await model.confirmCreate() {
        case .failed:
            return nil
        case .savedWithoutRow:
            return {}
        case .saved(let id):
            if let location = model.consumeComposerHandoff() {
                return { goAfter(location) }
            }
            model.selectSubject(id: id)
            return {}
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
                accessibilityLabel: L10n.string(L10n.Workspace.evidenceGraphTitle)
            ) {
                EvidenceGraphDocument(
                    graphHandle: graphHandle,
                    fieldsHandle: fieldsHandle,
                    model: model,
                    canvas: canvas,
                    navigation: navigation
                )
            }

            HStack(alignment: .top, spacing: PVSpacing.space5) {
                EvidenceGraphPalette(model: model, focus: $focus)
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
            EvidenceGraphCitationsHost(model: model, navigation: navigation, noticesBand: noticesBandHeight)
        }
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        let command: EvidenceGraphModel.Key?
        switch press.key {
        case .escape: command = .escape
        case .return: command = .return
        case .space: command = .space
        case .leftArrow: command = .arrow(dx: -1, dy: 0)
        case .rightArrow: command = .arrow(dx: 1, dy: 0)
        case .upArrow: command = .arrow(dx: 0, dy: -1)
        case .downArrow: command = .arrow(dx: 0, dy: 1)
        default: command = nil
        }
        guard let command else { return .ignored }
        let effect = model.handleKey(command, hasFocus: focus != nil)
        if effect.clearFocus {
            focus = nil
        }
        if !effect.moves.isEmpty {
            model.moveSubjects(effect.moves)
        }
        return effect.handled ? .handled : .ignored
    }
}
