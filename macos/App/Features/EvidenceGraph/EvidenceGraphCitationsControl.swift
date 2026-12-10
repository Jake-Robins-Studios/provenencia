import SwiftUI

/// Where the Citations control floats over the Evidence graph's canvas. It is the one view of
/// the graph that observes the Citations model, so a click on a Citation reruns this and the
/// control, not the canvas pane. A graph that links no Artifact has no control (the No Artifact
/// callout says why).
struct EvidenceGraphCitationsHost: View {
    let model: EvidenceGraphModel
    let navigation: WorkspaceNavigation
    /// The height of the notices band at the canvas's bottom right, as the graph view measures it.
    var noticesBand: CGFloat

    var body: some View {
        let citations = model.citations
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                if !citations.artifactRows.isEmpty {
                    EvidenceGraphCitationsControl(
                        citations: citations,
                        canvasHeight: proxy.size.height,
                        noticesBand: noticesBand,
                        newCitation: {
                            if let location = model.newCitationLocation() { navigation.go(to: location) }
                        },
                        menuActions: CitationsMenu.Actions(
                            edit: { id in
                                if let location = model.editCitationLocation(id) { navigation.go(to: location) }
                            },
                            delete: { id in
                                Task { await model.beginDeleteCitation(id) }
                            }
                        )
                    )
                    .padding(PVSpacing.space7)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topTrailing)
        }
        // The shown Artifact's Citation list is a visible key of this place once the entry names
        // it, and the list reads as soon as there is a shown Artifact.
        .onChange(of: citations.shownArtifactID, initial: true) {
            citations.followShownArtifact(in: navigation)
            citations.warmShownCitations()
        }
    }
}

/// The Citations control (S19-06): a card floating over the Evidence graph that holds the
/// Artifact switcher and Open, and the shown Artifact's Citations, oldest first, with one
/// selected. It collapses to a narrow strip with every Citation still one click away; the
/// choice is kept app-wide. It reads and writes ``EvidenceGraphCitationsModel`` and nothing else.
struct EvidenceGraphCitationsControl: View {
    @Bindable var citations: EvidenceGraphCitationsModel
    /// The height of the canvas pane the control floats over; the list gives way to it
    /// (``listHeight(rows:compact:canvasHeight:noticesBand:)``).
    var canvasHeight: CGFloat
    /// The measured height of the notices band below the control, notices as drawn.
    var noticesBand: CGFloat
    /// New Citation: the host opens the composer on a blank Citation of the shown Artifact.
    var newCitation: () -> Void
    /// What a Citation's right-click menu does; each takes the Citation clicked.
    var menuActions: CitationsMenu.Actions

    /// The button the control's VoiceOver focus lands on after Hide or Show swaps the tree.
    private enum ToggleFocus: Hashable { case hide, show }
    @AccessibilityFocusState private var toggleFocus: ToggleFocus?

    /// Rows shown before the list scrolls.
    private static let visibleRows = 8
    private static let expandedWidth: CGFloat = 336
    private static let collapsedWidth: CGFloat = 184
    private static let rowHeight: CGFloat = 56
    private static let compactRowHeight: CGFloat = 48
    private static let barHeight: CGFloat = 28
    /// The collapsed list's own height ceiling: the control ends at 472pt.
    private static let compactListMaxHeight: CGFloat = 420
    /// The gap kept between the notices band and the control.
    private static let bandGap: CGFloat = PVSpacing.space5
    /// The inset the control floats at, as `EvidenceGraphView` pads it.
    private static let inset: CGFloat = PVSpacing.space7
    /// The control's own height around the list: card padding, the switcher row (28pt), and
    /// the section header with its gaps when expanded.
    private static let expandedChrome: CGFloat = 92
    private static let collapsedChrome: CGFloat = 52

    /// The list's height: its natural height (the rows, a hairline between each; eight at most
    /// expanded, a ceiling collapsed) held to the room the canvas leaves, and never below one row.
    static func listHeight(rows: Int, compact: Bool, canvasHeight: CGFloat, noticesBand: CGFloat) -> CGFloat {
        let rowHeight = compact ? compactRowHeight : self.rowHeight
        let shown = compact ? rows : min(rows, visibleRows)
        let natural = CGFloat(shown) * rowHeight + CGFloat(max(shown - 1, 0))
        let ceiling = compact ? min(natural, compactListMaxHeight) : natural
        let room = canvasHeight - noticesBand - bandGap - inset - (compact ? collapsedChrome : expandedChrome)
        return max(min(ceiling, room), rowHeight)
    }

