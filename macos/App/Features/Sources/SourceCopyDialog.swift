import SwiftUI

extension View {
    /// The Copy Source form, presented while `model` is non-nil. Both hosts
    /// (the Source page, the Sources list) set `model` and add this one line.
    /// A successful copy clears `model` and opens the copy's page.
    func sourceCopyDialog(_ model: Binding<SourceCopyModel?>) -> some View {
        modifier(SourceCopyDialogModifier(model: model))
    }
}

private struct SourceCopyDialogModifier: ViewModifier {
    @Environment(WorkspaceNavigation.self) private var navigation
    @Binding var model: SourceCopyModel?

    func body(content: Content) -> some View {
        content.pvFormDialog(
            item: $model,
            copy: PVFormDialogCopy(
                title: L10n.Sources.copySourceDialogTitle,
                verbatimSubtitle: model.map { L10n.Sources.copySourceDialogSubtitle($0.original.title) },
                confirm: L10n.Sources.copySourceConfirm,
                cancel: L10n.Sources.cancelAction
            ),
            width: SourceOwnerForm.dialogWidth,
            isRunning: model?.isSaving ?? false,
            isDirty: model?.isDirty ?? false,
            confirmDisabled: !(model?.canCopy ?? false),
            accessibilityIdentifierPrefix: "sources.copy",
            scrollsBody: true,
            scroll: model?.scroll,
            onSave: { current in
                let goAfter = navigation.goAfterSaveFromHere()
                switch await current.copy() {
                case .failed: return nil
                case .savedWithoutRow: return {}
                case .saved(let copy): return { goAfter(SourcesListNavigation.pageLocation(for: copy)) }
                }
            },
            form: { SourceCopyForm(model: $0) }
        )
    }
}

/// The form body, in `PVFormColumns`: the save error across the top, then two columns. Left: the
/// Source fields filled from the original. Right: the original's metadata as a board, then the parts
/// the researcher can bring over from it.
private struct SourceCopyForm: View {
    @Bindable var model: SourceCopyModel

    var body: some View {
        PVFormColumns(
            saveError: model.copyError.map(L10n.Sources.copySourceSaveErrorMessage),
            saveErrorTitle: L10n.Sources.copySourceSaveErrorTitle,
            saveErrorIdentifier: "sources.copy.error"
        ) {
            SourceFields(
                draft: $model.choices.draft,
                titleError: $model.titleError,
                types: model.types,
                accessibilityIdentifierPrefix: "sources.copy"
            )
        } right: {
            DraftMetadataBoardField(
                label: L10n.Sources.copySourceMetadata,
                board: model.board,
                load: .init(
                    state: model.boardLoadState,
                    loadingText: L10n.Sources.copySourceMetadataLoading,
                    errorTitle: L10n.Sources.copySourceMetadataLoadErrorTitle,
                    onReadAgain: model.readBoardAgain
                ),
                accessibilityIdentifierPrefix: "sources.copy.metadata"
            )
            .disabled(model.isReadingBoard || model.isSaving)
            PVDivider()
            parts
        }
    }

    private var parts: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            VStack(alignment: .leading, spacing: PVSpacing.space5) {
                Text(L10n.Sources.copySourcePartsHeading)
                    .pvMicroCaps()
                    .foregroundStyle(PVColor.textFaint)
                PVFormLoadArea(
                    state: model.loadState,
                    loadingText: L10n.Sources.copySourceLoading,
                    errorTitle: L10n.Sources.copySourceLoadErrorTitle,
                    errorMessage: L10n.Sources.copySourceLoadErrorMessage,
                    onReadAgain: { model.reloadWorkspace() },
                    accessibilityIdentifierPrefix: "sources.copy"
                ) {
                    partCheckboxes
                }
            }
            if model.loadState == .ready, let workspace = model.workspace {
                PVArtifactChecklist(
                    artifacts: workspace.artifacts,
                    excluded: $model.choices.excludedArtifactIDs,
                    projectDir: model.projectDir,
                    sourceTypeIconKey: model.sourceTypeIconKey,
                    isDisabled: model.isSaving,
                    accessibilityIdentifierPrefix: "sources.copy.artifacts"
                )
            }
        }
    }

    private var partCheckboxes: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space5) {
            PVCopyPartTick(
                label: L10n.Sources.copySourceCredibility,
                hint: L10n.string(L10n.Sources.copySourceCredibilityHint),
                absentHint: absentHint,
                isChecked: $model.choices.includeCredibility,
                isAvailable: model.credibilityAvailable
            )
            .accessibilityIdentifier("sources.copy.credibility")
        }
    }

    private var absentHint: String { L10n.string(L10n.Sources.copySourcePartAbsent) }
}
