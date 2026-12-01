import SwiftUI

/// The Source page's Metadata section: header and its board. The header's help
/// icon carries the intro as a tooltip; its Add field opens the board's inline row.
struct SourcePageMetadataView: View {
    @Bindable var model: SourcePageModel
    /// The header's Add field button, which the board focuses when its last row leaves.
    @FocusState private var addFieldFocused: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVSectionHeader(
                title: L10n.Sources.metadataHeading,
                aside: {
                    PVHelpIcon(
                        icon: .circleHelp,
                        label: L10n.Sources.metadataHelpLabel,
                        help: L10n.Sources.metadataIntro
                    )
                    .accessibilityIdentifier("sources.page.metadataHelp")
                },
                actions: {
                    PVButton(
                        L10n.Sources.addMetadata, variant: .ghost, size: .sm, icon: .plus,
                        focus: PVFieldFocus($addFieldFocused, equals: true)
                    ) {
                        model.metadata.openAddRow()
                    }
                    .accessibilityIdentifier("sources.page.addMetadata")
                }
            )

            MetadataBoardView(
                board: model.metadata,
                placement: .page,
                accessibilityIdentifierPrefix: "sources.page.metadata",
                onConfirm: { action, id in
                    model.metadataDialogs.ask(action, on: model.metadata, fieldID: id)
                },
                addFieldFocus: PVFieldFocus($addFieldFocused, equals: true)
            )
        }
        .pvShowsOnRequest(model.metadataShowRequest)
    }
}
