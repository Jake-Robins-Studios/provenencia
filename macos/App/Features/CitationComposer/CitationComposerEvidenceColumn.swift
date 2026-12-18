import SwiftUI

/// The Citation form's text fields that Tab moves between.
enum CitationFormFocus: Hashable {
    case label, transcription

    /// Tab order of the form.
    static let order: [CitationFormFocus] = [.label, .transcription]
}

/// Citation panel: the pinned header, artifact and citation menus, then the reading.
struct CitationComposerEvidenceColumn: View {
    @Bindable var model: CitationComposerModel
    /// Held by the composer so focus survives the column being rebuilt.
    var formFocus: FocusState<CitationFormFocus?>.Binding
    /// False while the panel is the closed one at Regular width: it keeps its typing and gives up the
    /// keyboard, and takes it back, to the same field, when it is true again.
    let isActive: Bool
    /// The field that had the cursor when the panel closed.
    @State private var restoredFocus: CitationFormFocus?
    @Environment(\.pvWidthClass) private var widthClass

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PVSectionHeader(
                title: L10n.CitationComposer.citationEyebrow,
                meta: model.citationsMeta
            )
            .padding(.horizontal, PVSpacing.space6)
            .padding(.top, 14)
            .padding(.bottom, PVSpacing.space4)
            PVDivider(axis: .horizontal, color: PVColor.borderSubtle)
            ScrollView {
                form
                    .padding(.horizontal, PVSpacing.space6)
                    .padding(.top, PVSpacing.space5)
                    .padding(.bottom, PVSpacing.space7)
                    .pvRemembersScroll(id: CitationComposerView.fieldsScrollID)
            }
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(PVColor.surfaceCard)
        .onChange(of: isActive) { _, active in
            if active {
                // Only a swap hands the cursor back; widening to Wide opens this panel beside the one
                // that may hold the keyboard.
                if widthClass != .wide, let restoredFocus { FocusClaim.claim(formFocus, Optional(restoredFocus)) }
                restoredFocus = nil
            } else {
                restoredFocus = formFocus.wrappedValue
                formFocus.wrappedValue = nil
            }
        }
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
            labelField(focus: PVFieldFocus(formFocus, equals: .label, in: CitationFormFocus.order))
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
        // Read once: each read of the rows scans the project's graph list.
        let rows = model.artifactRows
        return PVSubsectionHeader(
            title: L10n.CitationComposer.artifactEyebrow,
            meta: artifactPosition(in: rows)
        ) {
            EvidenceGraphArtifactSelect(
                rows: rows,
                selection: artifactSelection,
                projectDir: model.session.projectKey.projectDir,
                citationCount: { model.listedCount(for: $0) },
                isDisabled: model.isTranscribing || rows.isEmpty,
                accessibilityIdentifier: "citationComposer.artifactSelect"
            )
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

    private func artifactPosition(in rows: [EvidenceGraphArtifacts.Row]) -> String {
        guard let id = model.selectedArtifactID,
              let index = rows.firstIndex(where: { $0.id == id })
        else { return "" }
        return L10n.DesignSystem.selectOptionPosition(current: index + 1, count: rows.count)
    }

    private func labelField(focus: PVFieldFocus?) -> some View {
        PVField(label: L10n.CitationComposer.descriptionLabel) {
            PVInput(
                text: $model.citationDescription,
                size: .sm,
                prompt: L10n.CitationComposer.descriptionPrompt,
                focus: focus
            )
            .pvRegionEntry(rank: 0)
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
                PVCallout(tone: .warning, message: message, announces: true)
            }
        }
        .pvAnnounce(
            L10n.string(L10n.CitationComposer.autoTranscribeStopped),
            trigger: model.transcriptions.stopCount
        )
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
            HStack(spacing: PVSpacing.space4) {
                if model.isTranscribing {
                    PVButton(
                        L10n.CitationComposer.autoTranscribeCancel,
                        variant: .secondary,
                        size: .sm
                    ) {
                        model.stopAutoTranscribe()
                    }
                    .help(L10n.string(L10n.CitationComposer.autoTranscribeCancelHelp))
                    .accessibilityLabel(Text(L10n.CitationComposer.autoTranscribeCancelHelp))
                    .accessibilityInputLabels([
                        Text(L10n.CitationComposer.autoTranscribeCancel),
                        Text(L10n.CitationComposer.autoTranscribeCancelHelp),
                    ])
                    .accessibilityIdentifier("citationComposer.stopAutoTranscribe")
                }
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
