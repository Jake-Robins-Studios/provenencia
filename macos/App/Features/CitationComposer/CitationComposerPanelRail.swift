import SwiftUI

/// A closed panel of the Citation composer at Regular width: a narrow strip with the panel's title
/// and count read down it, and a warning dot while the panel holds typing not yet confirmed. One
/// button: a click opens the panel and the open one becomes the rail.
struct CitationComposerPanelRail: View {
    let title: String
    let meta: String?
    let showsDot: Bool
    let action: () -> Void

    private var label: String {
        let line = meta.map { L10n.CitationComposer.panelRail(title: title, meta: $0) } ?? title
        return showsDot ? L10n.CitationComposer.railUnsaved(label: line) : line
    }

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .top) {
                PVColor.surfaceCard
                Text(verbatim: meta.map { L10n.CitationComposer.panelRail(title: title, meta: $0) } ?? title)
                    .font(PVFont.mono(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
                    .fixedSize()
                    .rotationEffect(.degrees(90))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if showsDot {
                    Circle()
                        .fill(PVColor.warning)
                        .frame(width: 8, height: 8)
                        .padding(.top, PVSpacing.space5)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .leading) {
            PVDivider(axis: .vertical, color: PVColor.borderSubtle)
        }
        .overlay(alignment: .trailing) {
            PVDivider(axis: .vertical, color: PVColor.borderSubtle)
        }
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(.isButton)
    }
}
