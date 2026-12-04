import SwiftUI

/// The line under a page's title: a Place's parent chain or an Organization's type, or the
/// sentence that none is recorded, muted.
struct ConclusionDetailTextLine: View {
    let text: String
    let recorded: Bool

    var body: some View {
        Text(verbatim: text)
            .font(PVFont.body(size: PVTypeScale.bodySmall, italic: true))
            .foregroundStyle(recorded ? PVColor.textPrimary : PVColor.textMuted)
    }
}
