import SwiftUI

/// The Artifact viewer's shell: a tool strip (the viewer's chrome and a host's trailing
/// controls), the host's bands, then the page. The composer's viewer pane and the card's
/// picture sheet are its two callers.
struct ArtifactViewerPanel<Trailing: View, Bands: View>: View {
    @Bindable var model: ArtifactViewerModel
    /// Nil draws no page arrows, page field or Set page.
    var pageControls: ArtifactViewerPageControls?
    /// The Citation's page; a drawn region shows only on it.
    var locatorPage: Int?
    var regionTools: [ArtifactRegionTool]
    @Binding var armedRegionTool: ArtifactRegionTool?
    var committedRegion: ArtifactRegionDraft?
    var onCommitRegion: ((ArtifactRegionDraft) -> Bool)?
    var onDisarmRegionTool: (() -> Void)?
    var freeformDeleteTooltip: String = ""
    var isStripDisabled: Bool = false
    /// Greys the region radios alone; the strip's zoom stays usable.
    var isRegionToolDisabled: Bool = false
    /// The page area's height; nil lets it fill what the host gives.
    var pageHeight: CGFloat?
    /// At the strip's right end.
    @ViewBuilder var trailing: () -> Trailing
    /// Between the strip and the page.
    @ViewBuilder var bands: () -> Bands

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: PVSpacing.space5) {
                    ArtifactViewerToolChrome(
                        model: model,
                        pageControls: pageControls,
                        locatorPage: locatorPage,
                        regionTools: regionTools,
                        armedRegionTool: $armedRegionTool,
                        isRegionToolDisabled: isRegionToolDisabled
                    )
                    HStack(spacing: PVSpacing.space5) {
                        trailing()
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .frame(height: PVSpacing.hitMin)
                .padding(.horizontal, PVSpacing.space6)
                .disabled(isStripDisabled)
                PVDivider()
            }
            .background(PVColor.surfaceCard)

            bands()

            ArtifactViewer(
                model: model,
                locatorPage: locatorPage,
                armedRegionTool: armedRegionTool,
                committedRegion: committedRegion,
                onCommitRegion: onCommitRegion,
                onDisarmRegionTool: onDisarmRegionTool,
                freeformDeleteTooltip: freeformDeleteTooltip
            )
            .frame(maxWidth: .infinity, minHeight: pageHeight, maxHeight: pageHeight ?? .infinity)
            .padding(PVSpacing.space6)
        }
    }
}
