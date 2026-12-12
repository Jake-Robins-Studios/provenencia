import SwiftUI

/// The Move to Citation sheet's fields: the Artifact the row's new Citation is on, then the
/// Citation. The row's own Citation reads Current; nothing is chosen on opening. A refusal shows in a
/// danger callout under the fields, with the choice kept.
struct EvidenceGraphMoveForm: View {
    @Bindable var model: EvidenceGraphModel
    /// The sheet the form shows: the open one, or the one still animating away.
    let shown: EvidenceGraphSheet?
    @FocusState private var citationFocus: Bool?

    var body: some View {
        if let draft = shown?.moveDraft {
            VStack(alignment: .leading, spacing: PVSpacing.space6) {
                PVField(
                    label: L10n.EvidenceGraph.moveArtifactField,
                    hint: draft.moving == .picture ? L10n.EvidenceGraph.movePictureHint : nil
                ) {
                    EvidenceGraphArtifactSelect(
                        rows: model.citations.artifactRows,
                        selection: Binding(
                            get: { draft.artifactID },
                            set: { model.chooseMoveArtifact($0) }
                        ),
                        projectDir: model.citations.projectDir,
                        citationCount: { model.citations.citationCount(for: $0) },
                        isDisabled: !draft.choosesArtifact || draft.isSaving,
                        accessibilityIdentifier: "evidenceGraph.move.artifactSelect"
                    )
                    .accessibilityHint(draft.moving == .picture ? Text(L10n.EvidenceGraph.movePictureHint) : Text(verbatim: ""))
                }
                PVField(
                    label: L10n.EvidenceGraph.moveCitationField,
                    hint: draft.moving == .sentence ? L10n.EvidenceGraph.moveSentenceHint : nil
                ) {
                    citationSelector(draft)
                        .accessibilityHint(draft.moving == .sentence ? Text(L10n.EvidenceGraph.moveSentenceHint) : Text(verbatim: ""))
                }
                if let error = draft.error {
                    PVCallout(tone: .danger, message: error)
                        .accessibilityIdentifier("evidenceGraph.move.error")
                }
            }
            .onAppear { FocusClaim.claim($citationFocus, true) }
            .onChange(of: model.citations.listedCitationsHandle(artifactID: draft.artifactID)?.value != nil) { _, loaded in
                if loaded { FocusClaim.claim($citationFocus, true) }
            }
        }
    }

    @ViewBuilder
    private func citationSelector(_ draft: EvidenceMoveDraft) -> some View {
        let handle = model.citations.listedCitationsHandle(artifactID: draft.artifactID)
        if let listed = handle?.value {
            if listed.isEmpty {
                PVCard(border: .dashed, padding: PVSpacing.space4) {
                    Text(L10n.EvidenceGraph.noCitations)
                        .font(PVFont.body(size: PVTypeScale.caption))
                        .foregroundStyle(PVColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityIdentifier("evidenceGraph.move.noCitations")
            } else {
                select(listed, draft: draft)
            }
        } else if let handle, let error = handle.failure {
            PVRetryCallout.readNotice(
                title: L10n.EvidenceGraph.citationsReadFailedTitle,
                message: L10n.Errors.message(for: error),
                handle: handle,
                compact: true,
                id: "evidenceGraph.move.readError",
                onRetry: { model.citations.rereadCitations(artifactID: draft.artifactID) }
            )
        } else {
            select([], draft: draft, isLoading: true)
        }
    }

    private func select(_ listed: [CatalogListedCitation], draft: EvidenceMoveDraft, isLoading: Bool = false) -> some View {
        let byID = Dictionary(listed.map { ($0.citation.id, $0) }, uniquingKeysWith: { first, _ in first })
        return PVSelect(
            selection: Binding(
                get: { draft.citationID },
                set: { model.chooseMoveCitation($0) }
            ),
            options: listed.map { PVSelectOption(value: $0.citation.id, label: $0.citation.ref) },
            size: .md,
            displayLabel: byID[draft.citationID].map(CitationLineDisplay.closedLabel),
            menuWidth: 440,
            maxVisibleRows: 4,
            rowHeight: 72,
            isDisabled: isLoading || draft.isSaving,
            accessibilityLabel: L10n.EvidenceGraph.moveCitationField,
            accessibilityIdentifier: "evidenceGraph.move.citationSelect",
            focus: PVFieldFocus($citationFocus, equals: true)
        ) { option in
            if let row = byID[option.id] {
                PVCitationMenuRow(
                    text: CitationLineDisplay.listed(row),
                    locator: CitationLineDisplay.locatorWords(row),
                    badge: row.citation.id == draft.currentCitationID ? L10n.EvidenceGraph.moveCurrent : nil
                )
            } else {
                Text(verbatim: option.label)
            }
        }
    }
}
