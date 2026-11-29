import SwiftUI

/// The mark at the foot of a Source page row's text column when the row's board flags a field its
/// citation needs: "Missing for citation: Jurisdiction", which opens the row's sheet where "+n more"
/// does. A Source page snowflake: one view for an Artifact row and an Evidence graph row, so the two
/// cannot drift. It draws nothing when no entry is flagged (S15-D21).
struct SourcePageMissingMark: View {
    let rows: [CatalogMetadataEntry]
    let owner: MetadataOwner
    let ref: String
    let hint: LocalizedStringResource
    let onOpen: () -> Void

    var body: some View {
        let flagged = rows.flaggedForCitation
        if !flagged.isEmpty {
            let names = L10n.list(flagged.map(\.field.label), locale: L10n.formattingLocale)
            let title = L10n.Sources.metadataMissingForCitation(names: names)
            PVButton(
                title,
                variant: .ghost,
                size: .sm,
                icon: .circleAlert,
                flushLeading: true,
                iconTint: PVColor.danger
            ) {
                onOpen()
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .help(title)
            .accessibilityLabel(L10n.Sources.metadataMissingForCitationLabel(names: names, ref: ref))
            .accessibilityHint(Text(hint))
            .accessibilityIdentifier("sources.page.\(owner.level.rawValue).\(owner.id).missing")
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview("Missing mark") {
    let field = { (id: String, label: String) in
        CatalogMetadataEntry(
            field: CatalogMetadataField(
                id: id, key: id, origin: "user", label: label, dataType: "text", description: ""
            ),
            valueText: "", hasValue: false, suggested: true, sortOrder: 0,
            requirement: CatalogCitationRequirement(need: .needed, metElsewhere: false, alternatives: [])
        )
    }
    VStack(alignment: .leading, spacing: 16) {
        SourcePageMissingMark(
            rows: [field("jurisdiction", "Jurisdiction")],
            owner: MetadataOwner(level: .artifact, id: "a1"), ref: "ART-7K2QD",
            hint: L10n.Sources.metadataMissingForCitationHint, onOpen: {}
        )
        SourcePageMissingMark(
            rows: [
                field("jurisdiction", "Jurisdiction"), field("election", "Election"),
                field("repository", "Repository"), field("page", "Page"),
            ],
            owner: MetadataOwner(level: .artifact, id: "a2"), ref: "ART-7K2QE",
            hint: L10n.Sources.metadataMissingForCitationHint, onOpen: {}
        )
        .frame(width: 320)
    }
    .padding()
}
