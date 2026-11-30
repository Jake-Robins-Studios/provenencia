import SwiftUI

/// A draft metadata board in a labelled field, as an owner form draws it.
struct DraftMetadataBoardField: View {
    let label: LocalizedStringResource
    let board: MetadataBoardModel
    let accessibilityIdentifierPrefix: String

    var body: some View {
        PVField(label: label) {
            MetadataBoardView(
                board: board,
                placement: .form,
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                onConfirm: { _, _ in
                    // A draft host never confirms: a sheet's Cancel undoes the change.
                    assertionFailure("A draft metadata board asked for a confirm")
                }
            )
        }
    }
}
