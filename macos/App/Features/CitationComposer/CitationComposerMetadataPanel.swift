import SwiftUI

/// The Citation composer's Metadata panel: its header with the count of own and inherited values, then
/// the Citation's board. A saved Citation's board saves each confirmed value; a new Citation's is a
/// draft that Save citation writes with the Citation. A board that cannot be shown is one error.
struct CitationComposerMetadataPanel: View {
    @Bindable var model: CitationComposerModel
    /// False while the panel is the closed one at Regular width: its board keeps its typing and
    /// gives up the keyboard.
    let isActive: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PVSectionHeader(title: L10n.CitationComposer.metadataLabel, meta: model.metadataCount)
                .padding(.horizontal, PVSpacing.space6)
                .padding(.top, 14)
                .padding(.bottom, PVSpacing.space4)
            PVDivider(axis: .horizontal, color: PVColor.borderSubtle)
            ScrollView {
                VStack(alignment: .leading, spacing: PVSpacing.space5) {
                    if let error = model.metadataColumnError {
                        PVErrorText(error, announces: true)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("citationComposer.metadataError")
                    }
                    if let board = model.metadataBoard {
                        MetadataBoardView(
                            board: board,
                            placement: .form,
                            accessibilityIdentifierPrefix: "citationComposer.metadata",
                            onConfirm: { action, id in
                                model.metadataDialogs.ask(action, on: board, fieldID: id)
                            },
                            isActive: isActive
                        )
                        // A new board remounts its rows, so no typed text outlives the board it was typed on.
                        .id(ObjectIdentifier(board))
                    }
                }
                .padding(.horizontal, PVSpacing.space5)
                .padding(.top, PVSpacing.space4)
                .padding(.bottom, PVSpacing.space6)
                .pvShowsOnRequest(model.metadataShowRequest)
                .pvRemembersScroll(id: CitationComposerView.metadataScrollID)
            }
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(PVColor.surfaceCard)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(L10n.CitationComposer.metadataLabel))
        .accessibilityIdentifier("citationComposer.metadataPanel")
    }
}
