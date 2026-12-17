import SwiftUI

extension View {
    /// A page's one metadata confirm: asks before a saved value is cleared or marked unknown, and
    /// runs the removal on the board that asked. `accessibilityIdentifierPrefix` names the page
    /// (`sources.page.metadata`); the action adds `delete` or `markUnknown`.
    func metadataBoardConfirm(
        _ dialogs: MetadataBoardDialogs, accessibilityIdentifierPrefix prefix: String
    ) -> some View {
        pvConfirm(
            item: Binding(
                get: { dialogs.pending },
                set: { dialogs.pending = $0 }
            ),
            copy: { item in
                switch item.action {
                case .clear:
                    PVConfirmCopy(
                        title: L10n.Sources.deleteMetadataConfirmTitle(label: item.label),
                        message: L10n.string(L10n.Sources.deleteMetadataConfirmMessage),
                        confirm: L10n.Sources.deleteMetadataConfirm,
                        cancel: L10n.Sources.deleteMetadataKeep
                    )
                case .markUnknown:
                    PVConfirmCopy(
                        title: L10n.Sources.markMetadataUnknownConfirmTitle(label: item.label),
                        message: L10n.Sources.markMetadataUnknownConfirmMessage(value: item.valueText),
                        confirm: L10n.Sources.markMetadataUnknownConfirm,
                        cancel: L10n.Sources.deleteMetadataKeep
                    )
                }
            },
            tone: { $0.action.tone },
            isRunning: dialogs.isRunning,
            accessibilityIdentifierPrefix: { "\(prefix).\($0.action.accessibilityIdentifierSuffix)" },
            onConfirm: { Task { await dialogs.confirm() } }
        ) { _ in
            EmptyView()
        }
    }
}
