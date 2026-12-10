import SwiftUI

/// The Citations control (S19-06): a card floating over the Evidence graph that holds the
/// Artifact switcher and Open, and the shown Artifact's Citations, oldest first, with one
/// selected. It collapses to a narrow strip with every Citation still one click away; the
/// choice is kept app-wide. It reads and writes ``EvidenceGraphArtifactModel`` and nothing else.
struct EvidenceGraphCitationsControl: View {
    @Bindable var artifact: EvidenceGraphArtifactModel

    /// Rows shown before the list scrolls.
    private static let visibleRows = 8
    private static let expandedWidth: CGFloat = 336
    private static let collapsedWidth: CGFloat = 184
    private static let rowHeight: CGFloat = 56
    private static let compactRowHeight: CGFloat = 48
    private static let barHeight: CGFloat = 28
    /// The collapsed list's own height ceiling: the control ends at 472pt.
    private static let compactListMaxHeight: CGFloat = 420

    var body: some View {
        let rows = artifact.artifactRows
        PVCard(elevated: true, padding: PVSpacing.space4) {
            if artifact.isCollapsed {
                collapsed(rows)
            } else {
                expanded(rows)
            }
        }
        .frame(width: artifact.isCollapsed ? Self.collapsedWidth : Self.expandedWidth)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(L10n.EvidenceGraph.citationsTitle))
        .accessibilityIdentifier("evidenceGraph.citations")
    }

    // MARK: Expanded

    private func expanded(_ rows: [EvidenceGraphArtifacts.Row]) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space4) {
            PVSectionHeader(title: L10n.EvidenceGraph.citationsTitle) {
                EmptyView()
            } actions: {
                PVIconButton(.chevronForward, label: L10n.EvidenceGraph.hideCitations, size: .sm) {
                    artifact.toggleCollapsed()
                }
                .accessibilityIdentifier("evidenceGraph.citations.collapse")
            }
            HStack(spacing: PVSpacing.space3) {
                artifactSelect(rows, iconOnly: false)
                if rows.count > 1 {
                    stepButtons
                }
                openButton(iconOnly: false)
            }
            .frame(height: Self.barHeight)
            citationList(compact: false)
        }
    }

    private var stepButtons: some View {
        let rows = artifact.artifactRows
        let index = rows.firstIndex { $0.id == artifact.shownArtifactID }
        return HStack(spacing: PVSpacing.space1) {
            PVIconButton(.chevronBack, label: L10n.EvidenceGraph.previousArtifact, size: .sm) {
                artifact.stepArtifact(by: -1)
            }
            .disabled(index == nil || index == 0)
            .accessibilityIdentifier("evidenceGraph.citations.previousArtifact")
            PVIconButton(.chevronForward, label: L10n.EvidenceGraph.nextArtifact, size: .sm) {
                artifact.stepArtifact(by: 1)
            }
            .disabled(index == nil || index == rows.count - 1)
            .accessibilityIdentifier("evidenceGraph.citations.nextArtifact")
        }
    }

    // MARK: Collapsed

    private func collapsed(_ rows: [EvidenceGraphArtifacts.Row]) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space4) {
            HStack(spacing: PVSpacing.space3) {
                artifactSelect(rows, iconOnly: true)
                openButton(iconOnly: true)
                Spacer(minLength: 0)
                PVIconButton(.chevronBack, label: L10n.EvidenceGraph.showCitations, size: .sm) {
                    artifact.toggleCollapsed()
                }
                .accessibilityIdentifier("evidenceGraph.citations.expand")
            }
            .frame(height: Self.barHeight)
            citationList(compact: true)
        }
    }

    // MARK: Switcher and Open

    private func artifactSelect(_ rows: [EvidenceGraphArtifacts.Row], iconOnly: Bool) -> some View {
        let projectDir = artifact.projectDir
        return PVSelect(
            selection: Binding(
                get: { artifact.shownArtifactID },
                set: { artifact.selectArtifact($0) }
            ),
            options: rows.map { PVSelectOption(value: $0.id, label: $0.artifact.displayTitle) },
            size: .sm,
            icon: iconOnly ? .layers : nil,
            iconOnly: iconOnly,
            menuWidth: 360,
            fillsWidth: !iconOnly,
            maxVisibleRows: 6,
            rowHeight: 64,
            accessibilityLabel: L10n.EvidenceGraph.citationsArtifact,
            accessibilityIdentifier: "evidenceGraph.citations.artifactSelect",
            closedHelp: artifact.shownRow?.openableRelPath == nil ? nil : artifact.shownRow?.displayFilename
        ) { option in
            if let row = rows.first(where: { $0.id == option.id }) {
                EvidenceGraphArtifactMenuRow(
                    row: row,
                    projectDir: projectDir,
                    citationCount: artifact.citationCount(for: row.id)
                )
            } else {
                Text(verbatim: option.label)
            }
        }
    }

    private func openButton(iconOnly: Bool) -> some View {
        let row = artifact.shownRow
        let hasFile = row?.openableRelPath != nil
        let filename = row?.displayFilename ?? ""
        return PVButton(
            L10n.EvidenceGraph.openFile,
            variant: .secondary,
            size: .sm,
            icon: .externalLink,
            loading: artifact.isOpeningFile,
            iconOnly: iconOnly
        ) {
            Task { await artifact.openShownFile() }
        }
        .disabled(!hasFile)
        .help(hasFile ? Text(L10n.EvidenceGraph.openFileHelp) : Text(L10n.EvidenceGraph.noFileToOpen))
        .accessibilityLabel(Text(verbatim: L10n.EvidenceGraph.openFileAccessibility(filename: filename)))
        .accessibilityValue(artifact.isOpeningFile ? Text(L10n.ObjectOpen.opening) : Text(verbatim: ""))
        .accessibilityIdentifier("evidenceGraph.citations.openFile")
    }

    // MARK: Citations

    @ViewBuilder
    private func citationList(compact: Bool) -> some View {
        if let handle = artifact.listedCitationsHandle {
            if let listed = handle.value {
                if listed.isEmpty {
                    if !compact {
                        Text(L10n.EvidenceGraph.noCitations)
                            .font(PVFont.body(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textMuted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, PVSpacing.space3)
                            .padding(.horizontal, PVSpacing.space3)
                    }
                } else {
                    citationRows(listed, compact: compact)
                }
            } else if let error = handle.failure {
                PVRetryCallout.readNotice(
                    title: L10n.EvidenceGraph.citationsReadFailedTitle,
                    message: L10n.Errors.message(for: error),
                    handle: handle,
                    compact: true,
                    id: "evidenceGraph.citations.readError",
                    onRetry: { artifact.readCitationsAgain() }
                )
            } else {
                skeleton(compact: compact)
            }
        }
    }

    private func skeleton(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space2) {
            PVSkeletonBar(width: compact ? 60 : 96, height: 10)
            PVSkeletonBar(width: nil, height: 8)
        }
        .padding(.horizontal, PVSpacing.space3)
        .frame(
            maxWidth: .infinity,
            minHeight: compact ? Self.compactRowHeight : Self.rowHeight,
            alignment: .leading
        )
        .accessibilityHidden(true)
    }

    private func citationRows(_ listed: [CatalogListedCitation], compact: Bool) -> some View {
        let selected = artifact.selectedCitationID
        let rowHeight = compact ? Self.compactRowHeight : Self.rowHeight
        let shown = compact ? listed.count : min(listed.count, Self.visibleRows)
        let natural = CGFloat(shown) * rowHeight + CGFloat(max(shown - 1, 0))
        let height = compact ? min(natural, Self.compactListMaxHeight) : natural
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(listed.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { PVDivider() }
                    EvidenceGraphCitationRow(
                        text: CitationLineDisplay.listed(item),
                        isSelected: item.id == selected,
                        compact: compact,
                        height: rowHeight
                    ) {
                        artifact.selectCitation(item.id)
                    }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: height)
    }
}

