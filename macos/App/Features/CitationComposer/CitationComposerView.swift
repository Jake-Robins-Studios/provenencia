import SwiftUI

/// Citation composer: the file viewer beside the Citation column.
struct CitationComposerView: View {
    let entry: CitationComposerEntry
    let session: WorkspaceSession
    let store: any GenealogyStore
    let userID: String

    @Environment(WorkspaceNavigation.self) private var navigation
    @State private var model: CitationComposerModel
    /// Held here, above the column, so the cursor survives it being rebuilt.
    @FocusState private var formFocus: CitationFormFocus?
    @State private var formKeeper = FocusKeeper<CitationFormFocus>()

    init(
        entry: CitationComposerEntry,
        session: WorkspaceSession,
        store: any GenealogyStore,
        userID: String
    ) {
        self.entry = entry
        self.session = session
        self.store = store
        self.userID = userID
        _model = State(
            initialValue: CitationComposerModel(
                entry: entry,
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
        .workspaceLeaveGuard(model)
        .accessibilityIdentifier("workspace.destination.citationComposer")
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(L10n.CitationComposer.accessibilityTitle))
        .accessibilityHint(Text(verbatim: model.identityAnnouncement))
        .task {
            await model.prepare()
        }
        .citationMetadataSheet(
            Binding(
                get: { model.metadataSheet },
                set: { if $0 == nil { model.metadataSheet = nil } }
            )
        )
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
        .workspaceLeaveConfirm(
            pending: { model.pendingLeave },
            copy: { _ in
                PVConfirmCopy(
                    title: L10n.string(L10n.CitationComposer.leaveTitle),
                    message: model.unsavedSummary,
                    confirm: L10n.CitationComposer.leaveDiscard,
                    cancel: L10n.CitationComposer.leaveKeepEditing
                )
            },
            accessibilityIdentifierPrefix: "citationComposer.leave",
            onDiscard: { model.discardLeaveChanges() },
            onKeepEditing: { model.keepEditingAfterLeave() }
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
                navigation.go(to: model.graphLocation())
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
                .overlay(alignment: .trailing) {
                    PVDivider(axis: .vertical, color: PVColor.borderSubtle)
                }
            CitationComposerEvidenceColumn(model: model, formFocus: $formFocus) {
                navigation.go(to: model.graphLocation())
            }
            .frame(width: 440, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .focusKeeper(
            $formKeeper,
            focus: $formFocus,
            isShown: { CitationFormFocus.order.contains($0) },
            fallback: { _ in nil },
            map: { $0 },
            scroll: { _ in }
        )
    }
}
