import SwiftUI

/// How a page's primary and secondary columns share its width: each column's minimum and
/// maximum, and when the secondary stacks under the primary instead of sitting beside it. A page
/// that needs other widths or another wrap rule than `.standard` passes its own to
/// `PVPageColumns(split:)`.
struct PVColumnSplit: Sendable, Equatable {
    /// When the secondary column stacks under the primary.
    enum Stacking: Sendable, Equatable {
        /// Below Wide: side by side only at the Wide width class (every page's default).
        case belowWide
        /// Whenever the width left cannot hold `mainMin`, the gap and `sideMin`, at any class.
        case whenNarrow
    }

    var mainMin: CGFloat
    var mainMax: CGFloat
    var sideMin: CGFloat
    var sideMax: CGFloat
    var stacking: Stacking

    /// Whether the secondary stacks under the primary in `available` (the width between the gutters).
    func stacks(available: CGFloat, widthClass: PVWidthClass) -> Bool {
        switch stacking {
        case .belowWide:
            return widthClass != .wide
        case .whenNarrow:
            return available < mainMin + PVSpacing.space9 + sideMin
        }
    }

    /// The page default: the primary up to `widthContentMax`, the secondary between
    /// `widthInspector` and `widthSecondaryMax`, beside each other at Wide only.
    static let standard = PVColumnSplit(
        mainMin: 0,
        mainMax: PVSpacing.widthContentMax,
        sideMin: PVSpacing.widthInspector,
        sideMax: PVSpacing.widthSecondaryMax,
        stacking: .belowWide
    )
}

/// The sizes and thresholds of `PVPageColumns`, pure so they are tested
/// without a window. Not generic, so a caller can reach them without naming
/// the page's three view types.
enum PVPageColumnsMetrics {
    /// Where a group of `group` starts inside `width`: centered.
    static func groupX(in width: CGFloat, group: CGFloat) -> CGFloat {
        (width - group) / 2
    }

    /// The page's column widths for a proposal as the layout reads them: `columnWidths`, which
    /// also says whether the side stacks under the main (a side column, and `split` says to:
    /// `PVColumnSplit.stacks(available:widthClass:)`).
    static func layoutWidths(
        proposal: ProposedViewSize, widthClass: PVWidthClass, hasSecondary: Bool,
        primaryFill: Bool, fillSplitSideMax: CGFloat?, split: PVColumnSplit = .standard
    ) -> PVPageSideColumnWidths {
        let w = columnWidths(
            proposal: proposal, widthClass: widthClass, hasSecondary: hasSecondary,
            primaryFill: primaryFill, fillSplitSideMax: fillSplitSideMax, split: split
        )
        return PVPageSideColumnWidths(main: w.primary, side: w.secondary, group: w.group, stacked: w.stacked)
    }

    /// The id of the zero-height view at the very top of the scroll content.
    static let topAnchor = "pv.pageColumns.top"
    /// The scroll view's coordinate space, for a section that measures its rows in it.
    static let scrollSpace = "pv.pageColumns.scroll"
    /// The padding above and below the page's columns, and the distance a pinned
    /// column keeps from the top of the visible area.
    static let verticalPadding: CGFloat = PVSpacing.space8

    /// How far a side column is pushed down so it stays `inset` below the top of the
    /// visible area: 0 when it is taller than the visible area less the two insets (it
    /// then scrolls with the page), else the visible top plus `inset`, held so the column's
    /// bottom never passes the section's. All in the section's own coordinates.
    static func pinOffset(
        visibleMinY: CGFloat,
        visibleHeight: CGFloat,
        sectionHeight: CGFloat,
        sideHeight: CGFloat,
        inset: CGFloat
    ) -> CGFloat {
        guard sideHeight <= visibleHeight - 2 * inset else { return 0 }
        return max(0, min(visibleMinY + inset, sectionHeight - sideHeight))
    }

