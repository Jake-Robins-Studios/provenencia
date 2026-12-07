import SwiftUI

/// The header's Artifact file controls: the select that picks one of the graph's files
/// and the Open button that hands it to its app. Open is a full label or a glyph by `iconOnly`.
struct EvidenceGraphArtifactPicker: View {
    @Bindable var artifact: EvidenceGraphArtifactModel
    let iconOnly: Bool

    var body: some View {
        let rows = artifact.fileRows
        HStack(spacing: PVSpacing.space3) {
            fileSelect(rows)
            openFileButton(rows)
        }
    }

    private func fileSelect(_ rows: [EvidenceGraphFiles.Row]) -> some View {
        let resolved = artifact.resolvedFileArtifactID
        let projectDir = artifact.projectDir
        return PVSelect(
            selection: Binding(
                get: { artifact.resolvedFileArtifactID },
                set: { artifact.selectFile($0) }
            ),
            options: rows.map { PVSelectOption(value: $0.id, label: $0.title) },
            size: .sm,
            menuWidth: 360,
            maxVisibleRows: 6,
            rowHeight: 64,
            accessibilityLabel: L10n.EvidenceGraph.artifactFile,
            accessibilityIdentifier: "evidenceGraph.header.fileSelect",
            closedHelp: rows.first(where: { $0.id == resolved })?.displayFilename
        ) { option in
            if let row = rows.first(where: { $0.id == option.id }) {
                EvidenceGraphFileMenuRow(
                    row: row,
                    projectDir: projectDir,
                    citationCount: artifact.citationCount(for: row.id)
                )
            } else {
                Text(verbatim: option.label)
            }
        }
        .frame(width: 208)
    }

    private func openFileButton(_ rows: [EvidenceGraphFiles.Row]) -> some View {
        let resolved = artifact.resolvedFileArtifactID
        let filename = rows.first(where: { $0.id == resolved })?.displayFilename ?? ""
        return PVButton(
            L10n.EvidenceGraph.openFile,
            variant: .secondary,
            size: .sm,
            icon: .externalLink,
            loading: artifact.isOpeningFile,
            iconOnly: iconOnly
        ) {
            Task { await artifact.openSelectedFile() }
        }
        .help(Text(L10n.EvidenceGraph.openFileHelp))
        .accessibilityLabel(Text(verbatim: L10n.EvidenceGraph.openFileAccessibility(filename: filename)))
        .accessibilityValue(artifact.isOpeningFile ? Text(L10n.ObjectOpen.opening) : Text(verbatim: ""))
        .accessibilityIdentifier("evidenceGraph.header.openFile")
    }
}

/// One file in the header select's menu: thumbnail, title, Cover, then
/// `filename · KIND · size` and the citation count.
struct EvidenceGraphFileMenuRow: View {
    let row: EvidenceGraphFiles.Row
    let projectDir: String
    let citationCount: Int

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            CachedThumbnail(
                projectDir: projectDir,
                relPath: row.thumbnailRelPath,
                mediaType: row.mediaType,
                originalFilename: row.filename,
                size: 48
            )
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: PVSpacing.space3) {
                    Text(verbatim: row.title)
                        .font(
                            row.titleIsRef
                                ? PVFont.mono(size: PVTypeScale.caption)
                                : PVFont.body(size: PVTypeScale.caption)
                        )
                        .foregroundStyle(PVColor.textPrimary)
                        .lineLimit(1)
                    if row.isCover {
                        Text(L10n.Sources.coverBadge)
                            .pvMicroCaps()
                            .foregroundStyle(PVColor.textMuted)
                    }
                }
                Text(verbatim: L10n.EvidenceGraph.fileMeta(
                    filename: row.displayFilename,
                    kind: EvidenceGraphFiles.kindToken(mediaType: row.mediaType),
                    size: IngestMediaPolicy.formatByteSize(row.byteSize)
                ))
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
                Text(verbatim: L10n.CitationComposer.artifactCitationCount(count: citationCount))
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, PVSpacing.space2)
    }
}
