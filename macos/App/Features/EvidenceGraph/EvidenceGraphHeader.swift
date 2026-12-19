import SwiftUI

/// Title and the trailing buttons. Promote all and Jump are
/// either full labels or glyphs. The choice is the window width against the
/// width of the full row, measured once off to the side. `ViewThatFits` is
/// not used: its choice changes the width it is offered, so the row flips
/// every pass and the canvas never gets a quiet layout.
struct EvidenceGraphHeader: View {
    @Bindable var model: EvidenceGraphModel
    let navigation: WorkspaceNavigation
    let sourceTitle: String
    let sourceRef: String?
    /// Nil leaves the count out: with a list the cards are drawn from unloaded, a count of the
    /// cards on the canvas would read "0 subjects" above the Empty state.
    let subjectCount: Int?

    @State private var headerWidth: CGFloat = 0
    @State private var labeledWidth: CGFloat = 0

    /// Full labels until the measured row is wider than the header.
    private var iconOnly: Bool {
        headerWidth > 1 && labeledWidth > headerWidth + 1
    }

    var body: some View {
        HStack(alignment: .center, spacing: PVSpacing.space5) {
            pageTitle
                .fixedSize(horizontal: true, vertical: false)
            if !sourceTitle.isEmpty {
                sourceTitleText
                    .lineLimit(1)
                    .layoutPriority(-1)
            }
            subjectCountLabel
                .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: PVSpacing.space3)
            actionCluster(iconOnly: iconOnly)
        }
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: EvidenceGraphHeaderWidthKey.self, value: proxy.size.width)
            }
        }
        .background(alignment: .leading) {
            labeledProbe
        }
        .padding(.horizontal, PVSpacing.space7)
        .padding(.vertical, PVSpacing.space5)
        .onPreferenceChange(EvidenceGraphHeaderWidthKey.self) { width in
            guard width > 1, abs(width - headerWidth) > 0.5 else { return }
            headerWidth = width
        }
        .onPreferenceChange(EvidenceGraphLabeledHeaderWidthKey.self) { width in
            guard width > 1, abs(width - labeledWidth) > 0.5 else { return }
            labeledWidth = width
        }
    }

    /// The labeled row at its natural width, hidden. Its geometry is the
    /// cutoff for `iconOnly` and does not depend on which buttons are showing.
    private var labeledProbe: some View {
        HStack(spacing: PVSpacing.space5) {
            pageTitle
            if !sourceTitle.isEmpty {
                sourceTitleText
                    .fixedSize(horizontal: true, vertical: false)
            }
            subjectCountLabel
            Color.clear
                .frame(width: PVSpacing.space3)
                .accessibilityHidden(true)
            actionCluster(iconOnly: false, marksEntry: false)
        }
        .fixedSize(horizontal: true, vertical: false)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: EvidenceGraphLabeledHeaderWidthKey.self, value: proxy.size.width)
            }
        }
        .hidden()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var pageTitle: some View {
        Text(L10n.Workspace.evidenceGraphTitle)
            .font(PVFont.display(size: PVTypeScale.h1, weight: PVFontWeight.medium))
            .foregroundStyle(PVColor.textDisplay)
            .accessibilityAddTraits(.isHeader)
    }

    private var sourceTitleText: some View {
        Text(verbatim: sourceTitle)
            .font(PVFont.mono(size: PVTypeScale.caption))
            .foregroundStyle(PVColor.textMuted)
    }

    @ViewBuilder private var subjectCountLabel: some View {
        if let subjectCount {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(verbatim: "(")
                Text(verbatim: L10n.EvidenceGraph.subjectCount(count: subjectCount))
                Text(verbatim: ")")
            }
            .font(PVFont.mono(size: PVTypeScale.caption))
            .foregroundStyle(PVColor.textFaint)
        }
    }

    /// `marksEntry` is false for the hidden measuring copy, so the page has one view per entry rank.
    private func actionCluster(iconOnly: Bool, marksEntry: Bool = true) -> some View {
        HStack(spacing: PVSpacing.space3) {
            promoteAllButton(iconOnly: iconOnly)
                .pvRegionEntry(rank: marksEntry ? 0 : nil)
            jumpToSourcePageButton(iconOnly: iconOnly)
                .pvRegionEntry(rank: marksEntry ? 1 : nil)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func promoteAllButton(iconOnly: Bool) -> some View {
        PVButton(
            L10n.EvidenceGraph.promoteAll,
            variant: .secondary,
            size: .sm,
            icon: .promote,
            iconOnly: iconOnly
        ) {
            if let location = model.promoteAllLocation {
                navigation.go(to: location)
            }
        }
        .disabled(model.promoteAllLocation == nil)
        .accessibilityIdentifier("evidenceGraph.header.promoteAll")
    }

    private func jumpToSourcePageButton(iconOnly: Bool) -> some View {
        let title = sourceTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return PVButton(
            L10n.EvidenceGraph.jumpToSourcePage,
            variant: .secondary,
            size: .sm,
            icon: .library,
            iconOnly: iconOnly
        ) {
            navigation.go(to: .sourcePage(sourceId: model.sourceID, ref: sourceRef, title: sourceTitle))
        }
        .accessibilityLabel(
            title.isEmpty
                ? Text(L10n.EvidenceGraph.jumpToSourcePage)
                : Text(verbatim: L10n.EvidenceGraph.jumpToSourcePageAccessibility(title: title))
        )
        .accessibilityIdentifier("evidenceGraph.header.jumpToSourcePage")
    }
}

private struct EvidenceGraphHeaderWidthKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct EvidenceGraphLabeledHeaderWidthKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