    /// The primary column, the secondary column (nil when there is none), the
    /// group that holds them and the band the header takes, for a pane `pane`
    /// wide.
    ///
    /// With no secondary: one column up to `widthContentMax` inside `gutterPage`. With a secondary,
    /// `split` decides (`widths(available:widthClass:split:)`). By default (`.standard`) at Regular
    /// the secondary stacks below at the same width; at Wide the primary keeps `widthContentMax`
    /// while the secondary takes what is left, between `widthInspector` and `widthSecondaryMax`.
    /// The band is the group, except in full-width mode.
    ///
    /// `primaryFill` (full-width mode) lets the primary fill the pane between
    /// the gutters at Wide when there is no secondary; the header band keeps
    /// `widthContentMax`. Ignored at Regular and with a secondary.
    ///
    /// `fillSplitSideMax` (full-width mode, with `primaryFill`) is for a page that lays out a
    /// main and a side column of its own inside the primary: the primary and the band are then
    /// the group `split(available:sideMax:)` computes for the pane between the gutters, so the
    /// header lines up with the two columns. Ignored at Regular, without `primaryFill` and with
    /// a secondary.
    static func columnWidths(
        pane: CGFloat,
        widthClass: PVWidthClass,
        hasSecondary: Bool,
        primaryFill: Bool = false,
        fillSplitSideMax: CGFloat? = nil,
        split: PVColumnSplit = .standard
    ) -> (primary: CGFloat, secondary: CGFloat?, group: CGFloat, band: CGFloat, stacked: Bool) {
        if primaryFill && widthClass == .wide && !hasSecondary {
            let primary = max(0, pane - 2 * PVSpacing.gutterPage)
            if let sideMax = fillSplitSideMax {
                let group = Self.split(available: primary, sideMax: sideMax).group
                return (group, nil, group, group, false)
            }
            return (primary, nil, primary, min(PVSpacing.widthContentMax, primary), false)
        }
        if !hasSecondary {
            let primary = max(0, min(PVSpacing.widthContentMax, pane - 2 * PVSpacing.gutterPage))
            return (primary, nil, primary, primary, false)
        }
        let columns = widths(available: pane - 2 * PVSpacing.gutterPage, widthClass: widthClass, split: split)
        return (columns.main, columns.side, columns.group, columns.group, columns.stacked)
    }

    /// The widths of a main column and a side column inside `available` (the width between the
    /// gutters), by the rules of `split`.
    ///
    /// Beside each other: the main keeps up to `mainMax` while the side takes what is left,
    /// between `sideMin` and `sideMax`; the group is the two and the gap between them. Stacked
    /// (`split.stacks(available:widthClass:)`), the side under the main: `.belowWide` gives both
    /// columns `mainMax` at most, `.whenNarrow` gives the main all of `available` and the side
    /// its own width up to `sideMax`.
    static func widths(
        available: CGFloat, widthClass: PVWidthClass, split: PVColumnSplit
    ) -> PVPageSideColumnWidths {
        if split.stacks(available: available, widthClass: widthClass) {
            switch split.stacking {
            case .belowWide:
                let column = max(0, min(split.mainMax, available))
                return PVPageSideColumnWidths(main: column, side: column, group: column, stacked: true)
            case .whenNarrow:
                return PVPageSideColumnWidths(
                    main: available, side: min(available, split.sideMax), group: available, stacked: true
                )
            }
        }
        let columns = beside(available: available, split: split)
        return PVPageSideColumnWidths(main: columns.main, side: columns.side, group: columns.group, stacked: false)
    }

    /// The beside rule: the main keeps up to `split.mainMax` while the side takes what is left,
    /// between `split.sideMin` and `split.sideMax`.
    private static func beside(
        available: CGFloat, split: PVColumnSplit
    ) -> (main: CGFloat, side: CGFloat, group: CGFloat) {
        let room = available - PVSpacing.space9
        let main = max(0, min(split.mainMax, room - split.sideMin))
        let side = min(split.sideMax, max(split.sideMin, room - main))
        return (main, side, main + PVSpacing.space9 + side)
    }

    /// A main column beside a side column in `available` width: the main keeps up to
    /// `widthContentMax` while the side takes what is left, between `widthInspector`
    /// and `sideMax`. `group` is the two and the gap between them.
    static func split(available: CGFloat, sideMax: CGFloat) -> (main: CGFloat, side: CGFloat, group: CGFloat) {
        var standard = PVColumnSplit.standard
        standard.sideMax = sideMax
        return beside(available: available, split: standard)
    }

