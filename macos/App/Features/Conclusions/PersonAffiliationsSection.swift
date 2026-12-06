import SwiftUI

/// The Affiliations block under a Person's Vitals rows (S17-11, board S17-D6): one row per
/// membership, in the engine's date order. Nothing draws when the person has none.
struct PersonAffiliationsSection: View {
    let rows: [PersonAffiliationRowModel]

    @FocusState private var focused: String?

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                PVSectionHeader(
                    title: L10n.Conclusions.affiliationsSection,
                    meta: L10n.Conclusions.affiliationsCount(rows.count)
                )
                ForEach(rows) { row in
                    PersonAffiliationRow(model: row, focus: $focused)
                }
            }
            .conclusionAnchorRestore([.related], isReady: true, focus: $focused) { anchor in
                rows.contains { $0.id == anchor.id } ? anchor.id : nil
            }
        }
    }
}

/// One membership: the organization's mark, its title, a facts line (type, role, dating) and a
/// chevron; the whole row opens the Organization page. Built as `PlaceRelationshipRow`.
struct PersonAffiliationRow: View {
    let model: PersonAffiliationRowModel
    /// The section's focus: `model.id` when this row has the keyboard.
    let focus: FocusState<String?>.Binding
    @Environment(WorkspaceNavigation.self) private var navigation

    var body: some View {
        Button(action: open) {
            HStack(alignment: .center, spacing: PVSpacing.space4) {
                PVThumbnail(ConclusionListRow.thumbnail(mark: .subjectOrganization), size: 32)
                VStack(alignment: .leading, spacing: PVSpacing.space1) {
                    PVTitleText(model.title)
                        .foregroundStyle(PVColor.textPrimary)
                    if !model.facts.isEmpty {
                        ConclusionListTextLine(text: model.facts, italic: false)
                            .font(PVFont.body(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textSecondary)
                    }
                }
                Spacer(minLength: 0)
                PVIcon(.chevronForward, size: 12)
                    .foregroundStyle(PVColor.textMuted)
            }
            .padding(.vertical, PVSpacing.space4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PVFocusRingButtonStyle())
        .id(model.id)
        .focused(focus, equals: model.id)
        .pvActivatesOnReturn(when: focus.wrappedValue == model.id, open)
        .accessibilityLabel(Text(verbatim: model.accessibilityLabel))
        .accessibilityIdentifier("persons.detail.affiliation.\(model.id)")
    }

    private func open() {
        navigation.go(to: model.location, from: ConclusionSectionAnchor(part: .related, id: model.id))
    }
}
