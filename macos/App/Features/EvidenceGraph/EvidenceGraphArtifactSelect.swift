import SwiftUI

/// The Artifact switcher: a select over the Artifacts a graph links, each row with its thumbnail,
/// title, file line and Citation count. The Citations control draws it as its bar, the Move to
/// Citation sheet draws it as its Artifact field, and the Citation composer draws it as its picker.
struct EvidenceGraphArtifactSelect: View {
    let rows: [EvidenceGraphArtifacts.Row]
    @Binding var selection: String
    let projectDir: String
    /// How many Citations an Artifact holds, for its row.
    let citationCount: (String) -> Int
    var iconOnly = false
    var isDisabled = false
    let accessibilityIdentifier: String
    /// Help on the closed select; nil shows none.
    var closedHelp: String?

    var body: some View {
        PVSelect(
            selection: $selection,
            options: rows.map { PVSelectOption(value: $0.id, label: $0.artifact.displayTitle) },
            size: .md,
            icon: iconOnly ? .layers : nil,
            iconOnly: iconOnly,
            menuWidth: 360,
            fillsWidth: !iconOnly,
            maxVisibleRows: 6,
            rowHeight: 64,
            isDisabled: isDisabled,
            accessibilityLabel: L10n.EvidenceGraph.citationsArtifact,
            accessibilityIdentifier: accessibilityIdentifier,
            closedHelp: closedHelp
        ) { option in
            if let row = rows.first(where: { $0.id == option.id }) {
                EvidenceGraphArtifactMenuRow(
                    row: row,
                    projectDir: projectDir,
                    citationCount: citationCount(row.id)
                )
            } else {
                Text(verbatim: option.label)
            }
        }
    }
}

/// One Artifact in an Artifact switcher's menu (the Citations control's and the composer's): thumbnail, title, Cover, then
/// `filename · KIND · size` (none for an Artifact with no file) and the Citation count.
struct EvidenceGraphArtifactMenuRow: View {
    let row: EvidenceGraphArtifacts.Row
    let projectDir: String
    let citationCount: Int

    var body: some View {
        let artifact = row.artifact
        let hasFile = row.openableRelPath != nil
        HStack(alignment: .center, spacing: 10) {
            CachedThumbnail(
                projectDir: projectDir,
                relPath: hasFile ? artifact.thumbnailRelPath : "",
                mediaType: artifact.file?.mediaType ?? "",
                originalFilename: artifact.file?.originalFilename ?? "",
                size: 48,
                fallbackMark: hasFile ? nil : PVFileTypeGlyph.key(mediaType: nil, originalFilename: nil)
            )
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: PVSpacing.space3) {
                    Text(verbatim: artifact.displayTitle)
                        .font(
                            artifact.hasDisplayLabel
                                ? PVFont.body(size: PVTypeScale.caption)
                                : PVFont.mono(size: PVTypeScale.caption)
                        )
                        .foregroundStyle(PVColor.textPrimary)
                        .lineLimit(1)
                    if row.isCover {
                        Text(L10n.Sources.coverBadge)
                            .pvMicroCaps()
                            .foregroundStyle(PVColor.textMuted)
                    }
                }
                if let file = artifact.file, hasFile {
                    Text(verbatim: L10n.EvidenceGraph.fileMeta(
                        filename: row.displayFilename,
                        kind: EvidenceGraphArtifacts.kindToken(mediaType: file.mediaType),
                        size: IngestMediaPolicy.formatByteSize(file.byteSize)
                    ))
                        .font(PVFont.mono(size: PVTypeScale.micro))
                        .foregroundStyle(PVColor.textMuted)
                        .lineLimit(1)
                }
                Text(verbatim: L10n.CitationComposer.artifactCitationCount(count: citationCount))
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, PVSpacing.space2)
    }
}