    /// The widths of a main column and a side column inside `available` (the section's
    /// width between the gutters), at any width class. Beside each other while the main
    /// column keeps `mainMin` and the side column keeps `widthInspector`; stacked, the side
    /// column under the main at its own width up to `widthSideColumnMax`, when it does not.
    static func sideColumnWidths(available: CGFloat, mainMin: CGFloat) -> PVPageSideColumnWidths {
        widths(
            available: available,
            widthClass: .regular,
            split: PVColumnSplit(
                mainMin: mainMin,
                mainMax: PVSpacing.widthContentMax,
                sideMin: PVSpacing.widthInspector,
                sideMax: PVSpacing.widthSideColumnMax,
                stacking: .whenNarrow
            )
        )
    }

    /// The width a layout with no finite proposal is sized for: the content and its gutters.
    static let fallbackPane = PVSpacing.widthContentMax + 2 * PVSpacing.gutterPage

    /// `sideColumnWidths(available:mainMin:)` for a layout proposed `proposal`. An unspecified
    /// or infinite width is the `fallbackPane` less its gutters.
    static func sideColumnWidths(proposal: ProposedViewSize, mainMin: CGFloat) -> PVPageSideColumnWidths {
        sideColumnWidths(
            available: proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? fallbackPane - 2 * PVSpacing.gutterPage,
            mainMin: mainMin
        )
    }

    /// The pane and the column widths for a layout proposed `proposal`. An
    /// unspecified or infinite width is sized as if the pane were as wide as
    /// the content and its gutters; the pane is then the group itself, and
    /// `primaryFill` is ignored.
    static func columnWidths(
        proposal: ProposedViewSize,
        widthClass: PVWidthClass,
        hasSecondary: Bool,
        primaryFill: Bool = false,
        fillSplitSideMax: CGFloat? = nil,
        split: PVColumnSplit = .standard
    ) -> (pane: CGFloat, primary: CGFloat, secondary: CGFloat?, group: CGFloat, band: CGFloat, stacked: Bool) {
        let proposed = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let widths = columnWidths(
            pane: proposed ?? fallbackPane,
            widthClass: widthClass,
            hasSecondary: hasSecondary,
            primaryFill: primaryFill && proposed != nil,
            fillSplitSideMax: fillSplitSideMax,
            split: split
        )
        return (proposed ?? widths.group, widths.primary, widths.secondary, widths.group, widths.band, widths.stacked)
    }
}

/// The widths of a main column and its side column, and whether the side column
/// sits under the main instead of beside it.
struct PVPageSideColumnWidths: Equatable {
    let main: CGFloat
    /// Nil for a page with no side column.
    let side: CGFloat?
    let group: CGFloat
    let stacked: Bool

    init(main: CGFloat, side: CGFloat?, group: CGFloat, stacked: Bool) {
        self.main = main
        self.side = side
        self.group = group
        self.stacked = stacked
    }
}

private struct PVPageViewportSizeKey: EnvironmentKey {
    static let defaultValue: CGSize = .zero
}

extension EnvironmentValues {
    /// The size of the page's scroll view, published by `PVPageColumns` for a
    /// section that needs to know what is in view. `.zero` outside a
    /// `PVPageColumns`; it changes on resize, not on scroll.
    var pvPageViewportSize: CGSize {
        get { self[PVPageViewportSizeKey.self] }
        set { self[PVPageViewportSizeKey.self] = newValue }
    }
}

