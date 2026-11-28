import SwiftUI

/// A structured value's form set inside a form: a sunken card, full width, with the inline
/// value's padding. The date form draws it in every host (the Source date dialog, Add Source, the
/// Citation composer), and the composer's name and term values draw it too.
struct PVValueBox<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        PVCard(
            tone: .sunken,
            insets: EdgeInsets(
                top: PVSpacing.space5,
                leading: 14,
                bottom: PVSpacing.space5,
                trailing: 14
            )
        ) {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
