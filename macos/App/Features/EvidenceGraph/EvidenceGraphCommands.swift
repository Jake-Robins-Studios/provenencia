import SwiftUI

private struct EvidenceGraphFocusedKey: FocusedValueKey {
    typealias Value = EvidenceGraphModel
}

extension FocusedValues {
    /// The Evidence graph whose cards page is showing in the key window, published by the page. The
    /// Graph menu reads it, so its items act on that graph and are off on any other page.
    var evidenceGraph: EvidenceGraphModel? {
        get { self[EvidenceGraphFocusedKey.self] }
        set { self[EvidenceGraphFocusedKey.self] = newValue }
    }
}

/// The Graph menu: the Evidence graph's keyboard commands. Go to Add Cards, Go to Citations and Go
/// to Cards move the keyboard to the toolbar, the Citations list or the cards from anywhere in the
/// window; each is off with no graph page showing and by the model's `canGoTo(_:)`. The items are
/// disabled from an `@Observable` read of the model, as Sign Out is, never from a view body.
struct EvidenceGraphCommands: Commands {
    @FocusedValue(\.evidenceGraph) private var graph

    var body: some Commands {
        CommandMenu(Text(L10n.EvidenceGraph.menuTitle)) {
            Button {
                graph?.goTo(.palette)
            } label: {
                Text(L10n.EvidenceGraph.goToAddCards)
            }
            .keyboardShortcut("1", modifiers: [.option, .command])
            .disabled(!(graph?.canGoTo(.palette) ?? false))

            Button {
                graph?.goTo(.citations)
            } label: {
                Text(L10n.EvidenceGraph.goToCitations)
            }
            .keyboardShortcut("2", modifiers: [.option, .command])
            .disabled(!(graph?.canGoTo(.citations) ?? false))

            Button {
                graph?.goTo(.cards)
            } label: {
                Text(L10n.EvidenceGraph.goToCards)
            }
            .keyboardShortcut("3", modifiers: [.option, .command])
            .disabled(!(graph?.canGoTo(.cards) ?? false))
        }
    }
}