/// The scaffold of a record page: a header, a primary column and an optional
/// secondary column, centered in the pane (§ 9 of macos-client-patterns.md,
/// brief S14-D1). By default at Regular the columns stack in one column up to 1180pt; at
/// Wide a secondary sits beside the primary. A page that wants other column widths, or its
/// columns side by side below Wide, passes a `PVColumnSplit` (`split:`). It owns the scroll
/// view and its reset, reads the width class from `\.pvWidthClass` (measured once by
/// `WorkspaceDestinationHost`) and sets no background: the page owns that.
///
/// The header scrolls with the page by default. `headerPinned` holds it above
/// the scroll with a rule under it, in its full form at every scroll
/// position. `scrollResetKey` sends the scroll back to the top when it
/// changes (a change within the page, such as an error shown); an arrival is not one: the page's
/// scroll view restores its remembered y (`pvRemembersScroll`). A width-class change is not a
/// reset. The primary comes before the secondary in the view tree, so focus
/// moves primary then secondary. Its slots (the header band, the primary, the
/// secondary) are focus sections, so Tab finishes one before it enters the next.
///
/// `primaryFill` is an opt-in full-width mode: at Wide, with no secondary, the
/// primary fills the pane between the gutters while the header keeps its
/// `widthContentMax` band. The section inside keeps its own text measure.
/// `fillSplitSideMax` narrows that mode for a page that lays out its own main and side
/// column inside the primary (the Source page): the primary and the header band are the
/// group `PVPageColumnsMetrics.split` computes for that side column's maximum width.
struct PVPageColumns<Header: View, Primary: View, Secondary: View>: View {
    private let headerPinned: Bool
    private let scrollResetKey: AnyHashable?
    private let primaryFill: Bool
    private let fillSplitSideMax: CGFloat?
    private let split: PVColumnSplit
    private let header: () -> Header
    private let primary: Primary
    private let secondary: Secondary

    @Environment(\.pvWidthClass) private var widthClass
    @State private var viewportSize: CGSize = .zero

    init(
        headerPinned: Bool = false,
        scrollResetKey: AnyHashable? = nil,
        primaryFill: Bool = false,
        fillSplitSideMax: CGFloat? = nil,
        split: PVColumnSplit = .standard,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder primary: () -> Primary,
        @ViewBuilder secondary: () -> Secondary
    ) {
        self.headerPinned = headerPinned
        self.scrollResetKey = scrollResetKey
        self.primaryFill = primaryFill
        self.fillSplitSideMax = fillSplitSideMax
        self.split = split
        self.header = header
        self.primary = primary()
        self.secondary = secondary()
    }

    private var hasHeader: Bool { Header.self != EmptyView.self }
    private var hasSecondary: Bool { Secondary.self != EmptyView.self }

    var body: some View {
        if headerPinned && hasHeader {
            VStack(spacing: 0) {
                PVPageColumnsBandLayout(
                    widthClass: widthClass, hasSecondary: hasSecondary,
                    primaryFill: primaryFill, fillSplitSideMax: fillSplitSideMax, split: split
                ) {
                    header()
                }
                .focusSection()
                PVColor.borderDefault.frame(height: 1)
                scroll {
                    columns.padding(.vertical, PVPageColumnsMetrics.verticalPadding)
                }
            }
        } else {
            scroll {
                VStack(spacing: 0) {
                    if hasHeader {
                        PVPageColumnsBandLayout(
                            widthClass: widthClass, hasSecondary: hasSecondary,
                            primaryFill: primaryFill, fillSplitSideMax: fillSplitSideMax, split: split
                        ) {
                            header()
                        }
                        .focusSection()
                        Color.clear.frame(height: PVSpacing.space9)
                    }
                    columns
                }
                .padding(.vertical, PVPageColumnsMetrics.verticalPadding)
            }
        }
    }

    private var columns: some View {
        let (widthClass, hasSecondary, primaryFill) = (widthClass, hasSecondary, primaryFill)
        let (fillSplitSideMax, split) = (fillSplitSideMax, split)
        return PVPageColumnsLayout(widths: { proposal in
            PVPageColumnsMetrics.layoutWidths(
                proposal: proposal, widthClass: widthClass, hasSecondary: hasSecondary,
                primaryFill: primaryFill, fillSplitSideMax: fillSplitSideMax, split: split
            )
        }) {
            VStack(alignment: .leading, spacing: 0) { primary }
                .focusSection()
            if hasSecondary {
                VStack(alignment: .leading, spacing: 0) { secondary }
                    .focusSection()
            }
        }
    }

    private func scroll<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: 0)
                    .id(PVPageColumnsMetrics.topAnchor)
                content()
            }
            .frame(maxWidth: .infinity)
            .pvRemembersScroll()
        }
        .coordinateSpace(name: PVPageColumnsMetrics.scrollSpace)
        .onGeometryChange(for: CGSize.self) { $0.size } action: {
            viewportSize = $0
        }
        .environment(\.pvPageViewportSize, viewportSize)
        .pvScrollsRowIntoView(
            Optional<String>.none,
            restartsAt: PVPageColumnsMetrics.topAnchor,
            whenChanged: scrollResetKey
        )
    }
}