/// One Citation in the control: a plain button, two lines. Expanded it holds a check gutter
/// open on every row and reads the ref, the label and the transcription; compact it is the
/// ref over the label, with the fill alone marking the selected one.
private struct EvidenceGraphCitationRow: View {
    let text: CitationLineDisplay.ListedText
    let isSelected: Bool
    let compact: Bool
    let height: CGFloat
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(alignment: .center, spacing: PVSpacing.space3) {
                if !compact {
                    PVIcon(.check, size: 12)
                        .foregroundStyle(PVColor.textPrimary)
                        .opacity(isSelected ? 1 : 0)
                        .frame(width: 16)
                        .accessibilityHidden(true)
                }
                if compact {
                    compactLines
                } else {
                    lines
                }
            }
            .padding(.horizontal, PVSpacing.space3)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .leading)
            .background(isSelected ? PVColor.surfaceSelected : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spokenLabel))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("evidenceGraph.citations.citation.\(text.ref)")
        .help(compact ? Text(verbatim: helpText) : Text(verbatim: ""))
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space1) {
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space4) {
                Text(verbatim: text.ref)
                    .font(PVFont.mono(size: 12, weight: PVFontWeight.semibold))
                    .foregroundStyle(PVColor.textPrimary)
                    .lineLimit(1)
                if !text.label.isEmpty {
                    Text(verbatim: text.label)
                        .font(PVFont.body(size: 13))
                        .foregroundStyle(PVColor.textPrimary)
                        .lineLimit(1)
                }
            }
            if text.transcription.isEmpty {
                Text(L10n.CitationComposer.noTranscriptionLine)
                    .font(PVFont.body(size: 12, italic: true))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
            } else {
                Text(verbatim: text.transcription)
                    .font(PVFont.body(size: 12))
                    .foregroundStyle(PVColor.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var compactLines: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space1) {
            Text(verbatim: text.ref)
                .font(PVFont.mono(size: 12, weight: PVFontWeight.semibold))
                .foregroundStyle(PVColor.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
            if text.label.isEmpty {
                Text(L10n.EvidenceGraph.citationNoLabel)
                    .font(PVFont.body(size: 12, italic: true))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
            } else {
                Text(verbatim: text.label)
                    .font(PVFont.body(size: 12))
                    .foregroundStyle(PVColor.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Ref, label and transcription, as VoiceOver reads the row; "selected" is the trait's.
    private var spokenLabel: String {
        [text.ref, text.label, text.transcription]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    private var helpText: String {
        text.label.isEmpty ? text.ref : "\(text.ref) — \(text.label)"
    }
}

/// One Artifact in the Citations control's menu: thumbnail, title, Cover, then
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
