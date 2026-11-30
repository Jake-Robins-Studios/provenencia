import SwiftUI

/// A draft metadata board in a labelled field, as an owner form draws it. A form whose board waits
/// on a read (Copy Source) passes its `loadState` and the load area's copy; the label shows in every
/// state, and the board only when `board` is non-nil and the state is `.ready`.
struct DraftMetadataBoardField: View {
    let label: LocalizedStringResource
    let board: MetadataBoardModel?
    var loadState: PVFormLoadState = .ready
    var loadingText: LocalizedStringResource = ""
    var errorTitle: LocalizedStringResource = ""
    var errorMessage: (String) -> String = { $0 }
    var onReadAgain: () -> Void = {}
    let accessibilityIdentifierPrefix: String

    var body: some View {
        PVField(label: label) {
            PVFormLoadArea(
                state: loadState,
                loadingText: loadingText,
                errorTitle: errorTitle,
                errorMessage: errorMessage,
                onReadAgain: onReadAgain,
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix
            ) {
                if let board {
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
    }
}