extension PVPageColumns where Secondary == EmptyView {
    init(
        headerPinned: Bool = false,
        scrollResetKey: AnyHashable? = nil,
        primaryFill: Bool = false,
        fillSplitSideMax: CGFloat? = nil,
        split: PVColumnSplit = .standard,
        @ViewBuilder header: @escaping () -> Header,
        @ViewBuilder primary: () -> Primary
    ) {
        self.init(
            headerPinned: headerPinned,
            scrollResetKey: scrollResetKey,
            primaryFill: primaryFill,
            fillSplitSideMax: fillSplitSideMax,
            split: split,
            header: header,
            primary: primary,
            secondary: { EmptyView() }
        )
    }
}

extension PVPageColumns where Header == EmptyView, Secondary == EmptyView {
    init(
        scrollResetKey: AnyHashable? = nil,
        primaryFill: Bool = false,
        fillSplitSideMax: CGFloat? = nil,
        @ViewBuilder primary: () -> Primary
    ) {
        self.init(
            headerPinned: false,
            scrollResetKey: scrollResetKey,
            primaryFill: primaryFill,
            fillSplitSideMax: fillSplitSideMax,
            header: { EmptyView() },
            primary: primary,
            secondary: { EmptyView() }
        )
    }
}

/// Hands its content the part of the page's scroll view that is in view, in the
/// content's own coordinates (its top-left is the origin), and the content's size. It
/// holds the reading itself, so a section that needs to know what is in view reads it
/// here and nowhere else. Outside a `PVPageColumns` the visible rectangle is empty.
struct PVPageVisibleRect<Content: View>: View {
    private let content: (_ visible: CGRect, _ size: CGSize) -> Content

    @Environment(\.pvPageViewportSize) private var viewportSize
    /// The content's frame in the page's scroll space: where the viewport sits over it.
    @State private var frame: CGRect = .zero

    init(@ViewBuilder content: @escaping (_ visible: CGRect, _ size: CGSize) -> Content) {
        self.content = content
    }

    var body: some View {
        let visible = CGRect(
            x: -frame.minX, y: -frame.minY, width: viewportSize.width, height: viewportSize.height
        )
        content(visible, frame.size)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(PVPageColumnsMetrics.scrollSpace)) } action: {
                frame = $0
            }
    }
}

extension LayoutSubviews {
    /// A page `Layout`'s `fit` for its static `arrange`.
    func fit(_ index: Int, _ width: CGFloat) -> CGSize {
        self[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
    }
}

/// Places a main column and, when there is one, a side column: side by side, the
/// group centered, or stacked, the side under the main. Sizes itself from the
/// proposed width alone, so it holds no state and crossing a breakpoint keeps the
/// page's scroll and focus. `widths` decides the columns for the proposal: the
/// page's primary and secondary (`columnWidths`), or a section's main and side column
/// (`sideColumnWidths`).
struct PVPageColumnsLayout: Layout {
    let widths: @Sendable (ProposedViewSize) -> PVPageSideColumnWidths

    private func pane(_ proposal: ProposedViewSize, _ w: PVPageSideColumnWidths) -> CGFloat {
        proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? w.group
    }

