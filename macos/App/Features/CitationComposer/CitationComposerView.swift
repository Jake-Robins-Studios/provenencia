import SwiftUI

/// Citation composer: the file viewer beside the Citation panel and the Metadata panel. A page of the
/// Evidence graph's place (``EvidenceGraphView``): it opens on the location it is built with and follows
/// the current location after that. At Wide both panels are open; at Regular one is open and the other
/// is a rail that swaps them.
struct CitationComposerView: View {
    /// An open panel's width at Regular; the viewer takes the rest.
    static let regularPanelWidth: CGFloat = 400
    /// An open panel's width at Wide: 15% more than Regular's, a user call after the board (2026-12-17).
    static let widePanelWidth: CGFloat = 460
    /// A closed panel's rail.
    static let railWidth: CGFloat = 44
    /// The scroll ids of the two panels, each remembered apart (`pvRemembersScroll(id:)`).
    static let fieldsScrollID = "citationComposer.fields"
    static let metadataScrollID = "citationComposer.metadata"
    /// The swap of Regular's panels.
    private static let swap = Animation.easeOut(duration: 0.26)
    /// A rail drops out at once and fades in at its edge after the slide has begun: the delay, then
    /// the fade's duration.
    private static let railFadeDelay: TimeInterval = 0.14
    private static let railFadeDuration: TimeInterval = 0.12

    let session: WorkspaceSession
    let store: any GenealogyStore
    let userID: String

    @Environment(WorkspaceNavigation.self) private var navigation
    @Environment(\.pvWidthClass) private var widthClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: CitationComposerModel
    /// Whether the rail shows: it drops out as a swap starts and fades back in.
    @State private var railShown = true
    @State private var railFade: Task<Void, Never>?
    /// Held here, above the column, so the cursor survives it being rebuilt.
    @FocusState private var formFocus: CitationFormFocus?
    @State private var formKeeper = FocusKeeper<CitationFormFocus>()

    init(
        sourceID: String,
        graphID: String,
        opening: WorkspaceLocation,
        session: WorkspaceSession,
        store: any GenealogyStore,
        userID: String
    ) {
        self.session = session
        self.store = store
        self.userID = userID
        _model = State(
            initialValue: CitationComposerModel(
                sourceID: sourceID,
                graphID: graphID,
                opening: opening,
                session: session,
                store: store,
                userID: userID
            )
        )
    }

