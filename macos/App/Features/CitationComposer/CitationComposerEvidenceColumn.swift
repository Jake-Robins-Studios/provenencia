import SwiftUI

/// The Citation form's text fields that Tab moves between. The metadata button
/// takes the focus as a button does, and is not in the list.
enum CitationFormFocus: Hashable {
    case label, transcription

    /// Tab order of the form.
    static let order: [CitationFormFocus] = [.label, .transcription]
}

/// Citation column: the pinned header with Done, artifact and citation menus, then the reading.
struct CitationComposerEvidenceColumn: View {
    @Bindable var model: CitationComposerModel
    /// Held by the composer so focus survives the column being rebuilt.
    var formFocus: FocusState<CitationFormFocus?>.Binding
    /// Returns to the graph; the view's `.workspaceLeaveGuard` holds the leave.
    var onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PVSectionHeader(
                title: L10n.CitationComposer.citationEyebrow,
                meta: model.citationsMeta,
                actions: {
                    PVButton(L10n.CitationComposer.done, variant: .primary, size: .sm) {
                        onDone()
                    }
                    .accessibilityIdentifier("citationComposer.done")
                }
            )
            .padding(.horizontal, PVSpacing.space7)
            .padding(.top, 14)
            .padding(.bottom, PVSpacing.space4)
            ScrollView {
                form
                    .padding(.horizontal, PVSpacing.space7)
                    .padding(.top, PVSpacing.space2)
                    .padding(.bottom, PVSpacing.space7)
            }
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(PVColor.surfaceCard)
    }

    @ViewBuilder
    private var form: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space7) {
            VStack(alignment: .leading, spacing: PVSpacing.space5) {
                artifactStepper
                citationStepper
                citationLoadErrorLine
            }
            PVDivider(axis: .horizontal, color: PVColor.borderSubtle)
            labelAndMetadata(label: PVFieldFocus(formFocus, equals: .label, in: CitationFormFocus.order))
            transcriptionColumn(
                rows: 8...40,
                focus: PVFieldFocus(formFocus, equals: .transcription, in: CitationFormFocus.order)
            )
            footer
        }
    }

    /// Why the last Citation load failed, naming the Citation, under the picker.
    @ViewBuilder
    private var citationLoadErrorLine: some View {
        if let error = model.citationLoadError {
            PVErrorText(error, announces: true)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("citationComposer.citationLoadError")
        }
    }

    private var artifactStepper: some View {
        // Read once: each read of `model.artifacts` scans the project's graph list.
        let artifacts = model.artifacts
        return PVSubsectionHeader(
            title: L10n.CitationComposer.artifactEyebrow,
            meta: artifactPosition(in: artifacts)
        ) {
            artifactSelect(artifacts)
        }
    }

    private var citationStepper: some View {
        let ordered = model.listedCitations
        return PVSubsectionHeader(
            title: L10n.CitationComposer.citationEyebrow,
            meta: citationPosition(in: ordered)
        ) {
            citationSelect(ordered)
        }
    }

    private func citationSelect(_ ordered: [CatalogListedCitation]) -> some View {
        CitationStepMenu(
            model: model,
            ordered: ordered,
            selection: citationSelection,
            size: .md,
            menuWidth: 480,
            maxVisibleRows: 6,
            rowHeight: 84,
            isDisabled: model.isTranscribing,
            accessibilityIdentifier: "citationComposer.citationSelect"
        )
    }

    private func artifactSelect(_ artifacts: [CatalogArtifact]) -> some View {
        PVSelect(
            selection: artifactSelection,
            options: artifactOptions(artifacts),
            size: .md,
            menuWidth: 360,
            maxVisibleRows: 6,
            rowHeight: 64,
            isDisabled: model.isTranscribing || artifacts.isEmpty,
            accessibilityLabel: L10n.CitationComposer.artifactEyebrow,
            accessibilityIdentifier: "citationComposer.artifactSelect"
        ) { option in
            if let artifact = artifacts.first(where: { $0.id == option.id }) {
                artifactMenuRow(artifact)
            } else {
                Text(verbatim: option.label)
            }
        }
    }

    private var citationSelection: Binding<String> {
        Binding(
            get: { model.activeCitationID ?? "" },
            set: { newValue in
                if newValue.isEmpty {
                    if model.activeCitationID != nil { model.selectCitation(nil) }
                    return
                }
                guard newValue != model.activeCitationID else { return }
                model.selectCitation(newValue)
            }
        )
    }

    private var artifactSelection: Binding<String> {
        Binding(
            get: { model.selectedArtifactID ?? "" },
            set: { newValue in
                guard !newValue.isEmpty, newValue != model.selectedArtifactID else { return }
                model.requestSelectArtifact(newValue)
            }
        )
    }

    private func artifactOptions(_ artifacts: [CatalogArtifact]) -> [PVSelectOption] {
        artifacts.map { artifact in
            PVSelectOption(value: artifact.id, label: artifactTitle(artifact))
        }
    }

    private func citationPosition(in ordered: [CatalogListedCitation]) -> String {
        guard let id = model.activeCitationID,
              let index = ordered.firstIndex(where: { $0.citation.id == id })
        else {
            return L10n.string(L10n.CitationComposer.newPosition)
        }
        return L10n.DesignSystem.selectOptionPosition(
            current: index + 1,
            count: ordered.count
        )
    }

    private func artifactPosition(in artifacts: [CatalogArtifact]) -> String {
        guard let id = model.selectedArtifactID,
              let index = artifacts.firstIndex(where: { $0.id == id })
        else { return "" }
        return L10n.DesignSystem.selectOptionPosition(current: index + 1, count: artifacts.count)
    }

    private func artifactMenuRow(_ artifact: CatalogArtifact) -> some View {
        HStack(alignment: .center, spacing: 10) {
            artifactThumbnail(artifact)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: artifactTitle(artifact))
                    .font(PVFont.body(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textPrimary)
                    .lineLimit(1)
                Text(verbatim: artifactMeta(artifact))
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
                Text(verbatim: L10n.CitationComposer.artifactCitationCount(count: model.listedCount(for: artifact.id)))
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, PVSpacing.space2)
    }

    private func artifactThumbnail(_ artifact: CatalogArtifact) -> some View {
        let content: PVThumbnail.Content
        if artifact.id == model.selectedArtifactID,
           let image = model.artifactViewer.displayImage,
           model.artifactViewer.kind == .image
        {
            content = PVThumbnail.Content(image: Image(nsImage: image))
        } else {
            content = PVThumbnail.Content(glyph: artifactMark(artifact).map(PVGlyph.mark))
        }
        return PVThumbnail(content, size: 48)
    }

    /// Label, then the Metadata line under it.
    private func labelAndMetadata(label: PVFieldFocus?) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space5) {
            labelField(focus: label)
            metadataLine
        }
    }

    /// The Metadata line: Edit metadata… and a count of the Citation's values, so the form keeps its
    /// height whatever the board holds. A new Citation's button is off until its first save and the
    /// count says what it inherits. A board that cannot be read is one error and no button.
    @ViewBuilder
    private var metadataLine: some View {
        PVField(label: L10n.CitationComposer.metadataLabel) {
            if let error = model.metadataLineError {
                PVErrorText(error, announces: true)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("citationComposer.metadataError")
            } else {
                let count = model.metadataCount
                let isNew = model.activeCitationID == nil
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space4) {
                        metadataButton(isNew: isNew, count: count)
                        metadataCountText(count, isNew: isNew)
                    }
                    VStack(alignment: .leading, spacing: PVSpacing.space3) {
                        metadataButton(isNew: isNew, count: count)
                        metadataCountText(count, isNew: isNew)
                    }
                }
            }
        }
    }

    private func metadataButton(isNew: Bool, count: String?) -> some View {
        PVButton(
            isNew ? L10n.CitationComposer.metadataNew : L10n.CitationComposer.editMetadata,
            variant: .secondary,
            size: .sm,
            icon: .list
        ) {
            model.requestEditMetadata()
        }
        .disabled(isNew || !model.canEditMetadata)
        .accessibilityHint(Text(verbatim: count ?? String()))
        .accessibilityIdentifier("citationComposer.editMetadata")
    }

    @ViewBuilder
    private func metadataCountText(_ count: String?, isNew: Bool) -> some View {
        if let count {
            Text(verbatim: count)
                .font(PVFont.body(size: PVTypeScale.caption, italic: isNew))
                .foregroundStyle(PVColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                // The button speaks the count as its hint.
                .accessibilityHidden(true)
                .accessibilityIdentifier("citationComposer.metadataCount")
        }
    }

    private func labelField(focus: PVFieldFocus?) -> some View {
        PVField(label: L10n.CitationComposer.descriptionLabel) {
            PVInput(
                text: $model.citationDescription,
                size: .sm,
                prompt: L10n.CitationComposer.descriptionPrompt,
                focus: focus
            )
            .accessibilityIdentifier("citationComposer.label")
        }
    }

    private func transcriptionColumn(rows: ClosedRange<Int>, focus: PVFieldFocus?) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space4) {
            PVField(label: L10n.CitationComposer.transcriptionLabel, error: model.fields.error) {
                PVTextArea(
                    text: $model.transcription,
                    lineLimit: rows,
                    prompt: L10n.CitationComposer.transcriptionPrompt,
                    focus: focus
                )
                .accessibilityIdentifier("citationComposer.transcription")
            }
            .overlay(alignment: .topTrailing) {
                readingAction
                    .offset(y: -5)
            }
            PVCheckbox(
                L10n.CitationComposer.uncertainLabel,
                isChecked: $model.transcriptionUncertain
            )
            if let message = model.transcriptionOCRMessage, !message.isEmpty {
                PVCallout(tone: .warning, message: message)
            }
        }
    }

    @ViewBuilder
    private var readingAction: some View {
        if model.artifactViewer.kind == .pdf {
            PVButton(
                L10n.CitationComposer.pasteTranscription,
                variant: .ghost,
                size: .sm,
                icon: .clipboardPaste
            ) {
                model.requestPasteTranscription()
            }
            .disabled(!model.canPasteTranscription || model.isTranscribing)
        } else if model.artifactViewer.kind == .image {
            PVButton(
                L10n.CitationComposer.autoTranscribe,
                variant: .primary,
                size: .sm,
                icon: .scanText,
                loading: model.isTranscribing
            ) {
                model.requestAutoTranscribe()
            }
            .disabled(!model.canAutoTranscribe || model.isTranscribing)
        }
    }

    private var footer: some View {
        HStack(spacing: PVSpacing.space4) {
            Spacer(minLength: 0)
            if model.activeCitationID != nil {
                PVButton(
                    L10n.CitationComposer.deleteReading,
                    variant: .ghost,
                    size: .sm,
                    icon: .trash
                ) {
                    Task { await model.askDeleteCitation() }
                }
                .disabled(model.isTranscribing)
                .accessibilityLabel(Text(verbatim: L10n.CitationComposer.deleteCitationAccessibility(ref: model.activeCitationRef)))
            }
            PVButton(
                L10n.CitationComposer.save,
                variant: .secondary,
                size: .sm,
                loading: model.fields.isSaving
            ) {
                Task { await model.saveCitation() }
            }
            .disabled(!model.canSaveCitation)
            .accessibilityIdentifier("citationComposer.saveCitation")
        }
    }

    private func artifactTitle(_ artifact: CatalogArtifact) -> String {
        let label = artifact.label.trimmingCharacters(in: .whitespacesAndNewlines)
        if !label.isEmpty { return label }
        return artifact.file?.originalFilename ?? ""
    }

    private func artifactMeta(_ artifact: CatalogArtifact) -> String {
        L10n.CitationComposer.artifactKindDetail(
            kind: artifactKindLabel(artifact),
            detail: artifactDetail(artifact)
        )
    }

    private func artifactKindLabel(_ artifact: CatalogArtifact) -> String {
        let media = artifact.file?.mediaType ?? ""
        if media == "application/pdf" {
            return L10n.string(L10n.CitationComposer.artifactKindPDF)
        }
        if media.hasPrefix("image/") {
            return L10n.string(L10n.CitationComposer.artifactKindImage)
        }
        return L10n.string(L10n.CitationComposer.artifactKindUnknown)
    }

    private func artifactDetail(_ artifact: CatalogArtifact) -> String {
        if artifact.id == model.selectedArtifactID {
            if model.artifactViewer.kind == .pdf, model.artifactViewer.pageCount > 0 {
                return L10n.CitationComposer.pageCount(count: model.artifactViewer.pageCount)
            }
            if model.artifactViewer.kind == .image, let size = model.artifactViewer.imagePixelSize {
                return L10n.CitationComposer.imagePixels(width: size.width, height: size.height)
            }
        }
        return ByteCountFormatter.string(fromByteCount: artifact.file?.byteSize ?? 0, countStyle: .file)
    }

    private func artifactMark(_ artifact: CatalogArtifact) -> PVMarkKey? {
        PVFileTypeGlyph.key(
            mediaType: artifact.file?.mediaType,
            originalFilename: artifact.file?.originalFilename
        )
    }

}

