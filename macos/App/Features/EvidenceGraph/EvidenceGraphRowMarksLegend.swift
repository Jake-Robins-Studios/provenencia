import SwiftUI

/// Canvas legend for the ochre conflict bracket. One strip, bottom-left, while
/// any competing Property run is on the graph (S8-D3 Frame 09).
struct EvidenceGraphRowMarksLegend: View {
    var body: some View {
        HStack(alignment: .center, spacing: 7) {
            EvidenceLegendConflictMark()
            Text(L10n.EvidenceGraph.legendConflict)
                .font(PVFont.body(size: PVTypeScale.caption))
                .foregroundStyle(PVColor.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous)
                .fill(PVColor.surfaceCard)
                .overlay(
                    RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous)
                        .strokeBorder(PVColor.borderSubtle, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 8, y: 2)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("evidenceGraph.legend")
    }
}

struct EvidenceLegendConflictMark: View {
    var body: some View {
        Path { path in
            path.move(to: CGPoint(x: 8, y: 2))
            path.addLine(to: CGPoint(x: 3, y: 2))
            path.addLine(to: CGPoint(x: 3, y: 14))
            path.addLine(to: CGPoint(x: 8, y: 14))
        }
        .stroke(
            PVColor.warning,
            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
        )
        .frame(width: 12, height: 16)
        .accessibilityHidden(true)
    }
}
