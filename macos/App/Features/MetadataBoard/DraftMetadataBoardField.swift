import SwiftUI

/// A draft metadata board in a labelled field, as an owner form draws it. A form whose board waits
/// on a read (Copy Source) passes a `load`: its state and the load area's copy. The label shows in
/// every state, and the board only when `board` is non-nil and the state is `.ready`.
struct DraftMetadataBoardField: View {
    /// The read a board waits on, and the load area's copy while it runs or after it fails.
    struct Load {
        let state: PVFormLoadState
        let loadingText: LocalizedStringResource
        let errorTitle: LocalizedStringResource
        let onReadAgain: () -> Void
    }

    let label: LocalizedStringResource
    let board: MetadataBoardModel?
    /// Nil for a board that is never read (the Artifact, graph and Citation sheets).
    var load: Load?
    let accessibilityIdentifierPrefix: String

    var body: some View {
        PVField(label: label) {
            if let load {
                PVFormLoadArea(
                    state: load.state,
                    loadingText: load.loadingText,
                    errorTitle: load.errorTitle,
                    errorMessage: { $0 },
                    onReadAgain: load.onReadAgain,
                    accessibilityIdentifierPrefix: accessibilityIdentifierPrefix
                ) {
                    boardView
                }
            } else {
                boardView
            }
        }
    }

    @ViewBuilder
    private var boardView: some View {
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