    var body: some View {
        let rows = citations.artifactRows
        PVCard(elevated: true, padding: PVSpacing.space4) {
            if citations.isCollapsed {
                collapsed(rows)
            } else {
                expanded(rows)
            }
        }
        .frame(width: citations.isCollapsed ? Self.collapsedWidth : Self.expandedWidth)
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
                newCitationButton
                barButton(.chevronForward, label: L10n.EvidenceGraph.hideCitations) {
                    toggleCollapsed(focusing: .show)
                }
                .accessibilityFocused($toggleFocus, equals: .hide)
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

    /// New Citation with its label, in the expanded header's actions.
    private var newCitationButton: some View {
        PVButton(L10n.EvidenceGraph.newCitation, variant: .secondary, size: .sm, icon: .plus, action: newCitation)
            .help(Text(L10n.EvidenceGraph.newCitation))
            .accessibilityIdentifier("evidenceGraph.citations.new")
    }

    private var stepButtons: some View {
        let rows = citations.artifactRows
        let index = rows.firstIndex { $0.id == citations.shownArtifactID }
        return HStack(spacing: PVSpacing.space1) {
            barButton(.chevronBack, label: L10n.EvidenceGraph.previousArtifact) {
                citations.stepArtifact(by: -1)
            }
            .disabled(index == nil || index == 0)
            .accessibilityIdentifier("evidenceGraph.citations.previousArtifact")
            barButton(.chevronForward, label: L10n.EvidenceGraph.nextArtifact) {
                citations.stepArtifact(by: 1)
            }
            .disabled(index == nil || index == rows.count - 1)
            .accessibilityIdentifier("evidenceGraph.citations.nextArtifact")
        }
    }

    /// Collapses or expands, then hands VoiceOver focus to the button that replaces the one pressed.
    private func toggleCollapsed(focusing next: ToggleFocus) {
        citations.toggleCollapsed()
        Task { @MainActor in
            await Task.yield()
            toggleFocus = next
        }
    }

    // MARK: Collapsed

    private func collapsed(_ rows: [EvidenceGraphArtifacts.Row]) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space4) {
            HStack(spacing: PVSpacing.space3) {
                artifactSelect(rows, iconOnly: true)
                openButton(iconOnly: true)
                barButton(.plus, label: L10n.EvidenceGraph.newCitation, action: newCitation)
                    .help(Text(L10n.EvidenceGraph.newCitation))
                    .accessibilityIdentifier("evidenceGraph.citations.new")
                Spacer(minLength: 0)
                barButton(.chevronBack, label: L10n.EvidenceGraph.showCitations) {
                    toggleCollapsed(focusing: .hide)
                }
                .accessibilityFocused($toggleFocus, equals: .show)
                .accessibilityIdentifier("evidenceGraph.citations.expand")
            }
            .frame(height: Self.barHeight)
            citationList(compact: true)
        }
    }

    // MARK: Switcher and Open

    private func artifactSelect(_ rows: [EvidenceGraphArtifacts.Row], iconOnly: Bool) -> some View {
        let projectDir = citations.projectDir
        return PVSelect(
            selection: Binding(
                get: { citations.shownArtifactID },
                set: { citations.selectArtifact($0) }
            ),
            options: rows.map { PVSelectOption(value: $0.id, label: $0.artifact.displayTitle) },
            size: .md,
            icon: iconOnly ? .layers : nil,
            iconOnly: iconOnly,
            menuWidth: 360,
            fillsWidth: !iconOnly,
            maxVisibleRows: 6,
            rowHeight: 64,
            accessibilityLabel: L10n.EvidenceGraph.citationsArtifact,
            accessibilityIdentifier: "evidenceGraph.citations.artifactSelect",
            closedHelp: citations.shownRow?.openableRelPath == nil ? nil : citations.shownRow?.displayFilename
        ) { option in
            if let row = rows.first(where: { $0.id == option.id }) {
                EvidenceGraphArtifactMenuRow(
                    row: row,
                    projectDir: projectDir,
                    citationCount: citations.citationCount(for: row.id)
                )
            } else {
                Text(verbatim: option.label)
            }
        }
    }

    /// Every button in the control is the board's 28pt outline button, matching the switcher.
    private func barButton(_ icon: PVSymbol, label: some PVCopy, action: @escaping () -> Void) -> some View {
        PVButton(label, variant: .secondary, size: .md, icon: icon, iconOnly: true, action: action)
    }

    private func openButton(iconOnly: Bool) -> some View {
        let row = citations.shownRow
        let hasFile = row?.openableRelPath != nil
        let filename = row?.displayFilename ?? ""
        return PVButton(
            L10n.EvidenceGraph.openFile,
            variant: .secondary,
            size: .md,
            icon: .externalLink,
            loading: citations.isOpeningFile,
            iconOnly: iconOnly
        ) {
            Task { await citations.openShownFile() }
        }
        .disabled(!hasFile)
        .help(hasFile ? Text(L10n.EvidenceGraph.openFileHelp) : Text(L10n.EvidenceGraph.noFileToOpen))
        .accessibilityLabel(
            hasFile
                ? Text(verbatim: L10n.EvidenceGraph.openFileAccessibility(filename: filename))
                : Text(L10n.EvidenceGraph.openFile)
        )
        .accessibilityValue(citations.isOpeningFile ? Text(L10n.ObjectOpen.opening) : Text(verbatim: ""))
        .accessibilityIdentifier("evidenceGraph.citations.openFile")
    }

    // MARK: Citations

    @ViewBuilder
    private func citationList(compact: Bool) -> some View {
        if let handle = citations.listedCitationsHandle {
            if let listed = handle.value {
                if listed.isEmpty {
                    Text(L10n.EvidenceGraph.noCitations)
                        .font(PVFont.body(size: PVTypeScale.caption))
                        .foregroundStyle(PVColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, PVSpacing.space3)
                        .padding(.horizontal, PVSpacing.space3)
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
                    onRetry: { citations.readCitationsAgain() }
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
        let selected = citations.selectedCitationID
        let rowHeight = compact ? Self.compactRowHeight : Self.rowHeight
        let height = Self.listHeight(rows: listed.count, compact: compact, canvasHeight: canvasHeight, noticesBand: noticesBand)
        let ids = listed.map(\.id)
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(listed.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { PVDivider() }
                        EvidenceGraphCitationRow(
                            citationID: item.id,
                            text: CitationLineDisplay.listed(item),
                            isSelected: item.id == selected,
                            compact: compact,
                            height: rowHeight,
                            menuActions: menuActions
                        ) {
                            citations.selectCitation(item.id)
                        }
                        .id(item.id)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: height)
            // The selected Citation is in view when the list appears and when the shown
            // Artifact's list changes; no animation.
            .onAppear { scrollToSelected(proxy, selected) }
            .onChange(of: ids) { scrollToSelected(proxy, citations.selectedCitationID) }
        }
    }

    private func scrollToSelected(_ proxy: ScrollViewProxy, _ selected: String?) {
        guard let selected else { return }
        proxy.scrollTo(selected, anchor: .center)
    }
}

/// One Citation in the control: a plain button, two lines. Expanded it holds a check gutter
/// open on every row and reads the ref, the label and the transcription; compact it is the
/// ref over the label, with the fill alone marking the selected one.
private struct EvidenceGraphCitationRow: View {
    let citationID: String
    let text: CitationLineDisplay.ListedText
    let isSelected: Bool
    let compact: Bool
    let height: CGFloat
    let menuActions: CitationsMenu.Actions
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
                    // The number alone: the words are in the help and the VoiceOver label.
                    Text(text.observationCount, format: .number)
                        .font(PVFont.mono(size: PVTypeScale.micro))
                        .foregroundStyle(text.observationCount == 0 ? PVColor.textFaint : PVColor.textMuted)
                        .lineLimit(1)
                        .fixedSize()
                        .accessibilityHidden(true)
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
        // A double-click is Edit Citation: the first click has already selected the row.
        .simultaneousGesture(TapGesture(count: 2).onEnded { menuActions.edit(citationID) })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spokenLabel))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("evidenceGraph.citations.citation.\(text.ref)")
        // Right-click acts on this Citation, selected or not, and does not select it; the items
        // are also this row's VoiceOver actions.
        .pvRightClickMenu(
            accessibilityIdentifier: "evidenceGraph.citations.menu",
            items: CitationsMenu.items(citationID: citationID, actions: menuActions)
        )
        .help(Text(verbatim: helpText))
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space1) {
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space4) {
                Text(verbatim: text.ref)
                    .font(PVFont.mono(size: 12, weight: PVFontWeight.semibold))
                    .foregroundStyle(PVColor.textPrimary)
                    .lineLimit(1)
                    .layoutPriority(2)
                if !text.label.isEmpty {
                    Text(verbatim: text.label)
                        .font(PVFont.body(size: 13))
                        .foregroundStyle(PVColor.textPrimary)
                        .lineLimit(1)
                }
                // The count trails the line; the label gives way to it, never the other way.
                Spacer(minLength: 0)
                Text(verbatim: text.observationWords)
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(text.observationCount == 0 ? PVColor.textFaint : PVColor.textMuted)
                    .lineLimit(1)
                    .fixedSize()
                    .layoutPriority(1)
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

    /// Ref, label, the count in words and the transcription's first line, as VoiceOver reads the
    /// row; "selected" is the trait's.
    private var spokenLabel: String {
        L10n.list([text.ref, text.label, text.observationWords, text.firstLine ?? ""].filter { !$0.isEmpty })
    }

    /// The ref and label, then the count in words.
    private var helpText: String {
        let named = text.label.isEmpty ? text.ref : L10n.EvidenceGraph.citationHelp(ref: text.ref, label: text.label)
        return L10n.EvidenceGraph.citationHelpCount(named: named, count: text.observationWords)
    }
}

/// What a Citation's right-click menu in the Citations control offers. Pure: the items are
/// built from the actions, so a test can run them.
enum CitationsMenu {
    /// What each row does; both take the Citation the menu was opened on.
    struct Actions {
        var edit: (String) -> Void
        var delete: (String) -> Void
    }

    /// Edit Citation, then Delete Citation…, flat. Delete is a plain row: its sheet carries the danger.
    static func items(citationID: String, actions: Actions) -> [PVActionMenuItem] {
        [
            PVActionMenuItem(
                title: L10n.EvidenceGraph.editCitation,
                accessibilityIdentifier: "evidenceGraph.citations.menu.edit"
            ) {
                actions.edit(citationID)
            },
            PVActionMenuItem(
                title: L10n.EvidenceGraph.deleteCitation,
                accessibilityIdentifier: "evidenceGraph.citations.menu.delete"
            ) {
                actions.delete(citationID)
            },
        ]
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
