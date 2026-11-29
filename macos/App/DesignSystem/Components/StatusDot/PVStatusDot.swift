import SwiftUI

/// A small status mark: a solid dot, a ring, a dot with a check, or a quiet dot. Says nothing by
/// itself and has no hover, click or focus; the caller says what it means (a legend, a spoken
/// label) and gives it a frame (S15-39). The colours are a caller's tokens, so a later status
/// reuses it.
struct PVStatusDot: View {
    enum Style: Equatable {
        /// A filled 10pt dot.
        case solid(Color)
        /// A 10pt ring with a 2pt line.
        case ring(Color)
        /// A filled 10pt dot with a check in the page's colour, so it never reads as the solid dot without colour.
        case covered(Color)
        /// A small 6pt dot in the muted ink.
        case quiet
    }

    let style: Style

    /// The solid dot's and ring's diameter.
    static let size: CGFloat = 10
    /// The ring's line.
    static let ringLine: CGFloat = 2
    /// The covered dot's check.
    static let checkSize: CGFloat = 7
    /// The quiet dot's diameter.
    static let quietSize: CGFloat = 6

    var body: some View {
        switch style {
        case .solid(let color):
            Circle().fill(color).frame(width: Self.size, height: Self.size)
        case .ring(let color):
            Circle()
                .strokeBorder(color, lineWidth: Self.ringLine)
                .frame(width: Self.size, height: Self.size)
        case .covered(let color):
            Circle().fill(color)
                .frame(width: Self.size, height: Self.size)
                .overlay(PVIcon(.check, size: Self.checkSize).foregroundStyle(PVColor.surfacePage))
        case .quiet:
            Circle().fill(PVColor.textMuted).frame(width: Self.quietSize, height: Self.quietSize)
        }
    }
}

#if DEBUG
#Preview("Status dots") {
    HStack(spacing: PVSpacing.space7) {
        PVStatusDot(style: .solid(PVColor.danger))
        PVStatusDot(style: .ring(PVColor.warning))
        PVStatusDot(style: .covered(PVColor.success))
        PVStatusDot(style: .quiet)
    }
    .padding(PVSpacing.space8)
}
#endif
