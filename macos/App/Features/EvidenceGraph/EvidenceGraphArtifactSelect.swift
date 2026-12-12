import SwiftUI

/// The Artifact switcher: a select over the Artifacts a graph links, each row with its thumbnail,
/// title, file line and Citation count. The Citations control draws it as its bar, and the Move to
/// Citation sheet draws it as its Artifact field.
struct EvidenceGraphArtifactSelect: View {
    let rows: [EvidenceGraphArtifacts.Row]
    @Binding var selection: String
    let projectDir: String
    /// How many Citations an Artifact holds, for its row.
    let citationCount: (String) -> Int
    var iconOnly = false
    var isDisabled = false
    let accessibilityIdentifier: String
    /// Help on the closed select; nil shows none.
    var closedHelp: String?

    var body: some View {
        PVSelect(
            selection: $selection,
            options: rows.map { PVSelectOption(value: $0.id, label: $0.artifact.displayTitle) },
            size: .md,
            icon: iconOnly ? .layers : nil,
            iconOnly: iconOnly,
            menuWidth: 360,
            fillsWidth: !iconOnly,
            maxVisibleRows: 6,
            rowHeight: 64,
            isDisabled: isDisabled,
            accessibilityLabel: L10n.EvidenceGraph.citationsArtifact,
            accessibilityIdentifier: accessibilityIdentifier,
            closedHelp: closedHelp
        ) { option in
            if let row = rows.first(where: { $0.id == option.id }) {
                EvidenceGraphArtifactMenuRow(
                    row: row,
                    projectDir: projectDir,
                    citationCount: citationCount(row.id)
                )
            } else {
                Text(verbatim: option.label)
            }
        }
    }
}