    var body: some View {
        Group {
            switch model.phase {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loadFailed:
                loadFailedGate
            case .compose:
                if model.hasNoArtifacts {
                    noArtifactGate
                } else {
                    composeSplit
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PVColor.surfacePage)
        .onAppear { model.navigation = navigation }
        .onDisappear { model.cancelIdentitySwitch() }
        .pvUnsavedWork([.asked(model.unsavedEntry), .asked(model.metadataUnsavedEntry)])
        .accessibilityIdentifier("workspace.destination.citationComposer")
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(L10n.CitationComposer.accessibilityTitle))
        .accessibilityHint(Text(verbatim: model.identityAnnouncement))
        .task {
            await model.prepare()
        }
        // Back, Forward or a Delete impact row to another entry of this composer opens it; the
        // composer's own writes name what is open already and change nothing.
        .onChange(of: navigation.currentLocation) { _, location in
            model.follow(location: location)
        }
        // The saved Citation's own rows in the cached list reset the board, unless they are the rows it
        // showed last.
        .onChange(of: model.metadataRows) {
            model.syncMetadataBoard()
        }
        .metadataBoardConfirm(model.metadataDialogs, accessibilityIdentifierPrefix: "citationComposer.metadata")
        .pvDeleteImpact(
            item: Binding(
                get: { model.deleteImpact.request },
                set: { model.applyDeleteImpactRequest($0) }
            ),
            isRunning: model.deleteImpact.isRunning,
            error: model.deleteImpact.error,
            accessibilityIdentifierPrefix: "citationComposer.deleteImpact",
            onConfirm: { Task { await model.confirmPendingImpact() } },
            onNavigate: { location in
                navigation.go(to: location)
            }
        )
        .pvConfirm(
            item: autoTranscribeConfirmBinding,
            copy: { pending in
                transcriptionConfirmCopy(pending)
            },
            tone: .irreversible,
            accessibilityIdentifierPrefix: "citationComposer.autoTranscribe.confirm",
            onConfirm: { model.confirmAutoTranscribe() },
            detail: { _ in EmptyView() }
        )
        .pvConfirm(
            item: pasteConfirmBinding,
            copy: { pending in
                transcriptionConfirmCopy(pending)
            },
            tone: .irreversible,
            accessibilityIdentifierPrefix: "citationComposer.pasteTranscription.confirm",
            onConfirm: { model.confirmPasteTranscription() },
            detail: { _ in EmptyView() }
        )
    }

    private var transcriptionConfirmBinding: Binding<CitationComposerModel.PendingTranscriptionConfirm?> {
        Binding(
            get: { model.pendingTranscriptionConfirm },
            set: { newValue in
                if newValue == nil {
                    model.cancelAutoTranscribeConfirm()
                } else {
                    model.pendingTranscriptionConfirm = newValue
                }
            }
        )
    }

    private var autoTranscribeConfirmBinding: Binding<CitationComposerModel.PendingTranscriptionConfirm?> {
        Binding(
            get: {
                guard let pending = model.pendingTranscriptionConfirm, !pending.isPaste else { return nil }
                return pending
            },
            set: { transcriptionConfirmBinding.wrappedValue = $0 }
        )
    }

    private var pasteConfirmBinding: Binding<CitationComposerModel.PendingTranscriptionConfirm?> {
        Binding(
            get: {
                guard let pending = model.pendingTranscriptionConfirm, pending.isPaste else { return nil }
                return pending
            },
            set: { transcriptionConfirmBinding.wrappedValue = $0 }
        )
    }

    private func transcriptionConfirmCopy(
        _ pending: CitationComposerModel.PendingTranscriptionConfirm
    ) -> PVConfirmCopy {
        if pending.isPaste {
            let page = pending.pastePage ?? 1
            let lines = pending.pasteLineCount ?? 1
            return PVConfirmCopy(
                title: L10n.string(L10n.CitationComposer.autoTranscribeReplaceTitle),
                message: L10n.CitationComposer.pasteReplaceMessage(selectedLines: lines, page: page),
                confirm: L10n.CitationComposer.pasteReplaceConfirm,
                cancel: L10n.CitationComposer.autoTranscribeKeep
            )
        }
        let replacing = !pending.existingText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let title: LocalizedStringResource
        let message: LocalizedStringResource
        if replacing && pending.includeWholePage {
            title = L10n.CitationComposer.autoTranscribeReplaceTitle
            message = L10n.CitationComposer.autoTranscribeReplaceAndWholePageMessage
        } else if replacing {
            title = L10n.CitationComposer.autoTranscribeReplaceTitle
            message = L10n.CitationComposer.autoTranscribeReplaceMessage
        } else {
            title = L10n.CitationComposer.autoTranscribeWholePageTitle
            message = L10n.CitationComposer.autoTranscribeWholePageMessage
        }
        return PVConfirmCopy(
            title: L10n.string(title),
            message: L10n.string(message),
            confirm: L10n.CitationComposer.autoTranscribeConfirm,
            cancel: replacing
                ? L10n.CitationComposer.autoTranscribeKeep
                : L10n.CitationComposer.cancel
        )
    }

    private var loadFailedGate: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            if let loadError = model.loadError {
                PVCallout(
                    tone: model.loadFailureIsMissingCitation ? .neutral : .danger,
                    message: loadError
                )
                    .accessibilityIdentifier("citationComposer.loadFailed")
            }
            PVButton(L10n.CitationComposer.loadFailedBack, variant: .secondary) {
                model.goToCards()
            }
            .accessibilityIdentifier("citationComposer.loadFailed.back")
            Spacer(minLength: 0)
        }
        .padding(PVSpacing.space7)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var noArtifactGate: some View {
        HStack {
            Spacer(minLength: 0)
            PVCallout(
                tone: .neutral,
                title: L10n.CitationComposer.noArtifactsTitle,
                message: L10n.string(L10n.CitationComposer.noArtifactsCallout)
            ) {
                PVButton(L10n.CitationComposer.goToSourcePage, variant: .secondary, size: .sm) {
                    navigation.go(to: model.sourcePageLocation())
                }
            }
            .frame(maxWidth: 480)
            .accessibilityIdentifier("citationComposer.noArtifacts")
            Spacer(minLength: 0)
        }
        .padding(PVSpacing.space7)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var composeSplit: some View {
        HStack(alignment: .top, spacing: 0) {
            CitationComposerViewerPane(model: model)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text(L10n.CitationComposer.viewerGroup))
            panels
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .focusKeeper(
            $formKeeper,
            focus: $formFocus,
            isShown: { CitationFormFocus.order.contains($0) && citationPanelIsOpen },
            fallback: { _ in nil },
            map: { $0 },
            scroll: { _ in }
        )
    }

    // MARK: Panels

    private func citationPanel(isActive: Bool, showsReturn: Bool) -> some View {
        VStack(spacing: 0) {
            CitationComposerEvidenceColumn(model: model, formFocus: $formFocus, isActive: isActive)
            if showsReturn { returnBar }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(L10n.CitationComposer.citationEyebrow))
    }

    private func metadataPanel(isActive: Bool, showsReturn: Bool) -> some View {
        VStack(spacing: 0) {
            CitationComposerMetadataPanel(model: model, isActive: isActive)
            if showsReturn { returnBar }
        }
    }

    /// The pinned bar at the foot of the right-most open panel: back to the graph's cards, where the
    /// window's leave check asks first.
    private var returnBar: some View {
        HStack {
            Spacer(minLength: 0)
            PVButton(L10n.CitationComposer.returnToGraph, variant: .primary, size: .sm) {
                model.goToCards()
            }
            .accessibilityIdentifier("citationComposer.returnToGraph")
        }
        .padding(.horizontal, PVSpacing.space6)
        .padding(.vertical, 10)
        .background(PVColor.surfaceCard)
        .overlay(alignment: .top) {
            PVDivider(axis: .horizontal, color: PVColor.borderSubtle)
        }
    }

    private var panelWidth: CGFloat {
        widthClass == .wide ? Self.widePanelWidth : Self.regularPanelWidth
    }

    private var citationPanelIsOpen: Bool {
        widthClass == .wide || model.regularPanel != .metadata
    }

    /// The two panels, in one slot at every width, so what is typed, the open row, the scroll and the
    /// viewer's width survive a swap and a change of width class. Wide opens both side by side, the
    /// Metadata panel at the slot's right half. Regular opens one, the Metadata panel sliding over the
    /// Citation panel: closed, it sits off the slot's right but for the rail's width, under the rail;
    /// open, it lies at the rail's width from the left. The stacking order never changes (Citation,
    /// Metadata, rail), so a close slides too. The closed panel takes no click, no Tab and no
    /// VoiceOver, and gives its cursor up until it opens again.
    private var panels: some View {
        let wide = widthClass == .wide
        let metadataOpen = wide || model.regularPanel == .metadata
        let citationOpen = wide || !metadataOpen
        let width = panelWidth
        return ZStack(alignment: .topLeading) {
            citationPanel(isActive: citationOpen, showsReturn: !metadataOpen)
                .frame(width: width, alignment: .topLeading)
                .overlay(alignment: .leading) {
                    PVDivider(axis: .vertical, color: PVColor.borderSubtle)
                }
                .disabled(!citationOpen)
                .allowsHitTesting(citationOpen)
                .accessibilityHidden(!citationOpen)
                .zIndex(0)
            // The Metadata panel slides: at the slot's right edge while closed (under its rail), at the
            // rail's width from the left, over the Citation panel, while open. At Wide it sits beside it.
            metadataPanel(isActive: metadataOpen, showsReturn: metadataOpen)
                .frame(width: width, alignment: .topLeading)
                .overlay(alignment: .leading) {
                    PVDivider(axis: .vertical, color: PVColor.borderSubtle)
                }
                .disabled(!metadataOpen)
                .allowsHitTesting(metadataOpen)
                .accessibilityHidden(!metadataOpen)
                .offset(x: wide ? width : (metadataOpen ? Self.railWidth : width))
                .zIndex(1)
            if !wide {
                // One rail view in both states, so a keyboard user who presses it keeps the focus.
                CitationComposerPanelRail(
                    title: L10n.string(metadataOpen ? L10n.CitationComposer.citationEyebrow : L10n.CitationComposer.metadataLabel),
                    meta: metadataOpen ? model.citationsMeta : model.metadataCount,
                    showsDot: metadataOpen ? model.citationRailShowsDot : model.metadataRailShowsDot,
                    symbol: metadataOpen ? .chevronForward : .chevronBack
                ) {
                    swapPanels(to: metadataOpen ? .citation : .metadata)
                }
                .frame(width: Self.railWidth)
                .offset(x: metadataOpen ? 0 : width)
                // The rail moves to its edge at once and only fades there: it never rides the slide.
                .animation(nil, value: metadataOpen)
                .opacity(railShown ? 1 : 0)
                .zIndex(2)
            }
        }
        .frame(width: wide ? 2 * width : width + Self.railWidth, alignment: .topLeading)
        .frame(maxHeight: .infinity, alignment: .top)
        .clipped()
    }

    /// Opens a panel, with the swap's slide unless Reduce Motion is on. The rail drops out at once and
    /// fades back in after the slide has begun (120 ms after a 140 ms delay); with Reduce Motion on it
    /// stays. The panels move the cursor themselves as they open and close.
    private func swapPanels(to panel: CitationComposerModel.RegularPanel) {
        railFade?.cancel()
        if reduceMotion {
            // A fade the cancel above stopped would have left the rail hidden.
            railShown = true
            model.openPanel(panel)
            return
        }
        railShown = false
        withAnimation(Self.swap) {
            model.openPanel(panel)
        }
        railFade = Task { @MainActor in
            try? await Task.sleep(for: .seconds(Self.railFadeDelay))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: Self.railFadeDuration)) { railShown = true }
        }
    }
}
