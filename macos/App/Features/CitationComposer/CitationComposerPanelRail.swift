import SwiftUI

/// A closed panel of the Citation composer at Regular width: a narrow strip with a chevron toward the
/// panel, the panel's title and count read down it, and a warning dot while the panel holds typing not
/// yet confirmed. One button: a click opens the panel and the open one becomes the rail. The strip is
/// exactly ``CitationComposerView/railWidth`` wide; the turned label never widens it.
struct CitationComposerPanelRail: View {
    let title: String
    let meta: String?
    let showsDot: Bool
    /// The chevron: toward the panel the rail opens.
    let symbol: PVSymbol
    let action: () -> Void

    /// The board's rail text size, 12 pt (not a type-scale step).
    private static let labelSize: CGFloat = 12
    private static let dotSize: CGFloat = 8

    private var label: String {
        let line = meta.map { L10n.CitationComposer.panelRail(title: title, meta: $0) } ?? title
        return showsDot ? L10n.CitationComposer.railUnsaved(label: line) : line
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                PVIcon(symbol, size: 16)
                    .foregroundStyle(PVColor.textMuted)
                QuarterTurn {
                    HStack(spacing: 0) {
                        Text(verbatim: title)
                            .font(PVFont.body(size: Self.labelSize, weight: PVFontWeight.medium))
                            .foregroundStyle(PVColor.textPrimary)
                        if let meta {
                            Text(verbatim: " · \(meta)")
                                .font(PVFont.mono(size: Self.labelSize))
                                .foregroundStyle(PVColor.textMuted)
                        }
                    }
                    .lineLimit(1)
                    .fixedSize()
                    .rotationEffect(.degrees(90))
                }
            }
            .padding(.top, PVSpacing.space6)
            .frame(width: CitationComposerView.railWidth)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(PVColor.surfaceCard)
            .overlay(alignment: .topTrailing) {
                if showsDot {
                    Circle()
                        .fill(PVColor.warning)
                        .frame(width: Self.dotSize, height: Self.dotSize)
                        .padding(2)
                        .background(Circle().fill(PVColor.surfaceCard))
                        .padding(.top, Self.dotSize - 2)
                        .padding(.trailing, Self.dotSize - 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PVFocusRingButtonStyle(cornerRadius: 0))
        .overlay(alignment: .leading) {
            PVDivider(axis: .vertical, color: PVColor.borderSubtle)
        }
        .accessibilityLabel(Text(verbatim: label))
    }
}

/// Lays its one child out at the size of the child turned a quarter: the child's height is the width
/// taken, its width the height. The child is turned by its own `rotationEffect`, which takes no room.
private struct QuarterTurn: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let size = child.sizeThatFits(.unspecified)
        return CGSize(width: size.height, height: size.width)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let child = subviews.first else { return }
        let size = child.sizeThatFits(.unspecified)
        child.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(size))
    }
}