/// The Citation menu of the step picker: a "New citation" row, then one row per listed Citation.
struct CitationStepMenu: View {
    let model: CitationComposerModel
    let ordered: [CatalogListedCitation]
    let selection: Binding<String>
    let size: PVControlSize
    let menuWidth: CGFloat
    let maxVisibleRows: Int
    let rowHeight: CGFloat
    let isDisabled: Bool
    let accessibilityIdentifier: String

    var body: some View {
        let listedByID = Dictionary(ordered.map { ($0.citation.id, $0) }, uniquingKeysWith: { first, _ in first })
        PVSelect(
            selection: selection,
            options: options,
            size: size,
            displayLabel: model.citationStepLabel(for: selection.wrappedValue),
            menuWidth: menuWidth,
            maxVisibleRows: maxVisibleRows,
            rowHeight: rowHeight,
            isDisabled: isDisabled,
            accessibilityLabel: L10n.CitationComposer.citationEyebrow,
            accessibilityIdentifier: accessibilityIdentifier
        ) { option in
            if option.id.isEmpty {
                HStack(spacing: PVSpacing.space4) {
                    PVIcon(.plus, size: 14)
                    Text(L10n.CitationComposer.newCitation)
                        .font(PVFont.body(size: PVTypeScale.caption))
                    Text(L10n.CitationComposer.onThisArtifact)
                        .font(PVFont.body(size: 12, italic: true))
                        .foregroundStyle(PVColor.textMuted)
                }
            } else if let listed = listedByID[option.id] {
                PVCitationMenuRow(text: CitationLineDisplay.listed(listed), locator: CitationLineDisplay.locatorWords(listed))
            } else {
                Text(verbatim: option.label)
            }
        }
    }

    private var options: [PVSelectOption] {
        [PVSelectOption(value: "", label: L10n.string(L10n.CitationComposer.newCitation))]
            + ordered.map {
                PVSelectOption(value: $0.citation.id, label: $0.citation.ref)
            }
    }
}
