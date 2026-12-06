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
            .accessibilityElement(children: .contain)
            .accessibilityLabel(L10n.Conclusions.affiliationsSection)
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
                PVThumbnail(ConclusionListRow.thumbnail(mark: OrganizationsList.mark), size: 32)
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
        .help(model.accessibilityLabel)
        .accessibilityLabel(Text(verbatim: model.accessibilityLabel))
        .accessibilityIdentifier("persons.detail.affiliation.\(model.id)")
    }

    private func open() {
        navigation.go(to: model.location, from: ConclusionSectionAnchor(part: .related, id: model.id))
    }
}

/// One membership as the Affiliations block draws it (S17-11): the organization's
/// title, a facts line of its type, the person's role and the dating, and where
/// a click goes. Worded from the engine's summary; the engine sends no copy.
struct PersonAffiliationRowModel: Equatable, Identifiable {
    /// The membership's association id: the row's stop for Back.
    var id: String
    var title: PVTitleSource
    /// "Household · Member · as of 1911"; empty when the membership has none of the three.
    var facts: String
    var accessibilityLabel: String
    var location: WorkspaceLocation

    init(_ affiliation: CatalogAffiliation, locale: Locale = .autoupdatingCurrent) {
        let organization = affiliation.organization
        let type = OrganizationTypeDisplay.line(organization)
        let role = affiliation.role.flatMap {
            PropertyTermDisplay.name($0, propertyKey: SeededPropertyKey.membershipRole)
        } ?? ""
        let dating = DateRowDisplay.line(dating: affiliation.dating, locale: locale)
        id = affiliation.association.id
        title = OrganizationsList.titleSource(organization)
        facts = L10n.DesignSystem.factsJoin([type, role, dating])
        accessibilityLabel = L10n.DesignSystem.spokenJoin([title.spokenText, type, role, dating]) ?? title.spokenText
        location = OrganizationsList.location(organization)
    }
}