    /// The frames of the main and side columns, relative to the layout's origin, and the
    /// overall height, for a layout `width` wide. `fit` is a subview's size at a proposed
    /// width; the side's is asked for only when there is a side column.
    static func arrange(
        width: CGFloat, widths: PVPageSideColumnWidths, fit: (Int, CGFloat) -> CGSize
    ) -> (main: CGRect, side: CGRect?, height: CGFloat) {
        let x = PVPageColumnsMetrics.groupX(in: width, group: widths.group)
        let main = fit(0, widths.main)
        let mainFrame = CGRect(x: x, y: 0, width: widths.main, height: main.height)
        guard let sideWidth = widths.side else { return (mainFrame, nil, main.height) }
        let side = fit(1, sideWidth)
        if widths.stacked {
            let sideFrame = CGRect(
                x: x, y: main.height + PVSpacing.space9, width: sideWidth, height: side.height
            )
            return (mainFrame, sideFrame, main.height + PVSpacing.space9 + side.height)
        }
        let sideFrame = CGRect(
            x: x + widths.main + PVSpacing.space9, y: 0, width: sideWidth, height: side.height
        )
        return (mainFrame, sideFrame, max(main.height, side.height))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let w = widths(proposal)
        let width = pane(proposal, w)
        let placed = Self.arrange(width: width, widths: w, fit: subviews.fit)
        return CGSize(width: width, height: placed.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let w = widths(ProposedViewSize(width: bounds.width, height: nil))
        let placed = Self.arrange(width: bounds.width, widths: w, fit: subviews.fit)
        for (index, frame) in [placed.main, placed.side].enumerated() {
            guard let frame else { continue }
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }
}

/// Sizes the header to the band's width and centers it, so the header lines
/// up with the columns below it (in full-width mode it keeps the Regular
/// measure while the columns widen).
private struct PVPageColumnsBandLayout: Layout {
    let widthClass: PVWidthClass
    let hasSecondary: Bool
    let primaryFill: Bool
    let fillSplitSideMax: CGFloat?
    let split: PVColumnSplit

    private func group(_ proposal: ProposedViewSize) -> (pane: CGFloat, group: CGFloat) {
        let widths = PVPageColumnsMetrics.columnWidths(
            proposal: proposal, widthClass: widthClass, hasSecondary: hasSecondary,
            primaryFill: primaryFill, fillSplitSideMax: fillSplitSideMax, split: split
        )
        return (widths.pane, widths.band)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let w = group(proposal)
        let size = child.sizeThatFits(ProposedViewSize(width: w.group, height: nil))
        return CGSize(width: w.pane, height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let child = subviews.first else { return }
        let w = group(ProposedViewSize(width: bounds.width, height: nil))
        let size = child.sizeThatFits(ProposedViewSize(width: w.group, height: nil))
        child.place(
            at: CGPoint(
                x: bounds.minX + PVPageColumnsMetrics.groupX(in: bounds.width, group: w.group),
                y: bounds.minY
            ),
            anchor: .topLeading,
            proposal: ProposedViewSize(width: w.group, height: size.height)
        )
    }
}

#Preview("Page columns, header scrolls") {
    PVPageColumns(
        header: { Text(verbatim: "Header").font(PVFont.display(size: PVTypeScale.h2)) },
        primary: {
            VStack(alignment: .leading) {
                ForEach(0..<30, id: \.self) { Text(verbatim: "Row \($0)") }
            }
        }
    )
    .frame(width: 900, height: 500)
    .background(PVColor.surfacePage)
}

#Preview("Page columns, header pinned") {
    PVPageColumns(
        headerPinned: true,
        header: {
            Text(verbatim: "Header").padding(.vertical, PVSpacing.space9)
        },
        primary: {
            VStack(alignment: .leading) {
                ForEach(0..<30, id: \.self) { Text(verbatim: "Row \($0)") }
            }
        }
    )
    .frame(width: 900, height: 500)
    .background(PVColor.surfacePage)
}

extension View {
    /// Keeps a full-width section's empty, loading or error state in the page band: centered at
    /// `widthContentMax`, as the Regular primary column is, instead of stretching across a Wide
    /// pane. A no-op at Regular. (A page that passes `fillSplitSideMax` has a wider band; its
    /// states sit in the primary, which is that band.)
    func pvKeepsPageBand() -> some View {
        frame(maxWidth: PVSpacing.widthContentMax)
            .frame(maxWidth: .infinity)
    }

    /// Centers a list at `widthListWideMax` of content plus the page gutters when the pane is
    /// Wide, with a hairline down each side; at Regular it fills the pane and draws nothing. One
    /// structure at both widths, so the list keeps its identity and scroll across the crossing.
    /// Apply it to the list's content, inside the page background and the dialogs.
    func pvListBand(_ widthClass: PVWidthClass) -> some View {
        let isWide = widthClass == .wide
        return frame(
            maxWidth: isWide ? PVSpacing.widthListWideMax + 2 * PVSpacing.gutterPage : .infinity,
            maxHeight: .infinity
        )
        .overlay {
            HStack(spacing: 0) {
                if isWide {
                    PVDivider(axis: .vertical)
                    Spacer()
                    PVDivider(axis: .vertical)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
