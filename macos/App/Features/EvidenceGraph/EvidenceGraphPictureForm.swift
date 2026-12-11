import SwiftUI

/// The picture sheet's body: the selected Citation's page in the shared viewer panel, with the
/// rectangle tool, two shortcut buttons and the page label on its strip, and a Callout under the
/// strip for what keeps a picture from being saved. It draws into the open row's draft through the
/// picture sheet and holds no value of its own.
struct EvidenceGraphPictureForm: View {
    let model: EvidenceGraphModel
    @Environment(\.pvWidthClass) private var widthClass

    /// The page area's height: the sheet's width class decides.
    private var pageHeight: CGFloat {
        switch widthClass {
        case .regular: 430
        case .wide: 880
        }
    }

    var body: some View {
        if let picture = model.pictureSheet {
            panel(picture)
                .task(id: picture.drawing.pendingCutKey) { await picture.drawing.renderPreview() }
                // A tool armed on the page takes Escape to disarm itself, not to cancel the sheet.
                .pvSheetInnerEdit(picture.armedTool != nil)
                .background {
                    if picture.armedTool != nil {
                        Button {
                            picture.armedTool = nil
                        } label: {
                            EmptyView()
                        }
                        .keyboardShortcut(.cancelAction)
                        .opacity(0)
                        .accessibilityHidden(true)
                    }
                }
        }
    }

    private func panel(_ picture: EvidenceCardPictureSheet) -> some View {
        let drawing = picture.drawing
        let viewer = drawing.viewer
        let draft = model.entry.draft.value?.values.valueFields.depictionDraft
        return VStack(alignment: .leading, spacing: PVSpacing.space6) {
            ArtifactViewerPanel(
                model: viewer,
                pageControls: nil,
                locatorPage: drawing.input.citationPage,
                regionTools: DepictionDrawing.regionTools,
                armedRegionTool: Binding(
                    get: { picture.armedTool },
                    set: { picture.armedTool = ($0 == nil || drawing.canStartDrawing) ? $0 : nil }
                ),
                committedRegion: draft?.locator.region,
                onCommitRegion: { picture.commit($0) },
                onDisarmRegionTool: { picture.armedTool = nil },
                isStripDisabled: drawing.input.isBlocked,
                pageHeight: pageHeight
            ) {
                shortcuts(picture)
            } bands: {
                if let notice = picture.notice {
                    PVCallout(tone: notice.tone, message: L10n.string(notice.message), compact: true)
                        .padding(.horizontal, PVSpacing.space6)
                        .padding(.vertical, PVSpacing.space4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(PVColor.surfaceCard)
                        .accessibilityIdentifier("evidenceGraph.rowValue.picture.notice")
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous)
                    .strokeBorder(PVColor.borderSubtle, lineWidth: 1)
            )
            .accessibilityIdentifier("evidenceGraph.rowValue.picture.page")

            if let error = model.entry.draft.error {
                PVCallout(tone: .danger, message: error)
                    .accessibilityIdentifier("evidenceGraph.rowValue.error")
            }
        }
    }

    /// The two region shortcuts, then the page label at the strip's right end (a PDF only).
    private func shortcuts(_ picture: EvidenceCardPictureSheet) -> some View {
        let drawing = picture.drawing
        let viewer = drawing.viewer
        return HStack(spacing: PVSpacing.space4) {
            PVButton(drawing.input.wholeFileTitle, variant: .ghost, size: .sm) {
                picture.useWholeFile()
            }
            .disabled(!drawing.canStartDrawing)
            .accessibilityIdentifier("evidenceGraph.rowValue.picture.useWhole")

            if drawing.input.citationBoundingRegion != nil {
                PVButton(L10n.CitationComposer.depictionUseCitationRegion, variant: .ghost, size: .sm) {
                    picture.useCitationRegion()
                }
                .disabled(!drawing.canStartDrawing)
                .accessibilityIdentifier("evidenceGraph.rowValue.picture.useCitationRegion")
            }

            Spacer(minLength: PVSpacing.space4)

            if viewer.kind == .pdf {
                Text(verbatim: L10n.Depiction.pageLabel(viewer.page, of: viewer.pageCount))
                    .font(PVFont.body(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textSecondary)
                    .accessibilityIdentifier("evidenceGraph.rowValue.picture.pageLabel")
            }
        }
    }
}
